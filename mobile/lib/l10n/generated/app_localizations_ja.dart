// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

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
  String get homeNewCreator => '新人クリエイター';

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
    return 'このメッセージを開くために $account に切り替えますか？';
  }

  @override
  String get notificationSettingsDirectMessages => 'ダイレクトメッセージ';

  @override
  String get notificationSettingsDirectMessagesSubtitle =>
      '送信者の名前やメッセージの内容を含めずに通知します。';

  @override
  String get dmNotificationMessageUnavailable => 'このメッセージは表示できません。';

  @override
  String get devOptionsClipRecovery => 'クリップの復旧';

  @override
  String get devOptionsClipRecoveryDescription =>
      '別のアカウントに保存された録画と、どの項目からも参照されていない動画ファイルを探します。';

  @override
  String get devOptionsClipRecoveryScan => 'スキャン';

  @override
  String get devOptionsClipRecoveryFailure => 'クリップの復旧に失敗しました';

  @override
  String devOptionsClipRecoveryVisible(int clips, int drafts) {
    return '現在表示中: クリップ $clips 件、下書き $drafts 件';
  }

  @override
  String get devOptionsClipRecoveryOtherAccounts => '他のアカウントに隠れています';

  @override
  String devOptionsClipRecoveryCounts(int clips, int drafts) {
    return 'クリップ $clips 件、下書き $drafts 件';
  }

  @override
  String get devOptionsClipRecoveryClaim => 'このアカウントに移動';

  @override
  String devOptionsClipRecoveryOrphanFiles(int count, String size) {
    return '参照されていないファイル: $count 件 ($size)';
  }

  @override
  String get devOptionsClipRecoveryImport => 'ライブラリに復元';

  @override
  String get devOptionsClipRecoveryEmpty => '復旧するものはありません';

  @override
  String devOptionsClipRecoveryRecovered(int count) {
    return '$count 件のクリップを復旧しました';
  }

  @override
  String get devOptionsClipRecoveryCopied => '復旧レポートをコピーしました';

  @override
  String get devOptionsStorageFootprint => 'ストレージ使用量';

  @override
  String get devOptionsStorageFootprintDescription =>
      'アプリが書き込むすべてのディレクトリ。キャッシュ削除で解放されるのはその一部だけです。';

  @override
  String get devOptionsStorageFootprintMeasure => '計測';

  @override
  String devOptionsStorageFootprintTotal(String size) {
    return '合計: $size';
  }

  @override
  String get devOptionsStorageFootprintCopied => 'ストレージレポートをコピーしました';

  @override
  String get devOptionsStorageFootprintFailure => 'ストレージを計測できませんでした';

  @override
  String get feedTuningMoreLabel => 'もっと見たい';

  @override
  String get feedTuningLessLabel => 'あまり見たくない';

  @override
  String get feedTuningUndo => '元に戻す';

  @override
  String get dmMessageBubbleVideoReplyHint => '参照先の動画を開く';

  @override
  String get appTitle => 'Divine';

  @override
  String get settingsTitle => '設定';

  @override
  String get settingsSecureAccount => 'アカウントを守る';

  @override
  String get settingsSessionExpired => 'セッション切れちゃった';

  @override
  String get settingsSessionExpiredSubtitle => 'もう一回サインインして、フルアクセスを取り戻そう';

  @override
  String get settingsAccountRestoreFailed => 'アカウントの復元に失敗';

  @override
  String get settingsAccountRestoreFailedSwitchMessage =>
      'このデバイスでそのアカウントのロックを解除できませんでした。もう一度サインインすると、今使っているアカウントからサインアウトされます。';

  @override
  String get settingsCreatorAnalytics => 'クリエイター分析';

  @override
  String get settingsSupportCenter => 'サポート';

  @override
  String get settingsNotifications => '通知';

  @override
  String get settingsBlueskyPublishing => 'Bluesky 公開';

  @override
  String get settingsBlueskyPublishingSubtitle => 'Bluesky へのクロス投稿を管理';

  @override
  String get settingsNostrSettings => 'Nostr 設定';

  @override
  String get settingsIntegratedApps => '連携アプリ';

  @override
  String get settingsIntegratedAppsSubtitle => 'Divine で使える承認済みサードパーティアプリ';

  @override
  String get settingsExperimentalFeatures => '実験的機能';

  @override
  String get settingsExperimentalFeaturesSubtitle => 'バグるかもしれないけど、気になったら試してみて。';

  @override
  String get settingsLegal => '法的情報';

  @override
  String get settingsIntegrationPermissions => '連携の権限';

  @override
  String get settingsIntegrationPermissionsSubtitle => '記憶された連携の承認を確認・取り消しできるよ';

  @override
  String settingsVersion(String version) {
    return 'バージョン $version';
  }

  @override
  String get settingsVersionEmpty => 'バージョン';

  @override
  String get settingsDeveloperModeAlreadyEnabled => '開発者モードはもう有効だよ';

  @override
  String get settingsDeveloperModeEnabled => '開発者モード、オン！';

  @override
  String settingsDeveloperModeTapsRemaining(int count) {
    return 'あと$count回タップで開発者モードが開くよ';
  }

  @override
  String get settingsShareDivine => 'Divineを友だちと共有';

  @override
  String get settingsSwitchAccount => 'アカウントを切り替え';

  @override
  String get settingsAddAnotherAccount => '別のアカウントを追加';

  @override
  String get settingsAccountSwitchFailed => 'アカウントを切り替えられませんでした。もう一度お試しください。';

  @override
  String get settingsUnsavedDraftsTitle => '未保存の下書きがあるよ';

  @override
  String get settingsUploadInProgressTitle => 'アップロード中';

  @override
  String settingsUploadInProgressMessage(int count) {
    return 'まだ$count件の動画をアップロード中だよ。アカウントを切り替えるとアップロードは止まって、動画はこのアカウントの下書きに残るよ。';
  }

  @override
  String settingsUnsavedDraftsMessage(int count) {
    return '未保存の下書きが$count件あるよ。切り替えても下書きは残るけど、先に公開か確認しておくのがおすすめ。';
  }

  @override
  String get settingsCancel => 'キャンセル';

  @override
  String get settingsSwitchAnyway => 'それでも切り替える';

  @override
  String get settingsSessionExpiredSwitchMessage =>
      'そのアカウントのセッションは切れています。もう一度サインインすると、今使っているアカウントからサインアウトされます。';

  @override
  String get settingsAppVersionLabel => 'アプリのバージョン';

  @override
  String get settingsAppLanguage => 'アプリの言語';

  @override
  String settingsAppLanguageDeviceDefault(String language) {
    return '$language (デバイスの既定)';
  }

  @override
  String get settingsAppLanguageTitle => 'アプリの言語';

  @override
  String get settingsAppLanguageDescription => 'インターフェースの言語を選んでね';

  @override
  String get settingsAppLanguageUseDeviceLanguage => 'デバイスの言語を使う';

  @override
  String get settingsGeneralTitle => '一般設定';

  @override
  String get settingsContentSafetyTitle => 'コンテンツと安全';

  @override
  String get settingsPrivacySubtitle => '共有する利用データを選択できます';

  @override
  String get privacySettingsAnalyticsSection => '分析';

  @override
  String get privacySettingsShareUsage => '利用データを共有';

  @override
  String get privacySettingsShareUsageSubtitle =>
      '何が実際に使われているかを把握するのに役立ちます。オフにすると、この端末で送信待ちのデータは削除されます。不具合を修正するため、クラッシュレポートは引き続き送信されます。';

  @override
  String get privacySettingsSaveFailed => '保存できませんでした。利用データは今のところオフのままです。';

  @override
  String get privacySettingsMessagesSection => 'メッセージ';

  @override
  String get privacySettingsTypingIndicators => '入力中の表示';

  @override
  String get privacySettingsTypingIndicatorsSubtitle =>
      '相手があなたにメッセージを入力しているときに表示されます。今後のアップデートでDivineが共有できるようになると、あなたが入力中のときも相手に表示されます。';

  @override
  String get privacySettingsTypingSaveFailed => '保存できませんでした。入力中の表示は元のままです。';

  @override
  String get generalSettingsSectionIntegrations => '連携';

  @override
  String get generalSettingsSectionViewing => '視聴';

  @override
  String get generalSettingsSectionCreating => '作成';

  @override
  String get generalSettingsSectionApp => 'アプリ';

  @override
  String get appearanceSettingsTitle => '外観';

  @override
  String get appearanceSettingsSubtitle => 'このデバイスでの Divine の見た目を選択';

  @override
  String get appearanceSettingsSystem => 'システムのデフォルト';

  @override
  String get appearanceSettingsLight => 'ライト';

  @override
  String get appearanceSettingsDark => 'ダーク';

  @override
  String get appearanceSettingsTextSize => '文字サイズ';

  @override
  String get appearanceSettingsTextSizeSystemSubtitle => 'デバイスで設定した文字サイズに合わせます';

  @override
  String get appearanceSettingsTextSizeSmall => '小';

  @override
  String get appearanceSettingsTextSizeMedium => '中';

  @override
  String get appearanceSettingsTextSizeLarge => '大';

  @override
  String get appearanceSettingsTextSizeExtraLarge => '特大';

  @override
  String get generalSettingsClosedCaptions => '字幕';

  @override
  String get generalSettingsClosedCaptionsSubtitle => '動画に字幕がある場合に表示するよ';

  @override
  String get generalSettingsVideoShapeSquareOnly => '正方形の動画のみ';

  @override
  String get generalSettingsVideoShapeSquareOnlySubtitle =>
      'クラシックな正方形フォーマットでフィードを保つ';

  @override
  String videoOverlayTotalLoops(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ループ',
    );
    return '通算$compactCount回$_temp0';
  }

  @override
  String videoOverlayTotalLoopsScope(String compactCount) {
    return '通算$compactCount回';
  }

  @override
  String get generalSettingsShowTotalLoops => '合計ループ数を表示';

  @override
  String get generalSettingsShowTotalLoopsSubtitle => 'クリエイターのすべての動画のループ数';

  @override
  String get generalSettingsShowVideoLoops => '動画のループ数を表示';

  @override
  String get generalSettingsShowVideoLoopsSubtitle => '視聴中の動画が繰り返し再生された回数';

  @override
  String get generalSettingsShowPublishedDate => '公開日を表示';

  @override
  String get generalSettingsShowPublishedDateSubtitle => '視聴中の動画が公開された日';

  @override
  String get contentPreferencesTitle => 'コンテンツ設定';

  @override
  String get contentPreferencesContentFilters => 'コンテンツフィルター';

  @override
  String get contentPreferencesContentFiltersSubtitle => 'コンテンツ警告フィルターを管理';

  @override
  String get contentPreferencesContentLanguage => 'コンテンツの言語';

  @override
  String contentPreferencesContentLanguageDeviceDefault(String language) {
    return '$language (デバイスの既定)';
  }

  @override
  String get contentPreferencesTagYourVideos =>
      '動画に言語タグを付けると、視聴者がコンテンツをフィルターできるよ。';

  @override
  String get contentPreferencesUseDeviceLanguage => 'デバイスの言語を使う (既定)';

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
  String get contentPreferencesAudioSharing => '自分の音声を再利用可能にする';

  @override
  String get contentPreferencesAudioSharingSubtitle =>
      'オンにすると、他の人があなたの動画の音声を使えるよ';

  @override
  String get contentPreferencesMusicMode => '音楽モード';

  @override
  String get contentPreferencesMusicModeSubtitle =>
      '楽器の音を潰してしまうノイズ除去をオフにします。音楽向きですが、声には少し粗くなります。';

  @override
  String get contentPreferencesAccountLabels => 'アカウントラベル';

  @override
  String get contentPreferencesAccountLabelsEmpty => '自分のコンテンツにラベルを付けよう';

  @override
  String get contentPreferencesAccountContentLabels => 'アカウントのコンテンツラベル';

  @override
  String get contentPreferencesClearAll => 'すべてクリア';

  @override
  String get contentPreferencesSelectAllThatApply => 'あなたのアカウントに当てはまるものを全部選んでね';

  @override
  String get contentPreferencesDoneNoLabels => '完了 (ラベルなし)';

  @override
  String contentPreferencesDoneCount(int count) {
    return '完了 ($count件選択)';
  }

  @override
  String get contentFiltersAdultContent => 'アダルトコンテンツ';

  @override
  String get contentFiltersViolenceGore => '暴力とグロテスク';

  @override
  String get contentFiltersSubstances => '薬物';

  @override
  String get contentFiltersOther => 'その他';

  @override
  String get contentFiltersShow => '表示';

  @override
  String get contentFiltersWarn => '警告';

  @override
  String get contentFiltersFilterOut => 'フィルターで除外';

  @override
  String get contentFiltersShowDescription => 'いつもどおり再生';

  @override
  String get contentFiltersWarnDescription => '先に確認';

  @override
  String get contentFiltersFilterOutDescription => '表示されません';

  @override
  String get contentFiltersAgeGateTitle => '18歳以上であることを確認してください';

  @override
  String get contentFiltersAgeGateBody => '鍵マークの付いたフィルターを使えるようになります。';

  @override
  String contentFiltersAgeGateOpenSettings(String settingsPage) {
    return '「$settingsPage」を開く';
  }

  @override
  String get profileBlockedAccountNotAvailable => 'このアカウントは見れないよ';

  @override
  String get profileInvalidId => '無効なプロフィール ID';

  @override
  String profileShareSubject(String displayName) {
    return 'Divine の $displayName';
  }

  @override
  String get profileShareFailed => 'プロフィールの共有がうまくいかなかった。もう一回試してみて。';

  @override
  String get profileShowLessForYou => 'おすすめでこの人の動画を減らす';

  @override
  String get profileRestoreForYou => 'おすすめでこの人の動画を元の頻度に戻す';

  @override
  String get profileCopyPublicKey => '公開鍵 (npub) をコピー';

  @override
  String get profileGetEmbedCode => '埋め込みコードを取得';

  @override
  String get profilePublicKeyCopied => '公開鍵をコピーしたよ';

  @override
  String get profileEmbedCodeCopied => '埋め込みコードをコピーしたよ';

  @override
  String get profileMoreTooltip => 'その他';

  @override
  String get profileMoreSemanticLabel => 'その他のオプション';

  @override
  String get profileAvatarLightboxBarrierLabel => 'アバターを閉じる';

  @override
  String get profileAvatarLightboxCloseSemanticLabel => 'アバタープレビューを閉じる';

  @override
  String get profileFollowingLabel => 'フォロー中';

  @override
  String get profileFollowLabel => 'フォロー';

  @override
  String get profileBlockedLabel => 'ブロック済み';

  @override
  String get profileFollowersLabel => 'フォロワー';

  @override
  String get profileFollowingStatLabel => 'フォロー中';

  @override
  String get profileVideosLabel => '動画';

  @override
  String get profileCollabsLabel => 'コラボ';

  @override
  String get profileLikedLabel => 'いいね済み';

  @override
  String get profileRepostsLabel => 'リポスト';

  @override
  String get profileListsLabel => 'リスト';

  @override
  String get profileCommentsLabel => 'コメント';

  @override
  String profileCollaboratorInvitePendingHeadline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'コラボの招待が$count件まだ送信されてないよ',
      one: 'コラボの招待が1件まだ送信されてないよ',
    );
    return '$_temp0';
  }

  @override
  String get profileCollaboratorInvitePendingDetail =>
      '招待はキューに入れておいたよ。ここから再送信してね。';

  @override
  String profileCollaboratorInvitePendingDetailWithTitle(String title) {
    return '「$title」への招待だよ。ここから再送信してね。';
  }

  @override
  String get profileCollaboratorInviteRetryAction => '再送信';

  @override
  String get profileCollaboratorInviteRetryingAction => '再送信中';

  @override
  String get profileSaveFailedTitle => 'プロフィールの変更が送信されませんでした';

  @override
  String get profileSaveFailedDetail => '変更は保持しています。今すぐ送信するには再試行してください。';

  @override
  String get profileSaveRetryAction => '再試行';

  @override
  String get profileSaveRetryingAction => '再試行中';

  @override
  String profileRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays から応答がなかったため、プロフィールに新しい変更がないか確認できません。もう一度試すか、応答しないリレーを削除してください。',
    );
    return '$_temp0';
  }

  @override
  String get profileDivineRelayUnanswered =>
      'Divine のリレーから応答がなかったため、プロフィールに新しい変更がないか確認できません。少ししてからもう一度お試しください。';

  @override
  String get profileCollaboratorInviteRetryUnavailable => '今はコラボ招待の再送信ができないよ。';

  @override
  String profileCollaboratorInviteRetryResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'コラボの招待が$count件まだ送信されてないよ。',
      one: 'コラボの招待が1件まだ送信されてないよ。',
      zero: 'コラボの招待を送信したよ。',
    );
    return '$_temp0';
  }

  @override
  String profileCollaboratorInviteBlockedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'コラボ相手$count人が招待を受け取れないよ。',
      one: 'コラボ相手1人が招待を受け取れないよ。',
    );
    return '$_temp0';
  }

  @override
  String profileFollowerCountUsers(int count) {
    return '$count人';
  }

  @override
  String profileBlockTitle(String displayName) {
    return '$displayNameをブロックする?';
  }

  @override
  String get profileBlockExplanation => 'ブロックするとこうなるよ:';

  @override
  String get profileBlockBulletHidePosts => 'その人の投稿はフィードに出なくなる。';

  @override
  String get profileBlockBulletCantView =>
      'その人はあなたのプロフィール閲覧、フォロー、投稿の閲覧ができなくなる。';

  @override
  String get profileBlockBulletNoNotify => '相手には通知されないよ。';

  @override
  String get profileBlockBulletYouCanView => 'あなたはその人のプロフィールを引き続き見れるよ。';

  @override
  String profileBlockConfirmButton(String displayName) {
    return '$displayNameをブロック';
  }

  @override
  String get profileCancelButton => 'キャンセル';

  @override
  String get profileLearnMore => 'もっと詳しく';

  @override
  String profileUnblockTitle(String displayName) {
    return '$displayNameのブロックを解除する?';
  }

  @override
  String get profileUnblockExplanation => 'ブロックを解除するとこうなるよ:';

  @override
  String get profileUnblockBulletShowPosts => 'その人の投稿がフィードに表示されるようになる。';

  @override
  String get profileUnblockBulletCanView =>
      'その人はあなたのプロフィール閲覧、フォロー、投稿の閲覧ができるようになる。';

  @override
  String get profileUnblockBulletNoNotify => '相手には通知されないよ。';

  @override
  String get profileLearnMoreAt => '詳しくはこちら: ';

  @override
  String get profileUnblockButton => 'ブロック解除';

  @override
  String profileUnfollowDisplayName(String displayName) {
    return '$displayNameのフォローを解除';
  }

  @override
  String profileBlockDisplayName(String displayName) {
    return '$displayNameをブロック';
  }

  @override
  String profileUnblockDisplayName(String displayName) {
    return '$displayNameのブロックを解除';
  }

  @override
  String profileReportDisplayName(String displayName) {
    return '$displayNameを報告';
  }

  @override
  String get profileCardAwardBadge => 'バッジを贈る';

  @override
  String get profileCardUnwatched => 'まだ見ていない動画';

  @override
  String profileAwardBadgeDisplayName(String displayName) {
    return '$displayNameにバッジを贈る';
  }

  @override
  String profileAddToListDisplayName(String displayName) {
    return '$displayNameをリストに追加';
  }

  @override
  String get profileNoCollabsTitle => 'コラボ動画はまだないよ';

  @override
  String get profileCollabsOwnEmpty => 'あなたがコラボした動画がここに表示されるよ';

  @override
  String get profileCollabsOtherEmpty => 'この人がコラボした動画がここに表示されるよ';

  @override
  String get profileErrorLoadingCollabs => 'コラボ動画の読み込みに失敗';

  @override
  String get profileNoSavedVideosTitle => '保存した動画はまだないよ';

  @override
  String get profileSavedOwnEmpty => 'シェアシートから動画をブックマークすると、ここに出るよ。';

  @override
  String get profileErrorLoadingSaved => '保存した動画の読み込みに失敗';

  @override
  String get profileSavedPrivateItemsLocked =>
      '非公開のブックマークのロックを解除できなかったため、一部が表示されていない可能性があります。下に引っ張ってもう一度お試しください。';

  @override
  String get profileNoCommentsOwnTitle => 'コメントはまだないよ';

  @override
  String get profileNoCommentsOtherTitle => 'コメントなし';

  @override
  String get profileCommentsOwnEmpty => 'あなたのコメントと返信がここに出るよ';

  @override
  String get profileCommentsOtherEmpty => 'この人のコメントと返信がここに出るよ';

  @override
  String get profileErrorLoadingComments => 'コメントの読み込みに失敗';

  @override
  String get profileVideoRepliesSection => '動画の返信';

  @override
  String get profileCommentsSection => 'コメント';

  @override
  String get profileEditLabel => '編集';

  @override
  String get profileLibraryLabel => 'ライブラリ';

  @override
  String get profileNoLikedVideosTitle => 'いいねした動画はまだないよ';

  @override
  String get profileLikedOwnEmpty => 'あなたがいいねした動画がここに出るよ';

  @override
  String get profileLikedOtherEmpty => 'この人がいいねした動画がここに出るよ';

  @override
  String get profileErrorLoadingLiked => 'いいね動画の読み込みに失敗';

  @override
  String get profileNoRepostsTitle => 'リポストはまだないよ';

  @override
  String get profileRepostsOwnEmpty => 'あなたがリポストした動画がここに出るよ';

  @override
  String get profileRepostsOtherEmpty => 'この人がリポストした動画がここに出るよ';

  @override
  String get profileErrorLoadingReposts => 'リポスト動画の読み込みに失敗';

  @override
  String get profileNoVideosTitle => '動画はまだないよ';

  @override
  String get profileVideoSearchLabel => '動画を検索';

  @override
  String get profileVideoSearchOwnTitle => '自分の動画を検索';

  @override
  String profileVideoSearchTitle(String name) {
    return '$nameの動画を検索';
  }

  @override
  String get profileVideoSearchSubtitle => 'タイトル、説明、ハッシュタグから動画を探せます。';

  @override
  String get profileNoVideosOwnSubtitle => '最初の動画を投稿してここに表示しよう';

  @override
  String get profileNoVideosOtherSubtitle => 'このユーザーはまだ動画を投稿してないよ';

  @override
  String profileVideoThumbnailLabel(int number) {
    return '動画サムネイル $number';
  }

  @override
  String get profileVideoPinnedValue => 'ピン留め済み';

  @override
  String get profilePinSuccess => 'プロフィールの先頭にピン留めしました。';

  @override
  String get profileUnpinSuccess => 'ピン留めを解除しました。元の位置に戻ります。';

  @override
  String profilePinLimitReached(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ピン留めできるのは$count本までです。どれか一本を解除すると空きができます。',
    );
    return '$_temp0';
  }

  @override
  String get profilePinConnectionFailed => 'ネットワークに接続できなかった。接続を確認してもう一回試してみて。';

  @override
  String get profilePinFailed => 'この動画をピン留めできませんでした。もう一度お試しください。';

  @override
  String get profileUnpinFailed => 'この動画のピン留めを解除できませんでした。もう一度お試しください。';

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
  String get profileShowMore => 'もっと見る';

  @override
  String get profileShowLess => '閉じる';

  @override
  String get dmMessageDisplayLimitReached => 'このメッセージの残りは表示されません。';

  @override
  String get profileCompleteYourProfile => 'プロフィールを完成させよう';

  @override
  String get profileCompleteSubtitle => '名前、自己紹介、画像を追加して始めよう';

  @override
  String get profilePleaseTryAgain => 'もう一回試してみて';

  @override
  String get profileSecureYourAccount => 'アカウントを守ろう';

  @override
  String get profileSecureSubtitle => 'メールとパスワードを追加すれば、どのデバイスからでもアカウントを復元できるよ';

  @override
  String get profileRetryButton => 'もう一回';

  @override
  String get profileSessionExpired => 'セッション切れちゃった';

  @override
  String get profileSignInToRestore => 'もう一回サインインして、フルアクセスを取り戻そう';

  @override
  String get profileSignInButton => 'サインイン';

  @override
  String get profileMaybeLaterLabel => 'あとで';

  @override
  String get profileSecurePrimaryButton => 'メールとパスワードを追加';

  @override
  String get profileCompletePrimaryButton => 'プロフィールを更新';

  @override
  String get profileLoopsLabel => 'ループ';

  @override
  String get profileLikesLabel => 'いいね';

  @override
  String get profileMyLibraryLabel => 'マイライブラリ';

  @override
  String get profileMessageLabel => 'メッセージ';

  @override
  String get profileShareLabel => 'プロフィールを共有';

  @override
  String get profileDeletedAccountName => '削除されたアカウント';

  @override
  String get inboxActionReportVanishedAccount => 'このアカウントを報告';

  @override
  String get inboxActionBlockVanishedAccount => 'このアカウントをブロック';

  @override
  String get inboxActionUnblockVanishedAccount => 'このアカウントのブロックを解除';

  @override
  String get inboxBlockedVanishedAccount => 'このアカウントをブロックしたよ';

  @override
  String get inboxUnblockedVanishedAccount => 'このアカウントのブロックを解除したよ';

  @override
  String get inboxRemoveConfirmBodyVanishedAccount =>
      'この会話が受信トレイから削除されます。相手からまたメッセージが届くと、新しい会話が始まります。';

  @override
  String get inboxConversationDeletedAccountSubtitle => 'このアカウントは削除されました';

  @override
  String get profileUserFallback => 'ユーザー';

  @override
  String get profileLinkCopied => 'プロフィールのリンクをコピーしたよ';

  @override
  String get profileSetupEditProfileTitle => 'プロフィールを編集';

  @override
  String get nostrSettingsNip05ProfileRequired =>
      'NIP-05アドレスを追加する前にプロフィールを設定してください。';

  @override
  String get nostrSettingsNip05CreateProfileAction => 'プロフィールを作成';

  @override
  String get profileSetupBackLabel => '戻る';

  @override
  String get profileSetupAboutNostr => 'Nostr について';

  @override
  String get profileSetupProfilePublished => 'プロフィールを公開したよ！';

  @override
  String get profileSetupUnsavedChangesTitle => '変更を保存しますか？';

  @override
  String get profileSetupUnsavedChangesSubtitle =>
      '離れる前に編集内容を保存するか、破棄して先に進みましょう。';

  @override
  String get profileSetupUnsavedChangesSaveButton => '変更を保存';

  @override
  String get profileSetupUnsavedChangesDiscardButton => '変更を破棄';

  @override
  String get profileSetupUnsavedChangesKeepButton => '編集を続ける';

  @override
  String get profileSetupCreateNewProfile => '新しいプロフィールを作る?';

  @override
  String get profileSetupNoExistingProfile =>
      'リレーに既存のプロフィールが見つからなかった。公開すると新しいプロフィールが作られるよ。続ける?';

  @override
  String get profileSetupPublishButton => '公開';

  @override
  String get profileSetupUsernameTaken => 'そのユーザー名はたった今取られちゃった。別の名前にしてみて。';

  @override
  String get profileSetupClaimFailed => 'ユーザー名の取得がうまくいかなかった。もう一回試してみて。';

  @override
  String get profileSetupPublishFailed => 'プロフィールの公開がうまくいかなかった。もう一回試してみて。';

  @override
  String get profileSetupNoRelaysConnected =>
      'ネットワークに接続できなかった。接続を確認してもう一回試してみて。';

  @override
  String get profileSetupDisplayNameLabel => '表示名';

  @override
  String get profileSetupDisplayNameRequired => '表示名を入力してね';

  @override
  String get profileSetupBioLabel => '自己紹介 (任意)';

  @override
  String get profileSetupWebsiteLabel => 'ウェブサイト（任意）';

  @override
  String get profileSetupPublicKeyLabel => '公開鍵 (npub)';

  @override
  String get profileSetupUsernameLabel => 'ユーザー名 (任意)';

  @override
  String get profileSetupUsernameHelper =>
      '使えるのは英字 (a-z)、数字、ハイフンだけです。そのままあなたのウェブアドレス (yourname.divine.video) になります。スペースや記号は「表示名」で使えます。';

  @override
  String get profileSetupSaveButton => '保存';

  @override
  String get profileSetupSavingButton => '保存中...';

  @override
  String get profileSetupImageUrlTitle => '画像 URL を追加';

  @override
  String get profileSetupImageSelectionFailed =>
      '画像の選択がうまくいかなかった。代わりに下に画像 URL を貼り付けてね。';

  @override
  String get profileSetupImagesTypeGroup => '画像';

  @override
  String get cameraPickErrorPermissionDenied =>
      'カメラへのアクセスがオフになってる。設定でオンにすると写真を撮れるよ。';

  @override
  String get cameraPickErrorPermissionRestricted =>
      'このデバイスではカメラへのアクセスが許可されてない。';

  @override
  String get cameraPickErrorBusy => 'ピッカーはもう開いてる。閉じてからもう一回試してみて。';

  @override
  String get cameraPickErrorGeneric => 'カメラを開けなかった。もう一回試してみて。';

  @override
  String get profileSetupGotItButton => '了解！';

  @override
  String get profileSetupUploadFailedGeneric => '画像をアップロードできなかった。あとでもう一度試してみて。';

  @override
  String get profileSetupUploadNetworkError =>
      'ネットワークエラー: ネット接続を確認してもう一回試してみて。';

  @override
  String get profileSetupUploadAuthError => '認証エラー: 一度ログアウトしてもう一回ログインしてみて。';

  @override
  String get profileSetupUploadFileTooLarge =>
      'ファイルが大きすぎる: もっと小さい画像を選んでね (最大 10MB)。';

  @override
  String get profileSetupUploadServerError =>
      '画像をアップロードできなかった。サーバーが一時的に利用できないよ。少し待ってからもう一度試してみて。';

  @override
  String get profileSetupBannerClearButton => 'バナーをクリア';

  @override
  String get profileSetupBannerChangeColor => 'バナーの色';

  @override
  String get profileSetupChangeBannerTitle => 'バナーを変更';

  @override
  String get profileSetupBannerColorPickerTitle => 'バナーの色を変更';

  @override
  String get profileSetupBannerColorCustom => 'カスタム';

  @override
  String get profileSetupBannerColorNone => '色なし';

  @override
  String get profileSetupBannerColorLime => 'ライム';

  @override
  String get profileSetupBannerColorYellow => 'イエロー';

  @override
  String get profileSetupBannerColorViolet => 'バイオレット';

  @override
  String get profileSetupBannerColorPink => 'ピンク';

  @override
  String get profileSetupBannerColorOrange => 'オレンジ';

  @override
  String get profileSetupBannerColorPurple => 'パープル';

  @override
  String get profileSetupAvatarClearButton => '写真を削除';

  @override
  String get profileSetupImageTakePhoto => '写真を撮る';

  @override
  String get profileSetupImageUploadFromCameraRoll => 'カメラロールからアップロード';

  @override
  String get profileSetupImagePasteLink => '画像リンクを貼り付け';

  @override
  String get profileSetupEditAvatarLabel => 'プロフィール画像を編集';

  @override
  String get profileSetupEditBannerLabel => 'バナーを編集';

  @override
  String get profileSetupUsernameChecking => '使えるか確認中...';

  @override
  String get profileSetupUsernameAvailable => 'このユーザー名、使えるよ！';

  @override
  String get profileSetupUsernameTakenIndicator => 'このユーザー名はもう使われてる';

  @override
  String get profileSetupUsernameReserved => 'このユーザー名は予約済み';

  @override
  String get profileSetupContactSupport => 'サポートに連絡';

  @override
  String get profileSetupCheckAgain => 'もう一回確認';

  @override
  String get profileSetupUsernameBurned => 'このユーザー名はもう使えないよ';

  @override
  String get profileSetupUsernameInvalidFormat => '使えるのは英字 (a-z)、数字、ハイフンだけです';

  @override
  String get profileSetupUsernameInvalidHyphenPlacement =>
      'ユーザー名の最初や最後にハイフンは使えないよ';

  @override
  String get profileSetupUsernameInvalidLength => 'ユーザー名は3〜63文字にしてね';

  @override
  String get profileSetupUsernameNetworkError => '使えるか確認できなかった。もう一回試してみて。';

  @override
  String get profileSetupUsernameInvalidFormatGeneric => 'ユーザー名の形式が正しくないよ';

  @override
  String get profileSetupUsernameCheckFailed => '使えるか確認できなかった';

  @override
  String get profileSetupUsernameReservedTitle => '予約済みのユーザー名';

  @override
  String profileSetupUsernameReservedBody(String username) {
    return '$username は予約済みだよ。なぜあなたのものかを教えてね。';
  }

  @override
  String get profileSetupUsernameReservedHint => '例: ブランド名、アーティスト名など。';

  @override
  String get profileSetupUsernameReservedCheckHint =>
      'もうサポートに連絡した? [もう一度確認] をタップして、解放されたか見てみてね。';

  @override
  String get profileSetupSupportRequestSent => 'サポートリクエストを送ったよ！ すぐに連絡するね。';

  @override
  String get profileSetupCouldntOpenEmail =>
      'メールアプリが開けなかった。送信先: names@divine.video';

  @override
  String get profileSetupSendRequest => 'リクエストを送る';

  @override
  String get profileSetupUseOwnNip05 => '自分の NIP-05 アドレスを使う';

  @override
  String get profileSetupUseOwnNip05Helper =>
      'you@yourdomain.com のように、あなたの Nostr アカウントを指す名前です。自分のドメインがなければスキップして大丈夫です。divine.video のユーザー名がすでに同じ役割を果たしています。';

  @override
  String get profileSetupNip05AddressLabel => 'NIP-05 アドレス';

  @override
  String get profileSetupExternalNip05InvalidFormat =>
      'NIP-05 の形式が正しくないよ (例: name@domain.com)';

  @override
  String get profileSetupExternalNip05DivineDomain =>
      'divine.video の場合は上のユーザー名欄を使ってね';

  @override
  String get nostrSettingsNip05Address => 'NIP-05 アドレス';

  @override
  String get nostrSettingsNip05AddressSubtitle =>
      'divine.video のユーザー名を使うか、自分が管理するドメインの NIP-05 アドレスにハンドルを向けてください。';

  @override
  String get nostrSettingsNip05AddressHint => 'you@example.com';

  @override
  String get nostrSettingsNip05SaveAction => 'NIP-05 を保存';

  @override
  String get nostrSettingsNip05Saved => 'NIP-05 を保存しました';

  @override
  String get nostrSettingsNip05SaveFailed => 'NIP-05 を保存できませんでした。もう一度お試しください。';

  @override
  String get profileSetupNip05ConfirmTitle => '自分の NIP-05 を使いますか？';

  @override
  String get profileSetupNip05ConfirmBody =>
      'NIP-05 は you@yourdomain.com のような名前をあなたの Nostr ID に結び付けます。ドメインを管理し、正しいパスに検証ファイルを置く必要があります。設定が間違っていると、あなたを見つけてもらえず、認証済みハンドルも消えます。設定済みの場合のみ続けてください。';

  @override
  String get profileSetupNip05ConfirmContinue => '続ける';

  @override
  String get profileSetupNip05ConfirmCancel => 'キャンセル';

  @override
  String get profileSetupProfilePicturePreview => 'プロフィール画像のプレビュー';

  @override
  String get nostrInfoIntroBuiltOn => 'Divine は Nostr の上に作られてるよ。';

  @override
  String get nostrInfoIntroDescription =>
      ' 検閲に強いオープンなプロトコルで、特定の企業やプラットフォームに縛られずにコミュニケーションできるんだ。 ';

  @override
  String get nostrInfoIntroIdentity => 'Divine にサインアップすると、新しい Nostr ID が作られるよ。';

  @override
  String get nostrInfoOwnership =>
      'Nostr なら自分のコンテンツ、ID、ソーシャルグラフを自分のものにできて、いろんなアプリで使い回せる。選択肢が増えてロックインが減って、もっと健全なソーシャルインターネットになるんだ。';

  @override
  String get nostrInfoLingo => 'Nostr 用語:';

  @override
  String get nostrInfoNpubLabel => 'npub:';

  @override
  String get nostrInfoNpubDescription =>
      ' あなたの公開 Nostr アドレス。共有しても安全で、他の Nostr アプリであなたを見つけたり、フォローしたり、メッセージを送れるようになるよ。';

  @override
  String get nostrInfoNsecLabel => 'nsec:';

  @override
  String get nostrInfoNsecDescription =>
      ' あなたの秘密鍵で、所有権の証明。これで Nostr ID を完全にコントロールできるから、';

  @override
  String get nostrInfoNsecWarning => '絶対に秘密にしておいて！';

  @override
  String get nostrInfoUsernameLabel => 'Nostr ユーザー名 (NIP-05 アドレス):';

  @override
  String get nostrInfoUsernameDescription =>
      ' 人間が読める名前 (例: @name.divine.video) で、npub にリンクしてる。メールアドレスみたいに、Nostr ID を認識・確認しやすくしてくれるよ。';

  @override
  String get nostrInfoLearnMoreAt => 'もっと詳しく: ';

  @override
  String get nostrInfoGotIt => '了解！';

  @override
  String get videoGridRefreshLabel => 'さらに動画を探し中';

  @override
  String get videoGridOptionsTitle => '動画オプション';

  @override
  String get videoGridEditVideo => '動画を編集';

  @override
  String get videoGridPinVideo => '動画をピン留め';

  @override
  String get videoGridUnpinVideo => 'ピン留めを解除';

  @override
  String get videoGridDeleteVideo => '動画を削除';

  @override
  String get videoGridDeletingContent => 'コンテンツを削除中...';

  @override
  String get exploreTabFeatured => 'おすすめ';

  @override
  String get exploreTabClassics => 'クラシック';

  @override
  String get exploreTabLatest => '最新';

  @override
  String get exploreTabNew => '新着';

  @override
  String get exploreTabNewDiviners => '新しいDiviners';

  @override
  String get exploreTabPopular => '人気';

  @override
  String get exploreTabCategories => 'カテゴリ';

  @override
  String get exploreTabForYou => 'おすすめ';

  @override
  String get exploreTabLists => 'リスト';

  @override
  String get exploreTabIntegratedApps => '連携アプリ';

  @override
  String exploreFeaturedSponsoredBy(String sponsor) {
    return '提供：$sponsor';
  }

  @override
  String exploreFeaturedSponsoredPillSemanticLabel(String name) {
    return '$name、スポンサー付き';
  }

  @override
  String get featuredTabEmpty => 'まだ何もありません。またのぞいてみてください。';

  @override
  String get featuredTabLoadFailed => 'このコレクションを読み込めませんでした。';

  @override
  String get featuredTabRetry => 'もう一度試す';

  @override
  String get exploreNoVideosAvailable => '動画がないよ';

  @override
  String get exploreErrorLoadingLists => 'リストの読み込みに失敗。もう一回試してみて。';

  @override
  String exploreNewVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count本の新着動画',
    );
    return '$_temp0';
  }

  @override
  String get videoPlayerPlayVideo => '動画を再生';

  @override
  String get videoPlayerMute => '動画をミュート';

  @override
  String get videoPlayerUnmute => '動画のミュートを解除';

  @override
  String get videoPlayerTapHint => 'タップで再生・一時停止。ダブルタップでいいね。';

  @override
  String get videoSettingsMenuOpen => '再生設定を開く';

  @override
  String get videoSettingsMenuClose => '再生設定を閉じる';

  @override
  String get videoSettingsCaptionsEnable => '字幕を有効にする';

  @override
  String get videoSettingsCaptionsDisable => '字幕を無効にする';

  @override
  String get videoSettingsAutoAdvanceOn => '自動送りオン';

  @override
  String get videoSettingsAutoAdvanceOff => '自動送りオフ';

  @override
  String get videoSettingsCaptionsOn => '字幕オン';

  @override
  String get videoSettingsCaptionsOff => '字幕オフ';

  @override
  String get videoSettingsReactionsOn => 'リアクションオン';

  @override
  String get videoSettingsReactionsOff => 'リアクションオフ';

  @override
  String get videoSettingsReactionsEnable => 'リアクションを表示';

  @override
  String get videoSettingsReactionsDisable => 'リアクションを非表示';

  @override
  String get feedReactionDismiss => 'このリアクションを非表示';

  @override
  String get feedReactionOpenComment => 'コメントで開く';

  @override
  String get contentWarningLabel => 'コンテンツ警告';

  @override
  String get contentWarningNudity => 'ヌード';

  @override
  String get contentWarningSexualContent => '性的コンテンツ';

  @override
  String get contentWarningPornography => 'ポルノ';

  @override
  String get contentWarningGraphicMedia => '刺激的なメディア';

  @override
  String get contentWarningViolence => '暴力';

  @override
  String get contentWarningSelfHarm => '自傷行為';

  @override
  String get contentWarningDrugUse => '薬物使用';

  @override
  String get contentWarningAlcohol => 'アルコール';

  @override
  String get contentWarningTobacco => 'タバコ';

  @override
  String get contentWarningGambling => 'ギャンブル';

  @override
  String get contentWarningProfanity => '汚い言葉';

  @override
  String get contentWarningFlashingLights => '点滅する光';

  @override
  String get contentWarningAiGenerated => 'AI 生成';

  @override
  String get contentWarningSpoiler => 'ネタバレ';

  @override
  String get contentWarningSensitiveContent => 'センシティブなコンテンツ';

  @override
  String get contentWarningDescNudity => 'ヌードや部分的なヌードが含まれてるよ';

  @override
  String get contentWarningDescSexual => '性的なコンテンツが含まれてるよ';

  @override
  String get contentWarningDescPorn => '露骨なポルノコンテンツが含まれてるよ';

  @override
  String get contentWarningDescGraphicMedia => '刺激的・不快な映像が含まれてるよ';

  @override
  String get contentWarningDescViolence => '暴力的なコンテンツが含まれてるよ';

  @override
  String get contentWarningDescSelfHarm => '自傷行為への言及が含まれてるよ';

  @override
  String get contentWarningDescDrugs => '薬物関連のコンテンツが含まれてるよ';

  @override
  String get contentWarningDescAlcohol => 'アルコール関連のコンテンツが含まれてるよ';

  @override
  String get contentWarningDescTobacco => 'タバコ関連のコンテンツが含まれてるよ';

  @override
  String get contentWarningDescGambling => 'ギャンブル関連のコンテンツが含まれてるよ';

  @override
  String get contentWarningDescProfanity => '強い表現が含まれてるよ';

  @override
  String get contentWarningDescFlashingLights => '点滅する光が含まれてるよ (光過敏症注意)';

  @override
  String get contentWarningDescAiGenerated => 'このコンテンツは AI で作られたよ';

  @override
  String get contentWarningDescSpoiler => 'ネタバレが含まれてるよ';

  @override
  String get contentWarningDescContentWarning => 'クリエイターがセンシティブとしてマークしたよ';

  @override
  String get contentWarningDescDefault => 'クリエイターがこのコンテンツにフラグを付けたよ';

  @override
  String get contentWarningDetailsTitle => 'コンテンツ警告';

  @override
  String get contentWarningDetailsSubtitle => 'クリエイターが付けたラベル:';

  @override
  String get contentWarningManageFilters => 'コンテンツフィルターを管理';

  @override
  String get contentWarningViewAnyway => 'それでも見る';

  @override
  String get contentWarningReportContentTooltip => 'コンテンツを報告';

  @override
  String get contentWarningBlockUserTooltip => 'ユーザーをブロック';

  @override
  String get contentWarningBlockedTitle => 'ブロック済みのコンテンツ';

  @override
  String get contentWarningBlockedPolicy => 'このコンテンツはポリシー違反でブロックされたよ。';

  @override
  String get contentWarningNoticeTitle => 'コンテンツに関するお知らせ';

  @override
  String get contentWarningPotentiallyHarmfulTitle => '有害な可能性があるコンテンツ';

  @override
  String get contentWarningView => '表示';

  @override
  String get contentWarningReportAction => '報告';

  @override
  String get contentWarningHideAllLikeThis => 'こういうの全部隠す';

  @override
  String get contentWarningNoFilterYet => 'この警告のフィルターはまだ保存されてないよ。';

  @override
  String get contentWarningHiddenConfirmation => 'これからはこういう投稿を隠すね。';

  @override
  String get communitySuggestTitle => 'この動画の分類を手伝ってね';

  @override
  String get communitySuggestSubtitle => 'コンテンツ警告が足りない? 提案は公開・署名付きで、取り消せないよ。';

  @override
  String get communitySuggestSubmit => '提案';

  @override
  String get communitySuggestSuccess => 'ありがとう。提案を送ったよ。';

  @override
  String get communitySuggestFailure => '提案を送れなかったよ。もう一回試してみて。';

  @override
  String get communitySuggestAlready => '提案済み';

  @override
  String get videoErrorNotFound => '動画が見つからない';

  @override
  String get videoErrorPlayback => '動画の再生エラー';

  @override
  String get videoErrorAgeRestricted => '年齢制限のあるコンテンツ';

  @override
  String get videoErrorUnavailable => '動画を見れないよ';

  @override
  String get videoErrorUnavailableBody => 'この動画は現在利用できません。';

  @override
  String get videoErrorRetry => 'もう一回';

  @override
  String get videoErrorContentRestricted => 'コンテンツが制限されてる';

  @override
  String get videoErrorContentRestrictedBody => 'この動画はコンテンツルール違反のため削除されました。';

  @override
  String get videoErrorVerifyAgeBody => 'この動画を見るには年齢確認が必要だよ。';

  @override
  String get videoErrorSkip => 'スキップ';

  @override
  String get videoErrorVerifyAgeButton => '年齢を確認';

  @override
  String get videoErrorVerifyAgeFailed => '年齢を確認できませんでした。もう一回試してみて';

  @override
  String get videoErrorPlaybackStartFailed => 'この動画を開始できませんでした。もう一回試してみて。';

  @override
  String get videoErrorAdultContentLocked => 'この動画は成人のみ視聴できます。';

  @override
  String get videoErrorVerifyAgeSignerUnreachable =>
      '確認がタイムアウトしました。接続を確認するか、少し時間をおいてもう一回試してみて';

  @override
  String get videoErrorAdultContentHiddenTitle => 'アダルトコンテンツはオフになってるよ';

  @override
  String get videoErrorAdultContentHiddenBody => 'この動画を見るには、コンテンツフィルターでオンにしてね。';

  @override
  String get videoErrorAdultContentHiddenAction => 'コンテンツフィルターを開く';

  @override
  String get videoDetailLoadError => '動画の読み込みに失敗したよ';

  @override
  String get videoDetailLoadErrorBody => '途中で何かがうまくいきませんでした。もう一度お試しください。';

  @override
  String get videoDetailNotFoundBody =>
      '削除されたか、こちらから届かないか、設定で非表示になっているのかもしれません。';

  @override
  String get videoDetailBlockedAuthorTitle => 'You\'ve blocked this user';

  @override
  String get videoDetailBlockedAuthorBody =>
      'Videos from accounts you\'ve blocked are hidden. Unblock them from their profile to watch this.';

  @override
  String get videoDetailBlockedAuthorViewProfile => 'View profile';

  @override
  String get databaseCorruptionTitle => 'ローカルデータが壊れちゃった';

  @override
  String get databaseCorruptionBody =>
      'Divine を閉じてもう一度開いてね。自動で直すよ。下書きとクリップはできるだけ残すよ。ほかは読み込み直すよ。';

  @override
  String get databaseCorruptionCloseButton => 'Divine を閉じる';

  @override
  String get videoDetailContextTitle => '共有された動画';

  @override
  String get videoDetailCloseSemanticLabel => '動画プレーヤーを閉じる';

  @override
  String get videoFollowButtonFollow => 'フォロー';

  @override
  String get audioAttributionOriginalSound => 'オリジナルサウンド';

  @override
  String get audioAttributionUnavailableSound => 'サウンドが見つからないよ';

  @override
  String videoCollaboratorWithOne(String name) {
    return '@$name と';
  }

  @override
  String videoCollaboratorWithMore(String name, int count) {
    return '@$name 他 +$count人と';
  }

  @override
  String videoCollaboratorCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count人のコラボレーター',
    );
    return '$_temp0。タップしてプロフィールを見てね。';
  }

  @override
  String get videoCollaboratorPendingDecoration => '保留中';

  @override
  String get videoCollaboratorPendingSemanticLabel => '保留中のコラボレーター';

  @override
  String videoCollaboratorWithPendingSuffix(String label, int pending) {
    return '$label（$pending 件保留中）';
  }

  @override
  String profileChipTapHint(String name) {
    return '$name。タップしてプロフィールを表示。';
  }

  @override
  String metadataHashtagChipTapHint(String hashtag) {
    return '#$hashtag。タップするとこのハッシュタグの動画を見れるよ。';
  }

  @override
  String get listAttributionFallback => 'リスト';

  @override
  String get shareVideoLabel => '動画を共有';

  @override
  String shareCouldNotSendTo(String recipientName) {
    return '$recipientNameに送信できませんでした';
  }

  @override
  String get shareFailedToSend => '動画の送信がうまくいかなかった';

  @override
  String get shareAddedToBookmarks => 'ブックマークに追加したよ';

  @override
  String get shareRemovedFromBookmarks => 'ブックマークから外したよ';

  @override
  String get shareFailedToAddBookmark => 'ブックマークの追加がうまくいかなかった';

  @override
  String get shareFailedToRemoveBookmark => 'ブックマークを外せなかった';

  @override
  String get shareBookmarkPrivateItemsLocked =>
      '非公開のブックマークのロックを解除できなかったため、変更はありません。少し待ってからもう一度お試しください。';

  @override
  String get shareActionFailed => '操作がうまくいかなかった';

  @override
  String get shareWithTitle => '共有先';

  @override
  String get shareFindPeople => 'ユーザーを検索';

  @override
  String get shareFindPeopleMultiline => 'ユーザーを\n検索';

  @override
  String get shareDeliveryFailed => 'まだ送信できませんでした';

  @override
  String shareDeliveryHeld(String name) {
    return '$name に接続できるようになったら送信します';
  }

  @override
  String shareDeliveryForRecipient(String name, String status) {
    return '$name — $status';
  }

  @override
  String get shareSent => '送信済み';

  @override
  String shareSelectedRecipientAnnouncement(String name) {
    return '$nameを選択しました';
  }

  @override
  String shareRecipientSendTo(String name) {
    return '$nameに送信';
  }

  @override
  String get shareRecipientGestureHint => 'タップで送信、長押しでメッセージを追加できます。';

  @override
  String get shareMessageHint => 'メッセージを追加 (任意)...';

  @override
  String get videoActionUnlike => 'いいねを取り消す';

  @override
  String get videoActionLike => 'いいね';

  @override
  String get videoActionAutoLabel => '自動';

  @override
  String get videoActionLikeLabel => 'いいね';

  @override
  String get videoActionRepostLabel => 'リポスト';

  @override
  String get videoActionShareLabel => 'シェア';

  @override
  String get videoActionReportLabel => '報告';

  @override
  String get videoActionReport => '動画を報告';

  @override
  String get videoActionSave => '動画を保存';

  @override
  String get videoActionEdit => '動画を編集';

  @override
  String get videoActionAboutLabel => '詳細';

  @override
  String get videoActionEnableAutoAdvance => '自動送りを有効にする';

  @override
  String get videoActionDisableAutoAdvance => '自動送りを無効にする';

  @override
  String get videoActionRemoveRepost => 'リポストを取り消す';

  @override
  String get videoActionRepost => 'リポスト';

  @override
  String get videoActionViewComments => 'コメントを見る';

  @override
  String get videoActionMoreOptions => 'その他のオプション';

  @override
  String get videoEngagementLikersTitle => 'いいねしたユーザー';

  @override
  String get videoEngagementRepostersTitle => 'リポストしたユーザー';

  @override
  String get videoEngagementLikersEmpty => 'まだいいねがありません';

  @override
  String get videoEngagementRepostersEmpty => 'まだリポストがありません';

  @override
  String get videoEngagementLoadFailed => 'リストを読み込めませんでした';

  @override
  String get videoEngagementListIncomplete => '全員を読み込めませんでした';

  @override
  String get videoOverlayOpenMetadataFromTitle => '動画の詳細を開く';

  @override
  String get videoOverlayOpenMetadataFromDescription => '動画の詳細を開く';

  @override
  String get videoOverlayCommentBarHint => 'コメントを追加...';

  @override
  String get videoOverlayCommentBarSemanticLabel => 'コメントを追加';

  @override
  String get videoOverlayCommentBarSendLabel => 'コメントを送信';

  @override
  String get videoOverlayCommentPostedSnackbar => 'コメントを投稿したよ';

  @override
  String get videoOverlayCommentPostFailedSnackbar => 'コメントを投稿できなかったよ';

  @override
  String videoFeedLoopCountLine(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ループ',
    );
    return '$compactCount$_temp0';
  }

  @override
  String get metadataBadgeNotDivine => 'Divine 以外';

  @override
  String get metadataBadgeHumanMade => '人間が制作';

  @override
  String get metadataSoundsLabel => 'サウンド';

  @override
  String get metadataLinksLabel => 'リンク';

  @override
  String videoStickerLinkSemanticLabel(String url) {
    return 'リンクステッカー、$url を開きます';
  }

  @override
  String videoStickerPlaylistSemanticLabel(String title) {
    return 'プレイリストステッカー、$title を開きます';
  }

  @override
  String videoStickerChallengeSemanticLabel(String title) {
    return 'チャレンジステッカー、$title を開きます';
  }

  @override
  String get videoStickerMentionSemanticLabel => 'メンションステッカー、プロフィールを開きます';

  @override
  String videoStickerHashtagSemanticLabel(String hashtag) {
    return 'ハッシュタグステッカー、#$hashtag を開きます';
  }

  @override
  String get videoStickerSoundSemanticLabel => 'サウンドステッカー、サウンドを開きます';

  @override
  String videoStickerPlaceSemanticLabel(String place) {
    return '場所ステッカー、$place を地図で開きます';
  }

  @override
  String get videoStickerCountdownSemanticLabel => 'カウントダウンステッカー、リマインダーを設定します';

  @override
  String get videoStickerReplySemanticLabel => '返信ステッカー、この動画の返信先を開きます';

  @override
  String get videoStickerCrewSemanticLabel => '仲間ステッカー、この動画に出ている人を表示します';

  @override
  String get videoStickerCrewSheetTitle => 'この動画に出ている人';

  @override
  String get videoStickerCrewSheetEmpty => '表示できる人はいません。';

  @override
  String videoStickerCountdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count日',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerCountdownReminderSet =>
      'リマインダーを設定しました。時間になったらお知らせします。';

  @override
  String get videoStickerCountdownReminderRemoved => 'リマインダーを削除しました。';

  @override
  String get videoStickerCountdownOver => 'このカウントダウンは終了しました。';

  @override
  String get videoStickerCountdownNotificationsOff =>
      'リマインダーを受け取るには、Divine の通知をオンにしてください。';

  @override
  String get videoStickerCountdownReminderBody => '時間です！保存したカウントダウンが終了しました。';

  @override
  String get videoStickerRsvpButton => '参加します';

  @override
  String get videoStickerRsvpGoingButton => '参加予定';

  @override
  String videoStickerRsvpGoing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count人が参加予定',
      one: '$count人が参加予定',
      zero: 'まだ参加者はいません',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRsvpGoingAtLeast(String count) {
    return '$count人が参加予定';
  }

  @override
  String videoStickerRsvpJoinSemanticLabel(String title) {
    return '参加します: $title';
  }

  @override
  String get videoStickerRsvpSignIn => '参加を表明するにはログインしてください。';

  @override
  String get videoStickerRsvpUnavailable => 'このアカウントではイベントに参加できません。';

  @override
  String get videoStickerRsvpFailed => '送信できませんでした。もう一度お試しください。';

  @override
  String get videoStickerRsvpJoined => '参加予定に登録しました。開始時にお知らせします。';

  @override
  String get videoStickerRsvpReminderBody => 'まもなく開始です。参加を表明しています。';

  @override
  String get videoStickerQuizRightAnswer => '正解';

  @override
  String get videoStickerQuizWrongAnswer => '不正解';

  @override
  String get videoStickerPollSignInToVote => '投票するにはログインしてください。';

  @override
  String get videoStickerPollNotReady => '接続中です。少し待ってからもう一度お試しください。';

  @override
  String get videoStickerPollVoteFailed => '投票を送信できませんでした。もう一度お試しください。';

  @override
  String get videoStickerPollVotesArePublic => '投票は公開されます。誰でもあなたの選択を見られます。';

  @override
  String videoStickerPollVoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count票',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerQuestionAnswerHint => 'タップして回答';

  @override
  String videoStickerQuestionAnswerSemanticLabel(String question) {
    return '回答: $question';
  }

  @override
  String get videoStickerAddYoursButton => 'あなたの番';

  @override
  String get videoStickerAddYoursWatchSeries => 'シリーズを見る';

  @override
  String videoStickerAddYoursWatchSeriesSemanticLabel(String prompt) {
    return 'シリーズを見る：$prompt';
  }

  @override
  String videoSeriesChipEpisode(String episode, String total) {
    return '第$episode話 / 全$total話';
  }

  @override
  String videoSeriesChipSemanticLabel(
    String seriesName,
    String episode,
    String total,
  ) {
    return 'シリーズ「$seriesName」第$episode話 / 全$total話';
  }

  @override
  String videoSeriesEpisodeBadge(String episode) {
    return '第$episode話';
  }

  @override
  String videoSeriesEpisodeBadgeSemanticLabel(String episode) {
    return '第$episode話';
  }

  @override
  String get seriesStripLabel => 'エピソード';

  @override
  String seriesStripEpisodeWatched(String episode) {
    return '第$episode話、視聴済み';
  }

  @override
  String seriesStripEpisodePlaying(String episode) {
    return '第$episode話、再生中';
  }

  @override
  String seriesStripEpisodeNotWatched(String episode) {
    return '第$episode話、未視聴';
  }

  @override
  String seriesStripEpisodeNew(String episode) {
    return '第$episode話、新着';
  }

  @override
  String seriesStripEpisodeUnavailable(String episode) {
    return '第$episode話、利用できません';
  }

  @override
  String seriesSheetEpisodeCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted話',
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
  String get seriesSheetSeriesPage => 'シリーズページ';

  @override
  String get seriesSheetPlaying => '再生中';

  @override
  String get seriesSheetNew => '新着';

  @override
  String get seriesStripShowAllEpisodes => 'すべてのエピソードを表示';

  @override
  String seriesStartNudgeMessage(String episode) {
    return '第$episode話から見ますか？';
  }

  @override
  String seriesStartNudgeAction(String first) {
    return '第$first話から見る';
  }

  @override
  String seriesStripNotifyNextEpisode(String episode) {
    return '第$episode話の公開時に通知を受け取る';
  }

  @override
  String get seriesNotifyBellSubscribed => '新しいエピソードが公開されたらお知らせします。';

  @override
  String get seriesShelfTitle => 'シリーズ';

  @override
  String get seriesShelfSeeAll => 'すべて表示';

  @override
  String seriesShelfProgress(String episode, String total) {
    return '全$total話中 第$episode話まで';
  }

  @override
  String get seriesShelfEmpty => 'まだシリーズはありません';

  @override
  String get exploreTabSeries => 'シリーズ';

  @override
  String get seriesDiscoveryEmptyTitle => 'まだシリーズはありません';

  @override
  String get seriesDiscoveryEmptyBody => 'クリエイターがエピソードを投稿し始めると、ここにシリーズが表示されます。';

  @override
  String get seriesDiscoveryErrorTitle => 'シリーズを読み込めませんでした';

  @override
  String get seriesDiscoveryErrorBody => '接続を確認して、もう一度お試しください。';

  @override
  String get seriesDiscoveryRetry => 'もう一回';

  @override
  String get seriesDiscoveryLoadingLabel => 'シリーズを読み込み中';

  @override
  String seriesDiscoveryEpisodeUpNext(String episode) {
    return '第$episode話、次に見る';
  }

  @override
  String seriesDiscoveryEpisodeWithTitle(String status, String title) {
    return '$status：$title';
  }

  @override
  String get videoSeriesNotCreated => 'シリーズを作成できませんでした。接続を確認して、もう一度お試しください。';

  @override
  String get videoSeriesPartTooShort => '投稿する前に、各エピソードの長さを0.5秒以上にしてください。';

  @override
  String get videoSeriesScheduled =>
      '60秒シリーズはすぐに公開されるため、投稿時間は設定できません。投稿時間を「今すぐ」にしてください。';

  @override
  String get videoMetadataSeriesLabel => 'シリーズ';

  @override
  String get videoMetadataSelectSeriesSemanticLabel => 'シリーズを選択';

  @override
  String get videoMetadataSeriesNone => 'なし';

  @override
  String videoMetadataSeriesValue(String seriesName, String episode) {
    return '$seriesName · 第$episode話として投稿';
  }

  @override
  String get videoMetadataSeriesUnnamed => '無題のシリーズ';

  @override
  String get videoSeriesPickerTitle => 'シリーズに追加';

  @override
  String videoSeriesPickerEpisodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count話',
    );
    return '$_temp0';
  }

  @override
  String videoSeriesPickerBecomesEpisode(String episode) {
    return 'この動画は第$episode話になります';
  }

  @override
  String videoSeriesPickerWouldBeEpisode(String episode) {
    return '第$episode話になります';
  }

  @override
  String get videoSeriesPickerNoSeries => 'シリーズなし';

  @override
  String get seriesAddEpisodesAction => 'エピソードを追加';

  @override
  String get seriesAddEpisodesHint => '再生したい順に動画をタップしてください。';

  @override
  String seriesAddEpisodesButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count話を追加',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count話を追加しました',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesFailure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count本の動画を追加できませんでした。もう一度お試しください。',
    );
    return '$_temp0';
  }

  @override
  String get seriesAddEpisodesEmpty => '追加できる動画はほかにありません';

  @override
  String get seriesCreateNext => '次へ';

  @override
  String get seriesCreateSkip => 'スキップ';

  @override
  String get seriesCreateEmptyTitle => 'エピソードは後で追加しますか？';

  @override
  String get seriesCreateEmptyBody =>
      '空のシリーズは「探索」や公開プロフィールには表示されません。リンクを知っている人は誰でも開けます。';

  @override
  String get seriesManageEpisodesTitle => 'エピソードを管理';

  @override
  String get seriesManageEpisodesEmpty => 'エピソードがありません';

  @override
  String get seriesManageEpisodesSuccess => 'エピソードを更新しました';

  @override
  String get seriesManageEpisodesFailure => '変更を保存できませんでした。もう一度お試しください。';

  @override
  String seriesEpisodePosted(String date) {
    return '$dateに投稿';
  }

  @override
  String seriesRemoveEpisodeSemanticLabel(String episode) {
    return '第$episode話を外す';
  }

  @override
  String seriesRemoveEpisodeConfirmTitle(String episode) {
    return '第$episode話を外しますか？';
  }

  @override
  String get seriesRemoveEpisodeConfirmBody => '保存するとシリーズから外れます。動画は削除されません。';

  @override
  String get seriesRemoveEpisodeConfirmButton => '外す';

  @override
  String get seriesMoveEpisodesTitle => 'このシリーズに移動しますか？';

  @override
  String seriesMoveEpisodesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count本の動画は別のシリーズのエピソードです。移動すると、そのシリーズから外れます。',
    );
    return '$_temp0';
  }

  @override
  String get seriesMoveEpisodesAction => '移動';

  @override
  String get videoSeriesNewSeries => '新しいシリーズ';

  @override
  String get videoSeriesNameLabel => 'シリーズ名';

  @override
  String get videoSeriesEpisodeTagsLabel => '各話のタグ';

  @override
  String get videoSeriesEpisodeTagsHelper =>
      '新しく投稿する話には、このタグが最初から付きます。投稿ごとに変更することもできます。';

  @override
  String videoStickerAddYoursJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count人が参加',
      one: '$count人が参加',
      zero: '最初に参加しましょう',
    );
    return '$_temp0';
  }

  @override
  String videoStickerAddYoursJoinedAtLeast(String count) {
    return '$count人が参加';
  }

  @override
  String get videoStickerAddYoursOpenSemanticLabel => '参加した人を見る';

  @override
  String videoStickerAddYoursJoinSemanticLabel(String prompt) {
    return 'あなたの番: $prompt';
  }

  @override
  String videoStickerRepliesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '返信$count件',
      one: '返信$count件',
      zero: 'まだ返信はありません',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesCountAtLeast(String count) {
    return '返信$count件';
  }

  @override
  String videoStickerRepliesSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '動画の返信$count件を見る',
      one: '動画の返信$count件を見る',
      zero: '動画の返信、まだありません',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesSemanticLabelAtLeast(String count) {
    return '動画の返信$count件を見る';
  }

  @override
  String get videoStickerQuestionSignIn => '回答するにはログインしてください。';

  @override
  String get videoStickerQuestionUnavailable => 'このアカウントでは質問に回答できません。';

  @override
  String get videoStickerQuestionAnswerTitle => '回答';

  @override
  String get videoStickerQuestionAnswerFieldLabel => 'あなたの回答';

  @override
  String videoStickerQuestionAnswerPrivacyNote(String name) {
    return '回答は$nameさんにだけ表示されます。あなたの名前を伏せて、動画で紹介されることがあります。';
  }

  @override
  String get videoStickerQuestionAnswerSend => '送信';

  @override
  String get videoStickerQuestionAnswerSent => '回答を送信しました。';

  @override
  String get videoStickerQuestionAnswerTooLong => '回答が長すぎて送信できません。';

  @override
  String get videoStickerQuestionAnswerFailed => '回答を送信できませんでした。もう一度お試しください。';

  @override
  String get videoStickerAddYoursSignIn => '参加するにはログインしてください。';

  @override
  String get videoStickerRepliesManageTitle => '動画の返信';

  @override
  String get videoStickerRepliesEmpty => '動画の返信はまだありません。';

  @override
  String get videoStickerRepliesLoadFailed => '返信を読み込めませんでした。';

  @override
  String get videoStickerRepliesRetry => 'もう一回';

  @override
  String get videoStickerRepliesPin => 'ピン留め';

  @override
  String get videoStickerRepliesUnpin => 'ピン留めを解除';

  @override
  String get videoStickerRepliesHide => '非表示';

  @override
  String get videoStickerRepliesShow => '表示';

  @override
  String get videoStickerRepliesPinned => 'ピン留め済み';

  @override
  String get videoStickerRepliesHidden => '非表示中';

  @override
  String get videoStickerRepliesSaveFailed => '保存できませんでした。もう一度お試しください。';

  @override
  String videoStickerRepliesWatchSemanticLabel(String name) {
    return '$nameさんの返信を見る';
  }

  @override
  String get videoStickerLinkSheetBody =>
      'このリンクはDivineの外で開きます。移動する前にアドレスを確認してください。';

  @override
  String get metadataOriginalSound => 'オリジナルサウンド';

  @override
  String get metadataVerificationLabel => '認証';

  @override
  String get metadataDeviceAttestation => 'デバイスの認証';

  @override
  String get metadataPgpSignature => 'PGP 署名';

  @override
  String get metadataC2paCredentials => 'C2PA コンテンツ認証情報';

  @override
  String get metadataProofManifest => '証明マニフェスト';

  @override
  String get metadataVerificationInfoTooltip => 'これらのチェックの意味は？';

  @override
  String metadataSectionInfoSemanticsLabel(String section, String question) {
    return '$section。$question';
  }

  @override
  String get metadataVerificationInfoTitle => 'これらのチェックの意味';

  @override
  String get metadataVerificationInfoIntro =>
      'チェックマークは、証明のその部分が検証に合格したことを示します。';

  @override
  String get metadataVerificationInfoDeviceAttestation =>
      'デバイスの認証が有効であれば、このファイルを扱ったのが本物のDivineアプリであることを示せます。映像がどのように撮影されたかを示すものではありません。';

  @override
  String get metadataVerificationInfoPgpSignature =>
      '有効なPGP署名は、完成した動画が署名された時点から変更されていないことを確かめるのに役立ちます。';

  @override
  String get metadataVerificationInfoC2paCredentials =>
      '業界標準の来歴記録がファイルの中に同梱されます。Divine以外のアプリでも確認できます。';

  @override
  String get metadataVerificationInfoProofManifest =>
      '動画と一緒に公開されるProofModeの記録：ファイルのフィンガープリントと、それに付随する証明です。';

  @override
  String get metadataVerificationInfoFootnote =>
      'マークがない場合は、その部分を確認できなかったということです。動画が偽物だという意味ではありません。';

  @override
  String metadataVerificationInfoLearnMore(String url) {
    return '詳しくは $url をご覧ください';
  }

  @override
  String metadataVerificationCheckPassedSemanticsLabel(String check) {
    return '$check：確認済み';
  }

  @override
  String metadataVerificationCheckUnconfirmedSemanticsLabel(String check) {
    return '$check：未確認';
  }

  @override
  String get metadataCreatorLabel => 'クリエイター';

  @override
  String get metadataCollaboratorsLabel => 'コラボレーター';

  @override
  String get metadataInspiredByLabel => 'インスパイア元';

  @override
  String get metadataRepostedByLabel => 'リポスト元';

  @override
  String get metadataInListsLabel => '含まれているリスト';

  @override
  String metadataMoreLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '他$count件',
    );
    return '$_temp0';
  }

  @override
  String get metadataAllLists => 'すべて表示';

  @override
  String get videoListsTitle => 'この動画を含むリスト';

  @override
  String get videoListsEmpty => '公開リストが見つかりません';

  @override
  String get videoListsIncomplete => '最近更新されたリストを表示しています。';

  @override
  String metadataMoreReposters(int count) {
    return '他$count人';
  }

  @override
  String metadataLoopsLabel(int count) {
    return 'ループ';
  }

  @override
  String get metadataLikesLabel => 'いいね';

  @override
  String get metadataCommentsLabel => 'コメント';

  @override
  String get metadataRepostsLabel => 'リポスト';

  @override
  String get metadataVineStatsLabel => 'Vineで';

  @override
  String metadataVineStatsLine(
    String loops,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$loopsループ · $likes件のいいね · $comments件のコメント · $reposts件のリポスト';
  }

  @override
  String get metadataDivineStatsLabel => 'Divineで';

  @override
  String metadataDivineStatsLine(
    String views,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$views回再生 · $likes件のいいね · $comments件のコメント · $reposts件のリポスト';
  }

  @override
  String metadataStatsLineWithoutVideoLoops(
    String likes,
    String comments,
    String reposts,
  ) {
    return '$likes件のいいね · $comments件のコメント · $reposts件のリポスト';
  }

  @override
  String metadataPostedDateSemantics(String date) {
    return '$dateに投稿';
  }

  @override
  String get devOptionsTitle => '開発者オプション';

  @override
  String get devOptionsDisableDeveloperMode => '開発者モードを無効にする';

  @override
  String get devOptionsDisableDeveloperModeSubtitle => '設定から開発者オプションを非表示にする';

  @override
  String get devOptionsDisableDeveloperModeToast => '開発者モードを無効にしました';

  @override
  String get devOptionsShorebirdTitle => 'Shorebirdパッチ';

  @override
  String get devOptionsShorebirdPatchLabel => '実行中のパッチ';

  @override
  String get devOptionsShorebirdNoPatch => 'パッチはインストールされていません';

  @override
  String get devOptionsShorebirdUnavailable => 'このビルドでは利用できません';

  @override
  String get devOptionsShorebirdUnavailableSubtitle =>
      'パッチはshorebird releaseで作成したビルドでのみ動作します。';

  @override
  String get devOptionsShorebirdLoading => 'パッチの状態を読み込み中…';

  @override
  String get devOptionsShorebirdNotChecked => 'ステージングトラックはまだ確認されていません。';

  @override
  String get devOptionsShorebirdCheck => 'ステージングトラックを確認';

  @override
  String get devOptionsShorebirdApply => 'ステージングパッチを適用';

  @override
  String get devOptionsShorebirdUseStable => '安定版アップデートに戻す';

  @override
  String get devOptionsShorebirdChecking => 'ステージングトラックを確認中…';

  @override
  String get devOptionsShorebirdUpdateAvailable => '適用できるステージングパッチがあります。';

  @override
  String get devOptionsShorebirdUpToDate => 'このリリース用のステージングパッチはありません。';

  @override
  String get devOptionsShorebirdRestartRequired =>
      'ダウンロード済みです。読み込むにはアプリを再起動してください。';

  @override
  String get devOptionsShorebirdRollbackRequired =>
      'ロールバックの準備ができました。ベースリリースに戻すには再起動してください。';

  @override
  String get devOptionsShorebirdApplying => 'ダウンロードしてインストール中…';

  @override
  String get devOptionsShorebirdApplied => 'インストール済みです。読み込むにはアプリを再起動してください。';

  @override
  String get devOptionsShorebirdUnchanged =>
      '何もインストールされませんでした。ステージングトラックを確認して再試行してください。';

  @override
  String get devOptionsShorebirdSelectingStableTrack => '安定版トラックを選択中…';

  @override
  String get devOptionsShorebirdStableRestored =>
      '安定版トラックを選択しました。再起動して安定版パッチを確認してください。';

  @override
  String get devOptionsShorebirdFailure => '処理に失敗しました。詳細はログを確認してください。';

  @override
  String get devOptionsPageLoadTimes => 'ページ読み込み時間';

  @override
  String get devOptionsNoPageLoads =>
      'まだページ読み込みの記録がないよ。\nアプリ内を移動するとタイミングデータが出るよ。';

  @override
  String devOptionsPageLoadVisible(String visibleMs, String dataMs) {
    return '表示: ${visibleMs}ms  |  データ: ${dataMs}ms';
  }

  @override
  String get devOptionsSlowestScreens => '最も遅い画面';

  @override
  String get devOptionsVideoPlaybackFormat => '動画再生フォーマット';

  @override
  String get devOptionsSwitchEnvironmentTitle => '環境を切り替える?';

  @override
  String devOptionsSwitchEnvironmentMessage(String envName) {
    return '$envNameに切り替える?\n\nキャッシュされた動画データがクリアされて、新しいリレーに再接続するよ。';
  }

  @override
  String get devOptionsCancel => 'キャンセル';

  @override
  String get devOptionsSwitch => '切り替え';

  @override
  String devOptionsSwitchedTo(String envName) {
    return '$envNameに切り替えたよ';
  }

  @override
  String devOptionsSwitchedFormat(String formatName) {
    return '$formatNameに切り替えた — キャッシュもクリアしたよ';
  }

  @override
  String get featureFlagTitle => '機能フラグ';

  @override
  String get featureFlagResetAllTooltip => 'すべてのフラグを既定値にリセット';

  @override
  String get featureFlagError => 'エラー';

  @override
  String get relaySettingsTitle => 'リレー';

  @override
  String get relaySettingsInfoTitle => 'Divine はオープンなシステム——接続はあなたがコントロールできるよ';

  @override
  String get relaySettingsInfoDescription =>
      'これらのリレーが、あなたのコンテンツを分散型の Nostr ネットワークに届けてくれる。リレーは自由に追加・削除できるよ。';

  @override
  String get relaySettingsLearnMoreNostr => 'Nostr についてもっと詳しく →';

  @override
  String get relaySettingsFindPublicRelays => 'nostr.co.uk でパブリックリレーを探す →';

  @override
  String get relaySettingsAppNotFunctional => 'アプリが動かないよ';

  @override
  String get relaySettingsRequiresRelay =>
      'Divine では、動画の読み込み、コンテンツの投稿、データの同期に少なくとも1つのリレーが必要だよ。';

  @override
  String get relaySettingsRestoreDefaultRelay => '既定のリレーを復元';

  @override
  String get relaySettingsAddCustomRelay => 'カスタムリレーを追加';

  @override
  String get relaySettingsAddRelay => 'リレーを追加';

  @override
  String get relaySettingsRetry => 'もう一回';

  @override
  String get relaySettingsNoStats => 'まだ統計情報がないよ';

  @override
  String get relaySettingsConnection => '接続';

  @override
  String get relaySettingsConnected => '接続済み';

  @override
  String get relaySettingsDisconnected => '切断';

  @override
  String get relaySettingsSessionDuration => 'セッション時間';

  @override
  String get relaySettingsLastConnected => '最終接続';

  @override
  String get relaySettingsDisconnectedLabel => '切断';

  @override
  String get relaySettingsReason => '理由';

  @override
  String get relaySettingsActiveSubscriptions => 'アクティブなサブスクリプション';

  @override
  String get relaySettingsTotalSubscriptions => 'サブスクリプション合計';

  @override
  String get relaySettingsEventsReceived => '受信したイベント';

  @override
  String get relaySettingsEventsSent => '送信したイベント';

  @override
  String get relaySettingsRequestsThisSession => 'このセッションのリクエスト';

  @override
  String get relaySettingsFailedRequests => '失敗したリクエスト';

  @override
  String get relaySettingsLoadingRelayInfo => 'リレー情報を読み込み中...';

  @override
  String get relaySettingsAboutRelay => 'リレーについて';

  @override
  String get relaySettingsSupportedNips => '対応 NIP';

  @override
  String get relaySettingsSoftware => 'ソフトウェア';

  @override
  String get relaySettingsViewWebsite => 'ウェブサイトを見る';

  @override
  String get relaySettingsRemoveRelayTitle => 'リレーを削除する?';

  @override
  String relaySettingsRemoveRelayMessage(String relayUrl) {
    return 'このリレーを本当に削除する?\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveDefaultRelayTitle => 'Divine のリレーを削除する？';

  @override
  String relaySettingsRemoveDefaultRelayMessage(String relayUrl) {
    return 'Divine のリレーを削除すると、アプリの使い心地が悪くなるよ。動画の読み込みや投稿、同期が不安定になることがある。Nostr に慣れている人だけにおすすめだよ。\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveRelayTooltip => 'リレーを削除';

  @override
  String get relaySettingsCancel => 'キャンセル';

  @override
  String get relaySettingsRemove => '削除';

  @override
  String relaySettingsRemovedRelay(String relayUrl) {
    return 'リレーを削除したよ: $relayUrl';
  }

  @override
  String get relaySettingsFailedToRemoveRelay => 'リレーの削除がうまくいかなかった';

  @override
  String get relaySettingsForcingReconnection => 'リレーに再接続中...';

  @override
  String relaySettingsConnectedToRelays(int count) {
    return '$count個のリレーに接続したよ！';
  }

  @override
  String get relaySettingsFailedToConnectCheck => 'リレーに接続できなかった。ネット接続を確認してみて。';

  @override
  String get relaySettingsStillConnecting => 'リレーにまだ接続中です。少しお待ちください。';

  @override
  String get relaySettingsSavedLocallyPublishPending =>
      'この端末に保存しました。公開がまた動くようになったらアカウントに同期します。';

  @override
  String get relaySettingsAddRelayTitle => 'リレーを追加';

  @override
  String get relaySettingsAddRelayPrompt => '追加したいリレーの WebSocket URL を入力してね:';

  @override
  String get relaySettingsBrowsePublicRelays => 'nostr.co.uk でパブリックリレーを見る';

  @override
  String get relaySettingsAdd => '追加';

  @override
  String relaySettingsAddedRelay(String relayUrl) {
    return 'リレーを追加したよ: $relayUrl';
  }

  @override
  String get relaySettingsFailedToAddRelay =>
      'リレーの追加がうまくいかなかった。URL を確認してもう一回試してみて。';

  @override
  String get relaySettingsInvalidUrl => 'リレー URL は wss:// か ws:// で始める必要があるよ';

  @override
  String get relaySettingsInsecureUrl =>
      'リレー URL は wss:// を使ってね (ws:// は localhost のみ可)';

  @override
  String relaySettingsRestoredDefault(String defaultRelay) {
    return '既定のリレーを復元したよ: $defaultRelay';
  }

  @override
  String get relaySettingsFailedToRestoreDefault =>
      '既定リレーの復元がうまくいかなかった。ネット接続を確認してみて。';

  @override
  String get relaySettingsCouldNotOpenBrowser => 'ブラウザが開けなかった';

  @override
  String get relaySettingsFailedToOpenLink => 'リンクが開けなかった';

  @override
  String get relaySettingsExternalRelay => '外部リレー';

  @override
  String get relaySettingsNotConnected => '未接続';

  @override
  String relaySettingsDisconnectedAgo(String duration) {
    return '$duration前に切断';
  }

  @override
  String relaySettingsSubscriptionsSummary(int count) {
    return '$count件のサブスク';
  }

  @override
  String relaySettingsEventsSummary(int countValue, String count) {
    return '$count件のイベント';
  }

  @override
  String relaySettingsTimeAgo(String duration) {
    return '$duration前';
  }

  @override
  String get nostrSettingsIntro =>
      'Divine は分散型パブリッシングに Nostr プロトコルを使ってるよ。コンテンツは選んだリレーに置かれて、鍵があなたの ID になる。';

  @override
  String get nostrSettingsSectionNetwork => 'ネットワーク';

  @override
  String get nostrSettingsSectionAccount => 'アカウント';

  @override
  String get nostrSettingsSectionDangerZone => '危険ゾーン';

  @override
  String get nostrSettingsRelays => 'リレー';

  @override
  String get nostrSettingsRelaysSubtitle => 'Nostr リレー接続を管理';

  @override
  String get nostrSettingsRelayDiagnostics => 'リレー診断';

  @override
  String get nostrSettingsRelayDiagnosticsSubtitle => 'リレー接続とネットワークの問題をデバッグ';

  @override
  String get nostrSettingsMediaServers => 'メディアサーバー';

  @override
  String get nostrSettingsMediaServersSubtitle => 'Blossom アップロードサーバーを設定';

  @override
  String get settingsDeveloperOptions => '開発者オプション';

  @override
  String get settingsDeveloperOptionsSubtitle => '環境スイッチャーとデバッグ設定';

  @override
  String get nostrSettingsKeyManagement => '鍵の管理';

  @override
  String get nostrSettingsKeyManagementSubtitle => 'Nostr 鍵をエクスポート、バックアップ、復元';

  @override
  String get nostrSettingsClientAttribution => 'クライアント表記';

  @override
  String get nostrSettingsClientAttributionSubtitle =>
      '公開するイベントに Divine のクライアントタグを含めて、他の Nostr アプリが正しく出典を示せるようにするよ。これがないと、送った報告はモデレーターが確認するときの重みが小さくなるよ。これがないまま保存したリストは、探索に表示されないよ。';

  @override
  String get nostrSettingsMoveAccount => 'アカウントを移す';

  @override
  String get nostrSettingsMoveAccountSubtitle =>
      'アーカイブをダウンロードして、投稿や動画を別のリレーまたはメディアサーバーへ移します。';

  @override
  String get nostrSettingsRemoveKeys => 'このデバイスから鍵を削除';

  @override
  String get nostrSettingsRemoveKeysSubtitle =>
      'このデバイスから秘密鍵だけを消すよ。コンテンツはリレーに残るけど、もう一回アカウントを使うには nsec のバックアップが必要になるよ。';

  @override
  String get nostrSettingsCouldNotRemoveKeys =>
      'このデバイスからこのアカウントを削除できなかった。もう一回試してみて。';

  @override
  String get nostrSettingsDeleteAccount => 'アカウントとデータを削除';

  @override
  String get nostrSettingsDeleteAccountSubtitle =>
      'コンテンツの削除リクエストを送信して、このデバイスからサインアウトするよ。リレーやクライアント、検索インデックス、ほかのサインイン中のデバイスにはコピーが残ることがあるよ。';

  @override
  String get relayDiagnosticTitle => 'リレー診断';

  @override
  String get relayDiagnosticRefreshTooltip => '診断を更新';

  @override
  String relayDiagnosticLastRefresh(String time) {
    return '最終更新: $time';
  }

  @override
  String get relayDiagnosticRelayStatus => 'リレーの状態';

  @override
  String get relayDiagnosticInitialized => '初期化済み';

  @override
  String get relayDiagnosticReady => '準備OK';

  @override
  String get relayDiagnosticNotInitialized => '未初期化';

  @override
  String get relayDiagnosticDatabaseEvents => 'データベースイベント';

  @override
  String get relayDiagnosticActiveSubscriptions => 'アクティブなサブスクリプション';

  @override
  String get relayDiagnosticExternalRelays => '外部リレー';

  @override
  String get relayDiagnosticConfigured => '設定済み';

  @override
  String relayDiagnosticRelayCount(int count) {
    return '$count個のリレー';
  }

  @override
  String get relayDiagnosticConnectedLabel => '接続済み';

  @override
  String relayDiagnosticConnectedRatio(int connected, int total) {
    return '$connected/$total';
  }

  @override
  String get relayDiagnosticVideoEvents => '動画イベント';

  @override
  String get relayDiagnosticHomeFeed => 'ホームフィード';

  @override
  String relayDiagnosticVideosCount(int count) {
    return '$count本の動画';
  }

  @override
  String get relayDiagnosticDiscovery => '発見';

  @override
  String get relayDiagnosticLoading => '読み込み中';

  @override
  String get relayDiagnosticYes => 'はい';

  @override
  String get relayDiagnosticNo => 'いいえ';

  @override
  String get relayDiagnosticTestDirectQuery => 'ダイレクトクエリをテスト';

  @override
  String get relayDiagnosticNetworkConnectivity => 'ネットワーク接続';

  @override
  String get relayDiagnosticRunNetworkTest => 'ネットワークテストを実行';

  @override
  String get relayDiagnosticBlossomServer => 'Blossom サーバー';

  @override
  String get relayDiagnosticTestAllEndpoints => 'すべてのエンドポイントをテスト';

  @override
  String get relayDiagnosticStatus => 'ステータス';

  @override
  String get relayDiagnosticUrl => 'URL';

  @override
  String get relayDiagnosticError => 'エラー';

  @override
  String get relayDiagnosticFunnelCakeApi => 'FunnelCake API';

  @override
  String get relayDiagnosticBaseUrl => 'ベース URL';

  @override
  String get relayDiagnosticSummary => 'サマリー';

  @override
  String relayDiagnosticEndpointSummary(
    int successCount,
    int totalCount,
    int avgMs,
  ) {
    return '$successCount/$totalCount OK (平均 ${avgMs}ms)';
  }

  @override
  String get relayDiagnosticRetestAll => 'すべて再テスト';

  @override
  String get relayDiagnosticRetrying => '再試行中...';

  @override
  String get relayDiagnosticRetryConnection => '接続を再試行';

  @override
  String get relayDiagnosticTroubleshooting => 'トラブルシューティング';

  @override
  String get relayDiagnosticTroubleshootingGuide =>
      '• 緑 = 接続済み・動いてるよ\n• 赤 = 接続に失敗\n• ネットワークテストが失敗するなら、ネット接続を確認してね\n• リレーが設定されてるのに繋がらないなら [接続を再試行] をタップしてみて\n• デバッグ用にこの画面をスクショしておくといいよ';

  @override
  String get relayDiagnosticAllEndpointsHealthy => 'すべての REST エンドポイントが正常だよ！';

  @override
  String get relayDiagnosticSomeEndpointsFailed =>
      '一部の REST エンドポイントが失敗してる - 上の詳細を見てね';

  @override
  String relayDiagnosticFoundVideoEvents(int count) {
    return 'データベースで$count件の動画イベントが見つかったよ';
  }

  @override
  String get relayDiagnosticQueryFailed => 'クエリがうまくいかなかった。もう一回試してみて。';

  @override
  String relayDiagnosticConnectedToRelays(int count) {
    return '$count個のリレーに接続したよ！';
  }

  @override
  String get relayDiagnosticFailedToConnect => 'どのリレーにも接続できなかった';

  @override
  String get relayDiagnosticConnectionRetryFailed =>
      '接続の再試行がうまくいかなかった。もう一回試してみて。';

  @override
  String get relayDiagnosticConnectedAuthenticated => '接続・認証済み';

  @override
  String get relayDiagnosticConnectedOnly => '接続済み';

  @override
  String get relayDiagnosticNotConnected => '未接続';

  @override
  String get relayDiagnosticNoRelaysConfigured => 'リレーが設定されてないよ';

  @override
  String get relayDiagnosticFailed => '失敗';

  @override
  String get notificationSettingsTitle => '通知';

  @override
  String get notificationSettingsResetTooltip => '既定値にリセット';

  @override
  String get notificationSettingsDelivery => '配信方法';

  @override
  String get notificationSettingsDeliveryInstant => 'すぐに届ける';

  @override
  String get notificationSettingsDeliveryInstantSubtitle => '通知をその瞬間にお届けします';

  @override
  String get notificationSettingsDeliverySummarized => 'まとめて届ける';

  @override
  String get notificationSettingsDeliverySummarizedSubtitle =>
      '通知を控えめに：いいねとリポストをまとめ、夜間は静かにします';

  @override
  String get notificationSettingsTypes => '通知の種類';

  @override
  String get notificationSettingsLikes => 'いいね';

  @override
  String get notificationSettingsLikesSubtitle => '誰かがあなたの動画にいいねした時';

  @override
  String get notificationSettingsComments => 'コメント';

  @override
  String get notificationSettingsCommentsSubtitle => '誰かがあなたの動画にコメントした時';

  @override
  String get notificationSettingsFollows => 'フォロー';

  @override
  String get notificationSettingsFollowsSubtitle => '誰かがあなたをフォローした時';

  @override
  String get notificationSettingsMentions => 'メンション';

  @override
  String get notificationSettingsMentionsSubtitle => 'あなたがメンションされた時';

  @override
  String get notificationSettingsReposts => 'リポスト';

  @override
  String get notificationSettingsRepostsSubtitle => '誰かがあなたの動画をリポストした時';

  @override
  String get notificationSettingsNewPosts => '新しい動画';

  @override
  String get notificationSettingsNewPostsSubtitle => 'フォロー中の人が投稿した時';

  @override
  String get notificationSettingsCampaigns => 'Divine updates';

  @override
  String get notificationSettingsCampaignsSubtitle =>
      'Occasional product and community updates';

  @override
  String get notificationSettingsLiveActivityTitle => '新しい投稿のアクティビティをロック画面に表示';

  @override
  String get notificationSettingsLiveActivitySubtitle =>
      '投稿の最初の1時間の再生数、いいね、コメント';

  @override
  String get notificationSettingsLiveActivityUnavailable =>
      'iPhoneの設定でDivineのライブアクティビティがオフになっています';

  @override
  String get notificationSettingsActions => 'アクション';

  @override
  String get notificationSettingsMarkAllAsRead => 'すべて既読にする';

  @override
  String get notificationSettingsMarkAllAsReadSubtitle => 'すべての通知を既読にするよ';

  @override
  String get notificationSettingsAllMarkedAsRead => 'すべての通知を既読にしたよ';

  @override
  String get notificationSettingsMarkAllAsReadFailed => 'すべて既読にできなかったよ';

  @override
  String get notificationSettingsResetToDefaults => '設定を既定値にリセットしたよ';

  @override
  String get notificationSettingsAbout => '通知について';

  @override
  String get notificationSettingsAboutDescription =>
      '通知は Nostr プロトコルで動いてるよ。リアルタイム更新は Nostr リレーへの接続に依存するから、遅れることもあるよ。';

  @override
  String get safetySettingsShowDivineHostedOnly => 'Divine ホスト動画だけ表示';

  @override
  String get safetySettingsShowDivineHostedOnlySubtitle => '他のメディアホストの動画を隠す';

  @override
  String get safetySettingsModeration => 'モデレーション';

  @override
  String get safetySettingsBlockedUsers => 'ブロック済みユーザー';

  @override
  String get safetySettingsAgeVerification => '年齢確認';

  @override
  String get safetySettingsAgeConfirmation => '18歳以上であることを確認する';

  @override
  String get safetySettingsAgeRequired => 'アダルトコンテンツの閲覧に必要だよ';

  @override
  String get safetySettingsAgeRequiredWebNsfw =>
      'アルコール、タバコ、薬物、不適切な言葉、ギャンブルのフィルターを使えるようになります。NSFWコンテンツ設定はdivine.videoで管理されます。';

  @override
  String get safetySettingsAgeLockedForMinor => 'あなたのアカウントではロックされてるよ';

  @override
  String get safetySettingsAgeAccountNotConfirmed =>
      'アカウントがまだ確認されていないため、この設定は保留中です。';

  @override
  String get safetySettingsAgeCheckTryAgain => '再試行';

  @override
  String get safetySettingsAgeCheckInProgress => '確認中...';

  @override
  String get safetySettingsAgeCheckFailed =>
      '今はアカウントを確認できません。少し経ってからもう一度お試しください。';

  @override
  String get safetySettingsDivine => 'Divine';

  @override
  String get safetySettingsDivineSubtitle => '公式モデレーションサービス (既定でオン)';

  @override
  String get safetySettingsPeopleIFollow => 'フォロー中のユーザー';

  @override
  String get safetySettingsPeopleIFollowSubtitle => 'フォローしてる人のラベルを購読';

  @override
  String get safetySettingsBlurDmVideoPreviews =>
      'Blur video previews in messages';

  @override
  String get safetySettingsBlurDmVideoPreviewsSubtitle =>
      'From people you follow and chats you\'ve replied in. Tap a video to watch it.';

  @override
  String get safetySettingsAddCustomLabeler => 'カスタムラベラーを追加';

  @override
  String get safetySettingsAddCustomLabelerHint => 'npub を入力...';

  @override
  String get safetySettingsAddCustomLabelerListTitle => 'カスタムラベラーを追加';

  @override
  String get safetySettingsRemoveLabeler => 'ラベラーを削除';

  @override
  String get safetySettingsAddCustomLabelerListSubtitle => 'npub アドレスを入力してね';

  @override
  String get safetySettingsNoBlockedUsers => 'ブロック済みユーザーはいないよ';

  @override
  String get safetySettingsUnblock => 'ブロック解除';

  @override
  String get safetySettingsUserUnblocked => 'ブロックを解除したよ';

  @override
  String get safetySettingsCancel => 'キャンセル';

  @override
  String get safetySettingsAdd => '追加';

  @override
  String get analyticsTitle => 'クリエイター分析';

  @override
  String get analyticsDiagnosticsTooltip => '診断';

  @override
  String get analyticsDiagnosticsSemanticLabel => '診断を切り替え';

  @override
  String get analyticsRetry => 'もう一回';

  @override
  String get analyticsUnableToLoad => '分析データを読み込めなかった。';

  @override
  String get analyticsServerUnavailable =>
      'クリエイター分析のサーバーで問題が起きています。少し待ってからもう一度お試しください。';

  @override
  String get analyticsConnectionIssue =>
      'クリエイター分析に接続できませんでした。接続を確認して、もう一度お試しください。';

  @override
  String get analyticsSignInRequired => 'クリエイター分析を見るにはサインインしてね。';

  @override
  String get analyticsViewDataUnavailable =>
      'これらの投稿の視聴データは今のところリレーから取得できないよ。いいね・コメント・リポストの数値は正確だよ。';

  @override
  String get analyticsViewDataTitle => '視聴データ';

  @override
  String get analyticsOlderVideosMissing =>
      'ここでは新しい動画だけを集計しています。古い動画は読み込めませんでした。';

  @override
  String analyticsUpdatedTimestamp(String time) {
    return '更新 $time • スコアは Funnelcake で利用可能な場合、いいね、コメント、リポスト、視聴/ループを使ってるよ。';
  }

  @override
  String get analyticsVideos => '動画';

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
  String get analyticsViews => '視聴';

  @override
  String get analyticsUniqueViewers => 'ユニーク視聴者';

  @override
  String get analyticsInteractions => 'インタラクション';

  @override
  String get analyticsEngagement => 'エンゲージメント';

  @override
  String get analyticsFollowers => 'フォロワー';

  @override
  String get analyticsAvgPerPost => '投稿あたり平均';

  @override
  String get analyticsInteractionMix => 'インタラクション構成';

  @override
  String get analyticsLikes => 'いいね';

  @override
  String get analyticsComments => 'コメント';

  @override
  String get analyticsReposts => 'リポスト';

  @override
  String get analyticsPerformanceHighlights => 'パフォーマンスハイライト';

  @override
  String get analyticsMostViewed => '最も見られた';

  @override
  String get analyticsMostDiscussed => '最も話題になった';

  @override
  String get analyticsMostReposted => '最もリポストされた';

  @override
  String get analyticsNoVideosYet => '動画はまだないよ';

  @override
  String get analyticsViewDataUnavailableShort => '視聴データなし';

  @override
  String analyticsViewsCount(int countValue, String count) {
    return '$count回視聴';
  }

  @override
  String analyticsCommentsCount(int countValue, String count) {
    return '$count件のコメント';
  }

  @override
  String analyticsRepostsCount(int countValue, String count) {
    return '$count件のリポスト';
  }

  @override
  String get analyticsTopContent => 'トップコンテンツ';

  @override
  String get analyticsPublishPrompt => 'ランキングを見るには動画をいくつか公開してみて。';

  @override
  String get analyticsYourSounds => 'あなたのサウンド';

  @override
  String get analyticsYourSoundsExplainer =>
      '各サウンドを使った動画の数（全期間）。よく使われている順に表示します。';

  @override
  String get analyticsYourSoundsEmpty =>
      'まだサウンドがありません。サウンドをアップロードするか、音声の再利用を許可して、どこまで広がるか見てみましょう。';

  @override
  String get analyticsEngagementRateExplainer =>
      '右の % = エンゲージメント率 (インタラクション数 ÷ 視聴数)。';

  @override
  String get analyticsEngagementRateNoViews =>
      'エンゲージメント率には視聴データが必要。視聴データが揃うまで N/A と出るよ。';

  @override
  String get analyticsEngagementLabel => 'エンゲージメント';

  @override
  String get analyticsViewsUnavailable => '視聴データなし';

  @override
  String analyticsInteractionsCount(int countValue, String count) {
    return '$count件のインタラクション';
  }

  @override
  String get analyticsPostAnalytics => '投稿の分析';

  @override
  String get analyticsOpenPost => '投稿を開く';

  @override
  String get analyticsStatsOnTheirWay => '統計はまもなく表示されます';

  @override
  String analyticsNoViewsYet(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'まだ再生はありません · 公開から$minutes分',
    );
    return '$_temp0';
  }

  @override
  String get analyticsCantFindStats => 'この投稿の統計が見つかりません';

  @override
  String get analyticsViewPost => '投稿を見る';

  @override
  String get analyticsStopLiveActivity => 'ロック画面のアクティビティを停止';

  @override
  String get analyticsRecentDailyInteractions => '最近の日別インタラクション';

  @override
  String get analyticsNoActivityYet => 'この期間のアクティビティはまだないよ。';

  @override
  String get analyticsDailyInteractionsExplainer =>
      'インタラクション = 投稿日ごとの いいね + コメント + リポスト。';

  @override
  String get analyticsDailyBarExplainer => 'バーの長さはこの期間で最も多かった日を基準にした相対値だよ。';

  @override
  String get analyticsAudienceSnapshot => 'オーディエンスの概要';

  @override
  String analyticsFollowersCount(String count) {
    return 'フォロワー: $count';
  }

  @override
  String analyticsFollowingCount(String count) {
    return 'フォロー中: $count';
  }

  @override
  String get analyticsAudiencePlaceholder =>
      'Funnelcake がオーディエンス分析エンドポイントを追加したら、ソース/地域/時間帯の内訳がここに入るよ。';

  @override
  String get analyticsSocialCountsInfoLabel => 'フォロワー数について';

  @override
  String get analyticsSocialCountsInfoTitle => 'フォロワー数について';

  @override
  String get analyticsFollowerCountsBody => 'フォロワー数は、Divineであなたをフォローしている人の数です。';

  @override
  String get analyticsSocialCountsLearnMore => '詳しく見る';

  @override
  String analyticsSocialCountsLearnMoreSemantics(String url) {
    return '詳しくは $url をご覧ください';
  }

  @override
  String get analyticsRetention => 'リテンション';

  @override
  String get analyticsRetentionWithViews =>
      'Funnelcake からリテンションデータが届いたら、リテンションカーブと視聴時間の内訳がここに出るよ。';

  @override
  String get analyticsRetentionWithoutViews =>
      'Funnelcake から視聴+視聴時間の分析が返されるまで、リテンションデータは使えないよ。';

  @override
  String get analyticsDiagnostics => '診断';

  @override
  String analyticsDiagnosticsTotalVideos(int count) {
    return '動画合計: $count';
  }

  @override
  String analyticsDiagnosticsWithViews(int count) {
    return '視聴ありの動画: $count';
  }

  @override
  String analyticsDiagnosticsMissingViews(int count) {
    return '視聴なしの動画: $count';
  }

  @override
  String analyticsDiagnosticsHydratedBulk(int count) {
    return '取得済み (bulk): $count';
  }

  @override
  String analyticsDiagnosticsHydratedViews(int count) {
    return '取得済み (/views): $count';
  }

  @override
  String analyticsDiagnosticsSources(String sources) {
    return 'ソース: $sources';
  }

  @override
  String analyticsDiagnosticsFailedSources(String sources) {
    return '取得に失敗したソース：$sources';
  }

  @override
  String get analyticsDiagnosticsUseFixture => 'フィクスチャデータを使う';

  @override
  String get analyticsNa => 'N/A';

  @override
  String get authCreateNewAccount => '新しい Divine アカウントを作ろう';

  @override
  String get authCreateNewAccountShort => '新しいアカウントを作成';

  @override
  String get authSignInDifferentAccount => '別のアカウントでサインイン';

  @override
  String get authRegisteredKeyRecoveryDescription =>
      'この鍵はすでにDivineアカウントに紐づいています。メールアドレスでログインして、アカウントを復元してください。';

  @override
  String get authUseAnotherAccount => '別のアカウントを使う';

  @override
  String authContinueAs(String displayName) {
    return '$displayName として続ける';
  }

  @override
  String get authRecoveryDraftsOwner => '下書きとクリップはこのアカウントに保存されています';

  @override
  String get authRecoveryOtherAccountWarning => 'ここでサインインするとそれらが非表示になります';

  @override
  String get authWatchClassicsAsGuest => 'ゲストとしてクラシックを観る';

  @override
  String get authTermsAgeConfirmation =>
      'By selecting an option below, you confirm you are at least 16 years old and agree to the ';

  @override
  String get authTermsOfService => '利用規約';

  @override
  String get authPrivacyPolicy => 'プライバシーポリシー';

  @override
  String get authTermsAnd => '、そして ';

  @override
  String get authSafetyStandards => '安全基準';

  @override
  String get authAmberNotInstalled => 'Amber アプリがインストールされてないよ';

  @override
  String get authAmberConnectionFailed => 'Amber との接続がうまくいかなかった';

  @override
  String get authPasswordResetSent => 'そのメールアドレスのアカウントがあれば、パスワードリセットリンクを送ったよ。';

  @override
  String get authSignInTitle => 'サインイン';

  @override
  String get authEmailLabel => 'メールアドレス';

  @override
  String get authPasswordLabel => 'パスワード';

  @override
  String get authConfirmPasswordLabel => 'パスワードの確認';

  @override
  String get authEmailRequired => 'メールは必須だよ';

  @override
  String get authEmailInvalid => '有効なメールアドレスを入力してね';

  @override
  String get authPasswordRequired => 'パスワードは必須だよ';

  @override
  String get authConfirmPasswordRequired => 'パスワードを確認してね';

  @override
  String get authPasswordsDoNotMatch => 'パスワードが一致しないよ';

  @override
  String get authForgotPassword => 'パスワードを忘れた?';

  @override
  String get authImportNostrKey => 'Nostr 鍵をインポート';

  @override
  String get authConnectSignerApp => '署名アプリで接続';

  @override
  String get authSignInWithAmber => 'Amber でサインイン';

  @override
  String get authSignInWithBrowserExtension => 'ブラウザ拡張機能でサインイン';

  @override
  String get authNip07ConnectionFailed => 'ブラウザ拡張機能に接続できませんでした。';

  @override
  String get authNip07ExtensionNotFound =>
      'ブラウザ拡張機能が見つかりません。Alby、nos2x、またはその他の NIP-07 対応拡張機能をインストールしてください。';

  @override
  String get authSignInOptionsTitle => 'サインインオプション';

  @override
  String get authInfoEmailPasswordTitle => 'メールとパスワード';

  @override
  String get authInfoEmailPasswordDescription =>
      'Divine アカウントでサインインするよ。メールとパスワードで登録した人はそれを使ってね。';

  @override
  String get authInfoImportNostrKeyDescription =>
      'もう Nostr ID を持ってる? 別のクライアントから nsec 秘密鍵をインポートしてね。';

  @override
  String get authInfoSignerAppTitle => '署名アプリ';

  @override
  String get authInfoSignerAppDescription =>
      'nsecBunker みたいな NIP-46 対応のリモート署名アプリで接続すれば、鍵のセキュリティを強化できるよ。';

  @override
  String get authInfoAmberTitle => 'Amber';

  @override
  String get authInfoAmberDescription =>
      'Android 向けの Amber 署名アプリで、Nostr 鍵を安全に管理できるよ。';

  @override
  String get authInfoBrowserExtensionTitle => 'ブラウザ拡張機能';

  @override
  String get authInfoBrowserExtensionDescription =>
      'Alby や nos2x のような NIP-07 ブラウザ拡張機能でサインインします。鍵は拡張機能内に保持され、Divine からは見えません。';

  @override
  String get authSignInErrorInvalidCredentials =>
      'メールアドレスまたはパスワードが違います。もう一度お試しください。';

  @override
  String get authSignInErrorEmailNotVerified =>
      'サインインする前にメールを認証してください。受信トレイのリンクを確認してください。';

  @override
  String get authSignInErrorInvalidEmail => '有効なメールアドレスではないようです。';

  @override
  String get authSignInErrorNetwork => 'サーバーに接続できません。接続を確認してもう一度お試しください。';

  @override
  String get authSignInErrorGeneric => '問題が発生しました。もう一度お試しください。';

  @override
  String get authContinueWithApple => 'Appleで続ける';

  @override
  String get authHostedOptions => 'TikTok and other sign-in options';

  @override
  String get authContinueWithGoogleOrApple => 'GoogleまたはAppleで続ける';

  @override
  String get authContinueWithGoogle => 'Googleで続ける';

  @override
  String get authContinueWithNostr => 'Nostrで続ける';

  @override
  String get authSocialSignInUnavailable => 'このサインイン方法はこのデバイスでは利用できません。';

  @override
  String get authSocialMailboxCodeTitle => 'メールを確認してください';

  @override
  String get authSocialMailboxCodeBody =>
      'このメールアドレスがあなたのものであることを確認するため、コードをお送りしました。コードを入力してサインインを完了してください。有効期限は5分です。';

  @override
  String get authSocialMailboxCodeLabel => 'コード';

  @override
  String get authSocialMailboxCodeSubmit => '続ける';

  @override
  String get authSocialMailboxCodeInvalid =>
      'コードが正しくないか、有効期限が切れています。確認するか、戻ってやり直してください。';

  @override
  String get authSocialSignInAccountLinkRequired =>
      'このメールアドレスにはすでに Divine アカウントがあります。メールアドレスとパスワードでサインインしてください。';

  @override
  String get authSocialSignInEmailMissing =>
      'アカウントの作成にはメールアドレスが必要です。サインイン時に共有するか、メールアドレスとパスワードを使ってください。';

  @override
  String get authSocialSignInEmailNotVerified =>
      'このメールアドレスはまだ認証されていません。先に Google または Apple で認証してから、もう一度お試しください。';

  @override
  String get authSignInOptionsHintPrefix => '前回どうやってログインしたか分かりませんか? ';

  @override
  String get authSignInOptionsHintCta => 'すべてのサインイン方法を見る';

  @override
  String get authCreateAccountTitle => 'アカウントを作ろう';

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
  String get authContinueWithEmail => 'メールアドレスで続ける';

  @override
  String get authSkipConfirmTitle => 'アカウントのバックアップなし';

  @override
  String get authSkipConfirmRecommendEmail =>
      'この端末を紛失したり、アプリやブラウザのデータを消去したりすると、アカウントに二度とアクセスできなくなるおそれがあります。';

  @override
  String get authRecoveryReminder => 'この端末を使えるうちに、設定でメールアドレスとパスワードを追加できます。';

  @override
  String get authAddEmailPassword => 'メールとパスワードを追加';

  @override
  String get authUseThisDeviceOnly => 'このデバイスのみ使う';

  @override
  String get authCompleteRegistration => '登録を完了';

  @override
  String get authVerifying => '確認中...';

  @override
  String get authVerificationLinkSent => '認証リンクを送ったよ:';

  @override
  String get authClickVerificationLink => '登録を完了するには、メール内のリンクをクリックしてね。';

  @override
  String get authPleaseWaitVerifying => 'メールを確認中。ちょっと待ってね...';

  @override
  String get authWaitingForVerification => '認証を待ってるよ';

  @override
  String get authOpenEmailApp => 'メールアプリを開く';

  @override
  String get authVerificationPinPrompt => 'または、メールに届いた6桁のコードを入力';

  @override
  String get authVerificationPinFieldLabel => '6桁のコード';

  @override
  String get authVerificationPinSubmit => 'コードを確認';

  @override
  String get authVerificationResendPrompt => '届かなかった?';

  @override
  String get authVerificationResend => '再送信';

  @override
  String authVerificationResendCooldown(String time) {
    return '再送信まで $time';
  }

  @override
  String get authVerificationResendFailed => 'メールを再送信できなかったよ。もう一回試してみて。';

  @override
  String get authVerificationResendExpired =>
      'その登録は期限切れです。新しいコードを受け取るには最初からやり直してください。';

  @override
  String get authVerificationResendUnavailable =>
      '今は再送信できません。すでにお送りしたメールに記載の6桁のコードをお使いください。';

  @override
  String get authVerificationPollingStopped =>
      '自動確認を停止しました。ログインを完了するには、メールに記載の6桁のコードを入力してください。';

  @override
  String get authWelcomeToDivine => 'やった！入れたよ！';

  @override
  String get authEmailVerified => 'メールアドレスを確認したよ。';

  @override
  String get authSigningYouIn => 'サインイン中';

  @override
  String get authErrorTitle => 'おっと。';

  @override
  String get authVerificationFailed => 'メールの確認がうまくいかなかった。\nもう一回試してみて。';

  @override
  String get authStartOver => '最初からやり直す';

  @override
  String get authEmailVerifiedLogin => 'メールを確認したよ！ ログインして続けてね。';

  @override
  String get authVerificationLinkExpired => 'この認証リンクはもう使えないよ。';

  @override
  String get authVerificationConnectionError =>
      'メールを確認できなかった。接続を確認してもう一回試してみて。';

  @override
  String get authTryAgain => 'もう一回';

  @override
  String get authContactSupport => 'サポートに連絡';

  @override
  String authCouldNotOpenEmail(String email) {
    return '$email が開けなかった';
  }

  @override
  String get authGeneratingConnection => '接続を生成中...';

  @override
  String get authConnectedAuthenticating => '接続OK！認証中...';

  @override
  String get authConnectionTimedOut => '接続がタイムアウトした';

  @override
  String get authApproveConnection => '署名アプリで接続を承認したか確認してね。';

  @override
  String get authConnectionCancelled => '接続がキャンセルされた';

  @override
  String get authConnectionCancelledMessage => '接続はキャンセルされたよ。';

  @override
  String get authConnectionFailed => '接続がうまくいかなかった';

  @override
  String get authUnknownError => '不明なエラーが起きた。';

  @override
  String get authNostrConnectStartFailed => '署名アプリにつながらなかった。接続を確認してもう一回試してみて。';

  @override
  String get authNostrConnectInvalidSession => 'この接続リンクはもう使えないよ。新しいリンクで始めてね。';

  @override
  String get authNostrConnectSetupFailed => 'あと少し——サインインを完了できなかったよ。もう一回試してみて。';

  @override
  String get authUrlCopied => 'URL をコピーしたよ';

  @override
  String get authConnectToDivine => 'Divine に接続';

  @override
  String get authPasteBunkerUrl => 'bunker:// URL を貼り付け';

  @override
  String get authBunkerUrlHint => 'bunker:// URL';

  @override
  String get authInvalidBunkerUrl => '無効な bunker URL だよ。bunker:// で始めてね';

  @override
  String get authScanSignerApp => '署名アプリで\nスキャンして接続してね。';

  @override
  String authWaitingForConnection(int seconds) {
    return '接続を待ってるよ... $seconds秒';
  }

  @override
  String get authCopyUrl => 'URL をコピー';

  @override
  String get authShare => '共有';

  @override
  String get authAddBunker => 'bunker を追加';

  @override
  String get authCompatibleSignerApps => '対応する署名アプリ';

  @override
  String get authFailedToConnect => '接続がうまくいかなかった';

  @override
  String get authResetPasswordTitle => 'パスワードをリセット';

  @override
  String get authResetPasswordSubtitle => '新しいパスワードを入れてね。8文字以上にしてね。';

  @override
  String get authNewPasswordLabel => '新しいパスワード';

  @override
  String get authConfirmNewPasswordLabel => '新しいパスワードの確認';

  @override
  String get authPasswordTooShort => 'パスワードは8文字以上にしてね';

  @override
  String get authPasswordTooWeak =>
      'このパスワードは簡単に推測されてしまいます。8文字以上にして、よくあるパスワードは避けてください。';

  @override
  String get authPasswordResetSuccess => 'パスワードをリセットしたよ。ログインしてね。';

  @override
  String get authPasswordResetFailed => 'パスワードのリセットがうまくいかなかった';

  @override
  String get authUnexpectedError => '予期しないエラーが起きた。もう一回試してみて。';

  @override
  String get authUpdatePassword => 'パスワードを更新';

  @override
  String get authSecureAccountTitle => 'アカウントを守ろう';

  @override
  String get authUnableToAccessKeys => '鍵にアクセスできなかった。もう一回試してみて。';

  @override
  String get authRegistrationFailed => '登録がうまくいかなかった';

  @override
  String get authRegistrationComplete => '登録完了。メールを確認してね。';

  @override
  String get authSecureAccountAlreadyRegistered =>
      'Looks like an account already exists. Try a different email, or sign in to the existing account with this email address. If neither works, contact support.';

  @override
  String get authFailedToSendResetEmail => 'リセットメールの送信がうまくいかなかった。';

  @override
  String get authSending => '送信中...';

  @override
  String get authSignInButton => 'サインイン';

  @override
  String get authVerificationErrorTimeout => '認証がタイムアウトした。もう一回登録を試してみて。';

  @override
  String get authVerificationErrorMissingCode => '認証がうまくいかなかった — 認可コードがないよ。';

  @override
  String get authVerificationErrorPollFailed => '認証がうまくいかなかった。もう一回試してみて。';

  @override
  String get authVerificationErrorNetworkExchange =>
      'サインイン中にネットワークエラーが起きた。もう一回試してみて。';

  @override
  String get authVerificationErrorOAuthExchange => '認証がうまくいかなかった。もう一回登録を試してみて。';

  @override
  String get authVerificationErrorSignInFailed =>
      'サインインがうまくいかなかった。手動でログインしてみて。';

  @override
  String get authVerificationEmailAlreadyRegistered =>
      'このメールアドレスはすでに登録されているよ。代わりにログインしてね。';

  @override
  String get authVerificationErrorPinInvalid => 'コードが一致しなかったよ。もう一度確認して試してみて。';

  @override
  String get authVerificationErrorPinExpired =>
      'そのコードは期限切れだよ。再送信をタップして新しいのをもらってね。';

  @override
  String get authVerificationErrorPinLocked =>
      '試行回数が多すぎるよ。再送信をタップして新しいコードをもらってね。';

  @override
  String get authVerificationErrorPinFailed => 'そのコードを確認できなかったよ。もう一回試してみて。';

  @override
  String get authVerificationErrorPinUnavailable =>
      '今はコード入力が使えないよ。メールのリンクをタップするか、再送信で新しいのをもらってね。';

  @override
  String get shareSheetSave => '保存';

  @override
  String get shareSheetRemoveFromSaved => '保存を外す';

  @override
  String get shareSheetSaveToGallery => 'ギャラリーに保存';

  @override
  String get shareSheetSaveWithWatermark => 'ウォーターマーク付きで保存';

  @override
  String get dmVideoUnavailable => '動画を開けませんでした';

  @override
  String get dmVideoSent => '動画を送信しました';

  @override
  String get dmVideoSendFailed => '動画を送信できませんでした';

  @override
  String get dmVideoSendConnectionLost => '送信中に接続が切れました。もう一度お試しください。';

  @override
  String get dmDraftSendConnectionLost => '下書きの送信中に接続が切れました。もう一度お試しください。';

  @override
  String get dmVideoSendServerError => 'サーバーで問題が発生しました。少し時間をおいてもう一度お試しください。';

  @override
  String get dmDraftSendServerError =>
      '下書きの送信中にサーバーで問題が発生しました。少し時間をおいてもう一度お試しください。';

  @override
  String dmVideoTooLarge(String maxMegabytes) {
    return 'この動画は大きすぎて送信できません。$maxMegabytes MB未満の動画を選んでください';
  }

  @override
  String get dmAttachClipFromLibrary => 'ライブラリのクリップ';

  @override
  String get dmAttachVideoFromGallery => 'ギャラリーの動画';

  @override
  String get dmAttachDraftFromLibrary => 'ライブラリの下書き';

  @override
  String get dmDraftPickerTitle => '下書きを追加';

  @override
  String get dmComposerShowEmoji => '絵文字を表示';

  @override
  String get dmComposerShowKeyboard => 'キーボードを表示';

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
  String get dmAttachRecordVideo => '動画を撮影';

  @override
  String get dmComposerAttachmentVideo => '動画';

  @override
  String get dmComposerAttachmentDraft => '下書き';

  @override
  String get dmAttachSticker => 'ステッカーを追加';

  @override
  String get dmSticker => 'ステッカー';

  @override
  String dmStickerLabel(String name) {
    return 'ステッカー：$name';
  }

  @override
  String get dmShareNoticeTitle => '送ったものは相手が使えます';

  @override
  String get dmClipBadge => 'クリップ';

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
  String get dmClipChecking => 'このクリップがDivineで撮影されたか確認しています…';

  @override
  String get dmClipNotVerified =>
      'Divineのカメラで撮影されたことを確認できなかったため、クリップに追加しませんでした';

  @override
  String get dmClipCheckUnavailable => '今はこのクリップを確認できません。少し経ってからもう一度お試しください';

  @override
  String get dmPendingVideoWaiting => '待機中…';

  @override
  String get dmPendingVideoPreparing => '準備中…';

  @override
  String dmPendingVideoUploading(String percent) {
    return 'アップロード中 $percent';
  }

  @override
  String get dmPendingVideoSending => '送信中…';

  @override
  String get dmPendingVideoRemove => '削除';

  @override
  String dmPendingVideoSemantics(String percent) {
    return '動画を送信中、$percent';
  }

  @override
  String get dmPendingVideoFailedSemantics => '動画を送信できませんでした';

  @override
  String get dmClipNotVerifiedWarning =>
      'このクリップがDivineのカメラで撮影されたことを確認できなかったため、相手は自分のクリップに追加できません';

  @override
  String get dmClipSendAnyway => 'このまま送信';

  @override
  String get dmClipNotVerifiedOutcome => 'クリップを確認できませんでした。チャットを開いて、このまま送信できます';

  @override
  String get dmPendingClipNotVerifiedSemantics => 'クリップはまだ送信されていません';

  @override
  String get dmAttachReuseNotice =>
      '送ったものは相手が自分のクリップに追加して投稿できます。その際、あなたがクレジットされます。';

  @override
  String dmClipsPartlySent(int sent, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total件のクリップのうち$sent件を送信しました。残りは送信できませんでした。',
    );
    return '$_temp0';
  }

  @override
  String get shareSheetSaveVideo => '動画を保存';

  @override
  String get shareSheetAddToClips => 'クリップに追加';

  @override
  String get shareSheetNameClipTitle => 'このクリップに名前を付ける';

  @override
  String get shareSheetNameClipSubtitle => 'ライブラリで見つけやすい名前を付けてね。';

  @override
  String get shareSheetClipTitleLabel => 'クリップのタイトル';

  @override
  String get shareSheetSaveClip => 'クリップを保存';

  @override
  String shareSheetSavedClipToClips(String title) {
    return '「$title」をクリップに保存したよ';
  }

  @override
  String get shareSheetUntitledClip => '無題のクリップ';

  @override
  String get shareSheetAddToClipsFailed => 'クリップに追加できませんでした';

  @override
  String get remixBlockedByCreator => 'このクリエイターはリミックスを許可していません。';

  @override
  String get remixConsentCheckFailed => 'この動画をリミックスできるか確認できませんでした。もう一度お試しください。';

  @override
  String get remixStartFailed => 'リミックスを開始できませんでした。もう一度お試しください。';

  @override
  String get remixNoCameraProofTitle => 'カメラの証明がありません';

  @override
  String get remixNoCameraProofBody =>
      'この動画がDivineのカメラで撮影されたことを示すC2PAの証明が見つかりませんでした。証明がない動画は、リミックスやクリップへの追加ができません。';

  @override
  String get libraryClipNoCameraProof =>
      'このクリップがDivineのカメラで撮影されたことを示すC2PAの証明が見つかりませんでした。証明がないクリップは使えません。クリップはライブラリに残ります。';

  @override
  String get libraryClipsNoCameraProof =>
      '一部のクリップで、Divineのカメラで撮影されたことを示すC2PAの証明が見つかりませんでした。該当するクリップを選択から外しました。クリップはライブラリに残ります。';

  @override
  String get remixSettingSaveFailed => 'リミックスの設定を更新できませんでした。もう一度お試しください。';

  @override
  String get remixSettingAllowTitle => '自分の動画のリミックスを許可';

  @override
  String get remixSettingAllowSubtitle => '他の人があなたの動画をクリップとして自分の投稿に使えます。';

  @override
  String videoMetadataClipCreditRow(String name) {
    return '$nameさんのクリップを使用';
  }

  @override
  String get metadataRemixAction => 'リミックス';

  @override
  String get remixWebAppNudge => 'リミックスはDivineアプリで行えます。';

  @override
  String get remixWebGetTheApp => 'アプリを入手';

  @override
  String get metadataRemixesLabel => 'リミックス';

  @override
  String get metadataReportRemix => 'このリミックスを報告';

  @override
  String get shareSheetAddToList => 'リストに追加';

  @override
  String get shareSheetCopy => 'コピー';

  @override
  String get shareSheetShareVia => '他のアプリで共有';

  @override
  String get shareSheetInstagramStories => 'Instagram Stories';

  @override
  String get shareSheetEventJson => 'イベント JSON';

  @override
  String get shareSheetEventId => 'イベント ID';

  @override
  String get shareSheetMoreActions => 'その他のアクション';

  @override
  String get shareSheetCrosspost => 'クロス投稿';

  @override
  String get crosspostSheetTitle => 'この動画をクロス投稿';

  @override
  String get crosspostSheetSubtitle => '連携中のプラットフォームに送るよ。投稿には数分かかることがあるよ。';

  @override
  String get crosspostStarted => 'バックグラウンドで他のプラットフォームに投稿しています。';

  @override
  String get crosspostSubmit => 'クロス投稿';

  @override
  String get crosspostStatusQueued => '待機中';

  @override
  String get crosspostStatusUploading => 'アップロード中';

  @override
  String get crosspostStatusProcessing => '処理中';

  @override
  String get crosspostStatusPosted => '投稿済み';

  @override
  String get crosspostStatusFailed => '失敗';

  @override
  String get crosspostStatusSkipped => 'スキップ';

  @override
  String get crosspostStatusNeedsReauth => '再接続が必要';

  @override
  String get crosspostViewPost => '投稿を見る';

  @override
  String crosspostReconnectPrompt(String platform) {
    return '投稿を続けるには、クロス投稿設定で $platform を接続し直してね。';
  }

  @override
  String get crosspostReconnect => '再接続';

  @override
  String get crosspostErrorNotOwner => 'クロス投稿できるのは自分の動画だけだよ。';

  @override
  String get crosspostErrorNotEligible => 'この動画はクロス投稿の対象外だよ。';

  @override
  String get crosspostErrorNotConnected => 'そのプラットフォームは連携されていないよ。';

  @override
  String get crosspostErrorUnauthorized => 'アカウントを接続し直して、もう一回試してね。';

  @override
  String get crosspostErrorNetwork => 'クロス投稿サービスに接続できなかったよ。少し待ってからもう一回試してみて。';

  @override
  String get crosspostFailedGeneric => 'クロス投稿に失敗したよ。';

  @override
  String crosspostPlatformFailure(String platform, String reason) {
    return '$platform：$reason';
  }

  @override
  String get crosspostStillWorking => 'まだ処理中だよ。これは閉じても大丈夫 — 投稿はバックグラウンドで続くよ。';

  @override
  String get crosspostDone => '完了';

  @override
  String get watermarkDownloadSavedToCameraRoll => 'カメラロールに保存したよ';

  @override
  String get watermarkDownloadShare => '共有';

  @override
  String get watermarkDownloadDone => '完了';

  @override
  String get watermarkDownloadPhotosAccessNeeded => '写真へのアクセスが必要';

  @override
  String get watermarkDownloadPhotosAccessDescription =>
      '動画を保存するには、設定で写真へのアクセスを許可してね。';

  @override
  String get watermarkDownloadOpenSettings => '設定を開く';

  @override
  String get watermarkDownloadNotNow => '今はいい';

  @override
  String get watermarkDownloadFailed => 'ダウンロードがうまくいかなかった';

  @override
  String get watermarkDownloadDismiss => '閉じる';

  @override
  String get watermarkDownloadStageDownloading => '動画をダウンロード中';

  @override
  String get watermarkDownloadStageWatermarking => 'ウォーターマークを追加中';

  @override
  String get watermarkDownloadStageSaving => 'カメラロールに保存中';

  @override
  String get watermarkDownloadStageDownloadingDesc => 'ネットワークから動画を取ってるよ...';

  @override
  String get watermarkDownloadStageWatermarkingDesc =>
      'Divine ウォーターマークを追加してるよ...';

  @override
  String get watermarkDownloadStageSavingDesc =>
      'ウォーターマーク付き動画をカメラロールに保存してるよ...';

  @override
  String get instagramStoryShareOpening => 'Instagramを開いています';

  @override
  String get instagramStoryShareFailed => 'Instagramへの共有がうまくいかなかった';

  @override
  String get shareMenuBookmarks => 'ブックマーク';

  @override
  String shareMenuFollowSetsAvailable(int count) {
    return 'フォローセット$count個あるよ';
  }

  @override
  String get peopleListsAddToList => 'リストに追加';

  @override
  String get peopleListsEmptyTitle => 'リストがありません';

  @override
  String get peopleListsEmptySubtitle => 'リストを作成して人々をグループ化しましょう。';

  @override
  String get peopleListsNewListTitle => '新しいリスト';

  @override
  String get peopleListsRouteTitle => 'ピープルリスト';

  @override
  String get peopleListsListNameLabel => 'リスト名';

  @override
  String get peopleListsListNameHint => '仲の良い友達';

  @override
  String get peopleListsCreateButton => '作成';

  @override
  String get peopleListsAddPeopleTitle => 'ユーザーを追加';

  @override
  String get peopleListsAddPeopleTooltip => 'ユーザーを追加';

  @override
  String get peopleListsAddPeopleSemanticLabel => 'リストにユーザーを追加';

  @override
  String get peopleListsListNotFoundTitle => 'リストが見つかりません';

  @override
  String get peopleListsListNotFoundSubtitle => 'リストが見つかりません。削除された可能性があります。';

  @override
  String get peopleListsListDeletedSubtitle => 'このリストは削除された可能性があります。';

  @override
  String get peopleListsNoPeopleTitle => 'このリストにユーザーはいません';

  @override
  String get peopleListsNoPeopleSubtitle => '始めるにはユーザーを追加してください';

  @override
  String get peopleListsAllMembersHiddenTitle => 'Everyone here is hidden';

  @override
  String get peopleListsAllMembersHiddenSubtitle =>
      'Blocked and muted accounts don\'t show up in lists.';

  @override
  String get peopleListsNoVideosTitle => 'まだ動画がありません';

  @override
  String get peopleListsNoVideosSubtitle => 'リストメンバーの動画がここに表示されます';

  @override
  String get peopleListsFailedToLoadVideos => '動画の読み込みに失敗しました';

  @override
  String get peopleListsVideoNotAvailable => '動画は利用できません';

  @override
  String get peopleListsErrorLoadingVideos => '動画の読み込みエラー';

  @override
  String get peopleListsNoPeopleToAdd => '追加できるユーザーがいません。';

  @override
  String peopleListsAddToListName(String name) {
    return '$nameに追加';
  }

  @override
  String get peopleListsAddPeopleError => 'ユーザーを読み込めませんでした。もう一度お試しください。';

  @override
  String get peopleListsAddPeopleRetry => '再試行';

  @override
  String peopleListsInNLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件のリストに含まれています',
    );
    return '$_temp0';
  }

  @override
  String peopleListsRemoveConfirmTitle(String name) {
    return '$nameを削除しますか？';
  }

  @override
  String get peopleListsRemoveConfirmBody => 'このリストから削除されます。';

  @override
  String get peopleListsRemove => '削除';

  @override
  String peopleListsRemovedFromList(String name) {
    return '$nameをリストから削除しました';
  }

  @override
  String get peopleListsUndo => '元に戻す';

  @override
  String peopleListsProfileLongPressHint(String name) {
    return '$nameのプロフィール。長押しで削除。';
  }

  @override
  String peopleListsViewProfileHint(String name) {
    return '$nameのプロフィールを表示';
  }

  @override
  String get shareMenuEditVideo => '動画を編集';

  @override
  String get shareMenuDeleteVideo => '動画を削除';

  @override
  String shareMenuVideoCount(int count) {
    return '$count本の動画';
  }

  @override
  String get shareMenuDeleteConfirmation =>
      'この動画はDivineから完全に削除されます。他のリレーを使うサードパーティのNostrクライアントには、まだ表示される場合があります。';

  @override
  String get shareMenuCancel => 'キャンセル';

  @override
  String get shareMenuDelete => '削除';

  @override
  String get shareMenuDeleteFailedNotInitialized =>
      '削除の準備がまだだよ。少し待ってからもう一度試してね。';

  @override
  String get shareMenuDeleteFailedNotOwner => '自分の動画だけ削除できるよ。';

  @override
  String get shareMenuDeleteFailedNotAuthenticated => 'もう一度ログインしてから削除してね。';

  @override
  String get shareMenuDeleteFailedCouldNotSign => '削除リクエストに署名できなかったよ。もう一度試してね。';

  @override
  String get shareMenuDeleteFailedRelayRejected =>
      'リレーがこの削除リクエストを受け付けませんでした。少し待ってからもう一度お試しください。';

  @override
  String get shareMenuDeleteFailedAccountRestricted =>
      'Your account is restricted, so this delete request couldn\'t be sent. Contact support for help deleting it.';

  @override
  String get shareMenuDeleteFailedRelayNoResponse =>
      'リレーに接続できませんでした。接続を確認してもう一度お試しください。';

  @override
  String get shareMenuDeletePartiallyConfirmed =>
      '削除しました。すべてのリレーが確認したわけではないので、他のアプリではまだ表示されることがあります。';

  @override
  String get shareMenuDeleteFailedGeneric => 'この動画を削除できなかったよ。もう一度試してね。';

  @override
  String get shareMenuUpdate => '更新';

  @override
  String get shareMenuChangeCover => 'カバーを変更';

  @override
  String get shareMenuVideoUpdated => '動画を更新したよ';

  @override
  String shareMenuVideoUpdatedWithInviteFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件のコラボレーター招待が送信されませんでした。',
      one: '1件のコラボレーター招待が送信されませんでした。',
    );
    return '動画を更新しましたが、$_temp0';
  }

  @override
  String get videoUpdateErrorNotAuthenticated => 'もう一度ログインしてから試してみて。';

  @override
  String get videoUpdateErrorNoPlayableVideo => 'この動画には再生できるソースがないから、編集できない。';

  @override
  String get videoUpdateErrorCouldNotSign => '更新に署名できなかった。もう一回試してみて。';

  @override
  String get videoUpdateErrorPublishRejected =>
      'リレーが更新を受け付けなかった。少ししてからもう一回試してみて。';

  @override
  String get videoUpdateErrorConcurrentEditsOverLimit =>
      'この動画は別のデバイスで変更され、タグまたはコラボレーターが多すぎます。もう一度開いて、いくつか削除してください。';

  @override
  String get videoUpdateErrorGeneric => 'この動画を更新できなかった。もう一回試してみて。';

  @override
  String get shareMenuOriginalVideoUnavailable =>
      'Couldn\'t load the original video. Try again in a moment.';

  @override
  String get shareMenuDeleteVideoQuestion => '動画を削除する?';

  @override
  String get shareMenuDeleteCleanupInProgress => '動画を削除しています…';

  @override
  String get shareMenuDeleteCleanupConfirmed => '動画を削除しました。';

  @override
  String get shareMenuDeleteCleanupDelayed =>
      '動画を削除しました。すべての場所から消えるまで少し時間がかかる場合があります。';

  @override
  String get shareMenuDeleteCleanupFailed =>
      '動画を削除しました。一部のコピーは引き続き利用できる場合があります。';

  @override
  String get authSessionExpired => 'セッションが切れちゃった。もう一回サインインしてね。';

  @override
  String get authAccountRestoreFailed =>
      'このデバイスでそのアカウントのロックを解除できませんでした。もう一度サインインしてください。';

  @override
  String get authSignInFailed => 'サインインがうまくいかなかった。もう一回試してみて。';

  @override
  String get webAuthNotSupportedSecureMode =>
      'セキュアモードではウェブ認証は対応してないよ。安全な鍵管理にはモバイルアプリを使ってね。';

  @override
  String get webAuthEnterBunkerUri => 'bunker URI を入れてね';

  @override
  String get webAuthConnectTitle => 'Divine に接続';

  @override
  String get webAuthChooseMethod => 'Nostr 認証方法を選んでね';

  @override
  String get webAuthBrowserExtension => 'ブラウザ拡張機能';

  @override
  String get webAuthRecommended => 'おすすめ';

  @override
  String get webAuthNsecBunker => 'nsec bunker';

  @override
  String get webAuthConnectRemoteSigner => 'リモート署名に接続';

  @override
  String get webAuthBunkerHint => 'bunker://pubkey?relay=wss://...';

  @override
  String get webAuthPasteFromClipboard => 'クリップボードから貼り付け';

  @override
  String get webAuthConnectToBunker => 'Bunker に接続';

  @override
  String get webAuthNewToNostr => 'Nostr は初めて?';

  @override
  String get webAuthNostrHelp =>
      '一番簡単なのは Alby や nos2x みたいなブラウザ拡張をインストールする方法だよ。安全なリモート署名なら nsec bunker を使ってね。';

  @override
  String get soundsTitle => 'サウンド';

  @override
  String get soundsSearchHint => 'サウンドを検索...';

  @override
  String get soundsSearchResults => '検索結果';

  @override
  String get soundsNoSoundsFound => 'サウンドが見つからない';

  @override
  String get soundsNoSoundsFoundDescription => '別のキーワードで検索してみて';

  @override
  String soundsSearchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'サウンドが$count件見つかった',
      zero: 'サウンドが見つからない',
    );
    return '$_temp0';
  }

  @override
  String get soundsSavedToLibrary => 'サウンドに保存しました';

  @override
  String get soundsAlreadySavedToLibrary => 'すでにサウンドにあります';

  @override
  String get soundsSavedEmptyTitle => '保存されたサウンドはまだありません';

  @override
  String get soundsSavedEmptyDescription => '動画のサウンドを開いて「保存」をタップすると、ここに保存されます。';

  @override
  String get soundsAddSound => 'サウンドを追加';

  @override
  String get soundsAddSoundHint => 'ファイルの読み込みまたは録音';

  @override
  String get soundsAddSharePublicly => '一般に公開';

  @override
  String get soundsAddPromptDescription =>
      '音声ファイルを選ぶか、サウンドを録音してください。マイサウンドに非公開で保存するか、Divine の誰でも使えるように共有できます。';

  @override
  String get soundsRecordAction => 'サウンドを録音';

  @override
  String get soundsRecordAgainAction => 'もう一度録音';

  @override
  String soundsRecordingTitle(String dateTime) {
    return '録音 $dateTime';
  }

  @override
  String get soundsRecordPermissionBody => 'サウンドを録音するにはマイクへのアクセスを許可してください。';

  @override
  String get soundsRecordFailed => '録音できませんでした。もう一度お試しください。';

  @override
  String get soundsShareTitleRequiredHint => '共有するにはサウンドにタイトルを付けてください。';

  @override
  String get soundsShareCoverLabel => 'カバー';

  @override
  String get soundsShareCoverDescription =>
      '任意です。サウンドを選ぶときに、あなたのサウンドの横に表示されます。';

  @override
  String get soundsShareCoverAdd => 'カバーを追加';

  @override
  String get soundsShareCoverReplace => '差し替え';

  @override
  String get soundsShareCoverRemove => 'カバーを削除';

  @override
  String get soundsShareCoverSheetTitle => 'サウンドのカバー';

  @override
  String get soundsImportUnsupportedFormat =>
      'このファイル形式には対応していません。MP3、M4A、AAC、WAV、FLACのファイルを選んでください。';

  @override
  String get soundsImportUnreadable => 'この音声ファイルを読み込めませんでした。';

  @override
  String get soundsAddSilent => 'このサウンドには聞こえる音がないため、追加できません。';

  @override
  String get soundsImportAccountChanged => 'アカウントが切り替わったため、このサウンドは追加されませんでした。';

  @override
  String get soundsRemoveSavedSound => 'サウンドを削除';

  @override
  String get savedSoundSaveAction => '保存';

  @override
  String get savedSoundPausePreviewAction => 'プレビューを一時停止';

  @override
  String get savedSoundResumePreviewAction => 'プレビューを再開';

  @override
  String get savedSoundDetailsSheetTitle => 'サウンドの詳細';

  @override
  String get savedSoundRemoveConfirmTitle => 'このサウンドを削除しますか？';

  @override
  String get savedSoundRemoveConfirmMessage =>
      'ライブラリから消えますが、このサウンドを使っている動画からいつでも保存し直せます。';

  @override
  String get soundsRemovedFromLibrary => 'サウンドから削除しました';

  @override
  String get soundsSaveFailed => 'そのサウンドを保存できませんでした。もう一度お試しください。';

  @override
  String get soundsRemoveFailed => 'そのサウンドを削除できませんでした。もう一度お試しください。';

  @override
  String get soundSyncStatusFailed => 'サウンドを同期できませんでした。もう一度試します。';

  @override
  String get soundSyncStatusLocked => 'この端末では同期済みライブラリのロックを解除できません。';

  @override
  String get profileTitle => 'プロフィール';

  @override
  String get profileMoreOptions => 'その他のオプション';

  @override
  String profileBlockedUser(String name) {
    return '$nameをブロックしたよ';
  }

  @override
  String profileUnblockedUser(String name) {
    return '$nameのブロックを解除したよ';
  }

  @override
  String profileUnfollowedUser(String name) {
    return '$nameのフォローを解除したよ';
  }

  @override
  String get profileVideosLoadFailedTitle => '動画を読み込めませんでした';

  @override
  String get profileVideosLoadFailedOtherTitle => '動画を読み込めませんでした';

  @override
  String get profileVideosLoadFailedSubtitle => '接続を確認してもう一度お試しください。';

  @override
  String get profileVideosLoadFailedRetry => 'もう一度試す';

  @override
  String get profileFeedLoadMoreError => 'これ以上の動画を読み込めませんでした。引っ張って更新してください。';

  @override
  String get notificationsTabAll => 'すべて';

  @override
  String get notificationsTabLikes => 'いいね';

  @override
  String get notificationsTabComments => 'コメント';

  @override
  String get notificationsTabFollows => 'フォロー';

  @override
  String get notificationsTabReposts => 'リポスト';

  @override
  String get notificationsFailedToLoad => '通知の読み込みがうまくいかなかった';

  @override
  String get notificationsRetry => 'もう一回';

  @override
  String get notificationsRefreshError => '更新できませんでした — 既存の通知を表示しています';

  @override
  String get notificationsUnreadPrefix => '未読の通知';

  @override
  String notificationsBadgeUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '未読の通知が$count件',
      one: '未読の通知が1件',
    );
    return '$_temp0';
  }

  @override
  String notificationsViewProfileSemanticLabel(String displayName) {
    return '$displayNameさんのプロフィールを開く';
  }

  @override
  String get notificationsViewProfilesSemanticLabel => 'プロフィールを開く';

  @override
  String notificationsVideoThumbnailFor(String title) {
    return '$titleの動画サムネイル';
  }

  @override
  String get notificationsVideoThumbnail => '動画のサムネイル';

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
  String get notificationsVideoUnavailable => '動画を見れないよ';

  @override
  String get feedFailedToLoadVideos => '動画の読み込みがうまくいかなかった';

  @override
  String get feedRetry => 'もう一回';

  @override
  String get feedNoFollowedUsers => 'まだ誰もフォローしてないよ。\n誰かをフォローすると、ここに動画が出るよ。';

  @override
  String get feedModeForYou => 'おすすめ';

  @override
  String get feedModeNew => '新着';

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
  String get feedModeFollowing => 'フォロー中';

  @override
  String get feedModeClassics => 'クラシック';

  @override
  String feedModeSemanticLabel(String label) {
    return 'フィードモード: $label';
  }

  @override
  String videoAuthorSemanticLabel(String displayName) {
    return '動画の作者: $displayName';
  }

  @override
  String get videoAuthorAvatarSemanticLabel => '作者のアバター';

  @override
  String get userAvatarLabel => 'ユーザーのアバター';

  @override
  String userAvatarNamedLabel(String name) {
    return '$nameのアバター';
  }

  @override
  String get feedFilteredTitle => '表示できる動画がありません';

  @override
  String get feedHiddenCamera =>
      'カメラでの撮影が確認できた動画のみを表示する設定です。これらの動画はカメラで撮影されたか確認できませんでした。';

  @override
  String get feedHiddenHost =>
      'Divine がホストする動画のみを表示する設定です。これらの動画は別の場所でホストされています。';

  @override
  String get feedHiddenShape => '正方形の動画のみを表示する設定です。これらの動画は形が異なります。';

  @override
  String get feedHiddenLabels => 'コンテンツと安全性のフィルターで非表示になった動画があります。';

  @override
  String get feedHiddenBlocked => 'ブロックまたはミュートで非表示になった動画があります。';

  @override
  String get feedHiddenUnavailable =>
      'これらの動画はすでに利用できないか、この端末では再生できません。別のフィードをお試しください。';

  @override
  String get feedReviewSettings => '設定を確認';

  @override
  String get feedForYouEmpty =>
      'おすすめフィードはまだ空です。\n動画を見つけてクリエイターをフォローし、あなた向けに育てましょう。';

  @override
  String get feedFollowingNothingNew =>
      'フォロー中の人の新しい動画はありません。\n気に入ったクリエイターをもっと見つけてフォローしましょう。';

  @override
  String get feedFollowingAllSeen => 'すべて見終わりました。\nフォロー中の人の動画はすべて視聴済みです。';

  @override
  String get feedFollowingShowSeen => 'もう一度見る';

  @override
  String get feedLatestEmpty => '新しい動画はまだありません。\nしばらくしてからもう一度確認してください。';

  @override
  String get feedClassicEmpty => 'クラシック動画はまだありません。\nしばらくしてからもう一度確認してください。';

  @override
  String get feedExploreVideos => '動画を探しに行こう';

  @override
  String get feedLoadingMore => '動画をもっと読み込んでるよ…';

  @override
  String get feedRefreshed => 'フィードを更新しました';

  @override
  String get uploadUploadingVideo => '動画をアップロード中';

  @override
  String get postPublishConfirmationTitle => 'プロフィールに公開したよ';

  @override
  String get postPublishConfirmationView => '表示';

  @override
  String get postPublishConfirmationShare => '共有';

  @override
  String get postPublishConfirmationThumbnailLabel => '公開したばかりの動画のサムネイル';

  @override
  String postPublishCrosspostSuggest(String platforms) {
    return 'このループを$platformsにも送りますか？';
  }

  @override
  String postPublishCrosspostSetUp(String platform) {
    return '一度の投稿で$platformにも届けましょう。';
  }

  @override
  String postPublishCrosspostAutomatic(String platforms) {
    return '$platformsに自動で投稿されます。';
  }

  @override
  String get userSearchNoResults => 'ユーザーが見つからない';

  @override
  String get userPickerFilterByNameHint => '名前で絞り込み...';

  @override
  String get userPickerSearchByNameHint => '名前で検索...';

  @override
  String get userPickerClearSearchSemantics => '検索をクリア';

  @override
  String userPickerAlreadyAddedSemantics(String name) {
    return '$name はすでに追加済みです';
  }

  @override
  String userPickerSelectSemantics(String name) {
    return '$name を選択';
  }

  @override
  String userPickerRemoveSelectionSemantics(String name) {
    return '$nameを削除';
  }

  @override
  String get userPickerEmptyFollowListTitle => 'あなたの仲間は外にいる';

  @override
  String get userPickerEmptyFollowListBody =>
      '気の合う人をフォローしよう。相互フォローになればコラボできます。';

  @override
  String get userPickerGoBack => '戻る';

  @override
  String get userPickerTypeNameToSearch => '検索する名前を入力';

  @override
  String get userPickerUnavailable => 'ユーザー検索は現在利用できません。後でもう一度お試しください。';

  @override
  String get userPickerSearchFailedTryAgain => '検索に失敗しました。もう一度お試しください。';

  @override
  String get forgotPasswordTitle => 'パスワードをリセット';

  @override
  String get forgotPasswordDescription => 'メールアドレスを入れてね。パスワードをリセットするリンクを送るよ。';

  @override
  String get forgotPasswordEmailLabel => 'メールアドレス';

  @override
  String get forgotPasswordCancel => 'キャンセル';

  @override
  String get forgotPasswordSendLink => 'リセットリンクを送る';

  @override
  String get ageVerificationContentWarning => 'コンテンツ警告';

  @override
  String get ageVerificationTitle => '年齢確認';

  @override
  String get ageVerificationAdultDescription =>
      'このコンテンツは成人向け素材が含まれる可能性があるよ。閲覧には18歳以上である必要があるよ。';

  @override
  String get ageVerificationCreationDescription =>
      'カメラでコンテンツを作るには、16歳以上である必要があるよ。';

  @override
  String get ageVerificationAdultQuestion => '18歳以上?';

  @override
  String get ageVerificationCreationQuestion => '16歳以上?';

  @override
  String get ageVerificationNo => 'いいえ';

  @override
  String get ageVerificationYes => 'はい';

  @override
  String get navHome => 'ホーム';

  @override
  String get navExplore => '探索';

  @override
  String get navInbox => '受信箱';

  @override
  String get navProfile => 'プロフィール';

  @override
  String get navProfileLongPressHint => 'バグを報告する';

  @override
  String get navMyProfile => 'マイプロフィール';

  @override
  String get navNotifications => '通知';

  @override
  String get navOpenCamera => 'カメラを開く';

  @override
  String get navExploreClassics => 'クラシック';

  @override
  String get navExploreTrending => 'トレンド';

  @override
  String get navExploreForYou => 'おすすめ';

  @override
  String get navExploreLists => 'リスト';

  @override
  String get routeErrorTitle => 'エラー';

  @override
  String get routeInvalidHashtag => '無効なハッシュタグ';

  @override
  String get routeInvalidConversationId => '無効な会話 ID';

  @override
  String get routeInvalidRequestId => '無効なリクエスト ID';

  @override
  String get routeInvalidListId => '無効なリスト ID';

  @override
  String get routeInvalidUserId => '無効なユーザー ID';

  @override
  String get routeInvalidVideoId => '無効な動画 ID';

  @override
  String get routeInvalidSoundId => '無効なサウンド ID';

  @override
  String get routeInvalidQuestion => '無効な質問リンク';

  @override
  String get routeInvalidCategory => '無効なカテゴリ';

  @override
  String get routeNoVideosToDisplay => '表示する動画がないよ';

  @override
  String get routeGoHome => 'ホームに戻る';

  @override
  String get routeInvalidProfileId => '無効なプロフィール ID';

  @override
  String get routeUnknownPath => 'このページはアプリ内にありません。';

  @override
  String get routeDefaultListName => 'リスト';

  @override
  String get supportTitle => 'サポート';

  @override
  String get supportContactSupport => 'サポートに連絡';

  @override
  String get supportAppealEmailSubject => 'アカウントに関する異議申し立て';

  @override
  String get supportAppealEmailBody =>
      '私のアカウントに関する判断を再検討してください。\n\nユーザー名（任意）\n\n経緯';

  @override
  String get supportContactSupportSubtitle => '会話を始めたり、過去のメッセージを確認するよ';

  @override
  String get supportReportBug => 'バグを報告';

  @override
  String get supportReportBugSubtitle => 'アプリの技術的な問題';

  @override
  String get supportRequestFeature => '機能リクエスト';

  @override
  String get supportRequestFeatureSubtitle => '改善や新機能の提案';

  @override
  String get supportSaveLogs => 'ログを保存';

  @override
  String get supportSaveLogsSubtitle => '手動送信用にログをファイルにエクスポート';

  @override
  String get supportClearLogs => 'ログを消去';

  @override
  String get supportClearLogsSubtitle => '記録したログを消去して、記録をやり直す';

  @override
  String get supportClearLogsConfirmTitle => '記録したログを消去しますか？';

  @override
  String get supportClearLogsConfirmButton => '消去';

  @override
  String get supportLogsCleared => 'ログを消去しました';

  @override
  String get supportFaq => 'よくある質問';

  @override
  String get supportFaqSubtitle => 'よくある質問と回答';

  @override
  String get supportFamily => 'Divine Family';

  @override
  String get supportFamilySubtitle => '保護者とティーンが健全なオンライン習慣を築くために';

  @override
  String get supportKids => 'Divine Kids';

  @override
  String get supportKidsSubtitle => '年齢に応じたアカウントの扱いについて';

  @override
  String get supportProofMode => 'ProofMode';

  @override
  String get supportProofModeSubtitle => '検証と真正性について学ぼう';

  @override
  String get supportLoginRequired => 'サポートに連絡するにはログインしてね';

  @override
  String get supportExportingLogs => 'ログをエクスポート中...';

  @override
  String get supportExportLogsFailed => 'ログのエクスポートがうまくいかなかった';

  @override
  String get supportNoLogsToExport =>
      'ログはまだありません。アプリを起動するたびに記録が始まります。問題を再現してから、アプリを再起動せずにここに戻ってください。';

  @override
  String get supportExportLogsUnconfirmed => 'ログを共有先に渡しました。共有先のアプリを確認してください。';

  @override
  String supportLogsSavedTo(String path) {
    return 'ログを$pathに保存しました';
  }

  @override
  String get supportRevealLogsAction => 'フォルダで表示';

  @override
  String get supportCouldNotOpenMessages => 'サポートメッセージが開けなかった';

  @override
  String get supportChatNotAvailable => 'Support chat not available';

  @override
  String supportCouldNotOpenPage(String pageName) {
    return '$pageNameが開けなかった';
  }

  @override
  String get reportWhyReporting => 'このコンテンツを報告する理由は?';

  @override
  String get reportWhyReportingComment => 'Why are you reporting this comment?';

  @override
  String get reportPolicyNotice =>
      'Divine はコンテンツの報告に24時間以内に対応して、問題のあるコンテンツを削除し、違反ユーザーを排除するよ。';

  @override
  String get reportPrivateNotice =>
      'この報告は非公開で Divine のモデレーションチームに届きます。一般に公開されることはありません。';

  @override
  String get reportIncludeMessageTitle => 'このメッセージを含める';

  @override
  String get reportIncludeMessageDescription =>
      'このメッセージは Divine のモデレーションチームが確認します。非公開のままで、一般に公開されることはありません。';

  @override
  String reportMessageTooLong(String optionTitle) {
    return 'このメッセージは長すぎて含められません。「$optionTitle」のチェックを外して、もう一度お試しください。';
  }

  @override
  String get reportDetailsTooLong => '詳細が長すぎて送信できません。短くして、もう一度お試しください。';

  @override
  String get reportBlockUser => 'このユーザーをブロック';

  @override
  String get reportCancel => 'キャンセル';

  @override
  String get reportSubmit => '報告';

  @override
  String get reportSelectReason => '報告する理由を選んでね';

  @override
  String get reportOtherRequiresDetails => '「その他」を選んだ場合は問題の内容を記入してください';

  @override
  String get reportDetailsRequired => '問題の内容を記入してください';

  @override
  String get reportDetailsOptional => 'Add details (optional)';

  @override
  String get reportDetailsTextOnly => 'テキストのみです。ここには写真やGIFを添付できません。';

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
  String get reportReasonSpam => 'スパムや迷惑なコンテンツ';

  @override
  String get reportReasonSpamSubtitle => '迷惑または繰り返しのコンテンツ';

  @override
  String get reportReasonImpersonation => 'なりすまし';

  @override
  String get reportReasonImpersonationSubtitle => '他の人になりすましている';

  @override
  String get reportReasonHarassment => '嫌がらせ、いじめ、脅迫';

  @override
  String get reportReasonHarassmentSubtitle => '有害で望まない返信やメンション';

  @override
  String get reportReasonViolence => '暴力的・過激なコンテンツ';

  @override
  String get reportReasonViolenceSubtitle => '暴力的、過激、または有害なコンテンツ';

  @override
  String get reportReasonSexualContent => '性的・成人向けコンテンツ';

  @override
  String get reportReasonSexualContentSubtitle => 'ヌード、ポルノ、または露骨なコンテンツ';

  @override
  String get reportReasonCopyright => '著作権侵害';

  @override
  String get reportReasonCopyrightSubtitle => '知的財産の無許可使用';

  @override
  String get reportReasonFalseInfo => '虚偽の情報';

  @override
  String get reportReasonFalseInfoSubtitle => '誤解を招くまたは虚偽の主張';

  @override
  String get reportReasonChildSafety => '子どもの安全に関する違反';

  @override
  String get reportReasonChildSafetySubtitle => '未成年の安全に関する一般的な懸念';

  @override
  String get reportReasonCsam => '児童性的虐待';

  @override
  String get reportReasonCsamSubtitle => '未成年者への性的虐待を描写したコンテンツ';

  @override
  String get reportReasonUnderageUser => 'ユーザーが16歳未満に見える';

  @override
  String get reportReasonUnderageUserSubtitle => 'アカウント所有者が未成年に見える';

  @override
  String get reportReasonAiGenerated => 'AI 生成コンテンツ';

  @override
  String get reportReasonAiGeneratedSubtitle => 'AI生成と疑われるコンテンツ';

  @override
  String get reportReasonOther => 'その他のポリシー違反';

  @override
  String get reportReasonOtherSubtitle => '上記に記載されていない違反';

  @override
  String get reportFailed => 'コンテンツの報告がうまくいかなかった。もう一回試してみて。';

  @override
  String get reportReceivedTitle => '報告を保存したよ';

  @override
  String get reportReceivedThankYou => 'Divine を安全に保つために協力してくれてありがとう。';

  @override
  String get reportReceivedReviewNotice =>
      'ネットにつながったら自動で送信するよ。 チームが報告を確認して、適切に対応するね。ダイレクトメッセージでアップデートが届くかも。';

  @override
  String get reportContactModeration => 'モデレーションチームにメッセージを送る';

  @override
  String get reportLearnMoreAt => '詳しくはこちら';

  @override
  String get reportSafetyUrl => 'divine.video/safety';

  @override
  String get reportClose => '閉じる';

  @override
  String listVideoCount(int count) {
    return '$count本の動画';
  }

  @override
  String listByAuthor(String name) {
    return '作成者: $name';
  }

  @override
  String get listDone => '完了';

  @override
  String get listErrorLoading => 'リストの読み込みに失敗';

  @override
  String get listCreateNewList => '新しいリストを作る';

  @override
  String get listTypeSheetTitle => '新しいリスト';

  @override
  String get listTypeVideoList => '動画リスト';

  @override
  String get listTypePeopleList => '人リスト';

  @override
  String get listNewPeopleList => '新しい人リスト';

  @override
  String get listNameLabel => 'リスト名';

  @override
  String get listDescriptionLabel => '説明 (任意)';

  @override
  String get listPrivateListSubtitle => '動画は非公開のまま。名前、説明、タグ、カバーは表示されたままです。';

  @override
  String get listVisibilityPublic => '公開';

  @override
  String get listVisibilityPrivate => '非公開';

  @override
  String get profileListsEmpty => 'まだリストがないよ。まとめておきたいループでひとつ作ってみて。';

  @override
  String get seriesCoverLabel => 'カバー';

  @override
  String get seriesCoverPickerTitle => 'カバーを選択';

  @override
  String get seriesEditInfoAction => 'シリーズ情報を編集';

  @override
  String get seriesNameLabel => 'シリーズ名';

  @override
  String get seriesMakePublicSubtitle => '他の人もこのシリーズを見られます';

  @override
  String get seriesSaveVideoAction => '1本の動画として保存';

  @override
  String get seriesSaveVideoBody => 'すべてのエピソードを続けて、1本の動画にまとめます。';

  @override
  String seriesSaveVideoMissingEpisodes(String available, String total) {
    return '現在利用できるエピソードは$total話中$available話です。残りは動画に含まれません。';
  }

  @override
  String seriesSaveVideoDownloading(String done, String total) {
    return 'エピソードをダウンロード中：$done/$total';
  }

  @override
  String get seriesSaveVideoJoining => 'エピソードをつなげています';

  @override
  String get seriesSaveVideoKeepOpen => '完了するまでDivineを開いたままにしてください。';

  @override
  String get seriesSaveVideoDownloadFailed =>
      '一部のエピソードをダウンロードできませんでした。接続を確認して、もう一度お試しください。';

  @override
  String get seriesSaveVideoFailed => 'シリーズを1本の動画として保存できませんでした。もう一度お試しください。';

  @override
  String get seriesEditVideoAction => '保存する前に編集';

  @override
  String get seriesEditVideoPreparing => 'エピソードを準備しています';

  @override
  String get seriesEditVideoFailed => 'シリーズをエディタで開けませんでした。もう一度お試しください。';

  @override
  String get seriesDeleteAction => 'シリーズを削除';

  @override
  String get seriesDeleteConfirmTitle => 'シリーズを削除する?';

  @override
  String get seriesDeleteConfirmBody => 'シリーズをリレーから削除するよ。シリーズ内の動画は削除されないよ。';

  @override
  String get seriesDeleteFailed => 'シリーズを削除できなかったよ';

  @override
  String get seriesPrivateDropsCoverSubtitle =>
      '保存すると、選んだカバーが外れます。エピソード一覧は自分だけに表示されます。名前、説明、タグは表示されたままです。';

  @override
  String get seriesMakePrivateDropsCoverWarning =>
      '保存すると、選んだカバーが外れます。エピソード一覧は暗号化され、自分だけが見られるようになります。名前、説明、タグは表示されたままで、すでに共有したコピーは残ることがあります。';

  @override
  String get seriesEditTitle => 'シリーズを編集';

  @override
  String get listEditTitle => 'リストを編集';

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
  String get listShareButton => 'シェア';

  @override
  String get listManageButton => '管理';

  @override
  String get peopleListsManagePeopleButton => 'ユーザーを管理';

  @override
  String get listShareFailed => 'リストを共有できなかった。もう一度試してね。';

  @override
  String get listSave => '保存';

  @override
  String get listContinue => '続ける';

  @override
  String get listPrivateFull =>
      'This private list is full. Remove something to add more.';

  @override
  String get listUpdateFailed => 'リストを更新できなかった。もう一度試してね。';

  @override
  String get listMakePrivateTitle => 'このリストを非公開にする？';

  @override
  String get listMakePrivateWarning =>
      '動画は暗号化されて、見られるのはあなただけになるよ。名前、説明、タグ、カバーは見えたままで、すでに共有したコピーは残ることがあるよ。';

  @override
  String get listMakePublicTitle => 'このリストを公開する？';

  @override
  String get listMakePublicWarning => 'リンクを知っている人なら誰でも、このリストと動画を見られるよ。';

  @override
  String listShareSubject(String name) {
    return 'Divineの$name';
  }

  @override
  String get listCreate => '作成';

  @override
  String get listCreateFailed => 'リストの作成がうまくいかなかった';

  @override
  String get keyManagementTitle => 'Nostr 鍵';

  @override
  String get keyManagementWhatAreKeys => 'Nostr 鍵って何?';

  @override
  String get keyManagementExplanation =>
      'あなたの Nostr ID は暗号鍵のペアだよ:\n\n• 公開鍵 (npub) はユーザー名みたいなもの - 自由に共有してOK\n• 秘密鍵 (nsec) はパスワードみたいなもの - 秘密にしておいて！\n\nnsec があれば、どの Nostr アプリでもあなたのアカウントにアクセスできるよ。';

  @override
  String get keyManagementImportTitle => '既存の鍵をインポート';

  @override
  String get keyManagementImportSubtitle =>
      'もう Nostr アカウントを持ってる? 秘密鍵 (nsec) を貼り付けてここからアクセスしてね。';

  @override
  String get keyManagementImportButton => '鍵をインポート';

  @override
  String get keyManagementImportWarning => '現在の鍵が置き換えられるよ！';

  @override
  String get keyManagementBackupTitle => '鍵をバックアップ';

  @override
  String get keyManagementBackupSubtitle =>
      '秘密鍵 (nsec) を保存して、他の Nostr アプリでもこのアカウントを使えるようにしよう。';

  @override
  String get keyManagementCopyNsec => '秘密鍵 (nsec) をコピー';

  @override
  String get keyManagementNeverShare => 'nsec は誰にも共有しないで！';

  @override
  String get keyManagementKeycastRemoteSigning =>
      '鍵はこの端末ではなく、Divine のログインサービスに保管されています。パスワードを確認すれば取得できます。';

  @override
  String get keyManagementKeycastPasswordPrompt =>
      '鍵は Divine のログインサービスが保管しています。アカウントのパスワードを入力すれば取得します。';

  @override
  String get keyManagementKeycastCopyKey => '鍵をコピー';

  @override
  String get keyManagementKeycastCopyBlocked =>
      '端末がコピーをブロックしたため、鍵はクリップボードに届きませんでした。';

  @override
  String get keyManagementKeycastWrongPassword => 'パスワードが一致しません。もう一度お試しください。';

  @override
  String get keyManagementKeycastTooManyAttempts =>
      '試行が多すぎるよ。これを閉じて最初からやり直してね。';

  @override
  String get keyManagementKeycastRateLimited =>
      '鍵の取得リクエストが多すぎるよ。数分待ってからもう一度試してね。';

  @override
  String get keyManagementKeycastSignInAgain =>
      'セッションの有効期限が切れました。鍵をコピーするには再度サインインしてください。';

  @override
  String get keyManagementKeycastEmailUnverified =>
      '鍵をコピーする前にメールアドレスを確認してください。';

  @override
  String get keyManagementKeycastDenied =>
      'このアカウントの鍵は Divine が管理しているため、ここではコピーできません。';

  @override
  String get keyManagementKeycastNoKey => 'このアカウントに登録されている鍵はありません。';

  @override
  String get keyManagementKeycastGenericFailure =>
      'ログインサービスに接続できなかった。もう一回試してみて。';

  @override
  String get keyManagementRestrictedTitle => '鍵は Divine が管理しています';

  @override
  String get keyManagementRestrictedBody =>
      'アカウントを安全に保つため、鍵のバックアップと別の鍵のインポートはここでは利用できません。';

  @override
  String get keyManagementPasteKey => '秘密鍵を貼り付けてね';

  @override
  String get keyManagementInvalidFormat => '鍵の形式が正しくないよ。「nsec1」で始める必要があるよ';

  @override
  String get keyManagementConfirmImportTitle => 'この鍵をインポートする?';

  @override
  String get keyManagementConfirmImportBody =>
      '現在のアイデンティティがインポートした鍵に置き換わるよ。\n\n先にバックアップしておかないと、現在の鍵がなくなっちゃうよ。';

  @override
  String get keyManagementImportConfirm => 'インポート';

  @override
  String get keyManagementImportSuccess => '鍵をインポートしたよ！';

  @override
  String get keyManagementImportFailed => '鍵のインポートがうまくいかなかった。もう一回試してみて。';

  @override
  String get keyManagementExportSuccess => '秘密鍵をコピーしたよ！\n\n安全な場所に保管してね。';

  @override
  String get keyManagementExportFailed => '鍵のエクスポートがうまくいかなかった。もう一回試してみて。';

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
  String get keyManagementYourPublicKeyLabel => 'あなたの公開鍵 (npub)';

  @override
  String get keyManagementCopyPublicKeyTooltip => '公開鍵をコピー';

  @override
  String get keyManagementPublicKeyCopied => '公開鍵をコピーしたよ';

  @override
  String get saveOriginalSavedToCameraRoll => 'カメラロールに保存したよ';

  @override
  String get saveOriginalShare => '共有';

  @override
  String get saveOriginalDone => '完了';

  @override
  String get saveOriginalPhotosAccessNeeded => '写真へのアクセスが必要';

  @override
  String get saveOriginalPhotosAccessMessage => '動画を保存するには、設定で写真へのアクセスを許可してね。';

  @override
  String get saveOriginalOpenSettings => '設定を開く';

  @override
  String get saveOriginalNotNow => '今はいい';

  @override
  String get saveOriginalDownloadFailed => 'ダウンロードがうまくいかなかった';

  @override
  String get saveOriginalDismiss => '閉じる';

  @override
  String get saveOriginalDownloadingVideo => '動画をダウンロード中';

  @override
  String get saveOriginalSavingToCameraRoll => 'カメラロールに保存中';

  @override
  String get saveOriginalFetchingVideo => 'ネットワークから動画を取ってるよ...';

  @override
  String get saveOriginalSavingVideo => 'オリジナル動画をカメラロールに保存してるよ...';

  @override
  String get soundTitle => 'サウンド';

  @override
  String get soundOriginalSound => 'オリジナルサウンド';

  @override
  String get soundSourceVideo => '元動画';

  @override
  String get soundNoVideosYet => '動画はまだないよ';

  @override
  String get soundBeFirstToUse => 'このサウンドを最初に使おう！';

  @override
  String get soundFailedToLoadVideos => '動画の読み込みがうまくいかなかった';

  @override
  String get soundRetry => 'もう一回';

  @override
  String get soundVideosUnavailable => '動画を見れないよ';

  @override
  String get soundCouldNotLoadDetails => '動画の詳細を読み込めなかった';

  @override
  String get soundPreview => 'プレビュー';

  @override
  String get soundStop => '停止';

  @override
  String get soundUseSound => 'サウンドを使う';

  @override
  String get soundNoVideoCount => '動画はまだないよ';

  @override
  String get soundOneVideo => '1本の動画';

  @override
  String soundVideoCount(int count) {
    return '$count本の動画';
  }

  @override
  String get soundUnableToPreview => 'サウンドをプレビューできない - 音声がないよ';

  @override
  String get soundPreviewFailed => 'プレビューの再生がうまくいかなかった。もう一回試してみて。';

  @override
  String get soundViewSource => '元動画を見る';

  @override
  String get soundCreditEdited => '編集済み';

  @override
  String get soundCloseTooltip => '閉じる';

  @override
  String get legalTitle => '法的情報';

  @override
  String get legalTermsOfService => '利用規約';

  @override
  String get legalTermsOfServiceSubtitle => 'ご利用条件';

  @override
  String get legalPrivacyPolicy => 'プライバシーポリシー';

  @override
  String get legalPrivacyPolicySubtitle => 'データの取り扱いについて';

  @override
  String get legalSafetyStandards => '安全基準';

  @override
  String get legalSafetyStandardsSubtitle => 'コミュニティガイドラインと安全について';

  @override
  String get legalDmca => 'DMCA';

  @override
  String get legalDmcaSubtitle => '著作権とテイクダウンポリシー';

  @override
  String get legalOpenSourceLicenses => 'オープンソースライセンス';

  @override
  String get legalOpenSourceLicensesSubtitle => 'サードパーティパッケージのクレジット';

  @override
  String get legalAppName => 'Divine';

  @override
  String legalCouldNotOpenPage(String pageName) {
    return '$pageNameが開けなかった';
  }

  @override
  String get categoryAction => 'アクション';

  @override
  String get categoryAdventure => 'アドベンチャー';

  @override
  String get categoryAnimals => '動物';

  @override
  String get categoryAnimation => 'アニメ';

  @override
  String get categoryArchitecture => '建築';

  @override
  String get categoryArt => 'アート';

  @override
  String get categoryAutomotive => '自動車';

  @override
  String get categoryAwardShow => '授賞式';

  @override
  String get categoryAwards => 'アワード';

  @override
  String get categoryBaseball => '野球';

  @override
  String get categoryBasketball => 'バスケ';

  @override
  String get categoryBeauty => '美容';

  @override
  String get categoryBeverage => '飲み物';

  @override
  String get categoryCars => '車';

  @override
  String get categoryCelebration => 'お祝い';

  @override
  String get categoryCelebrities => 'セレブ';

  @override
  String get categoryCelebrity => 'セレブ';

  @override
  String get categoryCityscape => '街並み';

  @override
  String get categoryComedy => 'コメディ';

  @override
  String get categoryConcert => 'コンサート';

  @override
  String get categoryCooking => '料理';

  @override
  String get categoryCostume => 'コスチューム';

  @override
  String get categoryCrafts => 'クラフト';

  @override
  String get categoryCrime => '犯罪';

  @override
  String get categoryCulture => '文化';

  @override
  String get categoryDance => 'ダンス';

  @override
  String get categoryDiy => 'DIY';

  @override
  String get categoryDrama => 'ドラマ';

  @override
  String get categoryEducation => '教育';

  @override
  String get categoryEmotional => '感動';

  @override
  String get categoryEmotions => '感情';

  @override
  String get categoryEntertainment => 'エンタメ';

  @override
  String get categoryEvent => 'イベント';

  @override
  String get categoryFamily => '家族';

  @override
  String get categoryFans => 'ファン';

  @override
  String get categoryFantasy => 'ファンタジー';

  @override
  String get categoryFashion => 'ファッション';

  @override
  String get categoryFestival => 'フェス';

  @override
  String get categoryFilm => '映画';

  @override
  String get categoryFitness => 'フィットネス';

  @override
  String get categoryFood => '料理';

  @override
  String get categoryFootball => 'フットボール';

  @override
  String get categoryFurniture => '家具';

  @override
  String get categoryGaming => 'ゲーム';

  @override
  String get categoryGolf => 'ゴルフ';

  @override
  String get categoryGrooming => '身だしなみ';

  @override
  String get categoryGuitar => 'ギター';

  @override
  String get categoryHalloween => 'ハロウィン';

  @override
  String get categoryHealth => '健康';

  @override
  String get categoryHockey => 'ホッケー';

  @override
  String get categoryHoliday => '休日';

  @override
  String get categoryHome => 'ホーム';

  @override
  String get categoryHomeImprovement => 'DIYリフォーム';

  @override
  String get categoryHorror => 'ホラー';

  @override
  String get categoryHospital => '病院';

  @override
  String get categoryHumor => 'ユーモア';

  @override
  String get categoryInteriorDesign => 'インテリア';

  @override
  String get categoryInterview => 'インタビュー';

  @override
  String get categoryKids => 'キッズ';

  @override
  String get categoryLifestyle => 'ライフスタイル';

  @override
  String get categoryMagic => 'マジック';

  @override
  String get categoryMakeup => 'メイク';

  @override
  String get categoryMedical => '医療';

  @override
  String get categoryMusic => '音楽';

  @override
  String get categoryMystery => 'ミステリー';

  @override
  String get categoryNature => '自然';

  @override
  String get categoryNews => 'ニュース';

  @override
  String get categoryOutdoor => 'アウトドア';

  @override
  String get categoryParty => 'パーティー';

  @override
  String get categoryPeople => '人物';

  @override
  String get categoryPerformance => 'パフォーマンス';

  @override
  String get categoryPets => 'ペット';

  @override
  String get categoryPolitics => '政治';

  @override
  String get categoryPrank => 'ドッキリ';

  @override
  String get categoryPranks => 'ドッキリ';

  @override
  String get categoryRealityShow => 'リアリティ番組';

  @override
  String get categoryRelationship => '関係';

  @override
  String get categoryRelationships => '人間関係';

  @override
  String get categoryRomance => 'ロマンス';

  @override
  String get categorySchool => '学校';

  @override
  String get categoryScienceFiction => 'SF';

  @override
  String get categorySelfie => '自撮り';

  @override
  String get categoryShopping => 'ショッピング';

  @override
  String get categorySkateboarding => 'スケボー';

  @override
  String get categorySkincare => 'スキンケア';

  @override
  String get categorySoccer => 'サッカー';

  @override
  String get categorySocialGathering => '集まり';

  @override
  String get categorySocialMedia => 'SNS';

  @override
  String get categorySports => 'スポーツ';

  @override
  String get categoryTalkShow => 'トークショー';

  @override
  String get categoryTech => 'テック';

  @override
  String get categoryTechnology => 'テクノロジー';

  @override
  String get categoryTelevision => 'テレビ';

  @override
  String get categoryToys => 'おもちゃ';

  @override
  String get categoryTransportation => '交通';

  @override
  String get categoryTravel => '旅行';

  @override
  String get categoryUrban => '都市';

  @override
  String get categoryViolence => '暴力';

  @override
  String get categoryVlog => 'ブイログ';

  @override
  String get categoryVlogging => 'ブイログ';

  @override
  String get categoryWrestling => 'プロレス';

  @override
  String get profileSetupUploadStaged => 'アップロードしたよ — 適用するには「保存」をタップしてね';

  @override
  String inboxBlockedUser(String displayName) {
    return '$displayNameをブロックしたよ';
  }

  @override
  String inboxUnblockedUser(String displayName) {
    return '$displayNameのブロックを解除したよ';
  }

  @override
  String get inboxRemovedConversation => '会話を削除したよ';

  @override
  String get inboxRestorePausedTitle => '一部のチャットの復元が終わっていないよ';

  @override
  String get conversationRestorePausedTitle => 'このチャットの復元が終わっていないよ';

  @override
  String get inboxRestoreRetryAction => '再試行';

  @override
  String get inboxRestoringMessages => 'メッセージを復元中…';

  @override
  String get inboxEmptyTitle => 'まだメッセージはないよ';

  @override
  String get inboxEmptySubtitle => 'この+ボタン、噛まないよ。';

  @override
  String get inboxLoadErrorTitle => 'メッセージを読み込めませんでした';

  @override
  String get inboxLoadErrorSubtitle => '接続を確認してもう一度お試しください。';

  @override
  String get inboxFilterAll => 'すべて';

  @override
  String get inboxFilterUnread => '未読';

  @override
  String get dmBlockedThreadTitle => 'このアカウントをブロックしました';

  @override
  String get dmBlockedThreadBody =>
      'メッセージはここに残るので、読んだりスクリーンショットを撮ったりできます。返信するにはブロックを解除してください。';

  @override
  String dmBlockedGroupMemberTitle(String name) {
    return '$nameをブロックしました';
  }

  @override
  String dmBlockedGroupMembersTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'このグループで$count人をブロックしました',
    );
    return '$_temp0';
  }

  @override
  String get dmBlockedGroupThreadBody =>
      'メッセージはここに残るので、読んだりスクリーンショットを撮ったりできます。返信するには、プロフィールからブロックを解除してください。';

  @override
  String dmBlockedGroupMembersBannerBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ブロックした人のメッセージは、ここでは非表示になります。あなたが送るメッセージは、ブロックした人にも引き続き表示されます。',
    );
    return '$_temp0';
  }

  @override
  String dmStartChatWithoutBlockedAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ブロックした人を除いて新しいチャットを開始',
    );
    return '$_temp0';
  }

  @override
  String get dmHiddenMessageLabel => '非表示のメッセージ';

  @override
  String get dmHiddenMessageShowAction => '表示';

  @override
  String get dmUnresolvedThreadTitle => 'この会話を読み込めませんでした';

  @override
  String get dmUnresolvedThreadBody => '戻ってもう一度開いてください。読み込みが終わったら返信できます。';

  @override
  String get inboxFilterBlocked => 'ブロック済み';

  @override
  String get inboxBlockedEmptyTitle => 'ブロックしたチャットはありません';

  @override
  String get inboxBlockedEmptySubtitle => 'ブロックしたアカウントがここに表示されます。';

  @override
  String get inboxBlockedNoMessages => 'メッセージなし';

  @override
  String get inboxUnreadEmptyTitle => 'すべて既読です';

  @override
  String get inboxUnreadEmptySubtitle => '未読メッセージはありません。';

  @override
  String get inboxSearchHint => 'メッセージを検索';

  @override
  String get inboxSupportRowTitle => 'Divine モデレーション';

  @override
  String get inboxSupportRowSubtitle => '不具合、モデレーション、アカウントのこと — お聞きします。';

  @override
  String get inboxSearchEmptyTitle => '一致なし';

  @override
  String get inboxSearchEmptySubtitle => '別の名前や言葉で試してください。';

  @override
  String inboxActionReport(String displayName) {
    return '$displayNameを報告';
  }

  @override
  String inboxActionBlock(String displayName) {
    return '$displayNameをブロック';
  }

  @override
  String inboxActionUnblock(String displayName) {
    return '$displayNameのブロックを解除';
  }

  @override
  String get inboxActionRemove => '会話を削除';

  @override
  String get inboxRemoveConfirmTitle => '会話を削除する？';

  @override
  String inboxRemoveConfirmBody(String displayName) {
    return '$displayNameとの会話が受信トレイから削除されます。相手からまたメッセージが届くと、新しい会話が始まります。';
  }

  @override
  String get inboxRemoveConfirmConfirm => '削除';

  @override
  String get inboxCollabInviteCardTitle => 'コラボ招待';

  @override
  String get inboxCollabInviteCardUntitledVideo => '無題の動画';

  @override
  String get clickableTextViewVideoLink => '動画を見る';

  @override
  String get messageExternalLinkDialogTitle => '外部リンクを開きますか？';

  @override
  String messageExternalLinkDialogBody(String url) {
    return 'このリンクは外部サイトに移動します。安全ではない可能性があります:\n\n$url';
  }

  @override
  String get messageExternalLinkDialogOpen => '開く';

  @override
  String get inboxCollabInviteCoPostButton => '共同投稿';

  @override
  String get inboxCollabInviteNotMineButton => '自分のものではない';

  @override
  String get inboxCollabInvitePreviewTitle => '共同投稿の招待';

  @override
  String inboxCollabInvitePreviewTitleFrom(String displayName) {
    return '$displayNameからの共同投稿の招待';
  }

  @override
  String get inboxCollabInviteTimelineConsequence =>
      '共同投稿すると、この動画がコラボレーションとしてあなたのタイムラインに追加されます。';

  @override
  String get inboxCollabInviteAcceptedStatus => '承認済み';

  @override
  String get inboxCollabInviteIgnoredStatus => '無視済み';

  @override
  String get inboxCollabInviteAcceptError => '承認できなかったよ。もう一度試してね。';

  @override
  String get inboxCollabInviteSentStatus => '招待を送ったよ';

  @override
  String get inboxSharedVideoPreview => '動画をシェアしました';

  @override
  String get inboxFileMessageFile => 'ファイル';

  @override
  String get inboxFileMessagePhoto => '写真';

  @override
  String get inboxFileMessageUnopenable => 'Divineではまだ開けません。';

  @override
  String get inboxFilePreviewFile => 'ファイルを送信しました';

  @override
  String get inboxFilePreviewPhoto => '写真を送信しました';

  @override
  String get inboxFilePreviewVideo => '動画を送信しました';

  @override
  String get inboxFilePreviewAudio => '音声メッセージを送信しました';

  @override
  String get inboxVoiceMessageLabel => '音声メッセージ';

  @override
  String get inboxVoiceMessagePlay => '音声メッセージを再生';

  @override
  String get inboxVoiceMessagePause => '音声メッセージを一時停止';

  @override
  String get inboxVoiceMessageLoading => '音声メッセージを読み込み中';

  @override
  String get inboxVoiceMessagePosition => '音声メッセージの再生位置';

  @override
  String inboxVoiceMessagePositionValue(String position, String duration) {
    return '$position / $duration';
  }

  @override
  String get inboxVoiceMessageFailed =>
      '音声メッセージを読み込めませんでした。再生をタップしてもう一度お試しください。';

  @override
  String get inboxVoiceMessageGone => 'この音声メッセージはもう利用できません。';

  @override
  String get inboxVoiceMessageUnplayable => 'この音声メッセージはここでは再生できません。';

  @override
  String get inboxConversationCollabInvitePreview => 'コラボ招待';

  @override
  String inboxConversationPreviewSenderPrefix(String sender) {
    return '$sender: ';
  }

  @override
  String collaboratorInviteDmBody(String title, String url) {
    return '$titleのコラボに招待されたよ：$url\n\nOpen Divine to review and accept.';
  }

  @override
  String collaboratorInviteDmBodyUntitled(String url) {
    return '動画のコラボに招待されたよ：$url\n\nOpen Divine to review and accept.';
  }

  @override
  String videoPublishCollaboratorInviteWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'コラボの招待が$count件送信されなかったよ。',
      one: 'コラボの招待が1件送信されなかったよ。',
    );
    return '動画を投稿したよ。でも$_temp0';
  }

  @override
  String get dmSendNoRecipientMessage => 'この会話の相手がわかりませんでした。受信トレイから開き直してください。';

  @override
  String get dmSendBlockedMessage => 'メッセージを送れるのは公式 Divine アカウントのみです';

  @override
  String get dmSendBlockedRetiredMessage =>
      'このスレッドは誰も読んでいません。Divine Moderation にメッセージを送ってください。';

  @override
  String get dmDeleteRefusedMessage => '全員から削除できませんでした。';

  @override
  String get dmDeleteRefusedDetails => '一部の人には、このメッセージがまだ表示されている可能性があります。';

  @override
  String get dmRetiredThreadClosedTitle => 'このスレッドは終了しました。';

  @override
  String get dmFormerModerationAccountName => '以前のモデレーションアカウント';

  @override
  String get dmNoteToSelfName => '自分';

  @override
  String get messageRequestModerationNoticeCannotBeRemoved =>
      'このDivine Moderationのお知らせは削除できません。';

  @override
  String get dmRetiredThreadClosedBody =>
      'Divine Moderation は新しいアカウントに移りました。こちらはもう誰も読んでいません。';

  @override
  String get dmRetiredThreadOpenSupport => 'Divine Moderation にメッセージを送る';

  @override
  String get dmSendTooLongMessage =>
      'That message is too long to send. Shorten it and try again.';

  @override
  String get dmSendFailedMessage => 'メッセージを送信できなかった';

  @override
  String get dmResendFailedMessage => 'まだ送信できなかった';

  @override
  String get dmSendFailedSubtitle => '今すぐ再送するか、送信を中止してね。';

  @override
  String get dmSendFailedRetry => 'もう一回';

  @override
  String get dmSendPartialMessage => '送信したけど、ほかのデバイスには同期できなかった';

  @override
  String get dmConversationLoadError => 'メッセージを読み込めなかった';

  @override
  String get dmConversationTyping => '入力中…';

  @override
  String get dmMessageInputHint => '何か書いてみましょう…';

  @override
  String get dmMessageBubbleSentHint => '送信したメッセージ';

  @override
  String get dmMessageBubbleReceivedHint => '受信したメッセージ';

  @override
  String get dmMessageBubbleLongPressHint => 'メッセージの操作';

  @override
  String get dmMessageBubbleFailedTapHint => 'このメッセージを再送信または削除';

  @override
  String get dmMessageActionCopyText => 'テキストをコピー';

  @override
  String get dmMessageActionCopyVideoUrl => '動画のURLをコピー';

  @override
  String get dmMessageActionDeleteForEveryone => '全員から削除';

  @override
  String get dmMessageActionReport => '報告';

  @override
  String get dmMessageActionRetrySend => '再送信';

  @override
  String get dmMessageActionCancelSend => '送信を中止';

  @override
  String get dmReactionAddCustomA11yLabel => 'カスタム絵文字リアクションを追加';

  @override
  String dmReelReplyComposerHint(String name) {
    return '$nameさんにメッセージ…';
  }

  @override
  String get dmReelReplyComposerHintSelf => '自分に返信…';

  @override
  String get dmReelReplyComposerSemanticLabel => 'このリールに返信';

  @override
  String dmQuestionAnswerReceivedLabel(String question) {
    return 'あなたの質問への回答: $question';
  }

  @override
  String dmQuestionAnswerSentLabel(String question) {
    return '回答した質問: $question';
  }

  @override
  String get dmQuestionAnswerWithVideo => '動画で回答';

  @override
  String get dmReelReplyViewChat => 'チャットを見る';

  @override
  String get dmReelReplySentAnnouncement => '返信を送信しました';

  @override
  String dmReelReactionSentAnnouncement(String emoji) {
    return '$emojiでリアクションしました';
  }

  @override
  String get dmReelReplyFailed => '送信できませんでした';

  @override
  String get dmReelReplyUnverified => '送信を確認できませんでした';

  @override
  String dmReactionChipOwnA11yLabel(String emoji) {
    return 'あなたのリアクション: $emoji';
  }

  @override
  String dmReactionChipOtherA11yLabel(String name, String emoji) {
    return '$name が $emoji でリアクションしました';
  }

  @override
  String dmReactionChipPendingA11yLabel(String emoji) {
    return 'リアクションを送信中: $emoji';
  }

  @override
  String dmReactionChipUnconfirmedA11yLabel(String emoji) {
    return '$emoji のリアクションを送信できませんでした。ダブルタップで再試行';
  }

  @override
  String get dmReactionChipRetryAnnouncement => 'リアクションを再試行中';

  @override
  String dmReactionRemovalRefusedA11yLabel(String emoji) {
    return 'Couldn\'t remove your $emoji reaction. Double tap to try again';
  }

  @override
  String get dmReactionRemovalRefusedTitle => 'Couldn\'t remove your reaction.';

  @override
  String get dmReactionAddBlockedByRemoval =>
      '別のリアクションを追加する前に、前のリアクションの削除を完了してください。';

  @override
  String get dmReactionRemovalRefusedDetails =>
      'Some people may still be able to see this reaction.';

  @override
  String get dmReactionsSheetTitle => 'リアクション';

  @override
  String get dmReactionsViewA11yLabel => 'リアクションした人を見る';

  @override
  String get dmReactionRemoveAction => '削除';

  @override
  String get dmReactionRetryAction => '再試行';

  @override
  String get dmFormatBold => '太字';

  @override
  String get dmFormatItalic => '斜体';

  @override
  String get dmFormatStrikethrough => '取り消し線';

  @override
  String get dmFormatCode => 'コード';

  @override
  String get dmStatusFailed => '送信できなかった';

  @override
  String get dmStatusNotSentToEveryone => '全員には送信されていません';

  @override
  String get dmStatusNotSent => '送信されていません';

  @override
  String get inboxConversationActionsSheetLabel => '会話の操作';

  @override
  String inboxConversationTileLabel(String displayName) {
    return '$displayNameとの会話';
  }

  @override
  String inboxConversationTileLabelUnread(String displayName) {
    return '未読、$displayNameとの会話';
  }

  @override
  String get inboxConversationTileLongPressHint => '会話の操作を表示';

  @override
  String get exploreSearchHint => '検索...';

  @override
  String categoryVideoCount(int countValue, String count) {
    return '$count本の動画';
  }

  @override
  String get discoverListsFailedToUpdateSubscription =>
      'サブスクリプションの更新がうまくいかなかった。もう一回試してみて。';

  @override
  String get curatedListEmptyTitle => 'このリストには動画がないよ';

  @override
  String get curatedListEmptySubtitle => '動画を追加してみよう';

  @override
  String get curatedListLoadingVideos => '動画を読み込み中...';

  @override
  String get curatedListFailedToLoad => 'リストの読み込みに失敗';

  @override
  String get curatedListVideoNotAvailable => '動画は利用できないよ';

  @override
  String get curatedListActionsTooltip => 'リストの操作';

  @override
  String get curatedListDeleteConfirmTitle => 'リストを削除する?';

  @override
  String get curatedListDeleteConfirmBody => 'リストをリレーから削除するよ。リスト内の動画は削除されないよ。';

  @override
  String get curatedListDeletedSnack => 'リストを削除したよ';

  @override
  String get curatedListDeleteFailed => 'リストを削除できなかったよ';

  @override
  String get peopleListsActionsTooltip => 'リストの操作';

  @override
  String get listDeleteAction => 'リストを削除';

  @override
  String get listReportAction => 'Report list';

  @override
  String get peopleListsDeleteConfirmTitle => 'リストを削除する?';

  @override
  String get peopleListsDeleteConfirmBody =>
      'リストを全員から削除するよ。リストの人たちのフォローは解除されないよ。';

  @override
  String get peopleListsDeleteFailed => 'リストを削除できなかったよ';

  @override
  String get commonRetry => 'もう一回';

  @override
  String get commonSomethingWentWrong => '問題が発生しました';

  @override
  String get commonDelete => '削除';

  @override
  String get commonCancel => 'キャンセル';

  @override
  String get commonBack => '戻る';

  @override
  String get commonReload => '再読み込み';

  @override
  String get commonClose => '閉じる';

  @override
  String get commonNotNow => '今はいい';

  @override
  String get commonLoading => '読み込み中';

  @override
  String get videoMetadataEditCoverFailedSnackbar =>
      'カバーを更新できませんでした。もう一度お試しください。';

  @override
  String get videoMetadataEditCoverSuccessAnnouncement => 'カバーを更新しました';

  @override
  String get videoMetadataC2paMissingTitle => 'コンテンツ認証情報なしで投稿しますか？';

  @override
  String get videoMetadataC2paMissingBody =>
      'この動画にコンテンツ認証情報を追加できませんでした。もう一度試すには再生成するか、このまま投稿してください。';

  @override
  String get videoMetadataC2paMissingNote => 'コンテンツ認証情報にはインターネット接続が必要です。';

  @override
  String get videoMetadataC2paMissingNoteServiceUnavailable =>
      'コンテンツ認証情報サービスが応答しませんでした。あなたの接続の問題ではありません。';

  @override
  String get videoMetadataC2paMissingRegenerate => '再生成';

  @override
  String get videoMetadataC2paMissingSkip => 'スキップ';

  @override
  String get videoMetadataC2paUnavailableTitle => 'このバージョンではコンテンツ認証情報を追加できません';

  @override
  String get videoMetadataC2paUnavailableBody =>
      'このバージョンのDivineでは、動画にコンテンツ認証情報を埋め込めません。いつもどおり投稿することはできます。';

  @override
  String get videoMetadataC2paUnavailableNoteAndroid =>
      'コンテンツ認証情報を追加するには、ZapstoreまたはGoogle PlayからDivineをインストールしてください。';

  @override
  String get videoMetadataC2paUnavailableNoteIos =>
      'コンテンツ認証情報を追加するには、App StoreからDivineをインストールしてください。';

  @override
  String get videoMetadataAnimatedStickersMissingTitle =>
      'アニメーションをダウンロードできなかったよ';

  @override
  String videoMetadataAnimatedStickersMissingBody(String names) {
    return '$namesのアニメーションをダウンロードできなかったよ。もう一回試すか、静止版で続けてね。';
  }

  @override
  String get videoMetadataAnimatedStickersMissingUseStill => '静止版を使う';

  @override
  String get videoMetadataLooksMissingTitle => 'エフェクトをダウンロードできなかったよ';

  @override
  String get videoMetadataLooksMissingBody =>
      'この動画のエフェクトをダウンロードできなかったよ。もう一回試すか、エフェクトなしで続けてね。';

  @override
  String get videoMetadataLooksMissingLeaveOut => 'エフェクトなしで続ける';

  @override
  String get videoMetadataGenerationFailed => '生成に失敗しました';

  @override
  String get videoMetadataTags => 'タグ';

  @override
  String get videoMetadataExpiration => '有効期限';

  @override
  String get videoMetadataExpirationNotExpire => '期限なし';

  @override
  String get videoMetadataExpirationOneDay => '1日';

  @override
  String get videoMetadataExpirationOneWeek => '1週間';

  @override
  String get videoMetadataExpirationOneMonth => '1か月';

  @override
  String get videoMetadataExpirationOneYear => '1年';

  @override
  String get videoMetadataExpirationOneDecade => '10年';

  @override
  String get videoMetadataContentWarnings => 'コンテンツ警告';

  @override
  String get videoEditorStickers => 'ステッカー';

  @override
  String get trendingTitle => 'トレンド';

  @override
  String get libraryDeleteConfirm => '削除';

  @override
  String get libraryWebUnavailableHeadline => 'ライブラリはモバイルアプリで利用できます';

  @override
  String get libraryWebUnavailableDescription =>
      '下書きとクリップは端末に保存されます。管理するにはスマートフォンでDivineを開いてください。';

  @override
  String get librarySeriesGuideTitle => 'シリーズの仕組み';

  @override
  String get librarySeriesIntro => 'シリーズは、みんなが順番に見られるように、あなたの動画をまとめたものです。';

  @override
  String get librarySeriesVisibility =>
      'シリーズの名前と説明は、最初のエピソードを追加する前から誰でも見ることができます。';

  @override
  String get librarySeriesAddHelp =>
      '投稿済みの動画を再生したい順に選んでください。動画を別のシリーズに移すと、元のシリーズから外れます。';

  @override
  String get librarySeriesPostHelp =>
      '「投稿の詳細」でシリーズを選んでください。下書きは投稿したときに初めてエピソードになります。';

  @override
  String get librarySeriesManageHelp =>
      'シリーズをタップすると詳細を編集できます。シリーズからエピソードを外しても、動画はプロフィールに残ります。';

  @override
  String get librarySeriesOrderHelp =>
      'エピソードの横にある6つの点をドラッグして移動し、チェックマークをタップして変更を保存してください。最初の動画が第1話になります。';

  @override
  String get librarySeriesSignIn => 'シリーズを作成・管理するにはサインインしてください。';

  @override
  String get librarySeriesEdit => 'シリーズを編集';

  @override
  String get libraryNoDraftsForSeries => '追加できる下書きはありません';

  @override
  String get librarySeriesAddDrafts => '下書きを追加';

  @override
  String get libraryTabDrafts => '下書き';

  @override
  String get libraryTabClips => 'クリップ';

  @override
  String get libraryRecordReaction => 'Record reaction';

  @override
  String get libraryTabFromOthers => '他の人から';

  @override
  String get libraryScheduledSectionTitle => '予約投稿';

  @override
  String libraryScheduledGoesOutAt(String time) {
    return '$timeに公開';
  }

  @override
  String get libraryScheduledBadgeWaitingForServer => 'サーバー待ち';

  @override
  String get libraryScheduledBadgeFailed => '公開できませんでした';

  @override
  String get libraryScheduledBadgeUploading => 'アップロード中';

  @override
  String get libraryScheduledRemoteTitle => '別の端末で予約';

  @override
  String libraryScheduledMoreActionsSemanticLabel(String title) {
    return '$titleのその他の操作';
  }

  @override
  String get libraryScheduledActionReschedule => '時間を変更';

  @override
  String get libraryScheduledActionPublishNow => '今すぐ投稿';

  @override
  String get libraryScheduledActionRetry => 'もう一度試す';

  @override
  String get libraryScheduledActionCancel => '投稿を取り消す';

  @override
  String get libraryScheduledCancelTitle => 'この投稿を取り消しますか？';

  @override
  String get libraryScheduledCancelMessage => '下書きに戻ります。公開はされません。';

  @override
  String get libraryScheduledCancelConfirm => 'はい、取り消します';

  @override
  String get libraryScheduledCancelKeep => 'そのままにする';

  @override
  String get libraryScheduledCancelledSnackbar => '取り消しました。下書きに戻っています。';

  @override
  String get libraryScheduledRescheduledSnackbar => '新しい時間に変更しました。';

  @override
  String get libraryScheduledPublishedNowSnackbar => '投稿しました。';

  @override
  String get libraryScheduledRetryQueuedSnackbar => 'もう一度試しています。';

  @override
  String get libraryScheduledAlreadyPublishedSnackbar => 'もう公開されたあとでした。';

  @override
  String get libraryScheduledUnavailableSnackbar =>
      'リレーに接続できませんでした。少ししてからもう一度お試しください。';

  @override
  String get libraryScheduledActionFailedSnackbar => 'うまくいきませんでした。もう一度お試しください。';

  @override
  String get libraryDeleteSelectedClipsTooltip => '選択したクリップを削除';

  @override
  String get libraryCloseSemanticLabel => 'ライブラリを閉じる';

  @override
  String get libraryStopSelectingClipsSemanticLabel => 'クリップの選択を終了';

  @override
  String get librarySelectClipsSemanticLabel => 'クリップを選択';

  @override
  String get libraryGridSizeLabel => 'グリッドのサイズ';

  @override
  String get libraryDisplayOptionsLabel => '並び替えとグリッドサイズ';

  @override
  String get libraryMoreActionsSemanticLabel => 'ライブラリのその他の操作';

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
  String get librarySelect => '選択';

  @override
  String get librarySortNewestCreation => '作成日が新しい順';

  @override
  String get librarySortOldestCreation => '作成日が古い順';

  @override
  String get librarySortLongestClip => '長いクリップ順';

  @override
  String get librarySortShortestClip => '短いクリップ順';

  @override
  String get librarySortSquareFirst => '正方形を先に';

  @override
  String get librarySortVerticalFirst => '縦長を先に';

  @override
  String get libraryDeleteClipsWarning => 'この操作は取り消せません。';

  @override
  String get libraryPreparingVideo => '動画を準備しています…';

  @override
  String libraryCreateVideo(int count) {
    return '動画を作成 ($count)';
  }

  @override
  String libraryClipsSavedToDestination(int count, String destination) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$destinationに$count件のクリップを保存しました',
      one: '$destinationに1件のクリップを保存しました',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsSavePartialResult(int successCount, int failureCount) {
    return '保存 $successCount、失敗 $failureCount';
  }

  @override
  String libraryClipsSaveFailed(String destination) {
    return '$destinationに保存できませんでした';
  }

  @override
  String libraryGalleryPermissionDenied(String destination) {
    return '$destinationの権限が拒否されました';
  }

  @override
  String get libraryGalleryImportLabel => 'ギャラリーからクリップを追加';

  @override
  String get libraryGalleryImportExplainerTitle => 'クリップを取り戻す';

  @override
  String get libraryGalleryImportExplainerSubtitle =>
      '戻せるのは、Divineのカメラで撮影したクリップだけです。ほかの動画がクリップに入らないよう、最初にC2PAで1本ずつ確認します。';

  @override
  String get libraryGalleryImportExplainerButton => 'クリップを選ぶ';

  @override
  String get libraryGalleryImportTitle => 'ギャラリーから追加';

  @override
  String get libraryGalleryImportItemWaiting => '待機中…';

  @override
  String get libraryGalleryImportItemChecking => '確認中…';

  @override
  String get libraryGalleryImportItemAdded => 'クリップに追加しました';

  @override
  String get libraryGalleryImportItemAlreadyInLibrary => 'すでにクリップにあります';

  @override
  String get libraryGalleryImportItemNotVerified => 'Divineで撮影されたことを確認できませんでした';

  @override
  String get libraryGalleryImportItemCheckUnavailable =>
      '今は確認できません。後でもう一度お試しください。';

  @override
  String get libraryGalleryImportDone => '完了';

  @override
  String get librarySaveSelectedClipsTooltip => '選択したクリップをギャラリーに保存';

  @override
  String libraryClipsSavedWithoutProof(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件のクリップを証明なしで保存しました。このため、クリップに戻すことはできません。',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsSavedWithoutProofDetails => '詳細';

  @override
  String get libraryGallerySaveWarningTitle => '証明なしで保存済み';

  @override
  String get libraryGallerySaveWarningIntro =>
      'ギャラリーから戻せるのは、Divineで撮影したことを証明できるクリップだけです。これらのクリップのコピーは証明なしで保存されました。';

  @override
  String get libraryGallerySaveWarningSigningUnavailable =>
      'オフラインだったなどの理由で、今は証明を追加できませんでした。もう一度試すと、証明付きのコピーを保存できます。';

  @override
  String get libraryGallerySaveWarningStopMotion =>
      'ストップモーションのクリップは写真から作られていて、写真には証明を付けられません。';

  @override
  String get libraryGallerySaveWarningSigningUnsupported =>
      'このバージョンのDivineでは、クリップに証明を追加できません。';

  @override
  String get libraryGallerySaveWarningNoProof =>
      'このクリップには証明がなく、Divineで後から追加することもできません。';

  @override
  String get libraryGallerySaveWarningSavedWithProof => '証明付きで保存しました';

  @override
  String get libraryGallerySaveSigning => 'クリップに証明を追加しています…';

  @override
  String libraryGallerySaveProgress(int current, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total件中$current件目のクリップを保存しています…',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件のクリップを削除しました',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsDeletedUndoLabel => '元に戻す';

  @override
  String libraryTrashAutoDeletes(int daysLeft) {
    String _temp0 = intl.Intl.pluralLogic(
      daysLeft,
      locale: localeName,
      other: '$daysLeft日後に自動削除',
      one: '明日自動削除',
      zero: '今日自動削除',
    );
    return '$_temp0';
  }

  @override
  String get libraryCouldNotLoadDrafts => '下書きを読み込めませんでした';

  @override
  String get libraryCouldNotLoadClips => 'クリップを読み込めませんでした';

  @override
  String get libraryOpenErrorDescription => 'ライブラリを開くときに問題が発生しました。もう一度お試しください。';

  @override
  String get libraryNoDraftsYetTitle => 'まだ下書きがありません';

  @override
  String get libraryNoDraftsYetSubtitle => '下書きとして保存した動画がここに表示されます';

  @override
  String get libraryNoSavedClipsTitle => '保存したクリップはまだありません';

  @override
  String get libraryNoSavedClipsSubtitle => '他の人のクリップを保存すると、ここに表示されます。';

  @override
  String get libraryNoClipsYetTitle => 'まだクリップがありません';

  @override
  String get libraryNoClipsYetSubtitle => '録画したクリップがここに表示されます';

  @override
  String get libraryDraftDeletedSnackbar => '下書きを削除しました';

  @override
  String get libraryDraftDeleteFailedSnackbar => '下書きを削除できませんでした';

  @override
  String get libraryDraftDuplicatedSnackbar => '下書きを複製しました';

  @override
  String get libraryDraftDuplicateFailedSnackbar => '下書きを複製できませんでした';

  @override
  String get libraryDraftInProgressBadge => '作業中';

  @override
  String get libraryDraftActionPost => '投稿';

  @override
  String get libraryDraftActionEdit => '編集';

  @override
  String get libraryDraftActionDuplicate => '複製';

  @override
  String get libraryDraftActionConvertToClip => 'クリップに変換';

  @override
  String get libraryDraftConvertingToClip => 'クリップに変換しています…';

  @override
  String get libraryDraftConvertedToClipSnackbar => '下書きをクリップに変換しました';

  @override
  String get libraryDraftConvertToClipFailedSnackbar => '下書きを変換できませんでした';

  @override
  String get libraryDraftConvertOverlaysUnavailable =>
      'この下書きのテキストとステッカーを準備できなかったよ。エディタで開いてから、もう一回試してみて。';

  @override
  String get libraryDraftActionShare => '下書きを共有';

  @override
  String libraryDraftShareConfirm(String name) {
    return '編集できる下書きを$nameさんに送信しますか？';
  }

  @override
  String get libraryDraftShareNotice =>
      '元のクリップと編集履歴を共有します。受け取った相手はカットした部分も見ることができ、自分のコピーを編集、投稿したり、送り返したりできます。';

  @override
  String get libraryDraftShareFailed => '下書きを送信できませんでした。';

  @override
  String get libraryDraftShareTooLarge => '下書きが大きすぎて送信できません。';

  @override
  String get dmSharedDraft => '共有された下書き';

  @override
  String get dmOpenDraft => 'インポートして編集';

  @override
  String get dmDraftImportFailed => '下書きをインポートできませんでした。';

  @override
  String get libraryDraftSent => '下書きを送信しました';

  @override
  String get libraryDraftActionDelete => '下書きを削除';

  @override
  String libraryDraftCopyTitle(String title, int number) {
    return '$title（コピー $number）';
  }

  @override
  String get libraryDeleteDraftTitle => '下書きを削除';

  @override
  String libraryDeleteDraftMessage(String title) {
    return '「$title」を削除しますか？';
  }

  @override
  String get libraryDeleteClipTitle => 'クリップを削除';

  @override
  String get libraryDeleteClipMessage => 'このクリップを削除しますか？';

  @override
  String get libraryDeleteClipTrashNote => 'クリップはまずゴミ箱に移動するため、まだ復元できます。';

  @override
  String libraryClipDuration(String seconds) {
    return '$seconds秒';
  }

  @override
  String get libraryRecordVideo => '動画を録画';

  @override
  String videoClipSemanticLabel(String duration) {
    return '動画クリップ、$duration秒';
  }

  @override
  String videoClipArchivedSemanticLabel(String label) {
    return 'アーカイブ済み。$label';
  }

  @override
  String videoClipBackupPendingSemanticLabel(String label) {
    return 'まだギャラリーにありません。$label';
  }

  @override
  String videoClipBackupUnsignedSemanticLabel(String label) {
    return 'コンテンツ認証情報なしでギャラリーに保存済み。$label';
  }

  @override
  String videoClipStopMotionSemanticLabel(String frames) {
    return 'ストップモーションクリップ、$frames';
  }

  @override
  String videoClipSemanticValueSelectedAtPosition(int position) {
    return '選択済み、$position 番目';
  }

  @override
  String get videoClipSemanticValueNotSelected => '未選択';

  @override
  String get videoClipSemanticHintDisabled => '無効';

  @override
  String get videoClipSemanticHintSelect => 'タップして選択';

  @override
  String get videoClipSemanticHintDeselect => 'タップして選択解除';

  @override
  String get videoClipSemanticHintPreview => 'タップしてプレビュー';

  @override
  String get routerInvalidCreator => '無効なクリエイター';

  @override
  String get routerInvalidHashtagRoute => '無効なハッシュタグルート';

  @override
  String get categoryGalleryCouldNotLoadVideos => '動画を読み込めなかった';

  @override
  String get categoryGalleryNoVideosInCategory => 'このカテゴリーには動画がないよ';

  @override
  String get categoryGallerySortOptionsLabel => 'カテゴリーの並び替えオプション';

  @override
  String get categoryGallerySortHot => '人気';

  @override
  String get categoryGallerySortNew => '新着';

  @override
  String get categoryGallerySortClassic => 'クラシック';

  @override
  String get categoryGallerySortForYou => 'おすすめ';

  @override
  String get categoriesCouldNotLoadCategories => 'カテゴリを読み込めなかった';

  @override
  String get categoriesNoCategoriesAvailable => 'カテゴリーがないよ';

  @override
  String get notificationsEmptyTitle => 'アクティビティはまだないよ';

  @override
  String get notificationsEmptySubtitle => 'あなたのコンテンツに反応があると、ここに出るよ';

  @override
  String get appsPermissionsTitle => '連携の権限';

  @override
  String get appsPermissionsRevoke => '取り消す';

  @override
  String get appsPermissionsEmptyTitle => '保存された連携の権限はないよ';

  @override
  String get appsPermissionsEmptySubtitle => 'アクセス承認を記憶した連携アプリは、ここに表示されるよ。';

  @override
  String nostrAppPermissionTitle(String appName) {
    return '$appNameが承認をリクエストしてるよ';
  }

  @override
  String get nostrAppPermissionDescription =>
      'このアプリは Divine の審査済みサンドボックス経由でアクセスをリクエストしてるよ。';

  @override
  String get nostrAppPermissionOrigin => 'オリジン';

  @override
  String get nostrAppPermissionMethod => 'メソッド';

  @override
  String get nostrAppPermissionCapability => '機能';

  @override
  String get nostrAppPermissionEventKind => 'イベントの種類';

  @override
  String get nostrAppPermissionAllow => '許可';

  @override
  String get appsDetailDefaultTitle => '連携アプリ';

  @override
  String get appsDetailNotFoundTitle => '連携が見つからないよ';

  @override
  String get appsDetailNotFoundSubtitle => 'この承認済みの連携は、もう Divine で利用できないよ。';

  @override
  String get appsDetailHowItWorksTitle => '仕組み';

  @override
  String get appsDetailHowItWorksBody =>
      'これは Divine の中で動く承認済みのサードパーティアプリだよ。Divine はこの連携に対して審査済みの機能だけを許可して、承認済みのオリジン以外への移動はブロックするよ。';

  @override
  String get appsDetailAboutTitle => '詳細';

  @override
  String get appsDetailPrimaryOriginTitle => 'メインのオリジン';

  @override
  String get appsDetailApprovedOriginsTitle => '承認済みのオリジン';

  @override
  String get appsDetailCapabilitiesTitle => '使える機能';

  @override
  String get appsDetailAskBeforeTitle => '確認するもの';

  @override
  String get appsDetailOpenButton => '連携を開く';

  @override
  String get appsDetailNoneDeclared => 'まだ宣言されてないよ';

  @override
  String get appsDirectoryTitle => '連携アプリ';

  @override
  String get appsDirectoryIntroTitle => '承認済みのサードパーティアプリ';

  @override
  String get appsDirectoryIntroBody => 'Divine の中で動く承認済みのサードパーティアプリ';

  @override
  String get appsDirectoryErrorTitle => '連携アプリを読み込めなかったよ';

  @override
  String get appsDirectoryErrorSubtitle => '引っ張って承認済みの連携をもう一回試してね。';

  @override
  String get appsDirectoryEmptyTitle => '承認済みの連携はまだないよ';

  @override
  String get appsDirectoryEmptySubtitle =>
      'Divine が追加していくと、承認済みのサードパーティアプリがここに表示されるよ。';

  @override
  String get appsDirectoryRefresh => '更新';

  @override
  String get appsDirectoryUnsupportedTitle => '連携アプリは Divine モバイルで動くよ';

  @override
  String get appsDirectoryUnsupportedSubtitle => '承認済みの連携は今のところモバイルだけで使えるよ。';

  @override
  String get appsSandboxUnavailableTitle => '連携が利用できないよ';

  @override
  String get appsSandboxUnavailableBody =>
      '[連携アプリ]タブから承認済みの連携を開いてね。そうすると Divine が正しいアクセスポリシーを適用できるよ。';

  @override
  String get appsSandboxLoadingTitle => '連携を読み込み中';

  @override
  String get appsSandboxLoadingSubtitle => '起動前に承認済みの連携を確認してるよ。';

  @override
  String get appsSandboxBlockedTitle => '安全のためにブロックしたよ';

  @override
  String appsSandboxBlockedSubtitle(String uri) {
    return 'この連携が承認済みのオリジンから出ようとしたよ。\n\n$uri';
  }

  @override
  String get shareCopiedPostLink => '投稿へのリンクをクリップボードにコピーしたよ';

  @override
  String get shareCopiedEventJson => 'Nostr イベントの JSON をクリップボードにコピーしたよ';

  @override
  String get shareCopiedEventId => 'Nostr イベント ID をクリップボードにコピーしたよ';

  @override
  String get authHeroTaglineAuthentic => 'ありのままの瞬間。';

  @override
  String get authHeroTaglineHuman => '人間の創造性。';

  @override
  String get keyImportFailedToImport => '鍵のインポートまたはバンカーへの接続に失敗したよ';

  @override
  String get keyImportInvalidBunkerUrl => '無効なバンカー URL だよ';

  @override
  String get keyImportInvalidFormat =>
      '無効な形式だよ。nsec...、hex、ncryptsec1...、または bunker://... を使ってね';

  @override
  String get keyImportInvalidNsecFormat => '無効な nsec 形式だよ。63文字である必要があるよ';

  @override
  String get keyImportKeyFieldLabel => '秘密鍵またはバンカー URL';

  @override
  String get keyImportKeyRequired => '秘密鍵またはバンカー URL を入力してね';

  @override
  String get keyImportPasswordRequired => 'この暗号化された鍵のパスワードを入力してね';

  @override
  String get keyImportSecurityWarningBody =>
      '秘密鍵は絶対に誰にも教えないでね。この鍵があるとあなたの Nostr アイデンティティにフルアクセスできちゃうよ。';

  @override
  String get keyImportSecurityWarningTitle => '秘密鍵は大切に守ってね！';

  @override
  String get keyImportSubtitle =>
      '秘密鍵かバンカー URL を使って、あなたの既存の Nostr アイデンティティをインポートしよう。';

  @override
  String get keyImportTitle => 'Nostr アイデンティティを\nインポート';

  @override
  String get commentAuthorYouIndicator => 'あなた';

  @override
  String commentAuthorAvatarSemanticLabel(String name) {
    return '$nameのプロフィールを表示';
  }

  @override
  String get commentOptionsDeleteSemanticLabel => 'コメントを削除';

  @override
  String get commentOptionsEditSemanticLabel => 'コメントを編集';

  @override
  String get commentOptionsFlagContentLabel => 'コンテンツにフラグを付ける';

  @override
  String get commentOptionsFlagContentSemanticLabel => 'このコンテンツにフラグを付ける';

  @override
  String get commentOptionsTitle => 'オプション';

  @override
  String get commentsEmptyClassicVineMessage =>
      'アーカイブから昔のコメントをインポートする作業をまだ進めてるよ。まだ準備できてないんだ。';

  @override
  String get commentsEmptyClassicVineTitle => 'クラシック Vine';

  @override
  String get commentsInputEditingLabel => '編集中';

  @override
  String get commentsInputSemanticHint => 'コメントを追加';

  @override
  String get commentsInputSemanticHintEdit => 'コメントを編集';

  @override
  String get commentsInputSemanticHintReply => '返信を追加';

  @override
  String get commentsInputSemanticLabel => 'コメント入力';

  @override
  String get commentsInputSemanticLabelEdit => '編集入力';

  @override
  String get commentsInputSemanticLabelReply => '返信入力';

  @override
  String classicVinersViewProfileSemanticLabel(String displayName) {
    return '$displayNameのプロフィールを表示';
  }

  @override
  String get classicsEmptyDescription => 'クラシックのアーカイブを読み込んでるよ';

  @override
  String get classicsEmptyTitle => 'クラシックが見つからないよ';

  @override
  String get classicsErrorTitle => 'クラシックの読み込みに失敗したよ';

  @override
  String get classicsUnavailableDescription =>
      'クラシックは Funnelcake リレーに接続してるときだけ利用できるよ。';

  @override
  String get classicsUnavailableSettingsHint =>
      '設定で Funnelcake 対応のリレーに切り替えると、クラシックのアーカイブにアクセスできるよ。';

  @override
  String get classicsUnavailableTitle => 'クラシックは利用できないよ';

  @override
  String get hashtagFeedEmptySubtitle => 'このハッシュタグで最初の動画を投稿しよう！';

  @override
  String hashtagFeedEmptyTitle(String hashtag) {
    return '#$hashtag の動画は見つからなかったよ';
  }

  @override
  String get hashtagFeedLoadingSubtitle => '少し時間がかかるかも';

  @override
  String hashtagFeedLoadingTitle(String hashtag) {
    return '#$hashtag の動画を読み込み中...';
  }

  @override
  String get hashtagInputHint => 'ハッシュタグを追加... #vine #nostr';

  @override
  String get newVideosTabEmptySubtitle => '新しいコンテンツはまたあとでチェックしてね';

  @override
  String get newDivinersTabEmptyTitle => '新しいDivinersに動画はないよ';

  @override
  String get latestVideosTabEmptyTitle => '最新に動画はないよ';

  @override
  String get popularVideosContextTitle => '人気の動画';

  @override
  String get popularVideosEmptySubtitle => '新しいコンテンツはまたあとでチェックしてね';

  @override
  String get popularVideosEmptyTitle => '人気の動画に動画はないよ';

  @override
  String get popularVideosErrorTitle => 'トレンド動画の読み込みに失敗したよ';

  @override
  String get popularVideosFeedSourceLabel => '人気フィードのソース';

  @override
  String get trendingHashtagsLoading => 'ハッシュタグを読み込み中...';

  @override
  String trendingHashtagsViewVideosTagged(String hashtag) {
    return '$hashtag が付いた動画を見る';
  }

  @override
  String videoGridAuthorSemanticLabel(String name) {
    return '動画の作者: $name';
  }

  @override
  String videoGridDescriptionSemanticLabel(String description) {
    return '動画の説明: $description';
  }

  @override
  String get forYouAlgorithmChoiceBody =>
      'Divine が目指すのは、本当の意味でアルゴリズムを選べるようにすること。ひとつのブラックボックスなアルゴリズムに縛られるんじゃなくて、いくつかのおすすめの方法から選べるようになるよ:';

  @override
  String get forYouAlgorithmChoiceChronological => 'フォロー中のクリエイターの時系列タイムライン';

  @override
  String get forYouAlgorithmChoiceClosing =>
      'これで、注目のコントロールをプラットフォームに任せるんじゃなくて、あなた自身が握れるようになるよ。フィードがどう組み立てられてるかを知って、いつでも好きに変えられる力を持つべきなんだ。';

  @override
  String get forYouAlgorithmChoiceCustomFeeds =>
      '音楽、コメディ、アートみたいなテーマ別の、コミュニティが作ったカスタムフィード';

  @override
  String get forYouAlgorithmChoicePersonalizedFeed => 'あなた専用の「おすすめ」フィード';

  @override
  String get forYouAlgorithmChoiceTitle => 'アルゴリズムはあなたが選ぶ';

  @override
  String get forYouAlgorithmChoiceTrending => 'トレンドや人気のコンテンツ';

  @override
  String get forYouAlgorithmCommentsDescription =>
      '強いシグナル — 反応したくなるくらい引き込まれたってこと';

  @override
  String get forYouAlgorithmHowItWorksBody =>
      'Divine は、あなたがコンテンツとどうやりとりするかに注目して、何が好きかを理解するよ。動画を見たり、リアクションしたり、コメントを残したり、リポストするたびに、システムはそれを覚えていくんだ。';

  @override
  String get forYouAlgorithmHowItWorksTitle => '仕組み';

  @override
  String get forYouAlgorithmInteractionsIntro => 'アクションによって、興味の強さのシグナルが違うよ:';

  @override
  String get forYouAlgorithmNewToDivineBody1 =>
      'まだ視聴履歴がたまってないときは、今人気やトレンドのものと最近のアップロードをミックスして見せるよ。探索を始めるのにぴったりのスタート地点になるよ。';

  @override
  String get forYouAlgorithmNewToDivineBody2 =>
      '動画を見たり、いいねしたり、コンテンツに関わっていくうちに、おすすめはだんだんあなた好みになっていくよ。そのうち、おすすめフィードには自分だけじゃ見つけられなかったクリエイターの動画が出てくるようになるよ。';

  @override
  String get forYouAlgorithmNewToDivineTitle => 'Divine は初めて?';

  @override
  String get forYouAlgorithmOpenSourceBody =>
      '私たちは、開発者が自分のアルゴリズムを実装できて、あなたがどれを使うか選べる（または完全にオプトアウトできる）オープンなシステムを作ってるよ。';

  @override
  String get forYouAlgorithmOpenSourceTitle => 'オープンソースで透明';

  @override
  String get forYouAlgorithmReactionsDescription => '中くらいのシグナル — サクッと好意を示す方法';

  @override
  String get forYouAlgorithmReactionsTitle => 'リアクション';

  @override
  String get forYouAlgorithmRepostsDescription =>
      '最も強いシグナル — フォロワーにシェアするのは強力な推薦だよ';

  @override
  String get forYouAlgorithmSubtitle => 'オープンソースのおすすめエンジン Gorse を使ってるよ';

  @override
  String get forYouAlgorithmTitle => 'Divine のアルゴリズム';

  @override
  String get forYouAlgorithmViewsDescription => '軽いシグナル — 基本的な興味を示すよ';

  @override
  String get forYouEmptyDescription => '動画を見たりいいねしたりすると、あなた好みのおすすめが表示されるよ。';

  @override
  String get forYouEmptyTitle => 'おすすめはまだないよ';

  @override
  String get forYouErrorTitle => 'おすすめの読み込みに失敗したよ';

  @override
  String get forYouUnavailableDescription =>
      'あなた好みのおすすめには Funnelcake への接続が必要だよ。';

  @override
  String get forYouUnavailableTitle => 'おすすめは利用できないよ';

  @override
  String get inboxConversationOptionsLabel => 'オプション';

  @override
  String get inboxConversationViewProfileButton => 'プロフィールを表示';

  @override
  String get inboxMessageRequestsEmpty => 'メッセージリクエストはないよ';

  @override
  String inboxMessageRequestsUnreadSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'メッセージリクエスト、未読$count件',
      zero: 'メッセージリクエスト',
    );
    return '$_temp0';
  }

  @override
  String get inboxMessageRequestsTitle => 'メッセージリクエスト';

  @override
  String get inboxMessagesTab => 'メッセージ';

  @override
  String inboxRequestTileLabel(String displayName) {
    return '$displayNameからのメッセージリクエスト';
  }

  @override
  String get inboxRequestTileSubtitle => 'メッセージリクエストを送信したよ';

  @override
  String get inboxRequestsMarkAllRead => 'すべてのリクエストを既読にする';

  @override
  String get inboxRequestsRemoveAll => 'すべてのリクエストを削除';

  @override
  String get messageRequestDeclineAndRemoveButton => '拒否して削除';

  @override
  String messageRequestDeclinedSnackbar(String displayName) {
    return '$displayNameのリクエストを拒否したよ';
  }

  @override
  String get messageRequestLoadFailed => 'このリクエストを読み込めませんでした。';

  @override
  String messageRequestFollowersCount(int countValue, String count) {
    return '$count人のフォロワー';
  }

  @override
  String messageRequestVideosCount(int countValue, String count) {
    return '$count本の動画';
  }

  @override
  String messageRequestMessageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件のメッセージ',
      one: '1件のメッセージ',
    );
    return '$_temp0';
  }

  @override
  String get messageRequestViewMessagesButton => 'メッセージを表示';

  @override
  String get messageRequestViewProfileButton => 'プロフィールを表示';

  @override
  String messageRequestWantsToMessageYou(
    String displayName,
    String messageText,
  ) {
    return '$displayNameがあなたにメッセージを送りたがってるよ。$messageTextを送信済みだよ。';
  }

  @override
  String messageRequestGroupWantsToMessageYou(String messageText) {
    return 'このグループがあなたにメッセージを送りたがってるよ。$messageTextを送信済みだよ。';
  }

  @override
  String get messageRequestGroupMembersHeading => 'このグループのメンバー';

  @override
  String get deleteAccountAccountChanged =>
      'アカウントが切り替わったから、何も削除されていないよ。削除したいアカウントで削除画面を開き直してね。';

  @override
  String get deleteAccountConfirmDeletePrompt => '確認のため、次を入力してね:';

  @override
  String get deleteAccountConfirmUsernamePrompt => '確認のため、ユーザー名を入力してね:';

  @override
  String get deleteAccountConfirmationHint => 'DELETE と入力してね';

  @override
  String get deleteAccountConfirmationHintUsername => 'ユーザー名を入力してね';

  @override
  String get deleteAccountDeleteAllContentButton => 'すべてのコンテンツを削除';

  @override
  String get accountDeletionRecoveryTitle => 'アカウントを削除中';

  @override
  String get accountDeletionRecoveryBody =>
      'アカウントの削除を完了できませんでした。ユーザー名はあなたのために確保されていて、まだ元に戻せます。';

  @override
  String accountDeletionRecoveryBodyWithExpiry(String expiryDate) {
    return 'We couldn\'t finish deleting your account. Your username is reserved for you until $expiryDate and can still be restored.';
  }

  @override
  String get accountDeletionRestoreUsername => 'ユーザー名を元に戻す';

  @override
  String get accountDeletionProcessingBody =>
      'アカウントの削除には最大1日かかることがあります。完了するまで、アプリを閉じるか、別のアカウントを使用できます。';

  @override
  String get accountDeletionOverdueBody =>
      'アカウントの削除に想定より時間がかかっています。サポートにご連絡いただければ、削除を完了します。';

  @override
  String get accountDeletionOtherAccountPending =>
      'このデバイスでは、別のアカウントの削除がまだ処理中です。処理が完了してから、このアカウントを削除してください。';

  @override
  String get accountDeletionCancellingBody =>
      '削除をキャンセルしています。この画面を離れる前にもう一度確認してください。';

  @override
  String get accountDeletionRecoveryFailed =>
      'ユーザー名をまだ元に戻せませんでした。接続を確認してもう一度お試しください。';

  @override
  String get accountDeletionUsernameRestored =>
      'ユーザー名を元に戻しました。アカウントは削除されていません。';

  @override
  String get accountDeletionRecoveryStatusFailed =>
      '削除の状況を確認できませんでした。接続を確認してもう一度お試しください。';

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
      'アカウント削除は現在利用できません。何も削除されていません。';

  @override
  String get deleteAccountDeletionIncomplete => 'アカウントの削除を完了できなかったよ。もう一回試してね。';

  @override
  String get deleteAccountDeletionNotStarted =>
      'We couldn\'t start deleting your account. Nothing was deleted. Try again.';

  @override
  String get deleteAccountFinalConfirmationTitle => '⚠️ 最終確認';

  @override
  String get deleteAccountKeyDeletionWarning =>
      '削除リクエストを送信したよ。でも、鍵がこのデバイスから完全には消えてないかもしれないよ。[設定]→[Nostr 鍵]→[鍵を削除]でもう一回試してね。';

  @override
  String get deleteAccountLocalDataDeletionFailed =>
      '削除リクエストを送信してサインアウトしたよ。でも、一部のローカルデータはこのデバイスから削除できなかったよ。';

  @override
  String get deleteAccountPreparingDeletion => '削除の準備中...';

  @override
  String deleteAccountProgressEvents(int current, int total) {
    return '$current / $total 件のイベント';
  }

  @override
  String get deleteAccountRemoveKeysBody =>
      'このアカウントのローカルログインをこのデバイスから削除するよ。Divine アカウントや Nostr アイデンティティは削除されないよ。\n\nこのアカウントの下書きとクリップは、このデバイスに保存されたまま残るよ。これが最後のローカルアカウントなら、ログイン画面に戻るよ。';

  @override
  String get deleteAccountRemoveKeysConfirm => 'デバイスから削除';

  @override
  String get deleteAccountRemoveKeysTitle => 'このアカウントをこのデバイスから削除する?';

  @override
  String get deleteAccountReauthRequired =>
      'アカウントを削除するには、もう一度サインインしてね。まだ何も削除されていないよ。';

  @override
  String get deleteAccountServerDeletionFailed =>
      '投稿の削除リクエストは送ったけど、アカウントの削除を完了できなかったよ。少ししてからもう一回試してね。';

  @override
  String get deleteAccountSuccess =>
      'Divineアカウントは削除されました。Nostrの投稿についても削除リクエストを送信しましたが、一部のリレー、クライアント、キャッシュにはコピーが残る場合があります。';

  @override
  String get deleteAccountSuccessContentUnverified =>
      'アカウントの削除をリクエストしたよ。既存の投稿の一部は、個別に削除を確認できなかったよ。';

  @override
  String get deleteAccountWarningBody =>
      'アカウントとコンテンツの削除リクエストを送信し、可能なら Divine アカウントを削除して、このデバイスからサインアウトします。一部のリレーやクライアント、検索インデックスにはコピーが残ることがあります。ほかのサインイン中のデバイスは、そのデバイスで鍵を削除するまで有効なままです。このデバイスに保存されている、このアカウントの下書きとクリップは削除されます。';

  @override
  String get findPeopleNoContacts => '連絡先が見つからないよ。\n誰かをフォローすると、ここに表示されるよ。';

  @override
  String get geoBlockedCityLabel => '市区町村';

  @override
  String get geoBlockedCountryLabel => '国';

  @override
  String get geoBlockedDefaultReason => '現地の規制により、このサービスはお住まいの地域では利用できないよ。';

  @override
  String get geoBlockedLegalNotice =>
      '私たちはあなたの地域の法律や規制を尊重してるよ。この制限は、あなたの IP アドレスの位置情報に基づいてるよ。';

  @override
  String get geoBlockedRegionLabel => '地域';

  @override
  String get geoBlockedTitle => 'サービスは利用できないよ';

  @override
  String get uploadFailureSheetRetryingSnackbar => 'アップロードを再試行中…';

  @override
  String get uploadFailureSheetSaveToDraftsButton => '下書きに保存';

  @override
  String get uploadFailureSheetSavedToDraftsSnackbar => '下書きに保存したよ';

  @override
  String get uploadFailureSheetTitle => 'アップロードに失敗したよ';

  @override
  String get uploadFailureSheetTryAgainButton => 'もう一回試す';

  @override
  String get videoEditorAudioImportAudio => '音声をインポート';

  @override
  String get videoEditorAudioImportFailed => '音声のインポートに失敗したよ。';

  @override
  String get publishErrorNotSignedIn => '動画を投稿するにはサインインしてね。';

  @override
  String get publishErrorNoRetry => 'やり直せるアップロードがないよ。';

  @override
  String get publishErrorNoInternet =>
      'ネットに接続できないよ。Wi-Fi かモバイルデータを確認して、もう一回試してみて。';

  @override
  String get publishErrorServerUnreachable =>
      'サーバーに接続できなかったよ。少し待ってからもう一回試してみて。';

  @override
  String get publishErrorTimeout =>
      'アップロードがタイムアウトしたよ。接続のいい場所に移るか、もっと小さい動画で試してみて。';

  @override
  String get publishErrorTls =>
      'セキュア接続に失敗したよ。ネットワークを確認してみて。公共の Wi-Fi だとアップロードがブロックされることがあるよ。';

  @override
  String publishErrorServerNotFound(String serverName) {
    return 'メディアサーバー（$serverName）が利用できないよ。設定で別のサーバーを選べるよ。';
  }

  @override
  String get publishErrorFileTooLarge =>
      '動画ファイルがサーバーには大きすぎるよ。トリミングするか、画質を下げて試してみて。';

  @override
  String publishErrorServerInternalError(String serverName) {
    return 'メディアサーバー（$serverName）で内部エラーが起きたよ。設定で別のサーバーを選べるよ。';
  }

  @override
  String publishErrorServerDown(String serverName) {
    return 'メディアサーバー（$serverName）が一時的にダウンしてるよ。少し待ってからもう一回試すか、設定で別のサーバーを選んでみて。';
  }

  @override
  String get publishErrorForbidden => 'このサーバーにアップロードする権限がないよ。';

  @override
  String get publishErrorFileNotFound =>
      '動画ファイルが見つからなかったよ。削除されたのかもしれない。もう一回撮影して試してみて。';

  @override
  String get publishErrorLowStorage => '端末の空き容量が足りないよ。容量を空けてもう一回試してみて。';

  @override
  String get publishErrorThumbnailFailed =>
      '動画はアップロードできたけど、サムネイルを準備できなかったよ。もう一回試してみて。';

  @override
  String get publishErrorNostrPublishFailed =>
      '動画はアップロードできたけど、投稿を公開できなかったよ。リレー設定を確認して、もう一回試してみて。';

  @override
  String get publishErrorAccountRestricted =>
      'Your account is restricted, so this post couldn’t be published.';

  @override
  String get uploadFailureSheetAccountStatusButton => 'View Account Status';

  @override
  String get publishErrorAudioReuseNotPermitted =>
      '動画はアップロードできたけど、この音源は再利用が許可されてないよ。別の音源を選んで投稿してね。';

  @override
  String get publishErrorInterrupted => 'アップロードが中断されたよ。もう一回試す？';

  @override
  String get publishErrorAccountChanged =>
      'この動画は別のアカウントのものだよ。投稿するにはそのアカウントに戻ってね。';

  @override
  String get publishErrorScheduleRejected =>
      'リレーがこの投稿を後まで保持できませんでした。別の時間を選ぶか、今すぐ投稿してください。';

  @override
  String get publishErrorGeneric => '問題が発生したよ。もう一回試してみて。';

  @override
  String get publishErrorSeriesEpisodeNotAdded =>
      'このエピソードは投稿できたけど、まだシリーズに入ってないよ。もう一度試して追加してね。';

  @override
  String get publishErrorRateLimited => '今はアップロードが多すぎるよ。少し待ってからもう一回試してみて。';

  @override
  String get publishErrorUploadSessionExpired =>
      'アップロードのセッションが切れちゃったよ。もう一回試してみて。';

  @override
  String get publishErrorPermissionDenied =>
      'Divine にアップロードの権限がないよ。設定でアプリの権限を確認して、もう一回試してみて。';

  @override
  String get publishErrorOutOfMemory => '端末のメモリが足りないよ。アプリをいくつか閉じて、もう一回試してみて。';

  @override
  String get publishErrorOverlaysUnavailable =>
      'この下書きのテキストとステッカーを準備できなかったよ。エディタで開いてから、もう一回投稿してみて。';

  @override
  String get publishErrorQuestionStickerRestricted =>
      'このアカウントでは質問ステッカーを投稿できないよ。回答はプライベートメッセージで届くから。ステッカーを外してから、もう一回投稿してみて。';

  @override
  String get publishErrorRsvpStickerRestricted =>
      'このアカウントではイベントステッカーを投稿できないよ。ステッカーを外してから、もう一回投稿してみて。';

  @override
  String get publishErrorTooManyDetachedClips =>
      'この端末では、切り離したクリップをこれほど多く同時に書き出せません。いくつかをタイムラインに戻してから、もう一度お試しください。';

  @override
  String get publishErrorDraftTooManyDetachedClips =>
      'この端末では、切り離したクリップをこれほど多く同時に書き出せません。下書きをエディタで開き、いくつかをタイムラインに戻してから、もう一度投稿してください。';

  @override
  String get publishErrorUnknownServer => '不明なサーバー';

  @override
  String searchFilterPillSemanticLabel(String filter) {
    return 'フィルター: $filter';
  }

  @override
  String searchNoResultsFound(String query) {
    return '「$query」の結果は見つからなかったよ';
  }

  @override
  String searchTagChipViewVideosTaggedLabel(String tag) {
    return '$tag が付いた動画を見る';
  }

  @override
  String audioAttributionRowSemanticLabel(
    String soundName,
    String creatorName,
  ) {
    return 'サウンド: $creatorNameの$soundName。タップするとサウンドの詳細を見れるよ。';
  }

  @override
  String metadataSoundsOriginalSoundSemantics(String creatorName) {
    return '$creatorNameのオリジナルサウンド。タップするとこのサウンドを使えるよ。';
  }

  @override
  String metadataSoundsSharedSoundSemantics(
    String soundName,
    String creatorName,
  ) {
    return 'サウンド: $creatorNameの$soundName。タップすると詳細を見れるよ。';
  }

  @override
  String get soundDetailLoadError => 'サウンドの読み込みに失敗したよ。もう一回試してみて。';

  @override
  String get soundDetailNotFoundMessage => 'このサウンドは見つからなかったよ';

  @override
  String get soundDetailNotFoundTitle => 'サウンドが見つからないよ';

  @override
  String videoFeedLoopCountLabel(int count) {
    return '🔁 $countループ';
  }

  @override
  String get originalSoundUnavailableBody => 'この動画の音声は個別には利用できないよ。';

  @override
  String originalSoundByCreator(String creatorName) {
    return 'オリジナルサウンド - $creatorName';
  }

  @override
  String get ogVinerBadgeLabel => 'OG Viner';

  @override
  String get profileBadgeOgVinerBody =>
      'この人はオリジナルの Vine を投稿していて、Divine がアーカイブで見つけたよ。アカウントの認証バッジではないので注意。';

  @override
  String get ogBetaTesterBadgeLabel => 'OG Beta Tester';

  @override
  String get profileBadgeOgBetaTesterBody =>
      'This person was testing Divine during the beta, before it opened to everyone. It is not an account verification badge.';

  @override
  String get profileBadgeCheckmarkTitle => 'プロフィールのチェックマーク';

  @override
  String get profileBadgeCheckmarkBody =>
      'Divine はこのチェックマークをチームのアカウントに付けてるよ。 NIP-05、認証済みアカウントのリンク、OG Viner ステータスとは別物だよ。';

  @override
  String get unfollowConfirmButton => 'フォロー解除';

  @override
  String get videoClipSaveFailed => 'クリップの保存に失敗したよ';

  @override
  String videoClipSaveTo(String destination) {
    return '$destinationに保存';
  }

  @override
  String get videoClipDelete => 'クリップを削除';

  @override
  String get bugReportSendReport => 'レポートを送信';

  @override
  String get supportSubjectRequiredLabel => '件名 *';

  @override
  String get supportPublicSubmissionTitle => '公開 GitHub 投稿';

  @override
  String get supportPublicSubmissionMessage =>
      'ここに書いた内容は、スマートフォンの機種やアプリのバージョンなどの基本的な端末情報と一緒に GitHub に投稿され、チームが公開リポジトリで課題に対応できるようになります。アカウントとアプリの診断ログは公開されず、サポートチーム内で非公開のまま扱われます。公開されて困る内容は書かないでください。';

  @override
  String get supportRequiredHelper => '必須';

  @override
  String get supportFieldLimitReached => 'これが上限の文字数です。これを超えた分は追加されていません。';

  @override
  String get bugReportSubjectHint => '問題の概要';

  @override
  String get bugReportDescriptionRequiredLabel => '何が起きた? *';

  @override
  String get bugReportDescriptionHint => '起きた問題を教えてね';

  @override
  String get bugReportStepsLabel => '再現手順';

  @override
  String get bugReportStepsHint => '1. ...に移動\n2. ...をタップ\n3. エラーが出る';

  @override
  String get bugReportExpectedBehaviorLabel => '期待していた動作';

  @override
  String get bugReportExpectedBehaviorHint => '本来どうなるはずだった?';

  @override
  String get bugReportDiagnosticsNotice => 'デバイス情報とログは自動で添付されるよ。';

  @override
  String get bugReportProfileHoldTip =>
      'ショートカット: 下のバーが表示されているときは、プロフィール画像を長押しすると、どの画面からでもバグを報告できます。';

  @override
  String get bugReportSuccessMessage => 'ありがとう！レポートを受け取ったよ。Divine をよくするのに使うね。';

  @override
  String get bugReportAttachImages => '画像を添付';

  @override
  String bugReportImagesCount(int count, int max) {
    return '$max 枚中 $count 枚を選択';
  }

  @override
  String get bugReportRemoveImage => '画像を削除';

  @override
  String get bugReportUploadFailed =>
      '選択した画像をアップロードできませんでした。もう一度試すか、画像なしでレポートを送ってください。';

  @override
  String get bugReportSendFailed => 'バグレポートの送信に失敗。あとでもう一回試してみて。';

  @override
  String get featureRequestSendRequest => 'リクエストを送信';

  @override
  String get featureRequestSubjectHint => 'アイデアの概要';

  @override
  String get featureRequestDescriptionRequiredLabel => 'どんな機能がほしい? *';

  @override
  String get featureRequestDescriptionHint => 'ほしい機能を教えてね';

  @override
  String get featureRequestUsefulnessLabel => 'どう役に立つ?';

  @override
  String get featureRequestUsefulnessHint => 'この機能のメリットを教えてね';

  @override
  String get featureRequestWhenLabel => 'どんなときに使う?';

  @override
  String get featureRequestWhenHint => 'この機能が役立つシーンを教えてね';

  @override
  String get featureRequestSuccessMessage => 'ありがとう！機能リクエストを受け取ったよ。チェックするね。';

  @override
  String get featureRequestSendFailed => '機能リクエストの送信に失敗。あとでもう一回試してみて。';

  @override
  String get notificationFollowBack => 'フォローバック';

  @override
  String get followingTitle => 'フォロー中';

  @override
  String followingTitleForName(String displayName) {
    return '$displayNameのフォロー中';
  }

  @override
  String get followingFailedToLoadList => 'フォロー中リストの読み込みがうまくいかなかった';

  @override
  String get followingEmptyTitle => 'まだ誰もフォローしてないよ';

  @override
  String get followersTitle => 'フォロワー';

  @override
  String followersTitleForName(String displayName) {
    return '$displayNameのフォロワー';
  }

  @override
  String get followersFailedToLoadList => 'フォロワーリストの読み込みがうまくいかなかった';

  @override
  String get followersEmptyTitle => 'フォロワーはまだいないよ';

  @override
  String get followersUpdateFollowFailed => 'フォロー状態の更新に失敗。もう一回試してみて。';

  @override
  String get followersSortSemanticLabel => 'フォロワーを並べ替え';

  @override
  String get followingSortSemanticLabel => 'フォロー中を並べ替え';

  @override
  String get followSortTitle => '並べ替え';

  @override
  String get followSortSmart => 'スマート';

  @override
  String get followSortNewest => '新しい順';

  @override
  String get followSortOldest => '古い順';

  @override
  String get newMessageTitle => '新しいメッセージ';

  @override
  String get newMessageFindPeople => '人を探す';

  @override
  String get newMessageNoContacts => '連絡先が見つからなかった。\n人をフォローするとここに出るよ。';

  @override
  String get newMessageNoUsersFound => 'ユーザーが見つからなかった';

  @override
  String get newMessageNewGroup => '新しいグループ';

  @override
  String get newMessageStartChat => 'チャットを開始';

  @override
  String newMessageGroupFull(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'あなたを含めて $count 人が上限です。',
    );
    return '$_temp0';
  }

  @override
  String get userNotAvailableTitle => 'アカウントは利用できないよ';

  @override
  String get userNotAvailableBody => 'このアカウントは今は利用できないよ。';

  @override
  String get classicVinersTitle => 'OG Viners';

  @override
  String get blossomFailedToSaveSettings => '設定の保存がうまくいかなかった。もう一回試してみて。';

  @override
  String get blossomValidServerUrl =>
      '有効なサーバー URL を入力してね (例: https://blossom.band)';

  @override
  String get blossomSettingsSaved => 'Blossom の設定を保存したよ';

  @override
  String get blossomSaveTooltip => '保存';

  @override
  String get blossomAboutTitle => 'Blossom について';

  @override
  String get blossomAboutDescription =>
      'Blossom は分散型のメディアストレージプロトコルで、対応する任意のサーバーに動画をアップロードできるよ。デフォルトでは Divine の Blossom サーバーにアップロードされる。下のオプションを有効にすると、カスタムサーバーが使えるよ。';

  @override
  String get blossomUseCustomServer => 'カスタム Blossom サーバーを使う';

  @override
  String get blossomCustomServerEnabledSubtitle =>
      '動画はカスタム Blossom サーバーにアップロードされるよ';

  @override
  String get blossomCustomServerDisabledSubtitle =>
      '現在、動画は Divine の Blossom サーバーにアップロードされてるよ';

  @override
  String get blossomCustomServerUrl => 'カスタム Blossom サーバー URL';

  @override
  String get blossomCustomServerHelper => 'カスタム Blossom サーバーの URL を入力してね';

  @override
  String get blossomPopularServers => '人気の Blossom サーバー';

  @override
  String get blossomServerUrlMustUseHttps =>
      'Blossom サーバー URL は https:// を使ってね';

  @override
  String get blueskyFailedToUpdateCrosspost => 'クロスポスト設定の更新がうまくいかなかった';

  @override
  String get blueskySignInRequired => 'Bluesky 設定を管理するにはサインインしてね';

  @override
  String get blueskyPublishVideos => '動画を Bluesky に公開';

  @override
  String get blueskyEnabledSubtitle => '動画は Bluesky に公開されるよ';

  @override
  String get blueskyDisabledSubtitle => '動画は Bluesky には公開されないよ';

  @override
  String get blueskyBackfillDisclosureTitle => '過去の動画も投稿されます';

  @override
  String get blueskyBackfillDisclosureSubtitle =>
      'これをオンにすると、Divine は古い動画から順に、1日の上限を急がず Bluesky へ送り始めます。';

  @override
  String get blueskyHandle => 'Bluesky ハンドル';

  @override
  String get blueskyDid => 'Bluesky DID';

  @override
  String get blueskyStatus => 'ステータス';

  @override
  String get blueskyStatusReady => 'アカウント準備完了';

  @override
  String get blueskyStatusPending => 'アカウントを準備中...';

  @override
  String get blueskyStatusFailed => 'アカウントの準備に失敗';

  @override
  String get blueskyStatusDisabled => 'アカウントは無効';

  @override
  String get blueskyStatusNotLinked => 'Bluesky アカウントが連携されてないよ';

  @override
  String get blueskyUsernameRequired =>
      'Bluesky に投稿する前に divine.video ハンドルを設定してください';

  @override
  String get blueskyUsernameRequiredSubtitle =>
      'Bluesky への投稿には取得済みの username.divine.video ハンドルが必要です。';

  @override
  String get blueskyUsernameSyncPending =>
      'Divine ハンドルを取得しました。Bluesky と連携中です。少し待ってからもう一度お試しください。';

  @override
  String get blueskyStatusUnavailableRetry =>
      'Divine ハンドルを確認できませんでした。もう一度お試しください。';

  @override
  String get blueskySetUpHandle => '設定する';

  @override
  String get blueskyTemporarilyUnavailable =>
      'Bluesky への投稿は一時的に利用できません。もう一度お試しください。';

  @override
  String get searchSomethingWentWrong => 'なんかうまくいかなかった';

  @override
  String get searchTryAgain => 'もう一回';

  @override
  String get searchForLists => 'リストを検索';

  @override
  String get searchFindCuratedVideoLists => 'キュレーションされた動画リストを探そう';

  @override
  String get searchEnterQuery => '検索キーワードを入力';

  @override
  String get searchDiscoverSomethingInteresting => '面白いものを見つけよう';

  @override
  String get searchPrivateKeyWarning =>
      'That looks like a private key, so we didn\'t search for it. Never paste or share it.';

  @override
  String get searchPeopleSectionHeader => 'ユーザー';

  @override
  String get searchPeopleLoadingLabel => 'ユーザーの検索結果を読み込み中';

  @override
  String get searchTagsSectionHeader => 'タグ';

  @override
  String get searchTagsLoadingLabel => 'タグの検索結果を読み込み中';

  @override
  String get searchVideosSectionHeader => '動画';

  @override
  String get searchVideosLoadingLabel => '動画の検索結果を読み込み中';

  @override
  String get searchVideosSortOptionsLabel => '動画の検索結果を並び替え';

  @override
  String get searchVideosSortTrending => '話題';

  @override
  String get searchVideosSortLoops => 'ループが多い順';

  @override
  String get searchVideosSortEngagement => '反応が多い順';

  @override
  String get searchVideosSortRecent => '新着';

  @override
  String get searchListsSectionHeader => 'リスト';

  @override
  String get searchListsLoadingLabel => 'リスト結果を読み込み中';

  @override
  String get cameraAgeRestriction => 'コンテンツを作るには16歳以上である必要があるよ';

  @override
  String get keyImportInsecureBunkerRelay =>
      'Bunker リレーは wss:// を使ってね (ws:// は localhost のみ可)';

  @override
  String get timeNow => '今';

  @override
  String timeShortMinutes(int count) {
    return '$count分';
  }

  @override
  String timeShortHours(int count) {
    return '$count時間';
  }

  @override
  String timeShortDays(int count) {
    return '$count日';
  }

  @override
  String timeShortWeeks(int count) {
    return '$count週';
  }

  @override
  String timeShortMonths(int count) {
    return '$countヶ月';
  }

  @override
  String timeShortYears(int count) {
    return '$count年';
  }

  @override
  String get timeVerboseNow => '今';

  @override
  String timeAgo(String time) {
    return '$time前';
  }

  @override
  String get timeToday => '今日';

  @override
  String get timeYesterday => '昨日';

  @override
  String get timeJustNow => 'たった今';

  @override
  String timeMinutesAgo(int count) {
    return '$count分前';
  }

  @override
  String timeHoursAgo(int count) {
    return '$count時間前';
  }

  @override
  String timeDaysAgo(int count) {
    return '$count日前';
  }

  @override
  String get draftTimeJustNow => 'たった今';

  @override
  String get contentLabelNudity => 'ヌード';

  @override
  String get contentLabelSexualContent => '性的な内容';

  @override
  String get contentLabelPornography => 'ポルノ';

  @override
  String get contentLabelGraphicMedia => '過激なメディア';

  @override
  String get contentLabelViolence => '暴力';

  @override
  String get contentLabelSelfHarm => '自傷行為/自殺';

  @override
  String get contentLabelDrugUse => '薬物使用';

  @override
  String get contentLabelAlcohol => 'アルコール';

  @override
  String get contentLabelTobacco => 'タバコ/喫煙';

  @override
  String get contentLabelGambling => 'ギャンブル';

  @override
  String get contentLabelProfanity => '不適切な言葉';

  @override
  String get contentLabelHateSpeech => 'ヘイトスピーチ';

  @override
  String get contentLabelHarassment => 'ハラスメント';

  @override
  String get contentLabelFlashingLights => '点滅する光';

  @override
  String get contentLabelAiGenerated => 'AI生成';

  @override
  String get contentLabelDeepfake => 'ディープフェイク';

  @override
  String get contentLabelSpam => 'スパム';

  @override
  String get contentLabelScam => '詐欺';

  @override
  String get contentLabelSpoiler => 'ネタバレ';

  @override
  String get contentLabelMisleading => '誤解を招く内容';

  @override
  String get contentLabelSensitiveContent => 'センシティブな内容';

  @override
  String notificationLikedYourVideo(String actorName) {
    return '$actorNameさんがあなたの動画にいいねしました';
  }

  @override
  String notificationLikedTaggedVideo(String actorName) {
    return '$actorNameさんがあなたがタグ付けされた動画にいいねしました';
  }

  @override
  String notificationGroupLikedYourComment(String actorName) {
    return '$actorNameがあなたのコメントにいいねしました';
  }

  @override
  String notificationLikedYourComment(String actorName) {
    return '$actorNameさんがあなたのコメントにいいねしました';
  }

  @override
  String notificationCommentedOnYourVideo(String actorName) {
    return '$actorNameさんがあなたの動画にコメントしました';
  }

  @override
  String notificationStartedFollowing(String actorName) {
    return '$actorNameさんがあなたをフォローしました';
  }

  @override
  String notificationMentionedYou(String actorName) {
    return '$actorNameさんがあなたをメンションしました';
  }

  @override
  String notificationRepostedYourVideo(String actorName) {
    return '$actorNameさんがあなたの動画をリポストしました';
  }

  @override
  String notificationReturnedWithVine(String actorName) {
    return '$actorName is back with a new vine';
  }

  @override
  String notificationPostedNewVine(String actorName) {
    return '$actorNameが新しい動画を投稿しました';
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
      other: ' vine $count 件',
    );
    return '$actorName があなたの$_temp0を $listName に追加しました';
  }

  @override
  String notificationRepliedToYourComment(String actorName) {
    return '$actorNameさんがあなたのコメントに返信しました';
  }

  @override
  String get notificationAndConnector => 'と';

  @override
  String notificationOthersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '他$count人',
    );
    return '$_temp0';
  }

  @override
  String get notificationSystemUpdate => '新しいお知らせがあります';

  @override
  String get commentReplyToPrefix => 'Re:';

  @override
  String get commentsErrorLoadFailed => 'コメントを読み込めませんでした';

  @override
  String get commentsErrorNotAuthenticatedComment => 'コメントするにはログインしてください';

  @override
  String get commentsErrorPostCommentFailed => 'コメントを投稿できませんでした';

  @override
  String get commentsErrorPostReplyFailed => '返信を投稿できませんでした';

  @override
  String get commentsErrorEditFailed => 'コメントを編集できませんでした';

  @override
  String get commentsErrorNotAuthenticatedInteract => '参加するにはログインしてください';

  @override
  String get commentsErrorVoteFailed => 'コメントへの投票に失敗しました';

  @override
  String get commentsErrorBlockFailed => 'ユーザーをブロックできませんでした';

  @override
  String get commentsErrorDeleteFailed => 'コメントを削除できませんでした';

  @override
  String commentsHeaderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'コメント $count 件',
    );
    return '$_temp0';
  }

  @override
  String commentsNewCount(int count) {
    return '新着$count件';
  }

  @override
  String get commentsVideoReplyPending => '投稿中…';

  @override
  String get commentsVideoReplyPendingSemanticLabel => '動画返信を投稿しています';

  @override
  String get commentsSortRecent => '新着';

  @override
  String get commentsSortTop => '人気';

  @override
  String get commentsSortSemanticLabel => 'コメントの並び替え';

  @override
  String get commentsHiddenToggleSemanticLabel => '非表示のコメントを表示';

  @override
  String get commentsHiddenNotice => 'クリエイターがこれらのコメントを意図的に非表示にしました。';

  @override
  String get commentsHiddenNoticeOwner =>
      'これらのコメントはDivineであなたが非表示にしました。他のアプリやサイトではまだ表示されることがあるので、有害なものは報告してください。';

  @override
  String get commentHiddenReportPrompt => 'このコメントを報告もしますか？';

  @override
  String get commentHiddenReportAction => '報告';

  @override
  String get commentHiddenByCreator => 'クリエイターにより非表示';

  @override
  String get commentHiddenByYou => 'あなたにより非表示';

  @override
  String get commentOptionsHideLabel => 'コメントを非表示';

  @override
  String get commentOptionsHideSemanticLabel => '自分の動画でこのコメントを非表示にする';

  @override
  String get commentOptionsShowLabel => 'コメントを表示';

  @override
  String get commentOptionsShowSemanticLabel => '自分の動画でこのコメントを再表示する';

  @override
  String get commentsErrorModerationFailed =>
      '非表示のコメントを更新できませんでした。もう一度お試しください。';

  @override
  String get commentReply => '返信';

  @override
  String get commentReplySemanticLabel => 'コメントに返信';

  @override
  String get commentUpvoteLabel => 'コメントに賛成票';

  @override
  String get commentRemoveUpvoteLabel => '賛成票を取り消す';

  @override
  String get commentDownvoteLabel => 'コメントに反対票';

  @override
  String get commentRemoveDownvoteLabel => '反対票を取り消す';

  @override
  String get commentsInputHint => 'コメントを追加...';

  @override
  String get commentsInputHintEdit => 'コメントを編集...';

  @override
  String get commentsEmptyTitle => 'まだコメントはありません';

  @override
  String get commentsEmptySubtitle => '最初のひとことをどうぞ！';

  @override
  String get draftUntitled => '無題';

  @override
  String get contentWarningNone => 'なし';

  @override
  String get textBackgroundNone => 'なし';

  @override
  String get textBackgroundSolid => '塗りつぶし';

  @override
  String get textBackgroundHighlight => 'ハイライト';

  @override
  String get textBackgroundTransparent => '透明';

  @override
  String get textAlignLeft => '左';

  @override
  String get textAlignRight => '右';

  @override
  String get textAlignCenter => '中央';

  @override
  String get cameraPermissionWebUnsupportedTitle => 'カメラはまだWebでサポートされていません';

  @override
  String get cameraPermissionWebUnsupportedDescription =>
      'カメラでの撮影と録画は、Web版ではまだ利用できません。';

  @override
  String get cameraPermissionBackToFeed => 'フィードに戻る';

  @override
  String get cameraCouldNotStart => 'カメラを起動できませんでした';

  @override
  String get cameraNotAllowedOnMac =>
      'Divineで撮影できるのは、Macの内蔵カメラかiPhoneだけです。\nMacBookの場合は、開いてください。それ以外のMacの場合は、iPhoneを近づけてから、もう一度お試しください。';

  @override
  String get cameraUnsupportedPlatform =>
      'このプラットフォームではカメラをまだ利用できません。\n動画の閲覧と視聴はできます。';

  @override
  String get cameraPermissionErrorTitle => '権限エラー';

  @override
  String get cameraPermissionErrorDescription => '権限の確認中に問題が発生しました。';

  @override
  String get cameraPermissionRetry => '再試行';

  @override
  String get cameraPermissionAllowAccessTitle => 'カメラとマイクへのアクセスを許可';

  @override
  String get cameraPermissionAllowAccessDescription =>
      'これにより、アプリ内で動画の撮影と編集ができるようになります。それ以外の用途はありません。';

  @override
  String get cameraPermissionGoToSettings => '設定に移動';

  @override
  String get videoRecorderWhySixSecondsTitle => 'なぜ6秒なの？';

  @override
  String get videoRecorderWhySixSecondsSubtitle =>
      '短いクリップは自発性のための空間を作ります。6秒フォーマットは起きた瞬間の本物の瞬間を捉えるのに役立ちます。';

  @override
  String get videoRecorderWhySixSecondsButton => 'わかりました！';

  @override
  String get videoRecorderUploadTitle => 'なぜアップロードできないの?';

  @override
  String get videoRecorderUploadBody =>
      'Divineで見るものは人間が作ったもの。生のまま、その瞬間に撮影されたものです。高度に加工された動画やAI生成のアップロードを許可するプラットフォームとは違い、私たちはカメラ直撮りの体験の本物らしさを優先します。';

  @override
  String get videoRecorderUploadBodyDetail =>
      '作成をアプリ内に留めることで、コンテンツが本物で未編集であることをより確実に保証できます。今のところ外部ギャラリーからのアップロードは開放していません。その本物らしさを守り、コミュニティを合成コンテンツからできる限り守るためです。';

  @override
  String get videoRecorderUploadBodyCta => '本物を撮るならCaptureかClassicに切り替えてね。';

  @override
  String get videoRecorderUploadLearnMore => '認証の仕組みを見る';

  @override
  String get videoRecorderAutosaveFoundTitle => '作業中のものが見つかりました';

  @override
  String get videoRecorderAutosaveFoundSubtitle => '続きから再開しますか？';

  @override
  String get videoRecorderAutosaveContinueButton => 'はい、続ける';

  @override
  String get videoRecorderAutosaveDiscardButton => 'いいえ、新しい動画を開始';

  @override
  String get videoRecorderAutosaveRestoreFailure => '下書きを復元できませんでした';

  @override
  String get videoRecorderStopRecordingTooltip => '録画を停止';

  @override
  String get videoRecorderStartRecordingTooltip => '録画を開始';

  @override
  String get videoRecorderRecordingTapToStopLabel => '録画中。どこかタップして停止';

  @override
  String get videoRecorderTapToStartLabel => 'どこかタップして録画を開始';

  @override
  String get videoRecorderDeleteLastClipLabel => '最後のクリップを削除';

  @override
  String get videoRecorderSwitchCameraLabel => 'カメラを切り替え';

  @override
  String get videoRecorderToggleDualCameraLabel => '両方のカメラで撮影';

  @override
  String get videoRecorderDualCameraSwapLabel => 'カメラを入れ替え';

  @override
  String get videoRecorderDualCameraShapeHint => '縦長と正方形を切り替え';

  @override
  String videoRecorderZoomLevelLabel(String zoom) {
    return '$zoom× にズーム';
  }

  @override
  String get videoRecorderToggleGridLabel => 'グリッドを切り替え';

  @override
  String get videoRecorderSoundLockedHint =>
      'クリップはこのサウンドに合わせて撮影されています。別のサウンドを選ぶには、クリップを削除してください。';

  @override
  String get videoRecorderClipDeletedMessage => 'クリップをゴミ箱に移動しました';

  @override
  String get videoRecorderClipUndoLabel => '元に戻す';

  @override
  String get libraryTrashEmptyTitle => 'ゴミ箱は空です';

  @override
  String get libraryTrashEmptySubtitle => '削除されたクリップは30日間ここに保管され、その後完全に削除されます。';

  @override
  String get libraryTrashRestoreLabel => '復元';

  @override
  String get libraryTrashDeleteNowLabel => '今すぐ削除';

  @override
  String get libraryTrashEmptyAllLabel => 'ゴミ箱を空にする';

  @override
  String get libraryTrashDeleteConfirmTitle => '今すぐクリップを削除しますか？';

  @override
  String get libraryTrashDeleteConfirmMessage => 'これでクリップはゴミ箱からすぐに削除されます。';

  @override
  String get libraryTrashEmptyConfirmTitle => 'ゴミ箱を空にしますか？';

  @override
  String libraryTrashEmptyConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件のクリップ',
      one: '1件のクリップ',
    );
    return 'これでゴミ箱から$_temp0がすぐに完全に削除されます。';
  }

  @override
  String libraryTrashClipsRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件のクリップを復元しました',
      one: 'クリップを復元しました',
    );
    return '$_temp0';
  }

  @override
  String libraryTrashClipsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件のクリップを完全に削除しました',
      one: 'クリップを完全に削除しました',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderCloseLabel => '動画レコーダーを閉じる';

  @override
  String get videoRecorderContinueToEditorLabel => '動画エディタへ進む';

  @override
  String get videoRecorderCameraPreviewLabel => 'カメラプレビュー';

  @override
  String get videoRecorderCameraPreviewFocusHint => 'カメラの焦点を合わせる';

  @override
  String videoRecorderSwitchToModeLabel(String mode) {
    return '$modeモードに切り替える';
  }

  @override
  String get videoRecorderStopMotionAssembleFailed =>
      '動画を作成できませんでした。もう一度お試しください。';

  @override
  String videoRecorderStopMotionShotsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '残り$count枚',
      zero: '残り0枚',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderToggleFlashLabel => 'フラッシュを切り替え';

  @override
  String get videoRecorderCycleTimerLabel => 'タイマーを切り替え';

  @override
  String get videoRecorderToggleAspectRatioLabel => 'アスペクト比を切り替え';

  @override
  String get videoRecorderRailFlashLabel => 'フラッシュ';

  @override
  String get videoRecorderRailFlipLabel => '反転';

  @override
  String get videoRecorderRailAspectRatioLabel => 'アスペクト比';

  @override
  String get videoRecorderRailTimerLabel => 'タイマー';

  @override
  String get videoRecorderRailGhostFrameLabel => 'ゴーストフレーム';

  @override
  String get videoRecorderGhostFrameOff => 'オフ';

  @override
  String get videoRecorderGhostFrameLastTake => '最後のショット';

  @override
  String get videoRecorderGhostFrameLastTakeDescription =>
      '最後のショットが終わった位置を表示して、そこからぴったり続けられます。';

  @override
  String get videoRecorderGhostFrameLoopStart => 'ループの始まり';

  @override
  String get videoRecorderGhostFrameLoopStartDescription =>
      '動画の最初のフレームを表示します。そこで終えると、ループが途切れずにつながります。';

  @override
  String get videoRecorderRailDualCameraLabel => 'デュアルカメラ';

  @override
  String get videoRecorderRailShowOptionsLabel => 'カメラオプションを表示';

  @override
  String get videoRecorderRailHideOptionsLabel => 'カメラオプションを非表示';

  @override
  String get videoRecorderOpenCameraSettingsLabel => 'カメラ設定を開く';

  @override
  String get videoRecorderRailCameraSettingsLabel => '設定';

  @override
  String get videoRecorderCameraSettingsTitle => 'カメラ設定';

  @override
  String get videoRecorderCameraSettingsViewfinderSection => 'ファインダー';

  @override
  String get videoRecorderCameraSettingsGridLabel => 'グリッド';

  @override
  String get videoRecorderCameraSettingsGridHint => '画面を3分割する線を表示します';

  @override
  String get videoRecorderCameraSettingsGridThirds => '3分割';

  @override
  String get videoRecorderCameraSettingsGridHalves => '2分割';

  @override
  String get videoRecorderCameraSettingsGridHalvesHint => '分割画面用に中央を通る線を表示します';

  @override
  String get videoRecorderCameraSettingsGridQuarters => '4分割';

  @override
  String get videoRecorderCameraSettingsGridQuartersHint => '画面を4分割する線を表示します';

  @override
  String get videoRecorderCameraSettingsGridSquares => '方眼';

  @override
  String get videoRecorderCameraSettingsGridSquaresHint => '細かい方眼の線を表示します';

  @override
  String get videoRecorderCameraSettingsLevelLabel => '水準器';

  @override
  String get videoRecorderCameraSettingsLevelHint =>
      'カメラがまっすぐになると緑色に変わる線を表示します';

  @override
  String get videoRecorderCameraSettingsExposureSection => '露出';

  @override
  String get videoRecorderCameraSettingsBrightnessLabel => '明るさ';

  @override
  String get videoRecorderCameraSettingsExposureLockLabel => '露出をロック';

  @override
  String get videoRecorderCameraSettingsExposureLockHint => 'クリップ間で明るさを一定に保ちます';

  @override
  String get videoRecorderCameraSettingsLowLightLabel => '低照度ブースト';

  @override
  String get videoRecorderCameraSettingsLowLightHint =>
      '暗いシーンを明るくしますが、映像がカクつくことがあります';

  @override
  String get videoRecorderCameraSettingsSlowMotionSection => 'スローモーション';

  @override
  String get videoRecorderCameraSettingsSlowMotionNormal => '通常の速さ';

  @override
  String get videoRecorderCameraSettingsSlowMotionHalf => '半分の速さ';

  @override
  String get videoRecorderCameraSettingsSlowMotionQuarter => '4分の1の速さ';

  @override
  String get videoRecorderCameraSettingsSlowMotionEighth => '8分の1の速さ';

  @override
  String videoRecorderCameraSettingsSlowMotionRateHint(
    String speed,
    String fps,
  ) {
    return '$speed・${fps}fps、音声なし';
  }

  @override
  String get videoRecorderCameraSettingsSlowMotionSoundHint =>
      'オーディオを追加している間は使えません';

  @override
  String get videoRecorderCameraSettingsModeAuto => '自動';

  @override
  String get videoRecorderCameraSettingsModeManual => '手動';

  @override
  String get videoRecorderCameraSettingsManualExposureLabel => 'マニュアル露出';

  @override
  String get videoRecorderCameraSettingsManualExposureHint =>
      'ISOとシャッタースピードを自分で設定します。明るさ、低照度ブースト、オートフラッシュはオフになります。';

  @override
  String get videoRecorderCameraSettingsIsoLabel => 'ISO';

  @override
  String get videoRecorderCameraSettingsShutterLabel => 'シャッタースピード';

  @override
  String videoRecorderCameraSettingsShutterSemanticValue(String denominator) {
    return '$denominator分の1秒';
  }

  @override
  String get videoRecorderCameraSettingsFocusSection => 'フォーカス';

  @override
  String get videoRecorderCameraSettingsFocusLockLabel => 'フォーカスをロック';

  @override
  String get videoRecorderCameraSettingsFocusLockHint => 'フォーカスを現在の距離に固定します';

  @override
  String get videoRecorderCameraSettingsManualFocusLabel => 'マニュアルフォーカス';

  @override
  String get videoRecorderCameraSettingsManualFocusHint =>
      'フォーカスを自分で設定します。ドラッグ中はピントの合ったエッジが赤く表示されます。';

  @override
  String get videoRecorderCameraSettingsFocusDistanceLabel => '距離';

  @override
  String get videoRecorderCameraSettingsFocusNear => '近く';

  @override
  String get videoRecorderCameraSettingsFocusFar => '遠く';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceSection => 'ホワイトバランス';

  @override
  String get videoRecorderCameraSettingsLightLabel => '光源';

  @override
  String get videoRecorderWhiteBalanceAuto => '自動';

  @override
  String get videoRecorderWhiteBalanceIncandescent => '電球';

  @override
  String get videoRecorderWhiteBalanceFluorescent => '蛍光灯';

  @override
  String get videoRecorderWhiteBalanceDaylight => '太陽光';

  @override
  String get videoRecorderWhiteBalanceCloudy => '曇天';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockLabel => 'ホワイトバランスをロック';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockHint =>
      'クリップ間で色味を一定に保ちます';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockAutoOnlyHint =>
      '自動のときのみ使えます';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceLabel =>
      'マニュアルホワイトバランス';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceHint =>
      '色温度と色かぶりを自分で設定します。';

  @override
  String videoRecorderCameraSettingsTemperatureValue(String kelvin) {
    return '$kelvin K';
  }

  @override
  String get videoRecorderCameraSettingsLookSection => 'ルック';

  @override
  String get videoRecorderCameraSettingsSharpenHint =>
      'ファインダーには表示されず、エディタで反映されます';

  @override
  String get videoRecorderFilterOriginal => 'オリジナル';

  @override
  String get videoRecorderCameraSettingsFiltersLabel => 'フィルターを表示';

  @override
  String get videoRecorderCameraSettingsFilterHint =>
      '録画ボタンの横でフィルターを選ぶか、ファインダーをスワイプします';

  @override
  String get videoRecorderNextFilterAction => '次のフィルター';

  @override
  String get videoRecorderPreviousFilterAction => '前のフィルター';

  @override
  String videoRecorderFilterChangedAnnouncement(String name) {
    return 'フィルター：$name';
  }

  @override
  String get videoRecorderCameraSettingsMicrophoneSection => 'マイク';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomatic => '自動';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomaticHint =>
      'カメラがマイクを選びます';

  @override
  String get videoRecorderMicrophoneBuiltIn => 'スマホのマイク';

  @override
  String get videoRecorderMicrophoneWired => '有線';

  @override
  String get videoRecorderMicrophoneUsb => 'USB';

  @override
  String get videoRecorderMicrophoneBluetooth => 'Bluetooth';

  @override
  String get videoRecorderMicrophoneBluetoothHint => 'Bluetooth（録音品質が下がります）';

  @override
  String get videoRecorderCameraSettingsResetLabel => 'すべてリセット';

  @override
  String get videoRecorderCameraSettingsPictureFootnote =>
      'カメラを反転するか閉じると、露出・フォーカス・ホワイトバランスは自動に戻ります。';

  @override
  String get videoRecorderStabilizationLabel => '手ぶれ補正';

  @override
  String get videoRecorderStabilizationModeOff => 'オフ';

  @override
  String get videoRecorderStabilizationModeStandard => '標準';

  @override
  String get videoRecorderStabilizationModeCinematic => 'シネマティック';

  @override
  String get videoRecorderStabilizationModeCinematicExtended => 'シネマティック拡張';

  @override
  String get videoRecorderStabilizationModePreviewOptimized => 'プレビュー最適化';

  @override
  String get videoRecorderStabilizationModeLowLatency => '低遅延';

  @override
  String get videoRecorderStabilizationModeAuto => '自動';

  @override
  String get videoRecorderFlashValueOff => 'オフ';

  @override
  String get videoRecorderFlashValueOn => 'オン';

  @override
  String get videoRecorderFlashValueAuto => '自動';

  @override
  String get videoRecorderTimerValueOff => 'オフ';

  @override
  String get videoRecorderTimerValueThreeSeconds => '3秒';

  @override
  String get videoRecorderTimerValueFiveSeconds => '5秒';

  @override
  String get videoRecorderTimerValueTenSeconds => '10秒';

  @override
  String get videoRecorderAspectRatioValueSquare => '正方形';

  @override
  String get videoRecorderAspectRatioValueVertical => '縦型';

  @override
  String get videoRecorderCameraValueFront => '前面カメラ';

  @override
  String get videoRecorderCameraValueBack => '背面カメラ';

  @override
  String get videoRecorderLibraryEmptyLabel => 'クリップライブラリ、クリップなし';

  @override
  String videoRecorderLibraryOpenLabel(int clipCount) {
    String _temp0 = intl.Intl.pluralLogic(
      clipCount,
      locale: localeName,
      other: 'クリップライブラリを開く、$clipCountクリップ',
    );
    return '$_temp0';
  }

  @override
  String videoRecorderLibraryOpenStopMotionLabel(int frameCount) {
    String _temp0 = intl.Intl.pluralLogic(
      frameCount,
      locale: localeName,
      other: 'ストップモーションライブラリを開く、$frameCountフレーム',
      zero: 'ストップモーションライブラリを開く',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCameraLabel => 'カメラ';

  @override
  String get videoEditorOpenCameraSemanticLabel => 'カメラを開く';

  @override
  String get videoEditorLibraryLabel => 'ライブラリ';

  @override
  String get videoEditorTextLabel => 'テキスト';

  @override
  String get videoEditorDrawLabel => '描画';

  @override
  String get videoEditorCensorLabel => '目隠し';

  @override
  String get videoEditorBlurLabel => 'ぼかし';

  @override
  String get videoEditorFilterLabel => 'フィルター';

  @override
  String get videoEditorTuneLabel => '調整';

  @override
  String get videoEditorEffectsLabel => 'エフェクト';

  @override
  String get videoEditorOpenEffectsSemanticLabel => 'エフェクトエディタを開く';

  @override
  String get videoEditorEffectNone => 'なし';

  @override
  String get videoEditorEffectGlitch => 'グリッチ';

  @override
  String get videoEditorEffectVhs => 'VHS';

  @override
  String get videoEditorEffectPixelate => 'モザイク';

  @override
  String get videoEditorEffectRgbSplit => 'RGBずれ';

  @override
  String get videoEditorEffectTvStatic => '砂嵐';

  @override
  String get videoEditorEffectPixelPulse => 'ピクセルパルス';

  @override
  String get videoEditorEffectOldFilm => '古いフィルム';

  @override
  String get videoEditorEffectStrobe => 'ストロボ';

  @override
  String get videoEditorEffectNegativeFlash => 'ネガフラッシュ';

  @override
  String get videoEditorEffectVignette => 'ビネット';

  @override
  String get videoEditorEffectBlockGlitch => 'ブロックグリッチ';

  @override
  String get videoEditorEffectFilmGrain => 'フィルムグレイン';

  @override
  String get videoEditorEffectSignalInterference => '電波障害';

  @override
  String get videoEditorEffectCrt => 'ブラウン管';

  @override
  String get videoEditorEffectShake => 'シェイク';

  @override
  String get videoEditorEffectZoomPulse => 'ズームパルス';

  @override
  String get videoEditorEffectMirror => 'ミラー';

  @override
  String get videoEditorEffectKaleidoscope => '万華鏡';

  @override
  String get videoEditorEffectSplitScreen => '分割画面';

  @override
  String get videoEditorEffectWave => 'ウェーブ';

  @override
  String get videoEditorEffectGlow => 'グロー';

  @override
  String get videoEditorEffectEcho => 'エコー';

  @override
  String get videoEditorEffectTimeSplit => 'タイムスプリット';

  @override
  String get videoEditorEffectTimeMirror => 'タイムミラー';

  @override
  String get videoEditorEffectLenticular => 'レンチキュラー';

  @override
  String get videoEditorEffectLongExposure => '長時間露光';

  @override
  String get videoEditorEffectMotionOnly => '動きだけ';

  @override
  String get videoEditorEffectStutter => 'コマ落とし';

  @override
  String get videoEditorEffectTimeWarp => 'タイムワープ';

  @override
  String get videoEditorEffectCloneTrail => 'クローントレイル';

  @override
  String get videoEditorEffectTapeRewind => 'テープ巻き戻し';

  @override
  String get videoEditorEffectDatamosh => 'データモッシュ';

  @override
  String get videoEditorEffectPixelSort => 'ピクセルソート';

  @override
  String get videoEditorEffectDeepFried => 'ディープフライド';

  @override
  String get videoEditorEffectPixelStretch => 'ピクセルストレッチ';

  @override
  String get videoEditorEffectFisheye => '魚眼';

  @override
  String get videoEditorEffectPinch => 'つまむ';

  @override
  String get videoEditorEffectDrops => 'しずく';

  @override
  String get videoEditorEffectLightLeak => '光漏れ';

  @override
  String get videoEditorEffectLightRays => '光芒';

  @override
  String get videoEditorEffectAnamorphic => 'アナモルフィック';

  @override
  String get videoEditorEffectPrism => 'プリズム';

  @override
  String get videoEditorEffectWindowLight => '窓の光';

  @override
  String get videoEditorEffectSpotlight => 'スポットライト';

  @override
  String get videoEditorEffectDisco => 'ディスコ';

  @override
  String get videoEditorEffectLaser => 'レーザー';

  @override
  String get videoEditorEffectLightning => '稲妻';

  @override
  String get videoEditorEffectLensFlare => 'レンズフレア';

  @override
  String get videoEditorEffectPoliceLights => 'パトランプ';

  @override
  String get videoEditorEffectAurora => 'オーロラ';

  @override
  String get videoEditorEffectFirelight => '焚き火の明かり';

  @override
  String get videoEditorEffectBlackLight => 'ブラックライト';

  @override
  String get videoEditorEffectInstantPhoto => 'インスタント写真';

  @override
  String get videoEditorEffectWebcam => 'ウェブカメラ2005';

  @override
  String get videoEditorEffectBrokenScreen => '割れた画面';

  @override
  String get videoEditorEffectDigitalRain => 'デジタルレイン';

  @override
  String get videoEditorEffectChalkboard => '黒板';

  @override
  String get videoEditorEffectUnderwater => '水中';

  @override
  String get videoEditorEffectBlackHole => 'ブラックホール';

  @override
  String get videoEditorEffectInsectEye => '昆虫の目';

  @override
  String get videoEditorEffectStarGlint => '星のきらめき';

  @override
  String get videoEditorEffectTilt3d => '3Dチルト';

  @override
  String get videoEditorEffectFrozenWindow => 'フリーズウィンドウ';

  @override
  String get videoEditorEffectPixelDust => 'ピクセルダスト';

  @override
  String get videoEditorEffectRobotVision => 'ロボットビジョン';

  @override
  String get videoEditorEffectKnitted => 'ニット';

  @override
  String get videoEditorEffectLineRelief => 'ラインレリーフ';

  @override
  String get videoEditorEffectFunhouseMirror => 'ゆがんだ鏡';

  @override
  String get videoEditorEffectMirrorLake => '鏡の湖';

  @override
  String get videoEditorEffectFrost => '霜の花';

  @override
  String get videoEditorEffectNeonFrame => 'ネオンフレーム';

  @override
  String get videoEditorEffectPassingCar => '通り過ぎる車';

  @override
  String get videoEditorEffectPhotoRain => 'フォトレイン';

  @override
  String get videoEditorEffectScratchArt => 'スクラッチアート';

  @override
  String get videoEditorEffectVinyl => 'レコード';

  @override
  String get videoEditorEffectSandstorm => '砂嵐';

  @override
  String get videoEditorEffectSnow => '雪';

  @override
  String get videoEditorEffectConfetti => '紙吹雪';

  @override
  String get videoEditorEffectHearts => 'ハート';

  @override
  String get videoEditorEffectSparkles => 'キラキラ';

  @override
  String get videoEditorEffectRain => '雨';

  @override
  String get videoEditorEffectLeaves => '落ち葉';

  @override
  String get videoEditorEffectBlossoms => '桜';

  @override
  String get videoEditorEffectBubbles => 'シャボン玉';

  @override
  String get videoEditorEffectBokeh => '玉ボケ';

  @override
  String get videoEditorEffectMusicNotes => '音符';

  @override
  String get videoEditorEffectStars => '星';

  @override
  String get videoEditorEffectFireflies => 'ホタル';

  @override
  String get videoEditorEffectEmbers => '火の粉';

  @override
  String get videoEditorEffectMoney => 'お札';

  @override
  String get videoEditorEffectBalloons => '風船';

  @override
  String get videoEditorEffectEmojiRain => '絵文字の雨';

  @override
  String get videoEditorEffectFireworks => '花火';

  @override
  String get videoEditorEffectFog => '霧';

  @override
  String get videoEditorEffectButterflies => '蝶';

  @override
  String get videoEditorEffectFlames => '炎';

  @override
  String get videoEditorEffectShootingStars => '流れ星';

  @override
  String get videoEditorEffectPaperPlanes => '紙飛行機';

  @override
  String get videoEditorEffectStreamers => '紙テープ';

  @override
  String get videoEditorEffectDandelions => 'たんぽぽの綿毛';

  @override
  String get videoEditorEffectBats => 'コウモリ';

  @override
  String get videoEditorEffectStarFlight => 'スターフライト';

  @override
  String get videoEditorEffectColorPowder => 'カラーパウダー';

  @override
  String get videoEditorEffectTiltShift => 'ティルトシフト';

  @override
  String get videoEditorEffectZoomBlur => 'ズームブラー';

  @override
  String get videoEditorEffectSpinBlur => 'スピンブラー';

  @override
  String get videoEditorEffectHandheldSway => '手持ちカメラ風';

  @override
  String get videoEditorEffectSpeedLines => '集中線';

  @override
  String get videoEditorEffectShockwave => '衝撃波';

  @override
  String get videoEditorEffectSubwoofer => 'サブウーファー';

  @override
  String get videoEditorEffectHeartbeat => '鼓動';

  @override
  String get videoEditorEffectSlowZoom => 'スローズーム';

  @override
  String get videoEditorEffectPlasma => 'プラズマ';

  @override
  String get videoEditorEffectEnergyWave => 'エネルギー波';

  @override
  String get videoEditorEffectSmokeBurst => 'スモークバースト';

  @override
  String get videoEditorEffectComic => 'コミック';

  @override
  String get videoEditorEffectSwirl => '渦巻き';

  @override
  String get videoEditorEffectRipple => '波紋';

  @override
  String get videoEditorEffectFlutedGlass => 'モールガラス';

  @override
  String get videoEditorEffectFrostedGlass => 'すりガラス';

  @override
  String get videoEditorEffectTunnel => 'トンネル';

  @override
  String get videoEditorEffectSpiralTunnel => 'スパイラルトンネル';

  @override
  String get videoEditorEffectHeatHaze => '陽炎';

  @override
  String get videoEditorEffectShatteredGlass => '割れたガラス';

  @override
  String get videoEditorEffectTinyPlanet => 'リトルプラネット';

  @override
  String get videoEditorEffectEightBit => '8ビット';

  @override
  String get videoEditorEffectAnaglyph => '3Dメガネ';

  @override
  String get videoEditorEffectCamcorder => 'ビデオカメラ';

  @override
  String get videoEditorEffectHandheld => '携帯ゲーム機の画面';

  @override
  String get videoEditorEffectFilmBurn => 'フィルム焼け';

  @override
  String get videoEditorEffectLedWall => 'LEDビジョン';

  @override
  String get videoEditorEffectCctv => '防犯カメラ';

  @override
  String get videoEditorEffectRiso => 'リソグラフ';

  @override
  String get videoEditorEffectPopArt => 'ポップアート';

  @override
  String get videoEditorEffectPaperCut => '切り絵';

  @override
  String get videoEditorEffectCrossStitch => 'クロスステッチ';

  @override
  String get videoEditorEffectBricks => 'ブロック';

  @override
  String get videoEditorEffectWatercolor => '水彩';

  @override
  String get videoEditorEffectOilPaint => '油絵';

  @override
  String get videoEditorEffectPencilSketch => '鉛筆スケッチ';

  @override
  String get videoEditorEffectNeonEdges => 'ネオンエッジ';

  @override
  String get videoEditorEffectAscii => 'ASCII';

  @override
  String get videoEditorEffectStainedGlass => 'ステンドグラス';

  @override
  String get videoEditorEffectThermal => 'サーモグラフィ';

  @override
  String get videoEditorEffectNightVision => 'ナイトビジョン';

  @override
  String get videoEditorEffectXRay => 'X線';

  @override
  String get videoEditorEffectHologram => 'ホログラム';

  @override
  String get videoEditorEffectEmboss => 'エンボス';

  @override
  String get videoEditorEffectBlueprint => '青写真';

  @override
  String get videoEditorEffectTealOrange => 'ティール＆オレンジ';

  @override
  String get videoEditorEffectWarmFilm => 'ウォームフィルム';

  @override
  String get videoEditorEffectSlideFilm => 'リバーサルフィルム';

  @override
  String get videoEditorEffectCoolFilm => 'クールフィルム';

  @override
  String get videoEditorEffectMatte => 'マット';

  @override
  String get videoEditorEffectBleachBypass => '銀残し';

  @override
  String get videoEditorEffectCrossProcess => 'クロスプロセス';

  @override
  String get videoEditorEffectGoldenHour => 'ゴールデンアワー';

  @override
  String get videoEditorEffectMoonlight => '月明かり';

  @override
  String get videoEditorEffectSilver => 'シルバー';

  @override
  String get videoEditorEffectInfrared => '赤外線';

  @override
  String get videoEditorEffectHorror => 'ホラー';

  @override
  String get videoEditorEffectColorSplash => 'パートカラー';

  @override
  String get videoEditorEffectCyberpunk => 'サイバーパンク';

  @override
  String get videoEditorEffectVaporwave => 'ヴェイパーウェイヴ';

  @override
  String get videoEditorEffectRainbowCycle => '虹色サイクル';

  @override
  String get videoEditorEffectCategoryRetro => 'レトロ';

  @override
  String get videoEditorEffectCategoryArt => 'アート';

  @override
  String get videoEditorEffectCategoryGlitch => 'グリッチ';

  @override
  String get videoEditorEffectCategoryDistort => 'ゆがみ';

  @override
  String get videoEditorEffectCategoryLight => '光';

  @override
  String get videoEditorEffectCategoryMotion => 'モーション';

  @override
  String get videoEditorEffectCategoryTime => '時間';

  @override
  String get videoEditorEffectCategoryParticles => 'パーティクル';

  @override
  String get videoEditorEffectCategoryLooks => 'ルック';

  @override
  String get videoEditorEffectCategoryIntro => 'イントロ';

  @override
  String get videoEditorEffectCategoryOutro => 'アウトロ';

  @override
  String get videoEditorEffectCategoryFavorites => 'お気に入り';

  @override
  String get videoEditorEffectCategoryOnVideo => 'この動画で使用中';

  @override
  String get videoEditorEffectCategoryRecent => '最近使ったもの';

  @override
  String videoEditorEffectAddToFavorites(String effect) {
    return '$effectをお気に入りに追加';
  }

  @override
  String videoEditorEffectRemoveFromFavorites(String effect) {
    return '$effectをお気に入りから削除';
  }

  @override
  String videoEditorEffectAddedToFavorites(String effect) {
    return '$effectをお気に入りに追加しました';
  }

  @override
  String videoEditorEffectRemovedFromFavorites(String effect) {
    return '$effectをお気に入りから削除しました';
  }

  @override
  String get videoEditorEffectFavoriteFailed => 'お気に入りを更新できませんでした。もう一度お試しください。';

  @override
  String get videoEditorEffectShapeFadeColor => 'フェードの色（黒から白）';

  @override
  String get videoEditorEffectShapeCircleSoftness => 'エッジのやわらかさ';

  @override
  String get videoEditorEffectShapeCinemaBars => 'バーの数';

  @override
  String get videoEditorEffectShapeCurtainFolds => 'ひだの数';

  @override
  String get videoEditorEffectShapeFocusBlur => 'ぼかしの強さ';

  @override
  String get videoEditorEffectShapeTvGlow => 'グローの大きさ';

  @override
  String get videoEditorEffectShapeCountdownWear => 'フィルムの傷み';

  @override
  String get videoEditorEffectShapeGlitchBlocks => 'ブロックの形（正方形から細い帯）';

  @override
  String get videoEditorEffectShapePixelateSize => 'ピクセルの大きさ';

  @override
  String get videoEditorEffectShapeShutterBlades => '羽根の数';

  @override
  String get videoEditorEffectShapeBlindsSlats => '羽根の数';

  @override
  String get videoEditorEffectShapeInkDrops => 'インクのしずくの数';

  @override
  String get videoEditorEffectShapeZipperTeeth => '歯の大きさ';

  @override
  String get videoEditorEffectShapeFogDensity => '曇りの濃さ';

  @override
  String get videoEditorEffectShapeWipes => '拭く回数';

  @override
  String get videoEditorEffectShapeFlakeSize => '雪の大きさ';

  @override
  String get videoEditorEffectShapeCoinSize => 'コインの大きさ';

  @override
  String get videoEditorEffectShapeBalloonSize => '風船の大きさ';

  @override
  String get videoEditorEffectShapeCloudSize => '雲の大きさ';

  @override
  String get videoEditorEffectShapePetalSize => '花びらの大きさ';

  @override
  String get videoEditorEffectFadeIn => 'フェードイン';

  @override
  String get videoEditorEffectFadeOut => 'フェードアウト';

  @override
  String get videoEditorEffectCircleOpen => 'サークルオープン';

  @override
  String get videoEditorEffectCircleClose => 'サークルクローズ';

  @override
  String get videoEditorEffectCinemaOpen => 'シネマオープン';

  @override
  String get videoEditorEffectCinemaClose => 'シネマクローズ';

  @override
  String get videoEditorEffectCurtainOpen => 'カーテンオープン';

  @override
  String get videoEditorEffectCurtainClose => 'カーテンクローズ';

  @override
  String get videoEditorEffectFocusIn => 'フォーカスイン';

  @override
  String get videoEditorEffectFocusOut => 'フォーカスアウト';

  @override
  String get videoEditorEffectTvOn => 'テレビオン';

  @override
  String get videoEditorEffectTvOff => 'テレビオフ';

  @override
  String get videoEditorEffectCountdown => 'カウントダウン';

  @override
  String get videoEditorEffectGlitchIn => 'グリッチイン';

  @override
  String get videoEditorEffectGlitchOut => 'グリッチアウト';

  @override
  String get videoEditorEffectPixelateIn => 'モザイクイン';

  @override
  String get videoEditorEffectPixelateOut => 'モザイクアウト';

  @override
  String get videoEditorEffectShutterOpen => 'シャッターオープン';

  @override
  String get videoEditorEffectShutterClose => 'シャッタークローズ';

  @override
  String get videoEditorEffectBlindsOpen => 'ブラインドオープン';

  @override
  String get videoEditorEffectBlindsClose => 'ブラインドクローズ';

  @override
  String get videoEditorEffectEyesOpen => '目を開ける';

  @override
  String get videoEditorEffectEyesClose => '目を閉じる';

  @override
  String get videoEditorEffectInkIn => 'インクイン';

  @override
  String get videoEditorEffectInkOut => 'インクアウト';

  @override
  String get videoEditorEffectZipperOpen => 'ジッパーオープン';

  @override
  String get videoEditorEffectZipperClose => 'ジッパークローズ';

  @override
  String get videoEditorEffectBurnIn => 'バーンイン';

  @override
  String get videoEditorEffectBurnOut => 'バーンアウト';

  @override
  String get videoEditorEffectFoggyGlass => '曇りガラス';

  @override
  String get videoEditorEffectFoggedUp => '曇っていく窓';

  @override
  String get videoEditorEffectSnowWiper => '雪かきワイパー';

  @override
  String get videoEditorEffectSnowedIn => '雪に埋もれる';

  @override
  String get videoEditorEffectDayNight => '昼と夜';

  @override
  String get videoEditorEffectFourSeasons => '四季';

  @override
  String get videoEditorEffectCube => 'キューブ';

  @override
  String get videoEditorEffectBurningMotion => '燃える動き';

  @override
  String get videoEditorEffectEmojiMosaic => '絵文字モザイク';

  @override
  String get videoEditorEffectSandDrawing => '砂の絵';

  @override
  String get videoEditorEffectSnowCover => '雪景色';

  @override
  String get videoEditorEffectSparkler => '手持ち花火';

  @override
  String get videoEditorEffectGhosts => 'おばけ';

  @override
  String get videoEditorEffectEndlessZoom => '無限ズーム';

  @override
  String get videoEditorEffectZoetrope => 'ゾートロープ';

  @override
  String get videoEditorEffectDoodleNotebook => '落書きノート';

  @override
  String get videoEditorEffectHeartBokeh => 'ハートの玉ボケ';

  @override
  String get videoEditorEffectConfettiCannon => '紙吹雪キャノン';

  @override
  String get videoEditorEffectScratchOff => 'スクラッチで削る';

  @override
  String get videoEditorEffectScratchCard => 'スクラッチカード';

  @override
  String get videoEditorEffectBalloonsAway => '風船が飛んでいく';

  @override
  String get videoEditorEffectBalloonWall => '風船の壁';

  @override
  String get videoEditorEffectCloudsPart => '雲が晴れる';

  @override
  String get videoEditorEffectCloudsClose => '雲に包まれる';

  @override
  String get videoEditorEffectPetalsAway => '舞い散る花びら';

  @override
  String get videoEditorEffectRosePetals => 'バラの花びら';

  @override
  String get videoEditorFilterCategoryNatural => 'ナチュラル';

  @override
  String get videoEditorFilterCategoryVibrant => 'ビビッド';

  @override
  String get videoEditorFilterCategoryWarm => 'ウォーム';

  @override
  String get videoEditorFilterCategoryCool => 'クール';

  @override
  String get videoEditorFilterCategoryVintage => 'ヴィンテージ';

  @override
  String get videoEditorFilterCategoryBlackAndWhite => 'モノクロ';

  @override
  String get videoEditorFilterCategoryTints => 'ティント';

  @override
  String get videoEditorEffectSearchHint => 'エフェクトを検索';

  @override
  String get videoEditorEffectSearchNoResults => 'エフェクトが見つかりません。別の言葉を試してください。';

  @override
  String get videoEditorFilterSearchHint => 'フィルターを検索';

  @override
  String get videoEditorFilterSearchNoResults => 'フィルターが見つかりません。別の言葉を試してください。';

  @override
  String get videoEditorPickerSearchClose => '検索を閉じる';

  @override
  String get videoEditorFilterSettingsOpen => 'フィルター設定';

  @override
  String get videoEditorFilterLightTitle => 'ライト';

  @override
  String get videoEditorFilterLightReset => 'ライトをリセット';

  @override
  String get videoEditorFilterColorReset => 'カラーをリセット';

  @override
  String get videoEditorFilterOverlayTitle => 'オーバーレイ';

  @override
  String get videoEditorFilterOverlayReset => 'オーバーレイをリセット';

  @override
  String get videoEditorFilterCastTitle => '色味';

  @override
  String get videoEditorFilterCastReset => '色味をリセット';

  @override
  String get videoEditorFilterBalanceTitle => 'カラーバランス';

  @override
  String get videoEditorFilterBalanceReset => 'カラーバランスをリセット';

  @override
  String videoEditorFilterSettingsNumberedTitle(String title, String number) {
    return '$title $number';
  }

  @override
  String get videoEditorDropsCountLabel => '数';

  @override
  String get videoEditorDropsSizeLabel => 'サイズ';

  @override
  String get videoEditorDropsSpeedLabel => '速度';

  @override
  String get videoEditorDropsFrostLabel => 'すりガラス';

  @override
  String get videoEditorDropsFringesLabel => '色のにじみ';

  @override
  String get videoEditorDropsShuffle => 'シャッフル';

  @override
  String get videoEditorEffectsTimeReplaced =>
      '時間エフェクトとデータモッシュは一度にひとつだけ。ふたつ重ねると書き出し後の見え方が変わるので、ここではもう一方を置き換えました。';

  @override
  String get videoEditorEffectsTimeNotDuplicated =>
      '時間エフェクトとデータモッシュは一度にひとつだけ。ふたつ重ねると書き出し後の見え方が変わります。';

  @override
  String get videoEditorEffectsOnBeat => 'ビートに合わせる';

  @override
  String get videoEditorEffectsOnBeatFinding => 'ビートを検出中…';

  @override
  String get videoEditorEffectsOnBeatNoBeat => 'このサウンドには一定のビートがありません';

  @override
  String get videoEditorEffectsOnBeatNoSound => '音楽を追加するか、クリップの音をオンにしてください';

  @override
  String get videoEditorEffectsFollowSound => 'サウンドに反応';

  @override
  String get videoEditorEffectsFollowSoundOff => 'オフ';

  @override
  String get videoEditorEffectsFollowSoundWhole => 'すべて';

  @override
  String get videoEditorEffectsFollowSoundBass => '低音';

  @override
  String get videoEditorEffectsFollowSoundMids => '中音';

  @override
  String get videoEditorEffectsFollowSoundHighs => '高音';

  @override
  String get videoEditorEffectsFollowSoundListening => 'サウンドを解析中…';

  @override
  String get videoEditorEffectsFollowSoundFailed =>
      'サウンドを読み取れなかったため、エフェクトは一定のままです';

  @override
  String get videoEditorEffectSettingsOpen => 'エフェクト設定';

  @override
  String videoEditorEffectSettingsTitle(String effect) {
    return '設定：$effect';
  }

  @override
  String videoEditorEffectSeconds(String seconds) {
    return '$seconds秒';
  }

  @override
  String get videoEditorEffectHitDuration => '長さ';

  @override
  String get videoEditorEffectHitRepeat => '繰り返し';

  @override
  String get videoEditorEffectHitOnce => '1回だけ（タイムライン上でエフェクトが始まる位置）';

  @override
  String get videoEditorEffectHitInterval => '間隔';

  @override
  String get videoEditorEffectLookTitle => '見た目';

  @override
  String get videoEditorEffectHitHorizontal => '横の位置';

  @override
  String get videoEditorEffectHitVertical => '縦の位置';

  @override
  String get videoEditorEffectHitReach => '範囲';

  @override
  String get videoEditorEffectHitShake => '揺れ';

  @override
  String get videoEditorEffectHitPunch => 'ズームの衝撃';

  @override
  String get videoEditorEffectLookReset => '見た目をリセット';

  @override
  String get videoEditorEffectTimingTitle => 'タイミング';

  @override
  String get videoEditorEffectTimingReset => 'タイミングをリセット';

  @override
  String get videoEditorEffectMotionTitle => '動き';

  @override
  String get videoEditorEffectMotionReset => '動きをリセット';

  @override
  String get videoEditorEffectSettingFocus => 'ピント';

  @override
  String get videoEditorEffectSettingWidth => '幅';

  @override
  String get videoEditorEffectSettingDirection => '向き';

  @override
  String get videoEditorEffectSettingHorizontal => '横';

  @override
  String get videoEditorEffectSettingVertical => '縦';

  @override
  String get videoEditorEffectSettingClockwise => '時計回り';

  @override
  String get videoEditorEffectSettingAnticlockwise => '反時計回り';

  @override
  String get videoEditorEffectSettingZoomIn => 'ズームイン';

  @override
  String get videoEditorEffectSettingZoomOut => 'ズームアウト';

  @override
  String get videoEditorEffectSettingSpacing => '間隔';

  @override
  String get videoEditorEffectSettingAngle => '角度';

  @override
  String get videoEditorEffectSettingHue => '色相';

  @override
  String get videoEditorEffectSettingLength => '長さ';

  @override
  String get videoEditorEffectSettingSensitivity => '感度';

  @override
  String get videoEditorEffectSettingPosition => '位置';

  @override
  String get videoEditorEffectSettingWind => '風';

  @override
  String get videoEditorEffectSettingDotSize => 'ドットの大きさ';

  @override
  String get videoEditorEffectSettingOutline => '輪郭';

  @override
  String get videoEditorEffectSettingDepth => '深さ';

  @override
  String get videoEditorEffectSettingLevels => '階調';

  @override
  String get videoEditorEffectSettingPixelSize => 'ピクセルの大きさ';

  @override
  String get videoEditorEffectSettingOffset => 'ずれ';

  @override
  String get videoEditorEffectSettingBrushSize => '筆の大きさ';

  @override
  String get videoEditorEffectSettingDensity => '密度';

  @override
  String get videoEditorEffectSettingGrain => '粒子';

  @override
  String get videoEditorEffectSettingGrid => 'グリッド';

  @override
  String get videoEditorEffectSettingLayers => '層';

  @override
  String get videoEditorEffectSettingShadow => '影';

  @override
  String get videoEditorEffectSettingFirstInk => '1色目';

  @override
  String get videoEditorEffectSettingSecondInk => '2色目';

  @override
  String get videoEditorEffectSettingLeftLight => '左のライト';

  @override
  String get videoEditorEffectSettingRightLight => '右のライト';

  @override
  String get videoEditorEffectSettingColors => '色';

  @override
  String get videoEditorEffectSettingOriginalColors => '元の色';

  @override
  String get videoEditorEffectSettingSingleColor => '単色';

  @override
  String get videoEditorEffectSettingDelay => '遅れ';

  @override
  String get videoEditorEffectSettingDown => '下へ';

  @override
  String get videoEditorEffectSettingUp => '上へ';

  @override
  String get videoEditorEffectSettingRight => '右へ';

  @override
  String get videoEditorEffectSettingLeft => '左へ';

  @override
  String get videoEditorEffectSettingFrequency => '頻度';

  @override
  String get videoEditorEffectSettingDistance => '距離';

  @override
  String get videoEditorEffectSettingScanlines => '走査線';

  @override
  String get videoEditorEffectSettingGrainSize => '粒子の大きさ';

  @override
  String get videoEditorEffectSettingSepia => 'セピア';

  @override
  String get videoEditorEffectSettingFlicker => 'ちらつき';

  @override
  String get videoEditorEffectSettingGlow => 'グロー';

  @override
  String get videoEditorEffectSettingVignette => '周辺減光';

  @override
  String get videoEditorEffectSettingTempo => 'テンポ';

  @override
  String get videoEditorEffectSettingWavelength => '波長';

  @override
  String get videoEditorEffectSettingRecLight => '点滅するREC';

  @override
  String get videoEditorEffectSettingDateStamp => '日付表示';

  @override
  String get videoEditorEffectSettingDate => '日付';

  @override
  String get videoEditorEffectSettingDateFormat => '表示形式';

  @override
  String get videoEditorEffectSettingTime => '時刻';

  @override
  String get videoEditorEffectSettingLightShade => '明るい色';

  @override
  String get videoEditorEffectSettingDarkShade => '暗い色';

  @override
  String get videoEditorEffectSettingRange => '範囲';

  @override
  String get videoEditorEffectSettingSoftness => 'ぼかし';

  @override
  String get videoEditorEffectSettingShape => '図形';

  @override
  String get videoEditorEffectSettingLoop => '無限大';

  @override
  String get videoEditorEffectSettingEmoji => '絵文字';

  @override
  String get videoEditorEffectSettingMoreEmoji => 'その他の絵文字';

  @override
  String get videoEditorEffectSettingRoll => '傾き';

  @override
  String get videoEditorEffectSettingStrength => '強さ';

  @override
  String videoEditorEffectOnBeatLabel(String effect) {
    return '$effect（ビート）';
  }

  @override
  String get videoEditorOpenTuneSemanticLabel => '調整エディターを開く';

  @override
  String get videoEditorTuneBrightness => '明るさ';

  @override
  String get videoEditorTuneContrast => 'コントラスト';

  @override
  String get videoEditorTuneSaturation => '彩度';

  @override
  String get videoEditorTuneExposure => '露出';

  @override
  String get videoEditorTuneHue => '色相';

  @override
  String get videoEditorTuneTemperature => '色温度';

  @override
  String get videoEditorTuneTint => '色かぶり';

  @override
  String get videoEditorTuneFade => 'フェード';

  @override
  String get videoEditorTuneHighlights => 'ハイライト';

  @override
  String get videoEditorTuneShadows => 'シャドウ';

  @override
  String get videoEditorTuneVibrance => '自然な彩度';

  @override
  String get videoEditorTuneSharpen => 'シャープネス';

  @override
  String get videoEditorTuneColor => 'カラー';

  @override
  String get videoEditorTuneCurve => 'カーブ';

  @override
  String get videoEditorTuneLightness => '輝度';

  @override
  String get videoEditorTuneColorRed => 'レッド';

  @override
  String get videoEditorTuneColorOrange => 'オレンジ';

  @override
  String get videoEditorTuneColorYellow => 'イエロー';

  @override
  String get videoEditorTuneColorGreen => 'グリーン';

  @override
  String get videoEditorTuneColorAqua => 'アクア';

  @override
  String get videoEditorTuneColorBlue => 'ブルー';

  @override
  String get videoEditorTuneColorPurple => 'パープル';

  @override
  String get videoEditorTuneColorMagenta => 'マゼンタ';

  @override
  String get videoEditorTuneCurveRgb => 'RGB';

  @override
  String get videoEditorTuneCurveBlacks => '黒レベル';

  @override
  String get videoEditorTuneCurveMidtones => '中間調';

  @override
  String get videoEditorTuneCurveWhites => '白レベル';

  @override
  String get videoEditorTuneChanged => '変更済み';

  @override
  String get videoEditorAudioLabel => 'オーディオ';

  @override
  String get videoEditorAddTitle => '追加';

  @override
  String get videoEditorOpenLibrarySemanticLabel => 'ライブラリを開く';

  @override
  String get videoEditorOpenAudioSemanticLabel => 'オーディオエディタを開く';

  @override
  String get videoEditorCaptionsLabel => '字幕';

  @override
  String get videoEditorOpenCaptionsSemanticLabel => '字幕エディタを開く';

  @override
  String get videoEditorCaptionsStyleTab => 'スタイル';

  @override
  String get videoEditorCaptionsCcOnly => 'CCのみ';

  @override
  String get videoEditorCaptionsCcOnlyHint => '視聴者は字幕のオン・オフを切り替えられます。';

  @override
  String get videoEditorCaptionsBurnedInHint => '字幕は動画に固定され、常に表示されます。';

  @override
  String get videoEditorCaptionsCueStart => '開始';

  @override
  String get videoEditorCaptionsCueEnd => '終了';

  @override
  String get videoEditorCaptionsTimelineSemanticLabel => '動画内の位置';

  @override
  String get videoEditorCaptionsPresetCustom => 'カスタム';

  @override
  String get videoEditorCaptionsCustomStyleTitle => 'カスタムスタイル';

  @override
  String get videoEditorCaptionsCustomApply => '適用';

  @override
  String get videoEditorCaptionsCustomFont => 'フォント';

  @override
  String get videoEditorCaptionsCustomTextColor => '文字色';

  @override
  String get videoEditorCaptionsCustomBackground => '背景';

  @override
  String get videoEditorCaptionsCustomBackgroundColor => '背景色';

  @override
  String get videoEditorCaptionsCustomHighlightColor => 'ハイライト色';

  @override
  String get videoEditorCaptionsCustomAnimation => 'アニメーション';

  @override
  String get videoEditorCaptionsAnimationNone => 'なし';

  @override
  String get videoEditorCaptionsAnimationFade => 'フェード';

  @override
  String get videoEditorCaptionsAnimationPop => 'ポップ';

  @override
  String get videoEditorCaptionsAnimationSpring => 'スプリング';

  @override
  String get videoEditorCaptionsAnimationKaraoke => 'カラオケ';

  @override
  String get videoEditorCaptionsEditTitle => '字幕';

  @override
  String get videoEditorCaptionsGeneratingTitle => '音声を聞き取っています…';

  @override
  String get videoEditorCaptionsGeneratingSubtitle => '音声から字幕の候補を作成しています。';

  @override
  String get videoEditorCaptionsReadyAnnouncement => '字幕の準備ができました';

  @override
  String get videoEditorCaptionsNoSpeechTitle => '音声が聞き取れませんでした';

  @override
  String get videoEditorCaptionsNoSpeechSubtitle => '字幕は自分で書くこともできます。';

  @override
  String get videoEditorCaptionsUnavailableTitle => 'この端末では音声認識を利用できません';

  @override
  String get videoEditorCaptionsUnavailableSubtitle => '字幕は自分で書けます。';

  @override
  String get videoEditorCaptionsNotAuthorizedTitle => '音声認識が許可されていません';

  @override
  String get videoEditorCaptionsNotAuthorizedSubtitle =>
      '設定で有効にするか、字幕を自分で書いてください。';

  @override
  String get videoEditorCaptionsFailedTitle => '今回は文字起こしができませんでした';

  @override
  String get videoEditorCaptionsFailedSubtitle => '字幕は自分で書けます。';

  @override
  String get videoEditorCaptionsStartEmptyButton => '自分で字幕を書く';

  @override
  String get videoEditorCaptionsAddCue => '字幕を追加';

  @override
  String get videoEditorCaptionsCueTextHint => '字幕テキスト';

  @override
  String get videoEditorCaptionsDeleteTrack => 'すべての字幕を削除';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmTitle => '字幕を削除しますか?';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmSubtitle =>
      'すべてのテキストとタイミングが失われます。';

  @override
  String get videoEditorCaptionsCloseSemanticLabel => '字幕エディタを閉じる';

  @override
  String get videoEditorCaptionsDoneSemanticLabel => '字幕を確定';

  @override
  String get videoEditorCaptionsPresetTitle => '字幕スタイル';

  @override
  String get videoEditorCaptionsPresetSaved => '保存済み';

  @override
  String get videoEditorCaptionsSavedStylesTitle => '保存したスタイル';

  @override
  String get videoEditorCaptionsSavedStylesSaveCurrent => '現在のスタイルを保存';

  @override
  String get videoEditorCaptionsSavedStylesEmpty =>
      'まだ保存されたスタイルはありません。カスタムスタイルを作ってここに保存すると、次の動画でも同じ見た目を使えます。';

  @override
  String get videoEditorCaptionsSavedStylesLoadFailed => '保存したスタイルを読み込めませんでした。';

  @override
  String get videoEditorCaptionsSavedStyleNameLabel => 'スタイル名';

  @override
  String get videoEditorCaptionsSavedStyleSaveTitle => 'スタイルを保存';

  @override
  String get videoEditorCaptionsSavedStyleSaveAction => '保存';

  @override
  String get videoEditorCaptionsSavedStyleRenameTitle => 'スタイル名を変更';

  @override
  String get videoEditorCaptionsSavedStyleRenameAction => '名前を変更';

  @override
  String videoEditorCaptionsSavedStyleDeleteConfirmTitle(String name) {
    return '「$name」を削除しますか？';
  }

  @override
  String get videoEditorCaptionsSavedStyleDeleteConfirmMessage =>
      'このスタイルをすでに使っている字幕の見た目は変わりません。';

  @override
  String videoEditorCaptionsSavedStyleApplySemanticLabel(String name) {
    return '$name を適用';
  }

  @override
  String videoEditorCaptionsSavedStyleOptionsSemanticLabel(String name) {
    return '$name のその他のオプション';
  }

  @override
  String videoEditorCaptionsSavedStyleReorderSemanticLabel(String name) {
    return 'ドラッグして $name を並べ替え';
  }

  @override
  String videoEditorCaptionsSavedStyleSaved(String name) {
    return '「$name」として保存しました';
  }

  @override
  String get videoEditorCaptionsSavedStyleSaveFailed => 'スタイルを保存できませんでした。';

  @override
  String get videoEditorTitleStylesLabel => 'スタイル';

  @override
  String get videoEditorTitleStylesButtonSemanticLabel => 'このテキストの保存済みスタイル';

  @override
  String get videoEditorTitleSavedStylesEmpty =>
      'まだ保存されたスタイルはありません。テキストを好みの見た目に整えてここに保存すると、次の動画でも同じ見た目を使えます。';

  @override
  String get videoEditorTitleSavedStyleDeleteConfirmMessage =>
      'このスタイルをすでに使っているテキストの見た目は変わりません。';

  @override
  String get videoEditorEffectStylesTitle => 'エフェクトスタイル';

  @override
  String get videoEditorEffectStylesReadyMade => 'すぐ使えるスタイル';

  @override
  String get videoEditorEffectStyleHomeVideo => 'ホームビデオ';

  @override
  String get videoEditorEffectStyleSilentMovie => 'サイレント映画';

  @override
  String get videoEditorEffectStyleDaydream => '白昼夢';

  @override
  String get videoEditorEffectStyleSummerEvening => '夏の夕暮れ';

  @override
  String get videoEditorEffectStyleClubNight => 'クラブナイト';

  @override
  String get videoEditorEffectStyleNeonRain => 'ネオンの雨';

  @override
  String get videoEditorEffectStyleHauntedNight => 'おばけの夜';

  @override
  String get videoEditorEffectStyleComicAction => 'コミックアクション';

  @override
  String get videoEditorEffectStylesSaveCurrent => 'この動画のエフェクトを保存';

  @override
  String get videoEditorEffectStylesApplyReplaces =>
      'スタイルを適用すると、この動画のエフェクトが置き換わります。元に戻すで戻せます。';

  @override
  String get videoEditorEffectStylesNothingToSave =>
      'まずこの動画にエフェクトを追加してから、ここで保存してください。';

  @override
  String get videoEditorEffectStylesEmpty =>
      'まだ保存されたスタイルはありません。エフェクトの組み合わせをここに保存すると、次の動画にもワンタップで同じ見た目を使えます。';

  @override
  String get videoEditorEffectStyleDeleteConfirmMessage =>
      'このスタイルをすでに使っている動画のエフェクトは変わりません。';

  @override
  String get videoEditorCaptionsPresetClassic => 'クラシック';

  @override
  String get videoEditorCaptionsPresetKaraoke => 'カラオケ';

  @override
  String get videoEditorCaptionsPresetPop => 'ポップ';

  @override
  String get videoEditorCaptionsPresetZoom => 'Zoom';

  @override
  String get videoEditorCaptionsPresetSpring => 'スプリング';

  @override
  String get videoEditorCaptionsPresetMono => 'モノ';

  @override
  String get videoEditorCaptionsPresetHeadline => 'ヘッドライン';

  @override
  String get videoEditorCaptionsPresetTypewriter => 'タイプライター';

  @override
  String get videoEditorCaptionsPresetMarker => 'マーカー';

  @override
  String get videoEditorCaptionsPresetScript => 'カリグラフィー';

  @override
  String get videoEditorCaptionsPresetRetro => 'レトロ';

  @override
  String get videoEditorCaptionsPresetElegant => 'エレガント';

  @override
  String get videoEditorCaptionsPresetBubble => 'バブル';

  @override
  String get videoEditorCaptionsPresetNeon => 'ネオン';

  @override
  String get videoEditorCaptionsPresetBold => '太字';

  @override
  String get videoEditorCaptionsPresetDreamy => 'ドリーミー';

  @override
  String get videoEditorCaptionsPresetOcean => 'オーシャン';

  @override
  String get videoEditorCaptionsPresetSunny => 'サニー';

  @override
  String get videoEditorCaptionsPresetHandwritten => '手書き';

  @override
  String get videoEditorCaptionsPresetSerif => 'セリフ';

  @override
  String get videoEditorCaptionsPresetStamp => 'スタンプ';

  @override
  String get videoEditorCaptionsPresetOutline => '縁取り';

  @override
  String get videoEditorCaptionsPresetSpotlight => 'スポットライト';

  @override
  String get videoEditorCaptionsPresetHype => '盛り上げ';

  @override
  String get videoEditorCaptionsPresetMinimal => 'ミニマル';

  @override
  String get videoEditorCaptionsPresetHighlighter => '蛍光ペン';

  @override
  String get videoEditorCaptionsPresetGlow => 'グロー';

  @override
  String get videoEditorCaptionsPresetComic => 'コミック';

  @override
  String get videoEditorCaptionsPresetCandy => 'キャンディ';

  @override
  String get videoEditorCaptionsPresetArcade => 'アーケード';

  @override
  String get videoEditorCaptionsPresetCinema => 'シネマ';

  @override
  String get videoEditorCaptionsPresetWordBox => '単語ボックス';

  @override
  String get videoEditorCaptionsPresetWordPop => '単語ポップ';

  @override
  String get videoEditorCaptionsPresetSingAlong => '一緒に歌おう';

  @override
  String get videoEditorCaptionsPresetTeleprompter => 'プロンプター';

  @override
  String get videoEditorCaptionsPresetOneWord => '1単語';

  @override
  String get videoEditorCaptionsPresetTyping => 'タイピング';

  @override
  String get videoEditorCaptionsPresetCinemaYellow => 'シネマイエロー';

  @override
  String get videoEditorCaptionsPresetTerminal => 'ターミナル';

  @override
  String get videoEditorOpenTextSemanticLabel => 'テキストエディタを開く';

  @override
  String get videoEditorOpenDrawSemanticLabel => '描画エディタを開く';

  @override
  String get videoEditorOpenBlurSemanticLabel => '動画の一部をぼかすかモザイクをかける';

  @override
  String get videoEditorOpenFilterSemanticLabel => 'フィルターエディタを開く';

  @override
  String get videoEditorOpenStickerSemanticLabel => 'スタンプエディタを開く';

  @override
  String get videoEditorAudioVisualizerLabel => 'ビジュアライザー';

  @override
  String get videoEditorOpenAudioVisualizerSemanticLabel =>
      '音に合わせて動くビジュアライザーを追加します';

  @override
  String get videoEditorAudioVisualizerColorLabel => 'ビジュアライザーの色';

  @override
  String get videoEditorAudioVisualizerStyleBars => 'バー';

  @override
  String get videoEditorAudioVisualizerStyleMirrored => 'ミラー';

  @override
  String get videoEditorAudioVisualizerStyleWave => 'ウェーブ';

  @override
  String get videoEditorAudioVisualizerStyleCircle => 'サークル';

  @override
  String get videoEditorAudioVisualizerStyleVoice => 'ボイス';

  @override
  String get videoEditorAudioVisualizerStyleBlocks => 'ブロック';

  @override
  String get videoEditorAudioVisualizerStyleBlob => 'ブロブ';

  @override
  String get videoEditorAudioVisualizerAdd => 'ビジュアライザーを追加';

  @override
  String get videoEditorAudioVisualizerDensityLabel => '密度';

  @override
  String get videoEditorAudioVisualizerDensityFewer => '少なめ';

  @override
  String get videoEditorAudioVisualizerDensityMore => '多め';

  @override
  String get videoEditorAudioVisualizerReactionLabel => '反応';

  @override
  String get videoEditorAudioVisualizerReactionCalm => '穏やか';

  @override
  String get videoEditorAudioVisualizerReactionLively => '活発';

  @override
  String get videoEditorAudioVisualizerBarWidthLabel => 'バーの幅';

  @override
  String get videoEditorAudioVisualizerBarWidthThin => '細い';

  @override
  String get videoEditorAudioVisualizerBarWidthWide => '太い';

  @override
  String get videoEditorAudioVisualizerPreviewSampleBeat => 'サンプルビート';

  @override
  String get videoEditorSaveDraftTitle => '下書きを保存しますか？';

  @override
  String get videoEditorSaveDraftSubtitle => '編集内容を後で保存するか、破棄してエディタを終了します。';

  @override
  String get videoEditorSaveDraftButton => '下書きを保存';

  @override
  String get videoEditorDiscardChangesButton => '変更を破棄';

  @override
  String get videoEditorKeepEditingButton => '編集を続ける';

  @override
  String get videoEditorDeleteLayerDropZone => 'レイヤー削除のドロップゾーン';

  @override
  String get videoEditorReleaseToDeleteLayer => '離してレイヤーを削除';

  @override
  String get videoEditorDoneLabel => '完了';

  @override
  String get videoEditorPlayPauseSemanticLabel => '動画を再生または一時停止';

  @override
  String videoEditorSplitPositionInvalid(int minDurationMs) {
    return '分割位置が無効です。各クリップは最低${minDurationMs}ms必要です。';
  }

  @override
  String get videoEditorSaveSelectedClip => '選択したクリップを保存';

  @override
  String get videoEditorSaveClip => 'クリップを保存';

  @override
  String get videoEditorClipSavedSuccess => 'クリップをライブラリに保存しました';

  @override
  String get videoEditorClipSaveFailed => 'クリップの保存に失敗しました';

  @override
  String get videoEditorColorPickerSemanticLabel => 'カラーピッカー';

  @override
  String get videoEditorUndoSemanticLabel => '元に戻す';

  @override
  String get videoEditorRedoSemanticLabel => 'やり直し';

  @override
  String get videoEditorTextColorSemanticLabel => 'テキストの色';

  @override
  String get videoEditorTextAlignmentSemanticLabel => 'テキストの配置';

  @override
  String get videoEditorTextBackgroundSemanticLabel => 'テキストの背景';

  @override
  String get videoEditorTextDontWrap => '折り返さない';

  @override
  String get videoEditorTextWrapAtEdges => '端で折り返す';

  @override
  String get videoEditorTextEffectsSemanticLabel => 'テキストスタイル';

  @override
  String get videoEditorTextOutline => '縁取り';

  @override
  String get videoEditorTextOutlineThickness => '縁取りの太さ';

  @override
  String get videoEditorTextOutlineColor => '縁取りの色';

  @override
  String get videoEditorTextShadow => '影';

  @override
  String get videoEditorTextShadowStrength => '影の強さ';

  @override
  String get videoEditorTextShadowColor => '影の色';

  @override
  String get videoEditorTextLook => 'エフェクト';

  @override
  String get videoEditorTextLookBlock => '3D';

  @override
  String get videoEditorTextLookShine => 'シャイン';

  @override
  String get videoEditorTextLookHollow => '中抜き';

  @override
  String get videoEditorTextLookChrome => 'クローム';

  @override
  String get videoEditorTextLookBreathe => '呼吸';

  @override
  String get videoEditorTextLookEclipse => '日食';

  @override
  String get videoEditorTextLookOnFire => '炎';

  @override
  String get videoEditorTextLookGold => 'ゴールド';

  @override
  String get videoEditorTextLookFillUp => '満水';

  @override
  String get videoEditorTextLookDrip => 'しずく';

  @override
  String get videoEditorTextLookPixel => 'ピクセル';

  @override
  String get videoEditorTextLookJelly => 'ゼリー';

  @override
  String get videoEditorTextLookZoomTrail => 'ズーム残像';

  @override
  String get videoEditorTextLookSnowedIn => '雪化粧';

  @override
  String get videoEditorTextLookDancing => 'ダンス';

  @override
  String get videoEditorTextLookScramble => 'スクランブル';

  @override
  String get videoEditorTextLookLava => '溶岩';

  @override
  String get videoEditorTextLookCodeRain => 'コードの雨';

  @override
  String get videoEditorTextLookSplitFlap => '反転フラップ';

  @override
  String get videoEditorTextLookEarthquake => '地震';

  @override
  String get videoEditorTextLookShatter => '粉々';

  @override
  String get videoEditorTextLookCoinFlip => 'コイントス';

  @override
  String get videoEditorTextLookDomino => 'ドミノ';

  @override
  String get videoEditorTextLookOnStrings => '糸つり';

  @override
  String get videoEditorTextLookRansomNote => '切り抜き文字';

  @override
  String get videoEditorTextLookMagnifier => '虫めがね';

  @override
  String get videoEditorTextLookLeopard => 'ヒョウ柄';

  @override
  String get videoEditorTextLookDiscoBall => 'ミラーボール';

  @override
  String get videoEditorTextLookSprayPaint => 'スプレー';

  @override
  String get videoEditorTextLookSynthwave => 'シンセウェーブ';

  @override
  String get videoEditorTextLookTumble => '落下';

  @override
  String get videoEditorTextLookBlownAway => '風に散る';

  @override
  String get videoEditorTextLookGooglyEyes => 'ぎょろ目';

  @override
  String get videoEditorTextLookLittleLegs => '小さな足';

  @override
  String get videoEditorTextLookRedacted => '黒塗り';

  @override
  String get videoEditorTextLookClouds => '雲';

  @override
  String get videoEditorTextLookWordTiles => '文字タイル';

  @override
  String get videoEditorTextLookSparkler => '手持ち花火';

  @override
  String get videoEditorTextLookContourLines => '等高線';

  @override
  String get videoEditorTextLookSlotMachine => 'スロット';

  @override
  String get videoEditorTextLookPopcorn => 'ポップコーン';

  @override
  String get videoEditorTextLookWhirlwind => 'つむじ風';

  @override
  String get videoEditorTextLookParachutes => 'パラシュート';

  @override
  String get videoEditorTextLookStrength => 'エフェクトの強さ';

  @override
  String get videoEditorTextLineHeight => '行の高さ';

  @override
  String get videoEditorTextLetterSpacing => '文字間隔';

  @override
  String get videoEditorTextBold => '太字';

  @override
  String get videoEditorTextItalic => '斜体';

  @override
  String get videoEditorTextUnderline => '下線';

  @override
  String get videoEditorTextStrikethrough => '取り消し線';

  @override
  String get videoEditorTextUppercase => 'すべて大文字';

  @override
  String get videoEditorTextCurve => 'カーブ';

  @override
  String get videoEditorTextStyleFormat => '書式';

  @override
  String get videoEditorTextThickness => '太さ';

  @override
  String get videoEditorTextStrength => '強さ';

  @override
  String get videoEditorTextStyleInUse => '使用中';

  @override
  String get videoEditorTextFillSolid => '単色';

  @override
  String get videoEditorTextFillGradient => 'グラデーション';

  @override
  String get videoEditorTextGradientPresets => 'プリセット';

  @override
  String get videoEditorTextGradientColors => '色';

  @override
  String get videoEditorTextGradientAddColor => '色を追加';

  @override
  String get videoEditorTextGradientRemoveColor => '最後の色を削除';

  @override
  String get videoEditorTextGradientSunset => '夕焼け';

  @override
  String get videoEditorTextGradientOcean => 'オーシャン';

  @override
  String get videoEditorTextGradientRainbow => 'レインボー';

  @override
  String get videoEditorTextGradientMint => 'ミント';

  @override
  String get videoEditorTextGradientCandy => 'キャンディ';

  @override
  String get videoEditorTextGradientAurora => 'オーロラ';

  @override
  String get videoEditorTextGradientLeftToRight => '左から右';

  @override
  String get videoEditorTextGradientTopLeftToBottomRight => '左上から右下';

  @override
  String get videoEditorTextGradientTopToBottom => '上から下';

  @override
  String get videoEditorTextGradientTopRightToBottomLeft => '右上から左下';

  @override
  String get videoEditorTextGradientRightToLeft => '右から左';

  @override
  String get videoEditorTextGradientBottomRightToTopLeft => '右下から左上';

  @override
  String get videoEditorTextGradientBottomToTop => '下から上';

  @override
  String get videoEditorTextGradientBottomLeftToTopRight => '左下から右上';

  @override
  String get videoEditorFontSemanticLabel => 'フォント';

  @override
  String get videoEditorFontCategorySans => 'サンセリフ';

  @override
  String get videoEditorFontCategoryHeadline => '見出し';

  @override
  String get videoEditorFontCategoryScript => '筆記体・手書き';

  @override
  String get videoEditorFontCategorySerif => 'セリフ';

  @override
  String get videoEditorFontCategoryEffect => 'アウトライン・エフェクト';

  @override
  String get videoEditorFontCategoryMono => '等幅・テック';

  @override
  String get videoEditorFontCategoryThemed => 'テーマ';

  @override
  String get videoEditorFontCategoryOtherScripts => 'その他の文字';

  @override
  String get videoEditorStickerCategoryParty => 'パーティーと音楽';

  @override
  String get videoEditorStickerCategoryHands => '手と顔';

  @override
  String get videoEditorStickerCategoryRetro => 'レトロとテック';

  @override
  String get videoEditorStickerCategoryTravel => 'スポーツと旅行';

  @override
  String get videoEditorStickerCategorySigns => '標識';

  @override
  String get videoEditorStickerCategoryEveryday => '日用品とビューティー';

  @override
  String get videoEditorNoStickersFound => 'ステッカーが見つかりません';

  @override
  String get videoEditorNoStickersAvailable => 'ステッカーがありません';

  @override
  String get videoEditorFailedLoadStickers => 'ステッカーの読み込みに失敗しました';

  @override
  String get videoEditorVoiceOverLabel => 'ナレーション';

  @override
  String videoEditorVoiceOverTakeName(int number) {
    return '録音 $number';
  }

  @override
  String get videoEditorOpenVoiceOverSemanticLabel => 'ナレーションを録音';

  @override
  String get videoEditorVoiceOverRecordSemanticLabel => '録音を開始';

  @override
  String get videoEditorVoiceOverStopSemanticLabel => '録音を停止';

  @override
  String get videoEditorVoiceOverHint => 'タップして録音。好きなだけテイクを追加できます。';

  @override
  String get videoEditorCensorHint => '隠したい部分をドラッグして選んでください。';

  @override
  String videoEditorVoiceOverRecordingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '録音$count件',
      one: '録音1件',
      zero: 'まだ録音はありません',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorVoiceOverDeleteLast => '最後の録音を削除';

  @override
  String get videoEditorVoiceOverPermissionTitle => 'マイクへのアクセスが必要です';

  @override
  String get videoEditorVoiceOverPermissionBody =>
      'ナレーションを録音するにはマイクへのアクセスを許可してください。';

  @override
  String get videoEditorVoiceOverOpenSettings => '設定を開く';

  @override
  String get videoEditorVoiceOverRecordingStarted => '録音を開始しました';

  @override
  String get videoEditorVoiceOverRecordingSaved => '録音を保存しました';

  @override
  String get videoEditorVoiceOverTooLong => '録音が動画より長くなっています';

  @override
  String get videoEditorPlaySemanticLabel => '再生';

  @override
  String get videoEditorPauseSemanticLabel => '一時停止';

  @override
  String get videoEditorVolumeSemanticLabel => '音量を調整';

  @override
  String videoEditorTimelineVolumePreview(int percent) {
    return '音量 $percent%';
  }

  @override
  String get videoEditorTimelineSlideToAdjust => 'スライドして調整';

  @override
  String get videoEditorDetachLabel => '切り離す';

  @override
  String get videoEditorDetachSemanticLabel => '選択したクリップをタイムラインから切り離す';

  @override
  String get videoEditorDetachTitle => 'クリップを切り離す';

  @override
  String get videoEditorDetachDescription =>
      'クリップはキャンバスに移り、好きな位置に置けます。タイムラインでは何がその場所を埋めますか？';

  @override
  String get videoEditorDetachReplaceRemove => 'なし';

  @override
  String get videoEditorDetachReplaceRemoveDetail =>
      'すき間を詰める。後ろのものはすべて早く始まります。';

  @override
  String get videoEditorDetachReplaceColor => '色';

  @override
  String get videoEditorDetachReplaceColorDetail => 'クリップと同じ長さだけ単色を表示します。';

  @override
  String get videoEditorDetachReplaceImage => '写真';

  @override
  String get videoEditorDetachReplaceImageDetail => 'その場所を埋める静止画を撮ります。';

  @override
  String get videoEditorDetachedClipLabel => '切り離したクリップ';

  @override
  String get videoEditorDetachProgressLabel => 'クリップを切り離しています…';

  @override
  String get videoEditorDetachFailed => 'そのクリップを切り離せませんでした。タイムラインは変更されていません。';

  @override
  String get videoEditorFreezeFrameLabel => 'フリーズ';

  @override
  String get videoEditorFreezeFrameSemanticLabel => '再生ヘッド位置のフレームをフリーズ';

  @override
  String get videoEditorFreezeFrameProgressLabel => 'フレームをフリーズしています…';

  @override
  String get videoEditorFreezeFrameFailed =>
      'そのフレームをフリーズできませんでした。タイムラインは変更されていません。';

  @override
  String get videoEditorFreezeFramePlayheadOutsideClip =>
      'フレームをフリーズするには再生ヘッドを選択したクリップ内に置いてください。';

  @override
  String get videoEditorDetachImagePickFailed => 'その写真を読み込めませんでした。';

  @override
  String get videoEditorReattachLabel => 'タイムラインに戻す';

  @override
  String get videoEditorReattachSemanticLabel => '選択したクリップをタイムラインに戻す';

  @override
  String get videoEditorBackdropLabel => '背景';

  @override
  String get videoEditorBackdropSemanticLabel => 'この枠の背景を変更';

  @override
  String get videoEditorBackdropTitle => '背景を変更';

  @override
  String get videoEditorBackdropDescription =>
      'この枠は、切り離したクリップと同じ長さだけ静止画を表示します。何を表示しますか？';

  @override
  String get videoEditorBackdropColorDetail => '単色を選ぶか、今の色を調整します。';

  @override
  String get videoEditorBackdropImageDetail => '枠を埋める静止画を撮り直します。';

  @override
  String get videoEditorBackdropProgressLabel => '背景を変更しています…';

  @override
  String get videoEditorBackdropFailed => 'その背景を変更できませんでした。枠は今までの背景のままです。';

  @override
  String get videoEditorChromaKeyLabel => 'カラーマスク';

  @override
  String get videoEditorChromaKeyTitle => 'カラーマスク';

  @override
  String get videoEditorChromaKeySemanticLabel => 'このクリップのカラーマスクを設定';

  @override
  String get videoEditorChromaKeyCloseSemanticLabel => 'カラーマスクの変更を破棄';

  @override
  String get videoEditorChromaKeyDoneSemanticLabel => 'カラーマスクを適用';

  @override
  String get videoEditorOpacityLabel => '不透明度';

  @override
  String get videoEditorOpacitySemanticLabel => '選択したレイヤーの透け具合を設定';

  @override
  String get videoEditorBlendLabel => '描画モード';

  @override
  String get videoEditorBlendSemanticLabel => '選択したレイヤーを下の動画と合成';

  @override
  String get videoEditorBlendModeNormal => '通常';

  @override
  String get videoEditorBlendModeMultiply => '乗算';

  @override
  String get videoEditorBlendModeScreen => 'スクリーン';

  @override
  String get videoEditorBlendModeOverlay => 'オーバーレイ';

  @override
  String get videoEditorBlendModeSoftLight => 'ソフトライト';

  @override
  String get videoEditorBlendModeDarken => '比較（暗）';

  @override
  String get videoEditorBlendModeLighten => '比較（明）';

  @override
  String get videoEditorBlendModeAdd => '加算';

  @override
  String get videoEditorBlendModeDifference => '差の絶対値';

  @override
  String get videoEditorShapeMaskLabel => 'シェイプマスク';

  @override
  String get videoEditorShapeMaskSemanticLabel => '選択した項目を図形の中に表示';

  @override
  String get videoEditorShapeMaskHint =>
      'ドラッグして図形を移動します。ピンチでサイズの変更や回転ができ、ハンドルをドラッグすると引き伸ばせます。';

  @override
  String get videoEditorShapeMaskNone => 'なし';

  @override
  String get videoEditorShapeMaskCustom => 'カスタム';

  @override
  String get videoEditorShapeMaskDrawHint => 'タップして範囲のまわりに点を置きます。';

  @override
  String get videoEditorShapeMaskCloseHint => '最初の点をタップすると図形が閉じます。';

  @override
  String get videoEditorShapeMaskPointsHint =>
      '点をドラッグすると移動できます。小さな丸をドラッグすると点を追加できます。';

  @override
  String get videoEditorShapeMaskDeletePoint => '点を削除';

  @override
  String get videoEditorShapeMaskCircle => '円';

  @override
  String get videoEditorShapeMaskRectangle => '長方形';

  @override
  String get videoEditorShapeMaskHeart => 'ハート';

  @override
  String get videoEditorShapeMaskStar => '星';

  @override
  String get videoEditorShapeMaskTriangle => '三角形';

  @override
  String get videoEditorShapeMaskDiamond => 'ひし形';

  @override
  String get videoEditorShapeMaskHexagon => '六角形';

  @override
  String get videoEditorShapeMaskSpeechBubble => '吹き出し';

  @override
  String get videoEditorShapeMaskLinear => '線形';

  @override
  String get videoEditorShapeMaskInvert => '反転';

  @override
  String get videoEditorShapeMaskSoftnessLabel => '柔らかさ';

  @override
  String get videoEditorShapeMaskSoftnessSharp => 'シャープ';

  @override
  String get videoEditorShapeMaskSoftnessSoft => 'ソフト';

  @override
  String get videoEditorShapeMaskCornersLabel => '角';

  @override
  String get videoEditorShapeMaskCornersSquare => '四角';

  @override
  String get videoEditorShapeMaskCornersRound => '丸';

  @override
  String get videoEditorShapeMaskKeyframesHint =>
      'キーフレームを追加し、再生ヘッドを動かしてから、もう一度マスクを開いて図形を移動・拡大縮小・回転したり、ぼかしたりします。図形はキーフレームからキーフレームへなめらかに動きます。';

  @override
  String get videoEditorShapeMaskKeyframesSemanticLabel => 'シェイプマスクのキーフレームを編集';

  @override
  String get videoEditorShapeMaskBackgroundLabel => '背景';

  @override
  String get videoEditorChromaKeyAutoDetect => '自動検出';

  @override
  String get videoEditorChromaKeyPresetGreen => 'グリーン';

  @override
  String get videoEditorChromaKeyPresetBlue => 'ブルー';

  @override
  String get videoEditorChromaKeyScreenColorLabel => 'マスクする色';

  @override
  String get videoEditorChromaKeyAmountLabel => '強さ';

  @override
  String get videoEditorChromaKeyAmountHint => 'マスクする色をどれだけ消すか';

  @override
  String get videoEditorChromaKeyEdgeLabel => 'エッジをぼかす';

  @override
  String get videoEditorChromaKeyEdgeHint => '切り抜きをなめらかにして髪のギザつきを防ぎます';

  @override
  String get videoEditorChromaKeySpillLabel => '色かぶりを除去';

  @override
  String get videoEditorChromaKeySpillHint => 'マスクする色の色かぶりを被写体から取り除きます';

  @override
  String get videoEditorChromaKeyFineTune => '微調整';

  @override
  String get videoEditorChromaKeyBackgroundLabel => '置き換える';

  @override
  String get videoEditorChromaKeyBackgroundNone => 'なし';

  @override
  String get videoEditorChromaKeyBackgroundBlack => '黒';

  @override
  String get videoEditorChromaKeyBackgroundColor => '色';

  @override
  String get videoEditorChromaKeyBackgroundImage => '写真';

  @override
  String get videoEditorChromaKeyBackgroundVideo => 'クリップ';

  @override
  String get videoEditorChromaKeyCanvasTransparentHint =>
      'クリップの後ろにあるものが透けて見えます。';

  @override
  String get videoEditorChromaKeySurfaceHint =>
      '背景を差し替えるなら、鮮やかな単色か、ムラなく照らした白い壁が使えます。画面いっぱいに映し、同じ色の服は避けてください。';

  @override
  String get videoEditorChromaKeyDetectFailed =>
      '画面の端に均一な色が見つかりませんでした。代わりに手動で色を選んでください。';

  @override
  String get videoEditorChromaKeyDetectTimedOut =>
      'クリップの読み込みに時間がかかりすぎました。もう一度「自動検出」を試すか、手動で色を選んでください。';

  @override
  String get videoEditorChromaKeyTapToPick => '消したい色をタップしてください';

  @override
  String get videoEditorChromaKeyDetecting => '消す色を探しています…';

  @override
  String get videoEditorChromaKeyPickClipTitle => 'クリップを選ぶ';

  @override
  String get videoEditorChromaKeyNoLibraryClips =>
      'ライブラリが空です。先にクリップを保存すると、背景として使えます。';

  @override
  String get videoEditorChromaKeyImagePickFailed => 'その画像を読み込めませんでした。';

  @override
  String get videoEditorChromaKeyRemove => 'カラーマスクを削除';

  @override
  String get videoEditorChromaKeyFailed => 'カラーマスクを適用できませんでした。クリップは変更されていません。';

  @override
  String get videoEditorChromaKeyRemoveFailed =>
      'カラーマスクを削除できませんでした。クリップは変更されていません。';

  @override
  String get videoEditorChromaKeyApplying => 'カラーマスクを適用しています…';

  @override
  String get videoEditorChromaKeyPreviewUnavailable =>
      'この端末ではライブプレビューを表示できません。設定は書き出し時にきちんと反映されます。';

  @override
  String videoEditorClipVolumeLabel(int index) {
    return 'クリップ $index';
  }

  @override
  String get videoEditorDeleteLabel => '削除';

  @override
  String get videoEditorDeleteSelectedItemSemanticLabel => '選択したアイテムを削除';

  @override
  String get videoEditorStopMotionFramesPerImageLabel => '1枚あたりのフレーム数';

  @override
  String videoEditorStopMotionFramesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countフレーム',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStopMotionFramesPerImageButtonLabel => 'フレーム';

  @override
  String videoEditorStopMotionFramesPerImageValueSemanticLabel(int count) {
    return '1枚あたり$countフレーム';
  }

  @override
  String videoEditorStopMotionFrameSemanticLabel(int position, int total) {
    return 'ストップモーションのフレーム $total枚中$position枚目';
  }

  @override
  String get videoEditorEditLabel => '編集';

  @override
  String get videoEditorEditSelectedItemSemanticLabel => '選択したアイテムを編集';

  @override
  String get videoEditorDuplicateLabel => '複製';

  @override
  String get videoEditorDuplicateSelectedItemSemanticLabel => '選択したアイテムを複製';

  @override
  String get videoEditorCombineLabel => '結合';

  @override
  String get videoEditorSeparateLabel => '分解';

  @override
  String get videoEditorSeparateDrawingSemanticLabel => '描画をストロークごとに分解';

  @override
  String get videoEditorCombineDrawLayersSemanticLabel => '選択した描画を1つのレイヤーに結合';

  @override
  String get videoEditorSplitLabel => '分割';

  @override
  String get videoEditorSplitSelectedClipSemanticLabel => '選択したクリップを分割';

  @override
  String get videoEditorExtractAudioLabel => '音声を抽出';

  @override
  String get videoEditorClipAudioTitle => 'クリップ音声';

  @override
  String get videoEditorExtractAudioFromClipSemanticLabel =>
      'クリップから音声を抽出してオリジナルをミュート';

  @override
  String get videoEditorExtractAudioNoLocalFile =>
      '音声を抽出できません：クリップがローカルで利用できません。';

  @override
  String get videoEditorExtractAudioFailed => '音声を抽出できませんでした。もう一度お試しください。';

  @override
  String get videoEditorSpeedLabel => '速度';

  @override
  String get videoEditorSetClipSpeedSemanticLabel => '選択したクリップの再生速度を設定';

  @override
  String get videoEditorSetSoundSpeedSemanticLabel => '選択したサウンドの再生速度を設定';

  @override
  String get videoEditorReverseLabel => '逆再生';

  @override
  String get videoEditorReverseClipSemanticLabel => '選択したクリップの逆再生を切り替え';

  @override
  String get videoEditorReverseProgressLabel => '少々お待ちください。クリップを逆再生用に処理しています';

  @override
  String get videoEditorTransformLabel => '変形';

  @override
  String get videoEditorTransformSelectedClipSemanticLabel =>
      '選択したクリップをトリミング、回転、または反転';

  @override
  String get videoEditorTransformProgressLabel => 'クリップを変形しています。少々お待ちください';

  @override
  String get videoEditorTransformFailed => 'クリップを変形できませんでした。もう一度お試しください。';

  @override
  String get videoEditorTransformNoLocalFile => '変形できません：クリップがローカルに利用できません。';

  @override
  String get videoEditorTransformSelectedFrameSemanticLabel =>
      '選択したフレームをトリミング、回転、反転';

  @override
  String get videoEditorTransformFrameProgressLabel => '少々お待ちください。フレームを変換しています';

  @override
  String get videoEditorTransformFrameFailed => 'フレームを変換できませんでした。もう一度お試しください。';

  @override
  String get videoEditorTransformRotateLabel => '回転';

  @override
  String get videoEditorTransformFlipLabel => '反転';

  @override
  String get videoEditorTransformResetLabel => 'リセット';

  @override
  String get videoEditorTransformApplySemanticLabel => '変形を適用';

  @override
  String get videoEditorTransformCancelSemanticLabel => '変形をキャンセル';

  @override
  String get videoEditorTransformPlayLabel => '再生';

  @override
  String get videoEditorTransformPauseLabel => '一時停止';

  @override
  String get videoEditorReverseNoLocalFile => '逆再生できません：クリップがローカルで利用できません。';

  @override
  String get videoEditorReverseFailed => 'クリップを逆再生できませんでした。もう一度お試しください。';

  @override
  String get videoEditorBoomerangLabel => 'ブーメラン';

  @override
  String get videoEditorBoomerangClipSemanticLabel => '選択したクリップのブーメランを切り替え';

  @override
  String get videoEditorBoomerangSelectedClipsSemanticLabel =>
      '選択したクリップを1つのブーメランにする';

  @override
  String get videoEditorBoomerangProgressLabel => '少々お待ちください。ブーメランを作成しています';

  @override
  String videoEditorBoomerangTooLong(String seconds) {
    return 'ブーメランは映像を2回再生します。先に$seconds秒以下にトリミングしてください。';
  }

  @override
  String get videoEditorBoomerangNoLocalFile =>
      'ブーメランを作成できません：クリップがローカルで利用できません。';

  @override
  String get videoEditorBoomerangOriginalMissing =>
      '元の映像が見つからないため、このクリップはブーメランのままになります。';

  @override
  String get videoEditorBoomerangFailed => 'ブーメランを作成できませんでした。もう一度お試しください。';

  @override
  String get videoEditorStabilizeLabel => '手ぶれ補正';

  @override
  String get videoEditorStabilizeSemanticLabel => '選択したクリップの手ぶれ補正を切り替え';

  @override
  String get videoEditorStabilizeProgressLabel => '少々お待ちください。クリップの手ぶれを補正しています';

  @override
  String get videoEditorStabilizeZoomHint => '映像を安定させるため、少しズームします。';

  @override
  String get videoEditorUnstabilizeProgressLabel => '少々お待ちください。元の映像に戻しています';

  @override
  String get videoEditorStabilizeNoLocalFile => '手ぶれ補正できません：クリップがローカルで利用できません。';

  @override
  String get videoEditorStabilizeFailed => 'クリップの手ぶれを補正できませんでした。もう一度お試しください。';

  @override
  String get videoEditorUnstabilizeOriginalMissing =>
      '元の映像が見つからないため、このクリップは手ぶれ補正されたままになります。';

  @override
  String get videoEditorUnstabilizeFailed => '手ぶれ補正をオフにできませんでした。もう一度お試しください。';

  @override
  String get videoEditorSpeedSheetTitle => 'クリップの速度';

  @override
  String get videoEditorSoundSpeedSheetTitle => 'サウンドの速度';

  @override
  String videoEditorSpeedPresetSemanticLabel(String speed) {
    return '速度 $speed×';
  }

  @override
  String get videoEditorSpeedModeConstant => '一定';

  @override
  String get videoEditorSpeedModeCurve => 'カーブ';

  @override
  String get videoEditorSpeedSmoothTitle => 'なめらかスロー';

  @override
  String get videoEditorSpeedSmoothDescription =>
      'フレームを混ぜて、スローモーションをなめらかにします。速い動きには残像が出ることがあります。';

  @override
  String get videoEditorSpeedSmoothUnavailable => '1×より遅くすると使えます。';

  @override
  String get videoEditorSpeedCurveCustom => 'カスタム';

  @override
  String get videoEditorSpeedCurveMontage => 'モンタージュ';

  @override
  String get videoEditorSpeedCurveHero => 'ヒーロー';

  @override
  String get videoEditorSpeedCurveBullet => 'バレットタイム';

  @override
  String get videoEditorSpeedCurveFlashIn => 'フラッシュイン';

  @override
  String get videoEditorSpeedCurveFlashOut => 'フラッシュアウト';

  @override
  String get videoEditorSpeedCurveHint => '点を上にドラッグすると速く、下にドラッグすると遅くなります';

  @override
  String videoEditorSpeedCurvePointSemanticLabel(String index, String total) {
    return '速度ポイント $index/$total';
  }

  @override
  String videoEditorSpeedResultingLength(String seconds) {
    return '再生時間 $seconds 秒';
  }

  @override
  String get videoEditorFadeLabel => 'フェード';

  @override
  String get videoEditorFadeSoundSemanticLabel => '選択したサウンドのフェードイン・アウトを設定';

  @override
  String get videoEditorFadeEffectSemanticLabel => '選択したエフェクトのフェードイン・アウトを設定';

  @override
  String get videoEditorFadeSheetTitle => 'フェードイン・アウト';

  @override
  String get videoEditorFadeInLabel => 'フェードイン';

  @override
  String get videoEditorFadeOutLabel => 'フェードアウト';

  @override
  String get videoEditorDuckingLabel => 'ダッキング';

  @override
  String get videoEditorDuckingSemanticLabel => '話している間、選択したサウンドの音量を下げる';

  @override
  String get videoEditorFitClipsLabel => 'クリップを合わせる';

  @override
  String get videoEditorFitClipsSemanticLabel => 'クリップをこのサウンドに合わせる';

  @override
  String get videoEditorUnlockClipsSemanticLabel => 'クリップとこのサウンドの連動を解除';

  @override
  String get videoEditorClipsFitToSound =>
      'クリップをサウンドに合わせました。1つをトリミングすると、ほかのクリップが調整されます。';

  @override
  String get videoEditorClipsUnlockedFromSound => 'クリップとサウンドの連動を解除しました。';

  @override
  String get videoEditorClipsCannotFitSound => 'このサウンドに合わせるにはクリップが多すぎます。';

  @override
  String get videoEditorSoundLockedSemanticLabel => 'クリップはこのサウンドに連動しています';

  @override
  String get videoEditorDuckingSheetTitle => '声を聞きやすく';

  @override
  String get videoEditorDuckingSwitchLabel => '話している間は音量を下げる';

  @override
  String get videoEditorDuckingDescription => 'ナレーションが話すたびに音量が下がり、終わると戻ります。';

  @override
  String get videoEditorDuckingNoVoiceOverHint =>
      'ナレーションを録音すると、話すたびにこのサウンドの音量が下がります。';

  @override
  String get videoEditorDuckingStrengthLabel => '下げる量';

  @override
  String get videoEditorVoiceEffectLabel => 'ボイス';

  @override
  String get videoEditorVoiceEffectSemanticLabel => '選択したサウンドにボイスエフェクトを追加';

  @override
  String get videoEditorVoiceEffectSheetTitle => 'ボイスエフェクト';

  @override
  String get videoEditorVoiceEffectOriginal => 'オリジナル';

  @override
  String get videoEditorVoiceEffectHighPitch => 'ヘリウム';

  @override
  String get videoEditorVoiceEffectLowPitch => '低い声';

  @override
  String get videoEditorVoiceEffectRobot => 'ロボット';

  @override
  String get videoEditorVoiceEffectEcho => 'エコー';

  @override
  String get videoEditorVoiceEffectReverb => 'リバーブ';

  @override
  String get videoEditorVoiceEffectTelephone => '電話';

  @override
  String get videoEditorVoiceEffectMegaphone => 'メガホン';

  @override
  String get videoEditorVoiceEffectUnderwater => '水中';

  @override
  String get videoEditorVoiceEffectSlowedReverb => 'スロー + リバーブ';

  @override
  String get videoEditorVoiceEffectPitch => 'ピッチ';

  @override
  String get videoEditorVoiceEffectOriginalDescription => '録音したままの音';

  @override
  String get videoEditorVoiceEffectHighPitchDescription => '高くてキーキーした声';

  @override
  String get videoEditorVoiceEffectLowPitchDescription => '低くて迫力のある声';

  @override
  String get videoEditorVoiceEffectRobotDescription => '平坦で金属的な声';

  @override
  String get videoEditorVoiceEffectEchoDescription => '何度もはね返ってくる声';

  @override
  String get videoEditorVoiceEffectReverbDescription => '広いホールのような響き';

  @override
  String get videoEditorVoiceEffectTelephoneDescription => '古い電話のような細い声';

  @override
  String get videoEditorVoiceEffectMegaphoneDescription => '大きくてザラついた声';

  @override
  String get videoEditorVoiceEffectUnderwaterDescription => 'こもって揺れる声';

  @override
  String get videoEditorVoiceEffectSlowedReverbDescription => 'ゆっくり低く、夢見心地';

  @override
  String get videoEditorVoiceEffectLessNoise => 'ノイズを軽減';

  @override
  String get videoEditorVoiceEffectNoiseReductionSubtitle =>
      'ヒスノイズ、ファンの音、室内のノイズを除去します';

  @override
  String get videoEditorVoiceEffectApplying => 'ボイスエフェクトを適用中';

  @override
  String get videoEditorVoiceEffectFailed => '声を変更できませんでした。もう一度お試しください。';

  @override
  String get videoEditorEqualizerLabel => 'EQ';

  @override
  String get videoEditorEqualizerClipSemanticLabel => '選択したクリップの低音・中音・高音を変更';

  @override
  String get videoEditorEqualizerSoundSemanticLabel => '選択したサウンドの低音・中音・高音を変更';

  @override
  String get videoEditorEqualizerSheetTitle => 'イコライザー';

  @override
  String get videoEditorEqualizerVoice => '声をクリアに';

  @override
  String get videoEditorEqualizerBassy => '低音強め';

  @override
  String get videoEditorEqualizerBright => '明るく';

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
  String get videoEditorEqualizerCurveHint => 'ポイントを上下にドラッグ';

  @override
  String videoEditorEqualizerLowerBand(String frequency) {
    return '$frequencyを下げる';
  }

  @override
  String videoEditorEqualizerRaiseBand(String frequency) {
    return '$frequencyを上げる';
  }

  @override
  String get videoEditorTransitionSheetTitle => 'トランジション';

  @override
  String get videoEditorTransitionNone => 'なし';

  @override
  String get videoEditorTransitionDissolve => 'ディゾルブ';

  @override
  String get videoEditorTransitionFadeToBlack => '黒にフェード';

  @override
  String get videoEditorTransitionFadeToWhite => '白にフェード';

  @override
  String get videoEditorTransitionSlide => 'スライド';

  @override
  String get videoEditorTransitionPush => 'プッシュ';

  @override
  String get videoEditorTransitionWipe => 'ワイプ';

  @override
  String get videoEditorTransitionZoomIn => 'ズームイン';

  @override
  String get videoEditorTransitionZoomOut => 'ズームアウト';

  @override
  String get videoEditorTransitionSpin => 'スピン';

  @override
  String get videoEditorTransitionWhipPan => 'ホイップパン';

  @override
  String get videoEditorTransitionBlur => 'ぼかし';

  @override
  String get videoEditorTransitionGlitch => 'グリッチ';

  @override
  String get videoEditorTransitionFlash => 'フラッシュ';

  @override
  String get videoEditorTransitionIris => 'アイリス';

  @override
  String get videoEditorTransitionStretch => 'ストレッチ';

  @override
  String get videoEditorTransitionLightLeak => '光漏れ';

  @override
  String get videoEditorTransitionClockWipe => 'クロックワイプ';

  @override
  String get videoEditorTransitionDiagonalWipe => '斜めワイプ';

  @override
  String get videoEditorTransitionFlip => 'フリップ';

  @override
  String get videoEditorTransitionCube => 'キューブ';

  @override
  String get videoEditorTransitionInk => 'インク';

  @override
  String get videoEditorTransitionGlass => '割れたガラス';

  @override
  String get videoEditorTransitionWave => '水の波紋';

  @override
  String get videoEditorTransitionSmoke => '煙';

  @override
  String get videoEditorTransitionButtonSemanticLabel => 'トランジションを編集';

  @override
  String get videoEditorLoopTransitionSheetTitle => 'ループトランジション';

  @override
  String get videoEditorLoopTransitionButtonSemanticLabel => 'ループトランジションを編集';

  @override
  String get videoEditorTransitionDuration => '長さ';

  @override
  String get videoEditorTransitionDurationLimitedHint =>
      '隣接するトランジションと重ならないように短縮されました。';

  @override
  String get videoEditorTransitionCurve => 'カーブ';

  @override
  String get videoEditorTransitionDirection => '方向';

  @override
  String get videoEditorTransitionDirectionLeft => '左';

  @override
  String get videoEditorTransitionDirectionRight => '右';

  @override
  String get videoEditorTransitionDirectionUp => '上';

  @override
  String get videoEditorTransitionDirectionDown => '下';

  @override
  String get videoEditorTransitionDirectionUpLeft => '左上';

  @override
  String get videoEditorTransitionDirectionUpRight => '右上';

  @override
  String get videoEditorTransitionDirectionDownLeft => '左下';

  @override
  String get videoEditorTransitionDirectionDownRight => '右下';

  @override
  String videoEditorTransitionCurveOptionSemanticLabel(int number) {
    return 'アニメーションカーブ $number';
  }

  @override
  String get videoEditorLayerAnimationLabel => 'アニメーション';

  @override
  String get videoEditorLayerAnimationButtonSemanticLabel => 'レイヤーアニメーションを編集';

  @override
  String get videoEditorKeyframeAdd => 'キーフレームを追加';

  @override
  String get videoEditorKeyframeRemove => 'キーフレームを削除';

  @override
  String videoEditorKeyframeMarkerSemanticLabel(String time) {
    return '$timeのキーフレームへ移動';
  }

  @override
  String get videoEditorKeyframesLabel => 'キーフレーム';

  @override
  String get videoEditorKeyframesButtonSemanticLabel => 'レイヤーのキーフレームを編集';

  @override
  String get videoEditorKeyframesHint =>
      'キーフレームを追加し、再生ヘッドを動かしてから、レイヤーを移動・拡大縮小・回転します。レイヤーはキーフレームからキーフレームへなめらかに動きます。';

  @override
  String get videoEditorClipKeyframesHint =>
      'キーフレームを追加し、再生ヘッドを動かしてから、動画をドラッグ・ピンチ・回転します。動画はキーフレームからキーフレームへなめらかに動きます。';

  @override
  String get videoEditorClipKeyframesSemanticLabel => 'クリップをパン・ズーム・回転';

  @override
  String get videoEditorClipKeyframesScrubberSemanticLabel => 'クリップ内の再生ヘッド';

  @override
  String get videoEditorTrackLabel => 'トラッキング';

  @override
  String get videoEditorTrackButtonSemanticLabel => '動くものにレイヤーを追従させる';

  @override
  String get videoEditorTrackRegionHint => '追従させたい対象を枠で囲んでください';

  @override
  String get videoEditorTrackRegionResizeSemanticLabel => '枠のサイズを変更';

  @override
  String get videoEditorTrackStartSemanticLabel => 'トラッキングを開始';

  @override
  String get videoEditorTrackProgressLabel => 'クリップ全体で追跡しています…';

  @override
  String get videoEditorTrackUnavailable => 'このクリップではトラッキングできません。';

  @override
  String get videoEditorTrackNotFollowed => '追跡できませんでした。もっと細部のあるものを枠で囲んでください。';

  @override
  String get videoEditorTrackFailed => 'トラッキングに失敗しました。もう一度お試しください。';

  @override
  String get videoEditorTrackLostPartway => '途中で見失いました。そこから先はレイヤーが静止します。';

  @override
  String get videoEditorTrackEffectButtonSemanticLabel => '動くものにエフェクトを追従させる';

  @override
  String get videoEditorTrackEffectLostPartway =>
      '途中で見失いました。そこから先はエフェクトが静止します。';

  @override
  String get videoEditorEffectFollowsFramed => '枠で囲んだ対象に追従しています';

  @override
  String get videoEditorEffectStopFollowing => '追従をやめる';

  @override
  String get videoEditorLoopLabel => 'ループを揃える';

  @override
  String get videoEditorLoopSemanticLabel => 'ループを揃える';

  @override
  String get videoEditorLoopAlreadySmooth => 'すでになめらかにループしています。';

  @override
  String get videoEditorLoopFailed => 'ループを確認できませんでした。もう一度お試しください。';

  @override
  String get videoEditorLoopUnavailableTitle => 'このループは揃えられません';

  @override
  String get videoEditorLoopUnavailableBody =>
      '「ループを揃える」は動画の終わりを始まりに合わせて、つなぎ目が目立たないように繰り返します。';

  @override
  String get videoEditorLoopUnavailableNoMatch =>
      'この動画は最後の画と最初の画が違いすぎます。動画が始まりと同じような画で終わると、うまくいきやすくなります。';

  @override
  String get videoEditorLoopUnavailableUnsupported =>
      'トランジション、速度カーブ、マスク、キーフレーム、写真、ストップモーションを使っていない、シンプルな動画クリップが必要です。';

  @override
  String videoEditorLoopUnavailableTooLong(String seconds) {
    return '$seconds秒までの動画でのみ使えます。';
  }

  @override
  String get videoEditorLoopUnavailableBusy =>
      '直前の編集をまだ処理しています。少し待ってからもう一度お試しください。';

  @override
  String get videoEditorKeyframeEffect => 'エフェクト';

  @override
  String videoEditorKeyframeCurveSegment(String from, String to) {
    return 'キーフレーム$fromから$toへの動き';
  }

  @override
  String get videoEditorLayerAnimationEnter => 'イン';

  @override
  String get videoEditorLayerAnimationLeave => 'アウト';

  @override
  String get videoEditorLayerAnimationFade => 'フェード';

  @override
  String get videoEditorLayerAnimationScale => 'スケール';

  @override
  String get videoEditorLayerAnimationScaleFrom => '開始スケール';

  @override
  String get videoEditorLayerAnimationZoom => 'ズーム';

  @override
  String get videoEditorLayerAnimationLoop => 'ループ';

  @override
  String get videoEditorLayerAnimationWiggle => '揺れ';

  @override
  String get videoEditorLayerAnimationBounce => 'バウンス';

  @override
  String get videoEditorLayerAnimationTypewriter => 'タイプライター';

  @override
  String get videoEditorLayerAnimationWordByWord => '単語ごと';

  @override
  String get videoEditorLayerAnimationDrawOn => '一筆ずつ';

  @override
  String get videoEditorLayerAnimationPulse => 'パルス';

  @override
  String get videoEditorLayerAnimationPulseTo => '縮小サイズ';

  @override
  String get videoEditorLayerAnimationWiggleAngle => '傾き';

  @override
  String get videoEditorLayerAnimationBounceHeight => '高さ';

  @override
  String get videoEditorLayerAnimationFlipSideways => '左右';

  @override
  String get videoEditorLayerAnimationFlipOver => '上下';

  @override
  String get videoEditorLayerAnimationCustomPoint => 'カスタム';

  @override
  String get videoEditorLayerAnimationPointEnterHint =>
      'スライドを始める位置を動画でタップしてください';

  @override
  String get videoEditorLayerAnimationPointLeaveHint =>
      'スライドを終える位置を動画でタップしてください';

  @override
  String get videoEditorFinishTimelineEditingSemanticLabel => 'タイムライン編集を終了';

  @override
  String get videoEditorAudioPlayPreviewSemanticLabel => 'プレビューを再生';

  @override
  String get videoEditorAudioPausePreviewSemanticLabel => 'プレビューを一時停止';

  @override
  String get videoEditorAudioUntitledSound => 'タイトルなしのサウンド';

  @override
  String get videoEditorAudioUseSound => '使う';

  @override
  String get videoEditorAudioOpenSoundDetails => 'サウンドの詳細を開く';

  @override
  String get videoEditorAudioFileMissing => '音声ファイルは端末に残っていません';

  @override
  String get videoEditorAudioUntitled => 'タイトルなし';

  @override
  String get videoEditorAudioAddAudio => 'オーディオを追加';

  @override
  String get videoEditorAudioNoSoundsAvailableTitle => '利用可能なサウンドなし';

  @override
  String get videoEditorAudioNoSoundsAvailableSubtitle =>
      'クリエイターがオーディオを共有するとここに表示されます';

  @override
  String get videoEditorAudioFailedToLoadTitle => 'サウンドの読み込みに失敗';

  @override
  String get videoEditorAudioSegmentInstruction => '動画に使うオーディオ範囲を選択';

  @override
  String get videoEditorAudioSnapToBeat => 'ビートにスナップ';

  @override
  String videoEditorAudioLoopLengthBeats(String seconds, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count拍',
    );
    return '$seconds秒 · $_temp0';
  }

  @override
  String get videoEditorAudioLoopLengthSemanticLabel => 'ループの長さ';

  @override
  String get videoEditorAudioCategoryCommunity => 'コミュニティ';

  @override
  String get videoEditorAudioCategoryMySounds => 'マイサウンド';

  @override
  String get videoEditorAudioCategorySongs => 'Songs';

  @override
  String get videoEditorAudioFilterEffects => '効果音';

  @override
  String get videoEditorDrawToolEraserSemanticLabel => '消しゴムツール';

  @override
  String get videoEditorDrawToolMarkerSemanticLabel => 'マーカーツール';

  @override
  String get videoEditorDrawToolPencilSemanticLabel => '鉛筆ツール';

  @override
  String get videoEditorDrawToolNeonSemanticLabel => 'ネオンツール';

  @override
  String get videoEditorDrawToolRainbowSemanticLabel => 'レインボーツール';

  @override
  String get videoEditorDrawToolCalligraphySemanticLabel => 'カリグラフィーツール';

  @override
  String get videoEditorTimelineLabel => 'タイムライン';

  @override
  String get videoEditorVideoLabel => '動画';

  @override
  String get videoEditorFeedPreviewContent => 'これらのエリアの後ろにコンテンツを配置しないでください。';

  @override
  String get videoEditorStickersDivineOriginals => 'Divine オリジナル';

  @override
  String videoEditorAnimatedStickerDownloadFailed(String names) {
    return '$namesのアニメーションをダウンロードできなかったよ。';
  }

  @override
  String get videoEditorLookDownloadFailed =>
      'この動画のエフェクトをダウンロードできなかったよ。プレビューはエフェクトなしで再生するね。';

  @override
  String get videoEditorLookBlocked => 'この動画のエフェクトはもう使えないから、表示されないよ。';

  @override
  String get videoEditorEffectUnsupported =>
      'この動画のエフェクトはこのデバイスでは使えないから、表示されないよ。';

  @override
  String get videoEditorStickersStill => '静止';

  @override
  String get videoEditorStickersAnimated => 'アニメ';

  @override
  String get videoEditorStickersModeSemanticLabel => '静止またはアニメーションのステッカー';

  @override
  String get videoEditorStickerSearchHint => 'ステッカーを検索...';

  @override
  String get videoEditorInfoStickersTitle => '情報';

  @override
  String get videoEditorSocialStickersTitle => 'ソーシャル';

  @override
  String get videoEditorSocialStickerMention => 'メンション';

  @override
  String get videoEditorSocialStickerHashtag => 'ハッシュタグ';

  @override
  String get videoEditorSocialStickerSoundCredit => 'サウンド';

  @override
  String get videoEditorSocialStickerMentionSample => 'なまえ';

  @override
  String get videoEditorSocialStickerHashtagSample => 'ハッシュタグ';

  @override
  String get videoEditorSocialStickerChoosePerson => '相手を選択';

  @override
  String get videoEditorSocialStickerMentionNote => '投稿でメンションされ、通知が届きます。';

  @override
  String get videoEditorSocialStickerCrew => '仲間';

  @override
  String videoEditorSocialStickerCrewNames(String first, String second) {
    return '$firstと$second';
  }

  @override
  String videoEditorSocialStickerCrewOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ほか$count人',
      one: 'ほか$count人',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorSocialStickerCrewSampleFirst => 'ハナ';

  @override
  String get videoEditorSocialStickerCrewSampleSecond => 'ソラ';

  @override
  String get videoEditorSocialStickerCrewAdd => 'メンバーを追加';

  @override
  String videoEditorSocialStickerCrewRemove(String name) {
    return '$nameを外す';
  }

  @override
  String videoEditorSocialStickerCrewReorder(String name) {
    return 'ドラッグして $name を並べ替え';
  }

  @override
  String get videoEditorSocialStickerCrewMinimum => '2人以上追加してください。';

  @override
  String get videoEditorSocialStickerCrewFull => '1つのステッカーにはこれ以上追加できません。';

  @override
  String get videoEditorSocialStickerCrewNote => '全員が投稿でメンションされ、通知が届きます。';

  @override
  String get videoEditorSocialStickerHashtagHint => 'ハッシュタグを入力';

  @override
  String get videoEditorSocialStickerHashtagNote => '投稿のハッシュタグにも追加されます。';

  @override
  String get videoEditorSocialStickerLyricHint => '歌詞の1行（任意）';

  @override
  String get videoEditorSocialStickerLink => 'リンク';

  @override
  String get videoEditorSocialStickerLinkUrlHint => 'ウェブアドレス';

  @override
  String get videoEditorSocialStickerLinkTitleHint => 'タイトル（任意）';

  @override
  String get videoEditorSocialStickerLinkNote => 'アドレスは投稿に追加されます。';

  @override
  String get videoEditorSocialStickerLinkInvalid => 'まだウェブアドレスではありません。';

  @override
  String get videoEditorSocialStickerPlaylist => 'プレイリスト';

  @override
  String get videoEditorSocialStickerPlaylistSample => 'わたしのレシピ集';

  @override
  String get videoEditorSocialStickerPlaylistTitleHint => 'タイトル';

  @override
  String get videoEditorSocialStickerPlaylistNote =>
      '公開リストを1つ選んでください。視聴者がステッカーをタップすると、そのリストが開きます。';

  @override
  String get videoEditorSocialStickerPlaylistEmpty =>
      '公開リストはまだありません。プロフィールで公開にしたリストがここに表示されます。';

  @override
  String get videoEditorSocialStickerPlaylistPrivateNote =>
      '非公開リストは視聴者に表示されません。ここで選ぶには、プロフィールでリストを公開にしてください。';

  @override
  String get videoEditorSocialStickerChallenge => 'チャレンジ';

  @override
  String get videoEditorSocialStickerChallengeNote =>
      '視聴者がタップすると、チャレンジが開いて参加できます。';

  @override
  String get videoEditorInteractiveStickersTitle => 'インタラクティブ';

  @override
  String get videoEditorSocialStickerCountdown => 'カウントダウン';

  @override
  String get videoEditorSocialStickerCountdownSample => '夏';

  @override
  String get videoEditorSocialStickerCountdownTitleHint => '何までカウントダウンしますか？';

  @override
  String get videoEditorSocialStickerCountdownNote =>
      '視聴者は残り時間を見て、リマインダーを設定できます。';

  @override
  String get videoEditorSocialStickerCountdownOver =>
      'その日時は過ぎています。新しい日時を選んでください。';

  @override
  String get videoEditorSocialStickerRsvp => '参加';

  @override
  String get videoEditorSocialStickerRsvpSample => 'スケートセッション';

  @override
  String get videoEditorSocialStickerRsvpTitleHint => 'イベント名';

  @override
  String get videoEditorSocialStickerRsvpNote =>
      '視聴者は参加を表明でき、開始時にリマインダーを受け取れます。';

  @override
  String get videoEditorSocialStickerReply => '返信';

  @override
  String get videoEditorSocialStickerReplyNote => '視聴者がタップすると、返信先が表示されます。';

  @override
  String get videoEditorSocialStickerPoll => 'アンケート';

  @override
  String get videoEditorSocialStickerQuiz => 'クイズ';

  @override
  String get videoEditorSocialStickerSlider => 'スライダー';

  @override
  String get videoEditorSocialStickerPollSampleQuestion => 'どれ？';

  @override
  String get videoEditorSocialStickerPollSampleYes => 'はい';

  @override
  String get videoEditorSocialStickerPollSampleNo => 'いいえ';

  @override
  String get videoEditorSocialStickerQuizSampleQuestion => 'Vineが始まったのは…';

  @override
  String get videoEditorSocialStickerSliderSampleQuestion => 'お腹のすき具合は？';

  @override
  String get videoEditorSocialStickerPollQuestionHint => '質問を入力';

  @override
  String videoEditorSocialStickerPollOptionHint(String number) {
    return '回答$number';
  }

  @override
  String videoEditorSocialStickerPollRemoveOption(String number) {
    return '回答$numberを削除';
  }

  @override
  String videoEditorSocialStickerQuizMarkRight(String number) {
    return '回答$numberを正解にする';
  }

  @override
  String get videoEditorSocialStickerPollAddOption => '回答を追加';

  @override
  String get videoEditorSocialStickerPollNote => '視聴者は投票後に結果を見られます。投票は公開されます。';

  @override
  String get videoEditorSocialStickerQuizNote =>
      '正解にチェックを入れてください。視聴者は回答後に正解を見られます。';

  @override
  String get videoEditorSocialStickerSliderNote =>
      '視聴者は絵文字をドラッグして回答し、平均の位置を見られます。';

  @override
  String get videoEditorSocialStickerQuestion => '質問';

  @override
  String get videoEditorSocialStickerAddYours => 'あなたの番';

  @override
  String get videoEditorSocialStickerReplies => '返信';

  @override
  String get videoEditorSocialStickerQuestionSample => 'なんでも聞いてください';

  @override
  String get videoEditorSocialStickerAddYoursSample => 'デスク周りを見せてください';

  @override
  String get videoEditorSocialStickerRepliesSample => '動画で返信';

  @override
  String get videoEditorSocialStickerQuestionHint => 'あなたの質問';

  @override
  String get videoEditorSocialStickerAddYoursPromptHint => 'みんなに何を見せてもらいますか？';

  @override
  String get videoEditorSocialStickerAddYoursHashtagHint => 'ハッシュタグ';

  @override
  String get videoEditorSocialStickerRepliesTitleHint => 'タイトル';

  @override
  String get videoEditorSocialStickerQuestionNote => '回答はプライベートメッセージで届きます。';

  @override
  String get videoEditorSocialStickerAddYoursNote =>
      '視聴者は自分の動画で回答します。すべての回答にこのハッシュタグが付き、あなたの動画にリンクされます。';

  @override
  String get videoEditorSocialStickerRepliesNote =>
      'この動画に動画で返信した人を表示します。視聴者がタップすると返信を見られます。';

  @override
  String get videoEditorSocialStickerAudienceTitle => '回答できる人';

  @override
  String get videoEditorSocialStickerAudienceEveryone => '全員';

  @override
  String get videoEditorSocialStickerAudienceFollowing => '友だち';

  @override
  String get videoEditorSocialStickerAudienceCreator => '自分のみ';

  @override
  String get videoEditorSocialStickerAudienceFollowingAddYoursNote =>
      'フォローしている人だけが参加できます。ほかの人には、誰かが参加するとステッカーが表示されます。';

  @override
  String get videoEditorSocialStickerAudienceFollowingRepliesNote =>
      'ステッカーには、フォローしている人の動画返信だけが表示されます。ほかの人には、そのうちの誰かが返信するとステッカーが表示されます。';

  @override
  String get videoEditorSocialStickerAudienceCreatorAddYoursNote =>
      '参加できるのはあなただけです。あなたが参加するまで、ほかの人にはステッカーは表示されません。';

  @override
  String get videoEditorSocialStickerAudienceCreatorRepliesNote =>
      'ステッカーには、あなた自身の動画返信だけが表示されます。あなたが返信するまで、ほかの人にはステッカーは表示されません。';

  @override
  String get videoEditorInteractiveCardAreaHint =>
      '視聴者がタップできるよう、このステッカーは枠の中に配置されます';

  @override
  String get videoEditorSocialStickerSoundNote => '音符';

  @override
  String get videoEditorSocialStickerSoundVinyl => 'レコード';

  @override
  String get videoEditorSocialStickerSoundCassette => 'カセット';

  @override
  String get videoEditorSocialStickerSoundEqualizer => 'イコライザー';

  @override
  String get videoEditorSocialStickerSoundPlayer => 'プレーヤー';

  @override
  String get videoEditorInfoStickerTime => '時刻';

  @override
  String get videoEditorInfoStickerDate => '日付';

  @override
  String get videoEditorInfoStickerLocation => '場所';

  @override
  String get videoEditorInfoStickerWeather => '天気';

  @override
  String get videoEditorInfoStickerAltitude => '標高';

  @override
  String get videoEditorInfoStickerBattery => 'バッテリー';

  @override
  String get videoEditorInfoStickerStyleLight => 'ライト';

  @override
  String get videoEditorInfoStickerStyleDark => 'ダーク';

  @override
  String get videoEditorInfoStickerStyleBrand => 'グリーン';

  @override
  String get videoEditorInfoStickerStyleOutline => 'アウトライン';

  @override
  String get videoEditorInfoStickerStyleDigital => 'デジタル';

  @override
  String get videoEditorInfoStickerStyleAnalog => 'アナログ';

  @override
  String get videoEditorInfoStickerStyleGlass => 'ガラス';

  @override
  String get videoEditorInfoStickerStyleHighlight => 'イエロー';

  @override
  String get videoEditorInfoStickerStyleNeon => 'ネオン';

  @override
  String get videoEditorInfoStickerStylePlain => 'シンプル';

  @override
  String get videoEditorInfoStickerChangePlace => '場所を変更';

  @override
  String get videoEditorInfoStickerPlaceSearchUnavailable =>
      'この端末では場所の検索を利用できません。';

  @override
  String videoEditorInfoStickerRecordedValue(String value) {
    return '撮影時 · $value';
  }

  @override
  String videoEditorInfoStickerNowValue(String value) {
    return '現在 · $value';
  }

  @override
  String videoEditorInfoStickerTodayValue(String value) {
    return '今日 · $value';
  }

  @override
  String get videoEditorInfoStickerDayCount => '日数カウンター';

  @override
  String get videoEditorInfoStickerSun => '太陽';

  @override
  String get videoEditorInfoStickerMoon => '月';

  @override
  String get videoEditorInfoStickerRecTimer => 'RECタイマー';

  @override
  String get videoEditorInfoStickerStyleFilm => 'フィルム';

  @override
  String get videoEditorInfoStickerStyleCamcorder => 'ビデオカメラ';

  @override
  String videoEditorInfoStickerDayCountValue(String day) {
    return '$day日目';
  }

  @override
  String videoEditorInfoStickerDayCountOfValue(String day, String total) {
    return '$day日目 / $total日';
  }

  @override
  String get videoEditorInfoStickerDayLabel => '日';

  @override
  String get videoEditorInfoStickerDayTotalLabel => '全日数（任意）';

  @override
  String get videoEditorInfoStickerSymbolPin => 'ピン';

  @override
  String get videoEditorInfoStickerSymbolFlag => '国旗';

  @override
  String get videoEditorInfoStickerSymbolGlobe => '地球儀';

  @override
  String get videoEditorInfoStickerSymbolMap => '地図';

  @override
  String get videoEditorInfoStickerMoonNew => '新月';

  @override
  String get videoEditorInfoStickerMoonWaxingCrescent => '三日月';

  @override
  String get videoEditorInfoStickerMoonFirstQuarter => '上弦の月';

  @override
  String get videoEditorInfoStickerMoonWaxingGibbous => '十三夜月';

  @override
  String get videoEditorInfoStickerMoonFull => '満月';

  @override
  String get videoEditorInfoStickerMoonWaningGibbous => '寝待月';

  @override
  String get videoEditorInfoStickerMoonLastQuarter => '下弦の月';

  @override
  String get videoEditorInfoStickerMoonWaningCrescent => '有明月';

  @override
  String get videoEditorInfoStickerPlaceSearchHint => '都市や場所を検索';

  @override
  String get videoEditorInfoStickerPlaceNoResults => '場所が見つかりません';

  @override
  String get videoEditorInfoStickerPlaceSearchFailed =>
      '場所を検索できませんでした。もう一度お試しください。';

  @override
  String get videoEditorInfoStickerPlacePrivacyNote =>
      '動画に入るのは場所の名前だけで、正確な位置は入りません。';

  @override
  String get videoEditorInfoStickerLoading => '読み込み中…';

  @override
  String get videoEditorInfoStickerLoadFailed => '読み込めませんでした。もう一度お試しください。';

  @override
  String get videoEditorInfoStickerMetAttribution => 'データ: MET Norway';

  @override
  String get videoEditorInfoStickerWeatherNow => '古い動画の天気はないため、現在の天気を表示しています。';

  @override
  String get videoEditorInfoStickerWeatherSunny => '晴れ';

  @override
  String get videoEditorInfoStickerWeatherClearNight => '晴れた夜';

  @override
  String get videoEditorInfoStickerWeatherPartlyCloudy => '晴れ時々曇り';

  @override
  String get videoEditorInfoStickerWeatherCloudy => '曇り';

  @override
  String get videoEditorInfoStickerWeatherFog => '霧';

  @override
  String get videoEditorInfoStickerWeatherRain => '雨';

  @override
  String get videoEditorInfoStickerWeatherShowers => 'にわか雨';

  @override
  String get videoEditorInfoStickerWeatherSnow => '雪';

  @override
  String get videoEditorInfoStickerWeatherThunderstorm => '雷雨';

  @override
  String get videoEditorInfoStickerSunTimeZoneNote =>
      '時刻はスマートフォンのタイムゾーンで表示されます。';

  @override
  String get videoEditorInfoStickerTemperatureLabel => '気温';

  @override
  String get videoEditorInfoStickerUnitLabel => '単位';

  @override
  String get videoEditorInfoStickerBatteryLevelLabel => 'バッテリー残量';

  @override
  String get videoEditorInfoStickerAdd => 'ステッカーを追加';

  @override
  String get videoEditorSelectFontSemanticLabel => 'フォントを選択';

  @override
  String get videoEditorFontUnknown => '不明';

  @override
  String get videoEditorSplitPlayheadOutsideClip =>
      '分割するには再生ヘッドを選択したクリップ内に置いてください。';

  @override
  String get videoEditorTimelineTrimStartSemanticLabel => '始端をトリム';

  @override
  String get videoEditorTimelineTrimEndSemanticLabel => '終端をトリム';

  @override
  String get videoEditorTimelineTrimClipHint => 'ハンドルをドラッグしてクリップの長さを調整';

  @override
  String videoEditorTimelineDraggingClipSemanticLabel(int index) {
    return 'クリップ$indexをドラッグ中';
  }

  @override
  String videoEditorTimelineClipSemanticLabel(
    int index,
    int total,
    String duration,
  ) {
    return '$total個中$index番目のクリップ、$duration秒';
  }

  @override
  String get videoEditorTimelineClipReorderHint => '長押しして並べ替え';

  @override
  String get videoEditorTimelineClipMoveLeft => '左に移動';

  @override
  String get videoEditorTimelineClipMoveRight => '右に移動';

  @override
  String videoEditorTimelineClipSelectedSemanticLabel(int index, int total) {
    return 'クリップ $index/$total、選択中';
  }

  @override
  String videoEditorTimelineClipUnselectedSemanticLabel(int index, int total) {
    return 'クリップ $index/$total、未選択';
  }

  @override
  String get videoEditorMultiSelectLabel => '選択';

  @override
  String get videoEditorMultiSelectSemanticLabel => '複数のクリップを選択';

  @override
  String get videoEditorMultiSelectDoneSemanticLabel => '選択を完了';

  @override
  String videoEditorMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のクリップを選択中',
      one: '1 件のクリップを選択中',
      zero: 'クリップが選択されていません',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorLayerMultiSelectDoneSemanticLabel => '描画の選択を完了';

  @override
  String get videoEditorDeleteSelectedDrawingsSemanticLabel => '選択した描画を削除';

  @override
  String videoEditorLayerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件の描画を選択中',
      one: '1件の描画を選択中',
      zero: '描画が選択されていません',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStickerMultiSelectDoneSemanticLabel => 'ステッカーの選択を完了';

  @override
  String get videoEditorDeleteSelectedStickersSemanticLabel => '選択したステッカーを削除';

  @override
  String videoEditorStickerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count枚のステッカーを選択中',
      one: '1枚のステッカーを選択中',
      zero: 'ステッカーが選択されていません',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCombineStickerLayersSemanticLabel =>
      '選択したステッカーを1つのレイヤーに結合';

  @override
  String get videoEditorCopyStyleLabel => 'スタイルをコピー';

  @override
  String get videoEditorPasteStyleLabel => 'スタイルを貼り付け';

  @override
  String get videoEditorCopyClipStyleSemanticLabel => 'このクリップのスタイルをコピー';

  @override
  String get videoEditorCopyLayerStyleSemanticLabel => 'このレイヤーのスタイルをコピー';

  @override
  String get videoEditorPasteClipStyleSemanticLabel => 'コピーしたスタイルをこのクリップに貼り付け';

  @override
  String get videoEditorPasteLayerStyleSemanticLabel => 'コピーしたスタイルをこのレイヤーに貼り付け';

  @override
  String get videoEditorPasteStyleSelectedClipsSemanticLabel =>
      'コピーしたスタイルを選択したクリップに貼り付け';

  @override
  String get videoEditorPasteStyleSelectedLayersSemanticLabel =>
      'コピーしたスタイルを選択したレイヤーに貼り付け';

  @override
  String get videoEditorStyleCopied => 'スタイルをコピーしました';

  @override
  String videoEditorPasteStyleColorMaskFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件のクリップにカラーマスクを貼り付けられませんでした。ほかのスタイルは適用済みです。',
    );
    return '$_temp0';
  }

  @override
  String videoEditorLayersMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件のレイヤーを選択中',
      zero: 'レイヤーが選択されていません',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorDeleteSelectedLayersSemanticLabel => '選択したレイヤーを削除';

  @override
  String get videoEditorLayersMultiSelectDoneSemanticLabel => 'レイヤーの選択を完了';

  @override
  String get videoEditorSelectMultipleLayersSemanticLabel => '複数のレイヤーを選択';

  @override
  String videoEditorStickerGroupLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ステッカー$count枚',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorMergeLabel => '結合';

  @override
  String get videoEditorMergeSelectedClipsSemanticLabel => '選択したクリップを結合';

  @override
  String get videoEditorDeleteSelectedClipsSemanticLabel => '選択したクリップを削除';

  @override
  String get videoEditorDeleteSelectedFramesSemanticLabel => '選択したフレームを削除';

  @override
  String get videoEditorReverseSelectedFramesSemanticLabel => '選択したフレームを逆順にする';

  @override
  String get videoEditorDuplicateSelectedFramesSemanticLabel => '選択したフレームを複製';

  @override
  String videoEditorStopMotionTooShortSnackbar(int seconds) {
    return '動画は$seconds秒以上必要です。もう少しフレームを撮影してください。';
  }

  @override
  String get videoEditorMergeProgressLabel => '少々お待ちください。クリップを結合しています';

  @override
  String get videoEditorMergeFailed => 'クリップを結合できませんでした。もう一度お試しください。';

  @override
  String get videoEditorLibraryImportProgressLabel =>
      '少々お待ちください。静止画をクリップに変換しています';

  @override
  String get videoEditorLibraryImportFailed =>
      '静止画をクリップに変換できませんでした。タイムラインは変更されていません。';

  @override
  String get videoEditorLibraryImportStillsProgressLabel =>
      '少々お待ちください。クリップを静止画に変換しています';

  @override
  String get videoEditorLibraryImportStillsFailed =>
      'クリップを静止画に変換できませんでした。タイムラインは変更されていません。';

  @override
  String get videoEditorLibraryImportStillsMissing =>
      '静止画が見つかりませんでした。タイムラインは変更されていません。';

  @override
  String get videoEditorTimelineLongPressToDragHint => '長押しでドラッグ';

  @override
  String get videoEditorVideoTimelineSemanticLabel => '動画タイムライン';

  @override
  String videoEditorTimelinePositionFormat(int minutes, String seconds) {
    return '$minutes分$seconds秒';
  }

  @override
  String videoEditorColorSelectedSemanticLabel(String colorName) {
    return '$colorName、選択済み';
  }

  @override
  String get videoEditorCloseColorPickerSemanticLabel => 'カラーピッカーを閉じる';

  @override
  String get videoEditorPickColorTitle => '色を選択';

  @override
  String get videoEditorConfirmColorSemanticLabel => '色を確定';

  @override
  String get videoEditorEyedropperSemanticLabel => '動画から色を選択';

  @override
  String get videoEditorEyedropperHint => 'タッチしたままドラッグして色を選びます';

  @override
  String get videoEditorEyedropperCancelSemanticLabel => '色の選択をやめる';

  @override
  String get videoEditorHueSemanticLabel => '色相';

  @override
  String get videoEditorLevelSemanticLabel => 'レベル';

  @override
  String get videoEditorBrushSizeSemanticLabel => 'ブラシのサイズ';

  @override
  String get videoEditorDrawFrameSettingsSemanticLabel => 'アニメーション設定';

  @override
  String get videoEditorDrawFrameSettingsTitle => 'アニメーション';

  @override
  String get videoEditorDrawFrameModeLabel => '1フレームずつ描く';

  @override
  String get videoEditorDrawFrameModeDescription =>
      '各絵は一瞬だけ表示され、次の絵に切り替わります。パラパラ漫画のような動きになります。';

  @override
  String get videoEditorDrawFrameLengthLabel => 'フレームの長さ';

  @override
  String get videoEditorDrawFrameLengthToEnd => '最後まで';

  @override
  String get videoEditorDrawOnionSkinLabel => '前のフレームを表示';

  @override
  String get videoEditorDrawOnionSkinOff => 'オフ';

  @override
  String videoEditorDrawOptionSemanticLabel(String setting, String value) {
    return '$setting：$value';
  }

  @override
  String videoEditorDrawFrameIndicator(String current, String total) {
    return 'フレーム $current/$total';
  }

  @override
  String videoEditorDrawFrameIndicatorSemanticLabel(
    String current,
    String total,
  ) {
    return '$totalフレーム中$currentフレーム目';
  }

  @override
  String get videoEditorDrawPreviousFrameSemanticLabel => '前のフレーム';

  @override
  String get videoEditorDrawNextFrameSemanticLabel => '次のフレーム';

  @override
  String get videoMetadataClosePostDetailsSemanticLabel => '投稿の詳細を閉じる';

  @override
  String get videoMetadataDismissHelpDialogSemanticLabel => 'ヘルプダイアログを閉じる';

  @override
  String get videoMetadataGotItButton => 'わかりました！';

  @override
  String get videoMetadataLimitReachedWarning =>
      '64KBの上限に達しました。続けるにはコンテンツを削除してください。';

  @override
  String get videoMetadataExpirationLabel => '有効期限';

  @override
  String get videoMetadataSelectExpirationSemanticLabel => '有効期限を選択';

  @override
  String get videoMetadataScheduleLabel => '投稿時間';

  @override
  String get videoMetadataSelectScheduleSemanticLabel => '投稿時間を選ぶ';

  @override
  String get videoMetadataScheduleNow => '今すぐ';

  @override
  String videoMetadataScheduleTonight(String time) {
    return '今夜$time';
  }

  @override
  String videoMetadataScheduleTomorrowMorning(String time) {
    return '明日$time';
  }

  @override
  String get videoMetadataSchedulePickDateTime => '日付と時間を選ぶ';

  @override
  String get videoMetadataSchedulePickerTitle => 'いつ公開しますか？';

  @override
  String videoMetadataScheduleTooSoon(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes分以上あけてください。',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataScheduleTooFar(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days日より先です。もっと近い時間を選んでください。',
    );
    return '$_temp0';
  }

  @override
  String get videoMetadataScheduleButton => '予約する';

  @override
  String videoMetadataScheduleVideoHint(String time) {
    return 'この動画を$timeに予約します';
  }

  @override
  String get videoAudienceLabel => '公開範囲';

  @override
  String get videoAudienceEveryone => '全員';

  @override
  String get videoAudienceOnlyMe => '自分のみ';

  @override
  String get videoAudienceLocalHelp => 'この端末の下書きにのみ保存されます。投稿するには「全員」を選んでください。';

  @override
  String get videoAudiencePrivateHelp =>
      '動画はアップロードされますが、Divineで見られるのはあなただけです。あとで公開できます。';

  @override
  String get privateVideoUploaded =>
      '動画をアップロードしました。見られるのはあなただけです。プロフィールでは鍵マークが付きます。';

  @override
  String get privateVideoHideTitle => 'この動画を非公開にしますか？';

  @override
  String get privateVideoHideMessage =>
      'Divineのフィード、検索、公開プロフィールに表示されなくなります。いいね、コメント、ループ数は残り、もう一度公開すると元に戻ります。Divineの外にあるコピーや、ほかの人が保存したコピーは残ることがあります。';

  @override
  String get privateVideoHideConfirm => '非公開にする';

  @override
  String get privateVideoHidden =>
      'この動画はDivineで自分だけが見られるようになりました。プロフィールでは鍵マークが付きます。';

  @override
  String get privateVideoHiddenLinkWorks =>
      '動画はDivineで非表示になりましたが、直接リンクを知っている人はまだファイルを開けます。';

  @override
  String get privateVideoFileOpenTitle => '動画ファイルはまだ開けます';

  @override
  String get privateVideoFileOpenMessage =>
      '投稿は非表示になりましたが、直接リンクを知っている人はまだファイルを再生できます。';

  @override
  String get privateVideoNotFullyHiddenTitle => 'この動画は完全に非表示になっていない可能性があります';

  @override
  String get privateVideoNotFullyHiddenMessage =>
      'ほかの人がまだ見られるか、直接リンクでファイルを開ける可能性があります。再試行してもうまくいかない場合は、数分お待ちください。';

  @override
  String get privateVideoChangeFailed => '動画の公開範囲を変更できませんでした。もう一度お試しください。';

  @override
  String get privateVideoLimitReached => '非公開にできる動画の上限に達しました。先にどれかを公開してください。';

  @override
  String get privateVideoNotOnDivine =>
      'この動画はDivineにないため、非公開にできません。投稿したばかりの場合は、数分後にもう一度お試しください。';

  @override
  String get privateVideoShowTitle => 'この動画を公開しますか？';

  @override
  String get privateVideoShowMessage =>
      'いいね、コメント、ループ数とともに、もう一度全員が見られるようになります。すべての場所に表示されるまで最大10分かかることがあります。';

  @override
  String get privateVideoPostMessage => '今すぐ投稿され、だれでも見られるようになります。';

  @override
  String get privateVideoShowConfirm => '公開する';

  @override
  String get privateVideoPublicAgain =>
      '動画をもう一度公開しました。すべての場所に表示されるまで最大10分かかることがあります。';

  @override
  String get privateVideoNotice => 'この動画はDivineで自分だけが見られます。';

  @override
  String get privateVideoNotFound => 'これは非公開の動画ではありません。';

  @override
  String get profilePrivateLabel => '非公開';

  @override
  String get profilePrivateLoadFailed => '非公開の動画を読み込めませんでした';

  @override
  String get videoMetadataTitleLabel => 'タイトル';

  @override
  String get videoMetadataDescriptionLabel => '説明';

  @override
  String get videoMetadataTagsLabel => 'タグ';

  @override
  String videoMetadataDeleteTagHint(String tag) {
    return 'タグ$tagを削除';
  }

  @override
  String get videoMetadataContentWarningLabel => 'コンテンツ警告';

  @override
  String get videoMetadataSelectContentWarningsSemanticLabel => 'コンテンツ警告を選択';

  @override
  String get videoMetadataContentWarningSelectAllThatApply =>
      'コンテンツに該当するものをすべて選択';

  @override
  String get videoMetadataContentWarningRequiredByEffect =>
      'オンのままです：動画に点滅エフェクトがあります';

  @override
  String get videoMetadataContentWarningRequiredByFlashing =>
      'オンのままです：動画が速く点滅しています';

  @override
  String get videoMetadataContentWarningCheckingFlashing => '動画の点滅を確認しています…';

  @override
  String get videoMetadataContentWarningCheckFailed =>
      'オンのままです：動画の点滅を確認できませんでした';

  @override
  String get videoMetadataFlashingNoticeTitle => '点滅する光の警告を追加しました';

  @override
  String get videoMetadataFlashingNoticeMessage =>
      'この動画は、点滅する光に敏感な人に影響を与えるおそれがあるほど速く点滅しています。';

  @override
  String get videoMetadataAudioReuseSubtitle =>
      '他のユーザーがこの動画の音声を保存して再利用できるようにします。';

  @override
  String get videoMetadataVideoReuseTitle => '他の人がこの動画を使うのを許可';

  @override
  String get videoMetadataVideoReuseSubtitle =>
      '相手は自分のクリップに追加して投稿できます。その際、あなたがクレジットされます。';

  @override
  String get videoMetadataVideoReuseSoundLicenseSubtitle =>
      'このサウンドのライセンスでは再利用できません。';

  @override
  String get publishAudioReuseDegradedWarning =>
      '動画は公開されましたが、サウンドは公開されませんでした。共有するには動画を編集してください。';

  @override
  String get videoMetadataCollaboratorsLabel => 'コラボレーター';

  @override
  String get videoMetadataAddCollaboratorSemanticLabel => 'コラボレーターを追加';

  @override
  String get videoMetadataMutualFollowersSearchText => '相互フォロワー';

  @override
  String get videoMetadataInspiredByLabel => 'インスパイア元';

  @override
  String get videoMetadataSetInspiredBySemanticLabel => 'インスパイア元を設定';

  @override
  String get videoMetadataCreatorCannotBeReferencedSnackbar =>
      'このクリエイターは参照できません。';

  @override
  String get videoMetadataPostDetailsTitle => '投稿の詳細';

  @override
  String get videoMetadataSavedToLibrarySnackbar => 'ライブラリに保存しました';

  @override
  String get videoMetadataFailedToSaveSnackbar => '保存に失敗しました';

  @override
  String get videoMetadataGoToLibraryButton => 'ライブラリへ';

  @override
  String get videoMetadataSaveForLaterSemanticLabel => '後で保存ボタン';

  @override
  String get videoMetadataSavingVideoHint => '動画を保存中...';

  @override
  String videoMetadataSaveToDraftsHint(String destination) {
    return '動画を下書きと$destinationに保存';
  }

  @override
  String videoMetadataSaveToDraftsWithoutGalleryHint(String destination) {
    return '動画を下書きに保存します。レンダリング済みの動画がまだないため、$destinationにはコピーされません。';
  }

  @override
  String get videoMetadataSaveForLaterButton => '後で保存';

  @override
  String get videoMetadataPostSemanticLabel => '投稿ボタン';

  @override
  String get videoMetadataPublishVideoHint => 'フィードに動画を公開';

  @override
  String get videoMetadataPostingVideoHint => '動画を準備しています';

  @override
  String get videoMetadataShareReplyToFeedTitle => '自分のフィードにも共有';

  @override
  String get videoMetadataShareReplyToFeedSubtitle =>
      'オフにすると、この動画はコメントスレッド内にのみ表示されます。';

  @override
  String get videoMetadataFormNotReadyHint => '有効にするにはフォームを入力してください';

  @override
  String get videoMetadataPostButton => '投稿';

  @override
  String get videoMetadataOpenPreviewSemanticLabel => '投稿プレビュー画面を開く';

  @override
  String get videoMetadataShareTitle => 'シェア';

  @override
  String get videoMetadataVideoDetailsSubtitle => '動画の詳細';

  @override
  String get videoMetadataClassicDoneButton => '完了';

  @override
  String get videoMetadataPlayPreviewSemanticLabel => 'プレビューを再生';

  @override
  String get videoMetadataPausePreviewSemanticLabel => 'プレビューを一時停止';

  @override
  String get videoMetadataClosePreviewSemanticLabel => '動画プレビューを閉じる';

  @override
  String get videoMetadataRemoveSemanticLabel => '削除';

  @override
  String get fullscreenFeedRemovedMessage => '動画を削除しました';

  @override
  String get fullscreenFeedEmptyMessage => 'ここに再生できる動画はもうありません';

  @override
  String get settingsBadgesTitle => 'バッジ';

  @override
  String get settingsBadgesSubtitle => '受賞を承認したり、発行したバッジの状態を確認できるよ。';

  @override
  String get badgesTitle => 'バッジ';

  @override
  String get badgeSubscriptionsPublicNotice =>
      'Your badge subscriptions are public.';

  @override
  String get badgeSubscribeAction => 'コミュニティをフォロー';

  @override
  String get badgeSubscribedAction => 'コミュニティをフォロー中';

  @override
  String get badgeAcceptedHoldersTitle => 'このコミュニティの人たち';

  @override
  String get badgeSubscriptionLoadError => 'バッジの購読を読み込めませんでした。もう一度お試しください。';

  @override
  String get badgesLoadError => 'バッジの読み込みに失敗';

  @override
  String get badgesUpdateError => 'バッジの更新に失敗';

  @override
  String get badgesAwardedEmptyTitle => 'バッジの受賞はまだないよ';

  @override
  String get badgesAwardedEmptySubtitle => '誰かが Nostr バッジを贈ってくれたら、ここに届くよ。';

  @override
  String get badgesStatusAccepted => '承認済み';

  @override
  String get badgesStatusNotAccepted => '未承認';

  @override
  String get badgesActionRemove => '削除';

  @override
  String get badgesActionAccept => '承認';

  @override
  String get badgesActionReject => '拒否';

  @override
  String get badgesIssuedEmptyTitle => '発行したバッジはまだないよ';

  @override
  String get badgesIssuedEmptySubtitle => 'あなたが発行したバッジの承認状況がここに出るよ。';

  @override
  String get badgesIssuedNoRecipients => 'この受賞には受信者が見つからないよ。';

  @override
  String get badgesRecipientAcceptedStatus => '受信者が承認';

  @override
  String get badgesRecipientWaitingStatus => '受信者の承認待ち';

  @override
  String badgesHiddenSectionTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '非表示（$count）',
    );
    return '$_temp0';
  }

  @override
  String get badgesActionRestore => '元に戻す';

  @override
  String get badgesHiddenSnackbar => 'バッジを非表示にしました';

  @override
  String get badgesHiddenSnackbarUndo => '取り消す';

  @override
  String get badgesTabAwarded => 'もらった';

  @override
  String get badgesTabCreated => 'つくった';

  @override
  String get badgesTabIssued => '贈った';

  @override
  String get badgesCreateAction => 'バッジを作る';

  @override
  String get badgesCreatedEmptyTitle => 'まだバッジを作っていません';

  @override
  String get badgesCreatedEmptySubtitle => 'ひとつ作って、ふさわしい人に贈りましょう。';

  @override
  String badgesCreatedAwardSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count人に贈りました',
      zero: 'まだ誰にも贈っていません',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorCreateTitle => 'バッジを作る';

  @override
  String get badgeEditorEditTitle => 'バッジを編集';

  @override
  String get badgeEditorNameLabel => '名前';

  @override
  String get badgeEditorNameHint => 'シーンを奪う人';

  @override
  String get badgeEditorIdentifierLabel => '識別子';

  @override
  String get badgeEditorIdentifierHelp => 'バッジのアドレスの一部なので、作成後は変更できません。';

  @override
  String get badgeEditorIdentifierTaken =>
      'この識別子のバッジはすでにあります。ここで公開すると置き換わるので、そちらを編集してください。';

  @override
  String get badgeEditorIdentifierRequired =>
      'バッジには識別子が必要です。名前から入らなかったときは自分で入力してください。';

  @override
  String get badgeEditorDescriptionLabel => '説明';

  @override
  String get badgeEditorDescriptionHint => 'たった1本のループで場をさらった人へ。';

  @override
  String get badgeEditorArtworkLabel => '画像';

  @override
  String get badgeEditorArtworkAdd => '画像を追加';

  @override
  String get badgeEditorArtworkReplace => '差し替え';

  @override
  String get badgeEditorArtworkError => 'その画像をアップロードできませんでした';

  @override
  String get badgeEditorArtworkRequired => 'バッジには必ず画像が必要です。';

  @override
  String get badgeEditorArtworkRemove => '画像を削除';

  @override
  String get badgeEditorArtworkSheetTitle => 'バッジの画像';

  @override
  String get badgeDetailDeleteAction => 'バッジを削除';

  @override
  String get badgeDetailDeleteTitle => 'このバッジを削除しますか？';

  @override
  String get badgeDetailDeleteBody =>
      'リレーにバッジと、あなたが贈ったすべての授与の削除を依頼します。リレーは拒否できますし、プロフィールに固定した人は自分で外すまで表示されたままです。';

  @override
  String get badgeDetailDeleteConfirm => '削除';

  @override
  String get badgeEditorSaveAction => 'バッジを公開';

  @override
  String get badgeEditorSaveError => 'バッジを公開できませんでした';

  @override
  String badgeEditorRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$relays から応答がありませんでした。このまま公開すると、こちらから見えていないバッジを上書きするおそれがあります。何も公開されていません。もう一度試すか、応答しないリレーを削除してください。',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorDivineRelayUnanswered =>
      'Divine のリレーから応答がありませんでした。このまま公開すると、こちらから見えていないバッジを上書きするおそれがあります。何も公開されていません。少ししてからもう一度お試しください。';

  @override
  String get badgeEditorRelaysUnreachable =>
      'どのリレーにも接続できなかったため、何も公開されていません。接続を確認してもう一度お試しください。';

  @override
  String get badgeEditorDefinitionMissing =>
      'このバッジはもうリレーにないため、更新できません。他のアプリで削除された可能性があります。';

  @override
  String get relaysManageAction => 'リレーを管理';

  @override
  String relaysUnansweredNothingChanged(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$relays から応答がなかったため、何も変更されていません。もう一度試すか、応答しないリレーを削除してください。',
    );
    return '$_temp0';
  }

  @override
  String get divineRelayUnansweredNothingChanged =>
      'Divine のリレーから応答がなかったため、何も変更されていません。少ししてからもう一度お試しください。';

  @override
  String get relaysUnreachableNothingChanged =>
      'どのリレーにも接続できなかったため、何も変更されていません。接続を確認してもう一度お試しください。';

  @override
  String get badgeEditorLoadError => 'このバッジを読み込めませんでした';

  @override
  String get badgeDetailTitle => 'バッジ';

  @override
  String get badgeDetailMadeBy => '作った人';

  @override
  String get badgeDetailWatchSeriesAction => 'ハイライトシリーズを見る';

  @override
  String get badgeDetailRecipientsTitle => '贈った相手';

  @override
  String get badgeDetailNoRecipients => 'まだ誰も持っていません。';

  @override
  String get badgeDetailAwardAction => 'このバッジを贈る';

  @override
  String get badgeDetailEditAction => 'バッジを編集';

  @override
  String get badgeDetailShareAction => 'シェア';

  @override
  String badgeDetailShareMessage(String link) {
    return 'Divine でこのバッジを見てみて: $link';
  }

  @override
  String get badgeDetailRevokeAction => 'バッジを取り消す';

  @override
  String get badgeDetailRevokeTitle => 'このバッジを取り消しますか？';

  @override
  String get badgeDetailRevokeBody =>
      'この人に贈った授与の削除をリレーに依頼します。リレーは拒否できますし、すでにプロフィールに固定されている場合は本人が外すまで残ります。いずれにしても通知はされません。';

  @override
  String get badgeDetailRevokeSelfBody =>
      '自分に贈った授与の削除をリレーに依頼し、バッジをあなたのプロフィールから外します。リレーが削除を拒否した場合は、何も変わりません。';

  @override
  String get badgeDetailRevokeConfirm => '取り消す';

  @override
  String get badgeDetailRevokeSuccess => 'バッジを取り消しました';

  @override
  String get badgeDetailBlockClaimantsAction => 'バッジの申請者をブロック';

  @override
  String get badgeDetailBlockClaimantsTitle => 'バッジの申請者をブロック';

  @override
  String get badgeDetailBlockClaimantsLoadError => 'このバッジの申請者を読み込めませんでした';

  @override
  String get badgeDetailBlockClaimantsEmptyTitle => '今このバッジを申請している人はいません';

  @override
  String get badgeDetailBlockClaimantsEmptyBody => 'ブロックできる現在の申請者は見つかりませんでした。';

  @override
  String badgeDetailBlockClaimantsHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count人をブロックしますか？',
      one: '1人をブロックしますか？',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'このバッジを今申請している$count件のアカウントをブロックします。投稿はあなたのフィードから消え、相手に通知は届きません。',
      one: 'このバッジを今申請しているアカウントをブロックします。投稿はあなたのフィードから消え、相手に通知は届きません。',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件のアカウントをブロック',
      one: '1件のアカウントをブロック',
    );
    return '$_temp0';
  }

  @override
  String get badgeAutoBlockTitle => '今後バッジを申請する人をブロック';

  @override
  String get badgeAutoBlockHelp =>
      'アプリに戻ると、この端末で新たな申請を確認します。ブロックは端末間で同期されます。「安全」でオフにしても既存のブロックは残ります。';

  @override
  String get badgeAutoBlockEnabled => 'このバッジの自動ブロックをオンにしました。';

  @override
  String get badgeDetailBlockClaimantsSuccess => 'バッジ申請者をブロックしました';

  @override
  String get badgeDetailBlockClaimantsFailure => 'バッジ申請者をブロックできませんでした';

  @override
  String get badgeDetailLoadError => 'このバッジを読み込めませんでした';

  @override
  String get badgeDetailMissing => 'どのリレーにもこのバッジが見つかりません。';

  @override
  String get badgeDetailActionError => 'うまくいきませんでした';

  @override
  String get badgeAwardTitle => 'バッジを贈る';

  @override
  String get badgeAwardPickAction => '人を選ぶ';

  @override
  String get badgeAwardManualLabel => 'または鍵を貼り付け';

  @override
  String get badgeAwardManualHint => 'npub1…, npub1…';

  @override
  String get badgeAwardEmptyHint => '少なくとも1人を選んでください。';

  @override
  String badgeAwardSubmitAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count人に贈る',
      zero: 'バッジを贈る',
    );
    return '$_temp0';
  }

  @override
  String get badgeAwardToProfileAction => '贈る';

  @override
  String get badgeAwardToProfileAwarded => '贈呈済み';

  @override
  String get badgeAwardToProfileSuccess => 'バッジを贈りました';

  @override
  String get profileBadgeAwardedBy => '贈った人';

  @override
  String get profileBadgeRecipients => '受け取った人';

  @override
  String profileBadgeMoreRecipients(int count) {
    return '他 $count 人';
  }

  @override
  String profileBadgeSemanticLabel(String name) {
    return '$name バッジ';
  }

  @override
  String get profileBadgeFallbackSemanticLabel => 'バッジ';

  @override
  String get profileBadgeFooterBody =>
      'バッジは Nostr で誰でも作れる小さな賞。友だちやクリエイター、今日をいい日にしてくれた人に贈ってみて。';

  @override
  String get profileBadgeFooterLink => '自分のバッジを作る';

  @override
  String get minorAccountReviewWelcomePageTitle => 'ファミリーガイド';

  @override
  String get minorAccountReviewWelcomeTitle => 'まだ16歳じゃない？大丈夫。';

  @override
  String get minorAccountReviewFamilyGuideBody =>
      'You need to be 16 or older to have your own Divine account. A parent or guardian can hold their own account and use it with your family.\n\nWhen you turn 16, you\'re welcome to make your own.';

  @override
  String get minorAccountReviewModerationTitle => 'もう一歩だけ必要です';

  @override
  String get minorAccountReviewModerationBody =>
      'このアカウントは16歳未満の方のものである可能性があるため、詳しく確認するよう依頼がありました。この手順では次のステップを非公開に保ち、あなたの年齢に合った道筋を案内します。';

  @override
  String get minorAccountReviewRulesTitle => 'ルールは場所によって違います';

  @override
  String get minorAccountReviewRulesBody =>
      '国や地域によって、10代のソーシャルメディア利用の扱いは異なります。だからこそ、ご家族には少し立ち止まって事実を確認し、次のステップを一緒に選んでほしいのです。';

  @override
  String get minorAccountReviewApproachTitle => 'Divine の考え方';

  @override
  String get minorAccountReviewApproachBody =>
      '健全なテクノロジーとの付き合い方は、立ち止まり、振り返り、より良いものへ注意を向け直すことから生まれると考えています。子どもを監視したり、親を見張り役にしたりすることからではありません。研究もそれを裏づけています。';

  @override
  String get minorAccountReviewLearnMoreTitle => 'ご家族向けの情報';

  @override
  String get minorAccountReviewKidsPolicyCta => 'Divine の子ども向けポリシーを読む';

  @override
  String get minorAccountReviewFamilyResourcesBody =>
      '10代がソーシャルメディアをより安全に使えるようにする実践的なヒント、会話のためのツール、資料は Divine ファミリーガイドをご覧ください。';

  @override
  String get minorAccountReviewFamilyResourcesCta => 'ファミリーガイドとヒントを見る';

  @override
  String get minorAccountReviewFooter =>
      '16歳以上なのに間違ってここに来てしまった場合は、Divine サポートにご連絡ください。担当者が確認します。';

  @override
  String get minorAccountReviewTitle => 'アカウント審査';

  @override
  String get minorAccountReviewCheckingStatusTitle => 'アカウントの状態を確認中...';

  @override
  String get minorAccountReviewCheckingStatusBody =>
      'このアカウントの現在の審査状況を確認しています。少々お待ちください。';

  @override
  String get minorAccountReviewDefaultTitle => 'アカウント審査が必要です';

  @override
  String get minorAccountReviewDefaultBody =>
      'このアカウントが Divine を通常どおり使えるようになる前に、審査が必要です。';

  @override
  String minorAccountReviewCaseId(String caseId) {
    return 'ケース ID: $caseId';
  }

  @override
  String get minorAccountReviewCaseIdShortLabel => 'ケース ID';

  @override
  String get minorAccountReviewRestrictionsTitle => '現在制限されていること';

  @override
  String get minorAccountReviewRestrictionPosting => '投稿と公開は停止中です';

  @override
  String get minorAccountReviewRestrictionEngagement =>
      'コメント、いいね、リポスト、フォローは停止中です';

  @override
  String get minorAccountReviewRestrictionMessaging => '通常のメッセージの送信と返信は停止中です';

  @override
  String get minorAccountReviewRestrictionSupport =>
      'サポートとモデレーションメッセージは引き続き利用できます';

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
  String get minorAccountReviewOpenModerationMessage => 'モデレーションメッセージを開く';

  @override
  String get minorAccountReviewOpenReviewPage => '審査ページを開く';

  @override
  String get minorAccountReviewCheckAgain => 'もう一度確認';

  @override
  String get minorAccountReviewLogOut => 'ログアウト';

  @override
  String get minorAccountReviewNextStepTitle => '次のステップ';

  @override
  String get minorAccountReviewNextStepBody =>
      'この審査についてサポートが必要な場合は、サポートセンターまたはモデレーションメッセージを開いてください。';

  @override
  String get minorAccountReviewInProgressTitle => '審査中です';

  @override
  String get minorAccountReviewInProgressBody =>
      '今のところ必要な情報はそろっています。通常のアカウント利用を再開する前に、チームがこのケースを確認しています。';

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
  String get minorAccountReviewUnder13Title => '13歳未満のアカウント';

  @override
  String minorAccountReviewUnder13Body(String supportEmail) {
    return 'このアカウントが13歳未満の方のものである場合、保護者の方が $supportEmail にメールを送り、ケース ID を記載してください。';
  }

  @override
  String get minorAccountReviewUnder13PublicTitle => 'まだアカウントをお渡しできません';

  @override
  String get minorAccountReviewUnder13PublicBody =>
      'Divine は13歳未満の子ども向けには作られておらず、世界各国のソーシャルメディアのルールもそれを許していません。\n\nインターネットには、望むものを得るために嘘をつくよう仕向けるものがたくさんあります。私たちはそれが嫌いです。人生にとって間違った教えですし、ここであなたに教えるつもりはありません。';

  @override
  String get minorAccountReviewUnder13FamilyTitle => '代わりにご家族ができること';

  @override
  String get minorAccountReviewUnder13FamilyBody =>
      '保護者の方がアカウントを持って投稿することができ、あなたも一緒に動画に出て大丈夫です。ご家族それぞれに合ったかたちで Divine を楽しんでほしいと思っています。';

  @override
  String get minorAccountReviewUnder13ComeBackTitle => '13歳になったら';

  @override
  String get minorAccountReviewUnder13ComeBackBody =>
      'お住まいの地域のルールによっては、戻ってきて自分のアカウントを申請できるかもしれません。その際、13〜15歳の場合は保護者の同意が必要です。';

  @override
  String get minorAccountReviewUnder13HonestyTitle => '「とりあえず戻って」って言わない理由';

  @override
  String get minorAccountReviewUnder13HonestyBody =>
      'ネットの多くは、ゲートを通るためなら何とでも言えるように仕向けられてるよね。それって良くないと思うんだ。確かに、戻って本当の年齢よりも上だって言うこともできるけど、それは正直じゃないし、欲しいものを手に入れるために嘘をつくよう仕向けるつもりはないよ。';

  @override
  String get minorAccountReviewUnder13LegalBody =>
      '私たちは、若い人たちが自分自身や周りの人にとって健康的でポジティブな形で Divine を使えるよう手助けしたいと思ってるよ。それに、場所によって違う法律も守らなきゃいけないんだ。だから、もし13歳未満なら、今は自分のアカウントを持つことはできないよ。';

  @override
  String get minorAccountReviewParentSupportInstructions => '保護者向けサポート手順';

  @override
  String get minorAccountReviewErrorTitle => 'アカウント審査の状況を読み込めませんでした。';

  @override
  String get minorAccountReviewErrorBody => '少し待ってからもう一度お試しください。';

  @override
  String get minorAccountReviewTryAgain => 'もう一度試す';

  @override
  String get minorAccountReviewBackToReview => 'アカウント審査に戻る';

  @override
  String get minorAccountReviewUnder13SupportTitle => '保護者向けサポート';

  @override
  String get minorAccountReviewUnder13Heading => '保護者の方が Divine に連絡する必要があります';

  @override
  String get minorAccountReviewUnder13SupportBody =>
      '13歳未満と思われるアカウントの場合、次のステップは保護者の方からのメール連絡です。';

  @override
  String get minorAccountReviewSupportEmailLabel => 'サポートのメールアドレス';

  @override
  String get minorAccountReviewCopySupportEmail => 'サポートのメールアドレスをコピー';

  @override
  String get minorAccountReviewSupportEmailCopied => 'サポートのメールアドレスをコピーしました';

  @override
  String get minorAccountReviewCopyCaseId => 'ケース ID をコピー';

  @override
  String get minorAccountReviewCaseIdCopied => 'ケース ID をコピーしました';

  @override
  String get minorAccountReviewUnavailable => '利用できません';

  @override
  String get minorAccountReviewUnder13Instructions =>
      '保護者の方に、ケース ID を記載し、このアカウント審査の件で Divine に連絡していることを伝えてもらってください。';

  @override
  String minorAccountReviewUnder13EmailSubject(String caseId) {
    return 'ケース $caseId の13歳未満アカウント審査';
  }

  @override
  String minorAccountReviewUnder13EmailBody(String caseId) {
    return 'Divine サポートご担当者さま\n\n13歳未満の子どもの保護者です。アカウント審査ケース $caseId の件でご連絡します。\n\nよろしくお願いします。';
  }

  @override
  String get devOptionsMinorReviewSimulationTitle => '未成年アカウント審査のシミュレーション';

  @override
  String get devOptionsMinorReviewCurrentStateLabel => '現在の状態';

  @override
  String devOptionsMinorReviewStateRestricted(String state) {
    return '制限中（$state）';
  }

  @override
  String get devOptionsMinorReviewStateActive => 'アクティブ';

  @override
  String get devOptionsMinorReviewStateLoading => '読み込み中...';

  @override
  String get devOptionsMinorReviewStateError => '状態の読み込みエラー';

  @override
  String get devOptionsMinorReviewClearTitle => 'シミュレーションの上書きを解除';

  @override
  String get devOptionsMinorReviewClearSubtitle => '再びバックエンドまたは既定のアクティブ状態を使う';

  @override
  String get devOptionsMinorReviewTeenTitle => '13〜15歳の審査ケースをシミュレート';

  @override
  String get devOptionsMinorReviewTeenSubtitle => '保護者連絡フロー付きの制限アカウント';

  @override
  String get devOptionsMinorReviewUnder13Title => '13歳未満のサポートケースをシミュレート';

  @override
  String get devOptionsMinorReviewUnder13Subtitle => '保護者メールのみの案内が付く制限アカウント';

  @override
  String get devOptionsMinorReviewClearedToast => '未成年アカウント審査のシミュレーションを解除しました';

  @override
  String get devOptionsMinorReviewUnder13EnabledToast =>
      '13歳未満のサポートケースのシミュレーションを有効にしました';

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
  String get devOptionsProtectedMinorSimulationTitle => '保護対象の未成年シミュレーション';

  @override
  String get devOptionsProtectedMinorCurrentStateLabel => '現在の状態';

  @override
  String get devOptionsProtectedMinorStateProtected => '保護対象の未成年（13〜15歳）';

  @override
  String get devOptionsProtectedMinorStateNotProtected => '保護対象外';

  @override
  String get devOptionsProtectedMinorStateLoading => '読み込み中…';

  @override
  String get devOptionsProtectedMinorStateError => '状態の読み取りエラー';

  @override
  String get devOptionsProtectedMinorOverrideNone => '上書きなし（実際のアカウント状態）';

  @override
  String get devOptionsProtectedMinorOverrideProtected => '上書き: 保護対象を強制';

  @override
  String get devOptionsProtectedMinorOverrideNotProtected => '上書き: 保護対象外を強制';

  @override
  String get devOptionsProtectedMinorSimulateTitle => '保護対象の未成年をシミュレート（13〜15歳）';

  @override
  String get devOptionsProtectedMinorSimulateSubtitle =>
      '#175/#176 の保護機能を検証するため、保護対象の未成年状態を強制します';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorTitle => '成人をシミュレート';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorSubtitle =>
      '保護対象外を強制（明示的な否定で、上書きなしとは異なります）';

  @override
  String get devOptionsProtectedMinorClearTitle => '上書きを解除';

  @override
  String get devOptionsProtectedMinorClearSubtitle =>
      'Keycast による実際のアカウント状態に戻す';

  @override
  String get devOptionsProtectedMinorEnabledToast => '保護対象の未成年状態を強制しました';

  @override
  String get devOptionsProtectedMinorNonMinorToast => '保護対象の未成年状態を解除しました';

  @override
  String get devOptionsProtectedMinorClearedToast => '保護対象の未成年の上書きを解除しました';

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
  String get commentsRecordVideoButtonLabel => '動画コメントを録画';

  @override
  String get commentsOpenVideoLabel => '動画コメントを開く';

  @override
  String get commentsMuteVideoReplyLabel => '動画返信をミュート';

  @override
  String get commentsUnmuteVideoReplyLabel => '動画返信のミュートを解除';

  @override
  String get commentsOpenReplyParentLabel => '返信先の動画を開く';

  @override
  String get commentsReplyParentSectionTitle => '返信先';

  @override
  String commentsReplyParentLabel(String target) {
    return '$target への返信';
  }

  @override
  String get commentsReplyParentFallbackLabel => '動画への返信';

  @override
  String verifiedAccountChipSemanticLabel(String platform, String identity) {
    return '認証済み$platformアカウント: $identity';
  }

  @override
  String get profileEditVerifiedAccountsTitle => '認証済みアカウント';

  @override
  String get profileEditGetVerifiedCta => '認証を受ける';

  @override
  String get profileEditGetVerifiedSubtitle =>
      'ソーシャルメディアのアカウントをつないで、本物のあなただと伝えよう。';

  @override
  String profileWebsiteSemanticLabel(String url) {
    return 'ウェブサイトを開く: $url';
  }

  @override
  String get profileCouldNotOpenWebsite => 'ウェブサイトを開けませんでした';

  @override
  String get videoMetadataEditCoverTitle => 'カバーを編集';

  @override
  String get videoMetadataEditCoverCloseSemanticLabel => 'カバーの変更を破棄';

  @override
  String get videoMetadataEditCoverConfirmSemanticLabel => '選択したフレームを動画のカバーに使用';

  @override
  String get videoMetadataEditCoverStripSemanticLabel =>
      'カバーフレームを選択するために動画をシーク';

  @override
  String videoMetadataSeriesEpisodeLabel(String number, String count) {
    return '全$count話中 第$number話';
  }

  @override
  String get videoEditorSeriesAddCut => 'ここでカット';

  @override
  String get videoEditorSeriesRemoveCut => 'カットを削除';

  @override
  String videoEditorSeriesCutSemanticLabel(String first, String second) {
    return '第$first話と第$second話の間のカット';
  }

  @override
  String get videoRecorderSixtySecondsMode => '60秒シリーズ';

  @override
  String get videoRecorderSixtySecondsTitle => '1分を数話に分けて';

  @override
  String get videoRecorderSixtySecondsSubtitle =>
      'Divineの動画は最長6.3秒なので、1分の動画は数話に分けられ、シリーズとして順番に投稿されます。別の位置で分けたい場合は、エディターでカットを動かしたり追加したりできます。';

  @override
  String get videoMetadataTagsPickerSearchHint => 'タグを検索または追加';

  @override
  String get videoMetadataTagsPickerEmptyHint => 'タグを追加して動画を見つけてもらおう';

  @override
  String get videoMetadataTagsPickerNoResults => '一致するタグがありません';

  @override
  String videoMetadataTagsPickerTagTooLong(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'ハッシュタグは$max文字までです。',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitReached(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'ハッシュタグは$max個まで追加できます。',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitRemoveCount(int max, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'ハッシュタグは$max個まで追加できます。',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '追加するには、$count個削除してください。',
    );
    return '$_temp0$_temp1';
  }

  @override
  String videoMetadataTagsPickerCharacterCount(int count, int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: '$max文字中$count文字',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerAddTag(String tag) {
    return '「#$tag」を追加';
  }

  @override
  String videoMetadataTagsPickerStickerTag(String tag) {
    return '$tag（動画内のステッカーから）';
  }

  @override
  String get authUnder16Prefix => 'まだ16歳じゃない? 大丈夫だよ。 ';

  @override
  String get authAgeRequirementNotice =>
      'Divine accounts are for people 16 and older.';

  @override
  String get authUnder16FamilyCta => 'Here\'s how families can use Divine.';

  @override
  String get minorAccountReviewUnder13WhyTitle => 'その理由';

  @override
  String get generalSettingsHoldToRecord => '長押しで録画';

  @override
  String get generalSettingsHoldToRecordSubtitle => '長押しすると録画が始まり、離すと止まります';

  @override
  String get settingsBackUpRecordings => '録画をギャラリーにバックアップ';

  @override
  String get settingsBackUpRecordingsSubtitle =>
      '新しい録画のコピーをギャラリーに保存します。他のアプリやクラウドの写真バックアップからも見えます。';

  @override
  String get settingsMirrorFrontCamera => '前面カメラのミラー反転';

  @override
  String get settingsMirrorFrontCameraSubtitle =>
      '前面カメラのクリップをプレビューと同じ向きで保存します。映っている文字は左右反転します。';

  @override
  String uploadPublishedCountMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count本の動画をプロフィールに公開したよ',
      one: '動画をプロフィールに公開したよ',
    );
    return '$_temp0';
  }

  @override
  String get dmMessageSendLabel => 'メッセージを送信';

  @override
  String get emojiPickerSearchHint => '検索';

  @override
  String get emojiCategoryRecent => '最近使った絵文字';

  @override
  String get emojiCategorySmileys => 'スマイリーと人々';

  @override
  String get emojiCategoryAnimals => '動物と自然';

  @override
  String get emojiCategoryFood => '食べ物と飲み物';

  @override
  String get emojiCategoryActivities => 'アクティビティ';

  @override
  String get emojiCategoryTravel => '旅行と場所';

  @override
  String get emojiCategoryObjects => '物';

  @override
  String get emojiCategorySymbols => '記号';

  @override
  String get emojiCategoryFlags => '旗';

  @override
  String get videoEditorMarkerLabel => 'マーカー';

  @override
  String get videoEditorAddTimelineMarkerSemanticLabel => 'タイムラインマーカーを追加';

  @override
  String get videoEditorRemoveTimelineMarkerSemanticLabel => 'タイムラインマーカーを削除';

  @override
  String get videoEditorRemoveTimelineMarkerAtPlayheadSemanticLabel =>
      '再生ヘッド位置のマーカーを削除';

  @override
  String get videoEditorDeleteTimelineMarkerTitle => 'マーカーを削除しますか？';

  @override
  String get videoEditorDeleteTimelineMarkerSubtitle =>
      'タイムラインからマーカーを削除します。編集内容はそのまま残ります。';

  @override
  String get videoEditorVolumeLongPressHint => 'すべてのトラックをミュートまたはミュート解除';

  @override
  String get videoEditorSplitFailed => '分割に失敗しました。もう一度お試しください。';

  @override
  String get videoEditEditSubtitles => '字幕を編集';

  @override
  String get subtitleEditorTitle => '字幕を編集';

  @override
  String get subtitleEditorSave => '保存';

  @override
  String get subtitleEditorProcessing => '字幕はまだ生成中だよ。少し待ってからもう一回見てね。';

  @override
  String get subtitleEditorNoSpeech => 'この動画からは話し声が見つからなかったよ。字幕にするものがないみたい。';

  @override
  String get subtitleEditorWriteOwn => '自分で書く';

  @override
  String get subtitleEditorWriteOwnReplaces =>
      'この動画にはすでに字幕があります。新しく書いて保存すると、前の字幕は置き換えられます。';

  @override
  String get subtitleEditorAddCue => '行を追加';

  @override
  String get subtitleEditorRemoveCue => 'この行を削除';

  @override
  String get subtitleEditorPreviewUnavailable => 'いま動画を再生できないけど、字幕はこのまま直せるよ。';

  @override
  String get subtitleEditorPlayPreview => '動画を再生';

  @override
  String get subtitleEditorPausePreview => '動画を一時停止';

  @override
  String get subtitleEditorInvalidHint => 'どの行にもテキストと、開始より後の終了時間が必要だよ。';

  @override
  String get subtitleEditorLoadError => '字幕を読み込めなかったよ。もう一回試してね。';

  @override
  String get subtitleEditorSaveSuccess => '字幕を更新したよ';

  @override
  String get subtitleEditorSaveError => '字幕を保存できなかったよ。もう一回試してね。';

  @override
  String get subtitleEditorRetry => '再試行';

  @override
  String get subtitleEditorCueHint => 'キャプションのテキスト';

  @override
  String get imageCropEditorRotateLabel => '回転';

  @override
  String get imageCropEditorFlipLabel => '反転';

  @override
  String get imageCropEditorResetLabel => 'リセット';

  @override
  String get imageCropEditorCloseSemanticLabel => '切り抜きをキャンセル';

  @override
  String get imageCropEditorDoneSemanticLabel => '切り抜きを適用';

  @override
  String get imageCropEditorProcessing => '切り抜きを適用中…';

  @override
  String get backgroundUploadNotificationTitle => '動画をアップロード中';

  @override
  String get monetizationSettingsTitle => 'クリエイター支援';

  @override
  String get monetizationSettingsSubtitle => '投げ銭とサブスクのリンクを追加';

  @override
  String get monetizationSettingsIntroTitle => '外部リンクのみ';

  @override
  String get monetizationSettingsIntroBody =>
      '自分で管理するリンク先を追加してください。Divine が支払いを扱うことはなく、これらのリンクでアプリ内のコンテンツが解放されることもありません。';

  @override
  String monetizationSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'プロフィールに有効なリンクが $count 件',
    );
    return '$_temp0';
  }

  @override
  String get monetizationSettingsTipSection => '投げ銭を送る';

  @override
  String get monetizationSettingsSubscriptionSection => '登録・支援';

  @override
  String get monetizationSettingsSave => '支援リンクを保存';

  @override
  String get monetizationSettingsSaving => '保存中...';

  @override
  String get monetizationSettingsSaved => '支援リンクを更新しました';

  @override
  String get monetizationSettingsSaveFailed =>
      '支援リンクを保存できませんでした。接続を確認してもう一度お試しください。';

  @override
  String get monetizationSettingsErrorEmpty => 'ハンドルまたは URL を追加してください。';

  @override
  String get monetizationSettingsErrorInvalid => 'このリンクは正しくないようです。';

  @override
  String get monetizationSettingsErrorWrongProvider => 'このサービス用のリンクを使ってください。';

  @override
  String get monetizationSettingsHintCashApp => '\$cashtag または cash.app のリンク';

  @override
  String get monetizationSettingsHintPayPal => 'PayPal.me のハンドルまたはリンク';

  @override
  String get monetizationSettingsHintVenmo => 'Venmo のハンドルまたはリンク';

  @override
  String get monetizationSettingsHintPatreon => 'Patreon のハンドルまたはリンク';

  @override
  String get monetizationSettingsHintSubstack => 'Substack のドメインまたはリンク';

  @override
  String get monetizationSettingsHintMedium => 'Medium のハンドルまたはリンク';

  @override
  String get monetizationSettingsHintOpenCollective =>
      'Open Collective のスラッグまたはリンク';

  @override
  String get profileSupportSheetTitle => 'このクリエイターを支援';

  @override
  String get profileSupportSheetBody =>
      'これらのリンクは Divine の外で開きます。ここからアプリ内のコンテンツが解放されることはありません。';

  @override
  String get profileSupportTipSection => '投げ銭を送る';

  @override
  String get profileSupportSubscriptionSection => '登録・支援';

  @override
  String get profileSupportButtonLabel => '支援する';

  @override
  String get monetizationTipsSettingsTitle => '投げ銭';

  @override
  String get monetizationTipsSettingsSubtitle => '任意の投げ銭リンクを追加';

  @override
  String get monetizationTipsSettingsIntroTitle => '任意の投げ銭のみ';

  @override
  String get monetizationTipsSettingsIntroBody =>
      '投げ銭はユーザー同士の任意の贈り物です。Divine 内でコンテンツ、サブスク、機能、ランキング、表示、アクセスが解放されることはありません。';

  @override
  String monetizationTipsSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'プロフィールに有効な投げ銭リンクが $count 件',
    );
    return '$_temp0';
  }

  @override
  String get monetizationTipsSettingsSave => '投げ銭リンクを保存';

  @override
  String get monetizationTipsSettingsSaved => '投げ銭リンクを更新しました';

  @override
  String get profileTipButtonLabel => '投げ銭';

  @override
  String get profileTipSheetTitle => 'このクリエイターに投げ銭';

  @override
  String get profileTipSheetBody =>
      '投げ銭リンクは Divine の外で開きます。任意であり、Divine 内でコンテンツ、サブスク、機能、アクセスが解放されることはありません。';

  @override
  String get settingsStorageTitle => 'ストレージ';

  @override
  String get settingsStorageUsedByDivine => 'Divineの使用量';

  @override
  String get settingsStorageCacheLegend => 'キャッシュ';

  @override
  String get settingsStorageOtherLegend => '他のアプリとシステム';

  @override
  String get settingsStorageFreeLegend => '空き容量';

  @override
  String get settingsStorageFreeUpSpace => '空き容量を増やす';

  @override
  String settingsStorageFreeUpButton(String size) {
    return '$sizeを解放';
  }

  @override
  String get settingsStorageFreeUpHint => 'クリップと下書きは残ります。';

  @override
  String settingsStorageFreeUpConfirmTitle(String size) {
    return '$sizeを解放しますか？';
  }

  @override
  String get settingsStorageFreeUpConfirmMessage =>
      'キャッシュされた動画、サムネイル、どのクリップや下書きにも使われていないファイルを削除します。クリップと下書きは残ります。';

  @override
  String get settingsStorageFreeUpConfirmAction => '解放';

  @override
  String settingsStorageFreedUp(String size) {
    return '$sizeを解放しました';
  }

  @override
  String get settingsStorageVideoCacheTitle => '動画キャッシュ';

  @override
  String get settingsStorageVideoCacheDescription =>
      '視聴した動画はしばらく保存され、次回すぐに再生できます。';

  @override
  String settingsStorageVideoCacheAutomatic(String size) {
    return '自動（最大$size）';
  }

  @override
  String settingsStorageVideoCacheFixed(String size) {
    return '最大$size';
  }

  @override
  String get settingsStorageFixProblemsTitle => '問題を解決';

  @override
  String get settingsStorageFixProblemsSubtitle => 'クリップの確認やアプリデータのリセット';

  @override
  String settingsStorageBrokenClipsTitle(int count) {
    return '$count本のクリップを再生できません';
  }

  @override
  String get settingsStorageBrokenClipsSubtitle => '動画ファイルがありません。タップして削除します。';

  @override
  String settingsStorageTrashTitle(int count) {
    return '削除済みのクリップ$count件';
  }

  @override
  String settingsStorageTrashSubtitle(String size) {
    return 'まだ$sizeを使用しています。タップしてゴミ箱を空にします。';
  }

  @override
  String get settingsStorageTrashOtherAccounts =>
      'このデバイスにあるほかのアカウントのクリップも含まれます。';

  @override
  String settingsStorageUnclaimedRecordingsTitle(int count) {
    return 'ライブラリにない録画が$count件あります';
  }

  @override
  String settingsStorageUnclaimedRecordingsSubtitle(String size) {
    return '$size 使用中。タップして削除します。';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmTitle(int count) {
    return '$count件の録画を削除しますか？';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmMessage(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'これらの録画はどのクリップや下書きにも使われていませんが、あなたの動画です。削除すると$sizeの空きができます。元に戻すことはできません。',
      one:
          'この録画はどのクリップや下書きにも使われていませんが、あなたの動画です。削除すると$sizeの空きができます。元に戻すことはできません。',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageRecordingsRemoved => '録画を削除しました';

  @override
  String get settingsStorageChecking => '確認中…';

  @override
  String get settingsStorageMeasuring => '計算中…';

  @override
  String get settingsStorageContentSectionTitle => 'クリップと下書き';

  @override
  String get settingsStorageLibraryDescription => '動画ファイルが見つからない壊れたクリップを確認します。';

  @override
  String get settingsStorageScanButton => 'ライブラリを確認';

  @override
  String get settingsStorageLibraryHealthy => '壊れたクリップは見つかりませんでした';

  @override
  String get settingsStorageBrokenClipsRemoved => '壊れたクリップを削除しました';

  @override
  String get settingsStorageError => '問題が発生しました';

  @override
  String get settingsStorageMaxVideoCacheLabel => '最大動画キャッシュ';

  @override
  String get settingsStorageAutoCacheTitle => 'サイズを自動調整';

  @override
  String get settingsStorageAutoCacheSubtitle =>
      'スマホの空き容量が減ると小さくなり、空き容量の確保を助けます。';

  @override
  String settingsStorageAutoCacheUsing(String size) {
    return '動画に最大 $size を使用中';
  }

  @override
  String get settingsStorageAutoCacheLowSpace => 'スマホの空き容量が少ないため、通常より小さくなっています';

  @override
  String settingsStorageApproxVideos(int count) {
    return '≈ $count 本の動画';
  }

  @override
  String get settingsStorageRemoveBrokenConfirmTitle => '壊れたクリップを削除しますか？';

  @override
  String get settingsStorageRepairDescription =>
      'アプリが落ちたり動きがおかしいときは、ローカルデータをリセットすると直ることが多いよ。クリップと下書きはそのまま残る。';

  @override
  String get settingsStorageRepairButton => 'アプリデータをリセット';

  @override
  String get settingsStorageRepairConfirmTitle => 'アプリデータをリセットする?';

  @override
  String get settingsStorageRepairConfirmMessage =>
      'キャッシュ済みのフィードデータと一時ファイルを消すよ。クリップ、下書き、設定、ログインは残るけど、あとでアプリを再起動してね。';

  @override
  String settingsStorageRepairFootprint(String size) {
    return '$size を削除するよ';
  }

  @override
  String get settingsStorageRepairConfirmAction => 'リセット';

  @override
  String get settingsStorageRepairInProgress => 'リセット中…';

  @override
  String get settingsStorageRepairSuccess => '完了 — 仕上げにアプリを再起動してね。';

  @override
  String get settingsStorageRepairFailure => '全部はリセットできなかった。再起動してからもう一度試してね。';

  @override
  String get nostrSettingsSignatureVerification => '署名の検証';

  @override
  String get nostrSettingsSignatureVerificationIntro =>
      'Divine がリレーイベントの署名をチェックするタイミングを選択します。イベント ID は常に先に検証されます。';

  @override
  String get nostrSettingsSignatureVerificationAll => 'すべてのリレー';

  @override
  String get nostrSettingsSignatureVerificationAllSubtitle =>
      '最も安全です。すべてのリレーイベント署名を検証します。';

  @override
  String get nostrSettingsSignatureVerificationUntrusted => '信頼されていないリレー';

  @override
  String get nostrSettingsSignatureVerificationUntrustedSubtitle =>
      '設定済みのプールにあるリレーのチェックをスキップします。';

  @override
  String get nostrSettingsSignatureVerificationNonDivine => 'Divine 以外のリレー';

  @override
  String get nostrSettingsSignatureVerificationNonDivineSubtitle =>
      'Divine リレーを信頼し、それ以外を検証します。';

  @override
  String get settingsCrosspostingTitle => 'クロス投稿';

  @override
  String get settingsCrosspostingSubtitle => '動画を他のプラットフォームにシェア';

  @override
  String get crosspostingSignInRequired => 'クロス投稿を管理するには Divine でログインしてね';

  @override
  String get crosspostingLoadFailed => 'クロス投稿の設定を読み込めなかったよ';

  @override
  String get crosspostingNoPlatforms => '今は使えるクロス投稿プラットフォームがないよ';

  @override
  String get crosspostingRetry => 'もう一回';

  @override
  String get crosspostingNotConnected => '未接続';

  @override
  String get crosspostingConnected => '接続済み';

  @override
  String get crosspostingNeedsReconnect => '再接続が必要';

  @override
  String get crosspostingConnect => '接続';

  @override
  String get crosspostingReconnect => '再接続';

  @override
  String get crosspostingDisconnect => '接続を解除';

  @override
  String get crosspostingModeOff => 'オフ';

  @override
  String get crosspostingModeManual => '手動';

  @override
  String get crosspostingModeManualSubtitle => '動画ごとに選べるよ';

  @override
  String get crosspostingModeAutomatic => '自動';

  @override
  String get crosspostingModeAutomaticSubtitle =>
      'これからの動画は自動で投稿されるよ — オンにしたあとに公開した動画だけね';

  @override
  String get crosspostingNotConnectedError => '投稿方法を変えるには、まずこのプラットフォームを接続してね。';

  @override
  String get crosspostingGenericError => '何かがうまくいかなかったよ。もう一回試してね。';

  @override
  String get crosspostingCallbackTimeoutError =>
      'ログインページから返事がなかったよ。あっちで接続を終えていたら、更新してみて — もう連携できてるかも。';

  @override
  String crosspostingConnectionSuccess(String platform) {
    return '$platform に接続したよ';
  }

  @override
  String crosspostingConnectionFailed(String platform) {
    return '$platform に接続できなかったよ';
  }

  @override
  String crosspostingConnectionDenied(String platform) {
    return '$platform で接続がキャンセルされたよ';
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
  String get supporterStickerPacks => 'サポーターになると、動画やチャットで使えるステッカーパックが増えます。';

  @override
  String get supporterJoinLabel => 'サポーターになる';

  @override
  String supporterLightboxHeadline(String name, String badge) {
    return '$nameさんは$badgeです';
  }

  @override
  String get supporterLightboxBadge => 'Divine サポーター';

  @override
  String get supporterLightboxBody =>
      'もっとオープンでクリエイティブなインターネットのために、独立したアプリを応援しています。';

  @override
  String get supporterLightboxBenefitIndependent => 'Divine の独立を支えます';

  @override
  String get supporterLightboxBenefitFeatures => 'ワクワクする新機能を後押しします';

  @override
  String get supporterLightboxBenefitCommunity => 'よりクリエイティブなコミュニティを育てます';

  @override
  String get supporterLightboxMaybeLater => 'あとで';

  @override
  String get supporterPublicRecognition => 'Show my Supporter badge publicly';

  @override
  String get supporterPublicRecognitionBody =>
      'Let others see that you support Divine. This is optional and is not a verification badge.';

  @override
  String get supporterTitle => 'Divine サポーター';

  @override
  String get supporterTileSubtitle => '任意のサブスクで Divine を応援。';

  @override
  String get supporterHeroTitle => 'Divine を走らせ続けよう';

  @override
  String get supporterActiveBadge => 'あなたは Divine サポーターだよ。続けてくれてありがとう。';

  @override
  String get supporterPreparingCheckout => '購入手続きを準備しています…';

  @override
  String get supporterPurchasePending => '購入は承認待ちだよ。';

  @override
  String get supporterPurchaseConfirming => 'サポートを確認中…';

  @override
  String get supporterStoreChecking => 'ストアを確認中…';

  @override
  String get supporterUnavailable => '今はここでサポーターサブスクは利用できないよ。';

  @override
  String get supporterStoreNotInThisBuild =>
      'このバージョンのDivineでは、メンバーシップはGoogle PlayかApp Store経由だよ。Divineを応援するほかの方法も準備中。';

  @override
  String get supporterPricePerMonth => '月額';

  @override
  String get supporterPricePerYear => '年額';

  @override
  String supporterSavePercent(String percent) {
    return '$percentお得';
  }

  @override
  String get supporterRestorePurchases => '購入を復元';

  @override
  String get supporterTermsOfUse => '利用規約';

  @override
  String get supporterAutoRenewNoticeAppStore =>
      'プランは解約するまで表示価格で自動更新されます。App Store のサブスクリプション設定から、次回更新の24時間前までにいつでも解約できます。';

  @override
  String get supporterAutoRenewNoticeGooglePlay =>
      'プランは解約するまで表示価格で自動更新されます。Google Play のサブスクリプション設定から、次回更新の24時間前までにいつでも解約できます。';

  @override
  String get supporterConfirmationUpgradeNoticeAppStore =>
      'Divine Confirmationはサポータープランに含まれています。二重に請求されないよう、サポーターになったらApp Storeの設定で、別途契約したDivine Confirmationのサブスクリプションを解約してください。';

  @override
  String get supporterConfirmationUpgradeNoticeGooglePlay =>
      'Divine Confirmationはサポータープランに含まれています。二重に請求されないよう、サポーターになったらGoogle Playの設定で、別途契約したDivine Confirmationのサブスクリプションを解約してください。';

  @override
  String get supporterDismissError => 'エラーを閉じる';

  @override
  String get supporterErrorStoreUnavailable => 'このデバイスではストアを利用できないよ。';

  @override
  String get supporterErrorPurchaseFailed => '購入が完了しなかったよ。課金はされていないよ。';

  @override
  String get supporterErrorOfferChanged =>
      '支払いの前に価格か特典が変わったよ。課金はされていないよ。プランを確認して、もう一回試してみて。';

  @override
  String get supporterErrorPurchasePending => '購入は承認待ちだよ。';

  @override
  String get supporterErrorRestoreFailed => '復元できるサポーターサブスクが見つからなかったよ。';

  @override
  String get supporterErrorOwnershipConflict => 'この購入は別の Divine アカウントに紐付いているよ。';

  @override
  String get supporterErrorVerificationUnavailable =>
      '今は Divine でサポーター状態を確認できないよ。';

  @override
  String get supporterErrorUnknown => '問題が発生したよ。もう一回試してみて。';

  @override
  String get profileNotifyBellOff => '新しい動画を通知する';

  @override
  String get profileNotifyBellOn => '新しい動画の通知を停止';

  @override
  String get profileNotifyUpdateFailed => '保存できませんでした。もう一度試しますか？';

  @override
  String get savedSoundYourLabel => 'あなたのラベル';

  @override
  String get savedSoundAddHashtags => 'ハッシュタグを追加';

  @override
  String get savedSoundDeviceOnly => 'この端末に保存済み';

  @override
  String get savedSoundDetailsRetry => 'この内容を保存できませんでした。タップして再試行。';

  @override
  String get savedSoundFallbackTitle => '保存したサウンド';

  @override
  String get savedSoundPreviewAction => 'サウンドを試聴';

  @override
  String get savedSoundEditAction => 'サウンドの詳細を編集';

  @override
  String get savedSoundRemoveAction => '保存したサウンドを削除';

  @override
  String get savedSoundOpenAction => 'サウンドを開く';

  @override
  String get savedSoundReuseUnavailable => '新しい動画では使えなくなりました';

  @override
  String get savedSoundClearHashtagFilter => 'ハッシュタグの絞り込みを解除';

  @override
  String get soundAllowRemix => '他の人がこのサウンドをリミックスするのを許可';

  @override
  String get soundReuseUnavailable => 'このサウンドは今はリミックスできません。';

  @override
  String get soundPublicCredit => '公開サウンドクレジット';

  @override
  String get soundCreditRequired => '投稿する前に公開サウンドクレジットを追加してください。';

  @override
  String get soundSharedAs => '共有名';

  @override
  String get soundOwnWork => 'このサウンドは自分が作りました';

  @override
  String soundCreatorBy(String creator) {
    return '作成者: $creator';
  }

  @override
  String soundSharedBy(String publisher) {
    return '$publisher が共有';
  }

  @override
  String get soundRemixingAllowed => 'リミックス可';

  @override
  String get soundCreditOnly => 'クレジットのみ';

  @override
  String get soundCreditTitleLabel => 'サウンドのタイトル';

  @override
  String get soundCreditCreatorLabel => '作成者';

  @override
  String get soundCreditSourceUrlLabel => 'ソース URL';

  @override
  String get soundCreditPublicHashtagsLabel => '公開ハッシュタグ';

  @override
  String get videoMetadataTagsPickerCancelSemanticLabel => 'タグの選択をキャンセル';

  @override
  String get videoMetadataTagsPickerConfirmSemanticLabel => '選択したタグを適用';

  @override
  String get userPickerCancelSemanticLabel => 'ユーザー選択をキャンセル';

  @override
  String get userPickerConfirmSemanticLabel => '選択したユーザーを確定';

  @override
  String get userPickerClearSelectionSemanticLabel => 'ユーザー選択をクリア';

  @override
  String get videoMetadataContentWarningsPickerCancelSemanticLabel =>
      'コンテンツ警告の選択をキャンセル';

  @override
  String get videoMetadataContentWarningsPickerConfirmSemanticLabel =>
      '選択したコンテンツ警告を適用';

  @override
  String get videoEditorCloseEditorSemanticLabel => '動画エディターを閉じる';

  @override
  String get videoEditorContinueToPostDetailsSemanticLabel => '投稿の詳細に進む';

  @override
  String get videoEditorWatermarkLabel => 'ウォーターマーク';

  @override
  String videoEditorDiscardToolChangesSemanticLabel(String tool) {
    return '$toolでの変更を破棄';
  }

  @override
  String videoEditorApplyToolChangesSemanticLabel(String tool) {
    return '$toolでの変更を適用';
  }

  @override
  String get videoEditorRemoveAudioSemanticLabel => '音声を削除';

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
  String get verifyTitle => '認証済みアカウント';

  @override
  String get verifySignedOutMessage => 'アカウントを連携するにはログインしてね。';

  @override
  String get verifyIntro => 'すでに持っているアカウントを連携すれば、本人だとひと目でわかるよ。';

  @override
  String get verifyLoadFailed => '連携を読み込めなかった。';

  @override
  String get verifyRetry => 'もう一度試す';

  @override
  String get verifyLinkedSectionTitle => '連携済み';

  @override
  String get verifyVerifierUnreachable => '認証サービスにつながらなかったから、すべて未確認と表示されてる。';

  @override
  String get verifyAddSectionTitle => 'アカウントを追加';

  @override
  String get verifyAllPlatformsLinked => '対応しているものは全部連携済みだよ。';

  @override
  String get verifyStatusVerified => '認証済み';

  @override
  String get verifyStatusUnverified => '未認証';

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
      'プロフィールに確認済みのチェックマークがつき、連携済みのアカウントを表示できます。各アカウントにログインして連携できます。';

  @override
  String get verifyConfirmationIncludedTitle => 'プランに含まれる機能';

  @override
  String get verifyConfirmationIncludedCheckmark => 'プロフィールの確認済みチェックマーク';

  @override
  String get verifyConfirmationIncludedSignIn => 'ログインによるアカウント連携';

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
  String get verifyGetConfirmation => 'Divine Confirmationに申し込む';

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
    return '$platform のアカウント $identity の連携を解除';
  }

  @override
  String get verifySignInAgain => 'Sign in again';

  @override
  String verifySignInAgainSemanticLabel(String platform, String identity) {
    return 'Sign in again to $platform account $identity';
  }

  @override
  String verifyUnlinkConfirmTitle(String platform) {
    return '$platform の連携を解除する?';
  }

  @override
  String verifyUnlinkConfirmSubtitle(String identity) {
    return '$identity はプロフィールに表示されなくなるよ。あとでまた連携できるけど、もう一度ログインするか、新しい証明を投稿する必要があるよ。';
  }

  @override
  String get verifyUnlinkConfirmCta => '連携を解除';

  @override
  String verifyLinkSemanticLabel(String platform) {
    return '$platform のアカウントを連携';
  }

  @override
  String verifyLinkNeedsConfirmationSemanticLabel(String platform) {
    return 'Link your $platform account. Signing in needs Divine Confirmation';
  }

  @override
  String get verifyOneTapBadge => 'ワンタップ';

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
    return '$platform にログインすれば、あとはこっちでやるよ。投稿は一切されない。';
  }

  @override
  String verifyConnectOauthCta(String platform) {
    return '$platform で続ける';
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
  String get verifyConnectProofTitle => 'または証明を投稿';

  @override
  String get verifyConnectProofExplainer =>
      '自分の npub をそのアカウントで投稿して、その投稿のリンクを貼ってね。';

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
  String get verifyNpubLabel => 'あなたの npub';

  @override
  String get verifyCopyNpubSemanticLabel => 'npub をコピー';

  @override
  String get verifyNpubCopied => 'npub をコピーしたよ';

  @override
  String get verifyIdentityLabel => 'アカウント名';

  @override
  String get verifyProofLabel => '投稿のリンク';

  @override
  String get verifyConnectProofCta => '確認して連携';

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
  String get verifyErrorVerifierUnreachable => '認証サービスにつながらなかった。少ししてからもう一度。';

  @override
  String get verifyErrorOauthFailed => 'うまくいかなかった。もう一度試してみて。';

  @override
  String get verifyErrorSignInNotConfirmed =>
      'That sign-in couldn\'t be confirmed. Sign in again.';

  @override
  String get verifyErrorNotSigned =>
      'Signing didn\'t go through, so nothing was linked. Try again.';

  @override
  String get verifyErrorHandleRequired => '先にハンドルを入力してね。';

  @override
  String get verifyErrorPublishFailed => '認証はできたけど、どのリレーも更新を受け取らなかった。もう一度試して。';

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
      'ワンタップのログインはこれにはまだ用意されてない。下の証明投稿を使ってね。';

  @override
  String get verifyConnectProofExplainerGithub =>
      '最初のファイルに npub を入れた公開 gist を作って、その gist のリンクを貼ってね。';

  @override
  String get verifyConnectProofExplainerDiscord =>
      'うちのボットが読める Discord チャンネルに npub を投稿して、そのメッセージのリンクを貼ってね。サーバー招待では証明にならないよ。';

  @override
  String get verifyConnectProofExplainerTwitter =>
      'そのアカウントから npub をツイートして、そのツイートのリンクを貼ってね。';

  @override
  String get verifyConnectProofExplainerMastodon =>
      'そのアカウントから npub を投稿して、リンクを貼ってね。アカウント名にはインスタンスが必要だよ — example ではなく mastodon.social/@example。';

  @override
  String get verifyConnectProofExplainerTelegram =>
      '連携されるのはチャンネルで、Telegram アカウントじゃないよ。まず公開リンクが必要（Telegram は新規チャンネルを非公開で作る）。そこに npub を投稿して、メッセージのリンクを貼ってね。';

  @override
  String get verifyConnectProofExplainerBluesky =>
      '上でログインした？ならこれ以上は不要。していないなら npub を投稿して、その投稿のリンクを貼ってね。';

  @override
  String get verifyConnectProofExplainerTiktok =>
      '動画のキャプションに npub を入れて、その動画のリンクを貼ってね。';

  @override
  String get verifyConnectProofExplainerYoutube =>
      '動画の説明欄に npub を入れて、その動画のリンクを貼ってね。';

  @override
  String verifyLinkedConfirmation(String platform) {
    return '$platform を連携したよ。';
  }

  @override
  String get verifyErrorTelegramNotPublic =>
      'それは非公開チャンネルか招待リンクだよ。チャンネルに公開リンクを設定してから、メッセージのリンクを貼ってね。';

  @override
  String get verifyErrorRemoveFailed => '連携を解除できなかった。もう一度試してね。';

  @override
  String get verifyErrorLinksUnreadable =>
      'いまの連携を読み取れなかったから、何も変更していないよ。接続を確認してもう一度試してね。';

  @override
  String get verifyChannelLabel => 'チャンネル名';

  @override
  String get verifyHowItWorksTitle => 'これはどういう仕組み？';

  @override
  String get verifyHowItWorksIntro => 'ふたつのアカウントの握手だと思ってね：';

  @override
  String get verifyHowItWorksYourSide =>
      'きみの Divine プロフィールが「Twitter の @example は私です」と言う。';

  @override
  String get verifyHowItWorksOtherSide =>
      'きみの Twitter アカウントが「はい、その Divine プロフィールは私のものです」と認める。';

  @override
  String get verifyHowItWorksBothSides =>
      '両方をこちらで照合するよ。一致すれば認証完了。偽装はできない — 名前や写真は真似できても、きみの本物のアカウントから投稿はできないからね。';

  @override
  String get verifyHowItWorksOwnership =>
      'リンクはきみ自身の Nostr アイデンティティ上にあるから、ここからいつでも外せるよ。';

  @override
  String get generalSettingsSectionIdentity => 'アイデンティティ';

  @override
  String get libraryFilterAll => 'すべて';

  @override
  String get libraryFilterArchive => 'アーカイブ';

  @override
  String get libraryFilterDeleted => '削除済み';

  @override
  String get libraryCategoryNewChipLabel => '新規';

  @override
  String get libraryCategoryCreateSemanticLabel => 'カテゴリを作成';

  @override
  String get libraryCategoryCreateTitle => '新しいカテゴリ';

  @override
  String get libraryCategoryCreateAction => '作成';

  @override
  String get libraryCategoryRenameTitle => 'カテゴリ名を変更';

  @override
  String get libraryCategoryRenameAction => '名前を変更';

  @override
  String get libraryCategoryDeleteAction => 'カテゴリを削除';

  @override
  String get libraryCategoryNameLabel => 'カテゴリ名';

  @override
  String libraryCategoryDeleteConfirmTitle(String name) {
    return '「$name」を削除しますか？';
  }

  @override
  String get libraryCategoryDeleteConfirmMessage =>
      'クリップはそのまま残ります。「すべて」に戻るだけです。';

  @override
  String get libraryCategoryManageSemanticLabel => 'このカテゴリの名前を変更または削除';

  @override
  String get libraryCategoryMoveTitle => '移動先';

  @override
  String get libraryCategoryMoveNone => 'カテゴリなし';

  @override
  String get libraryCategoryMoveNewCategory => '新しいカテゴリ';

  @override
  String get libraryArchiveAction => 'アーカイブ';

  @override
  String get libraryUnarchiveAction => 'アーカイブ解除';

  @override
  String libraryArchiveKeepCategoryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'これらのカテゴリに残しますか？',
      one: 'このカテゴリに残しますか？',
    );
    return '$_temp0';
  }

  @override
  String libraryArchiveKeepCategoryAction(String name) {
    return '$nameに残す';
  }

  @override
  String get libraryArchiveKeepCategoryActionMixed => 'カテゴリに残す';

  @override
  String libraryArchiveRemoveCategoryAction(String name) {
    return '$nameから外す';
  }

  @override
  String get libraryArchiveRemoveCategoryActionMixed => 'カテゴリから外す';

  @override
  String get libraryMoveSelectedClipsTooltip => '選択したクリップを移動';

  @override
  String get libraryCategoryEmptyTitle => 'ここにはまだ何もありません';

  @override
  String get libraryCategoryEmptySubtitle => 'クリップをいくつか選んで、このカテゴリに移動しましょう。';

  @override
  String get libraryArchiveEmptyTitle => 'アーカイブはまだありません';

  @override
  String get libraryArchiveEmptySubtitle =>
      'アーカイブしたクリップは、メインのライブラリから離れてここで待機します。';

  @override
  String libraryClipsMovedToCategory(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件のクリップを$nameに移動しました',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsRemovedFromCategory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件のクリップをカテゴリから外しました',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件のクリップをアーカイブしました',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsUnarchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件のクリップをライブラリに戻しました',
    );
    return '$_temp0';
  }

  @override
  String get accountSettingsChangeEmail => 'メールアドレスを変更';

  @override
  String get accountSettingsChangeEmailSubtitle => 'アカウントを別のアドレスに移す';

  @override
  String get accountSettingsChangePassword => 'パスワードを変更';

  @override
  String get accountSettingsChangePasswordSubtitle => 'ログイン用の新しいパスワードを決める';

  @override
  String get accountCredentialsNeedsSignIn =>
      'セッションが切れました。もう一度ログインしてから変更してください。';

  @override
  String get accountCredentialsPasswordNotSet =>
      'Google または Apple でサインインしているため、まだパスワードがありません。パスワードを設定するためのリンクをメールでお送りできます。';

  @override
  String get accountCredentialsPasswordSetupSend => 'リンクをメールで送信';

  @override
  String get accountCredentialsPasswordSetupSent =>
      'パスワードを設定するためのリンクをメールでご確認ください。';

  @override
  String get accountCredentialsRateLimited => '試行が多すぎます。数分待ってからどうぞ。';

  @override
  String get accountCredentialsNetwork =>
      'Divine に接続できませんでした。通信環境を確認してもう一度お試しください。';

  @override
  String get accountCredentialsUnknown => 'うまくいきませんでした。もう一度お試しください。';

  @override
  String get changePasswordSubtitle => '現在のパスワードを入力して、新しいパスワードを決めてください。';

  @override
  String get changePasswordCurrentLabel => '現在のパスワード';

  @override
  String get changePasswordWrongCurrent => '現在のパスワードと違います。';

  @override
  String get changePasswordSuccess => 'パスワードを変更しました。';

  @override
  String get changeEmailSubtitle =>
      '新しいメールアドレスにリンクを送ります。アカウントにすでにメールアドレスが登録されている場合は、そのアドレスにもリンクを送ります。';

  @override
  String changeEmailCurrentAddress(String email) {
    return 'アカウントのアドレス: $email';
  }

  @override
  String get changeEmailNewLabel => '新しいメールアドレス';

  @override
  String get changeEmailPasswordLabel => 'パスワード';

  @override
  String get changeEmailSameAsCurrent => 'すでにそのメールアドレスを使っています。';

  @override
  String get changeEmailWrongPassword => 'パスワードが違います。';

  @override
  String get changeEmailSubmit => '確認をリクエスト';

  @override
  String get changeEmailSentTitle => 'メールをご確認ください';

  @override
  String changeEmailSentMessage(String email) {
    return '$email に届いたリンクを開いてください。アカウントにすでにメールアドレスが登録されている場合は、そのアドレスに届いたリンクも開いてください。';
  }

  @override
  String get changeEmailSentExpiry => '各リンクは24時間で無効になります。';

  @override
  String get changeEmailSentDone => 'わかりました';

  @override
  String searchUserVideoCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount本の動画',
    );
    return '$_temp0';
  }

  @override
  String get socialProofMutual => '相互フォロー';

  @override
  String get socialProofFollowsYou => 'フォローされています';

  @override
  String get socialProofYouFollow => 'フォロー中';

  @override
  String socialProofFollowerCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'フォロワー$formattedCount人',
    );
    return '$_temp0';
  }

  @override
  String get feedOutageMessage => 'いま動画を読み込めません。\nこちらの不具合だよ。すぐ直すね。';

  @override
  String get feedOfflineMessage => 'オフラインだよ。\n接続を確認して、もう一度試してね。';

  @override
  String get dbFailureTitle => 'ローカルデータベースのロックを解除できませんでした';

  @override
  String get dbFailureAdviceResettable =>
      '再起動では解決しません。下のローカルデータベースをリセットすると Divine をきれいな状態から始められます。アカウントはそのまま残ります。';

  @override
  String get dbFailureAdviceRestart =>
      'デバイスのロックを解除してから Divine を再起動してください。これが続く場合は、アプリを更新するかサポートにご連絡ください。';

  @override
  String get dbFailureAdviceHotJournal =>
      'Divineを一度再起動してみてください。問題が続く場合は、アプリを更新するかサポートにお問い合わせください。ローカルデータはそのまま残っています。';

  @override
  String dbFailureDiagnostic(String code) {
    return '診断: $code';
  }

  @override
  String get dbFailureCloseApp => 'Divine を閉じる';

  @override
  String get dbFailureResetAction => 'ローカルデータベースをリセット';

  @override
  String get dbFailureConfirmTitle => 'ローカルデータベースをリセットしますか？';

  @override
  String get dbFailureConfirmBody =>
      'アカウントはそのまま残ります。この端末に保存された下書きとクリップは削除されます。メッセージとフィードはネットワークから復元されます。';

  @override
  String get dbFailureResetConfirm => '今すぐローカルデータベースをリセット';

  @override
  String get dbFailureCancel => 'キャンセル';

  @override
  String get dbFailureResetFailed => 'うまくいきませんでした。Divine を閉じてもう一度お試しください。';

  @override
  String get dbFailureResetDoneTitle => 'ローカルデータベースをリセットしました';

  @override
  String get dbFailureResetDoneBody =>
      'Divine を閉じてもう一度開いてください。次回の起動で新しいローカルデータベースが作成されます。';

  @override
  String get authSignInOptionsInfo => 'ログイン方法について';

  @override
  String get authShowPassword => 'パスワードを表示';

  @override
  String get authHidePassword => 'パスワードを非表示';

  @override
  String get followUserSemanticLabel => 'ユーザーをフォロー';

  @override
  String get unfollowUserSemanticLabel => 'ユーザーのフォローを解除';

  @override
  String get commentsLoadingSemanticLabel => 'コメントを読み込み中';

  @override
  String get analyticsWindowAll => 'すべて';

  @override
  String followUserIndexedSemanticLabel(String index) {
    return 'ユーザーをフォロー $index';
  }

  @override
  String unfollowUserIndexedSemanticLabel(String index) {
    return 'ユーザーのフォローを解除 $index';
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
  String get updateGentleTitle => '新しいアップデート';

  @override
  String updateGentleBody(String version) {
    return 'バージョン $version が公開されました';
  }

  @override
  String get updateModerateTitle => '前回の確認後にアップデートが公開されました';

  @override
  String get updateUrgentTitle => '重要な修正が適用されていません';

  @override
  String get requiredUpdateTitle => 'Divine のアップデートが必要です';

  @override
  String get requiredUpdateBody =>
      'このバージョンには見過ごせない問題があるため、このままでは使えません。続けるにはアップデートしてください。下書きとクリップはこのデバイスに残ります。';

  @override
  String get requiredUpdateUnavailableTitle => 'このバージョンは使えなくなりました';

  @override
  String get requiredUpdateUnavailableBody =>
      '見過ごせない問題があるため、このままでは使えません。このデバイス向けのアップデートはまだ見つかっていません。しばらくしてからもう一度試すか、サポートに連絡してください。アプリを削除すると下書きとクリップが失われるため、削除しないでください。';

  @override
  String get updateNotNow => '後で';

  @override
  String get updateAction => 'アップデート';

  @override
  String get announcementViewContest => 'コンテストを見る';

  @override
  String get featuredFeedUnavailable => 'このおすすめフィードは利用できなくなりました。';

  @override
  String updateNewIn(String version) {
    return '$version の新機能:';
  }

  @override
  String get settingsUpdateAvailable => 'アップデートがあります';

  @override
  String get soundUploadChooseFile => '音声ファイルを選ぶ';

  @override
  String get soundUploadSupportedFormats => 'AAC、M4A、MP3、WAV、FLAC';

  @override
  String get soundUploadChangeFile => '変更';

  @override
  String get soundUploadReuseNotice =>
      'Divine の誰でもこのサウンドを動画に使えます。使われるたびにあなたの名前が表示されます。';

  @override
  String get soundUploadShareAction => 'サウンドを共有';

  @override
  String get soundUploadShared => 'サウンドを公開し、サウンドに保存しました。';

  @override
  String get soundUploadFailed => 'そのサウンドを共有できませんでした。もう一度お試しください。';

  @override
  String get soundUploadSignInFirst => 'サウンドを共有するにはログインしてください。';

  @override
  String get soundUploadAccountRestricted =>
      'アカウントが制限されているため、このサウンドを共有できませんでした。';

  @override
  String get savedSoundDeleteConfirmTitle => 'このサウンドを削除しますか？';

  @override
  String get savedSoundDeleteConfirmMessage =>
      'あなたのサウンドなので、Divine 上のサウンド一覧とクレジットから全員に対して消えます。音声ファイル自体は当面リンク先に残り、すでに使われている動画の音声はそのまま残ります。';

  @override
  String get savedSoundDeleteForEveryone => '全員に対して削除';

  @override
  String get savedSoundRemoveLocallyOnly => 'サウンドから外すだけ';

  @override
  String get savedSoundDeleted => 'サウンドを削除しました';

  @override
  String get savedSoundDeleteFailed => 'そのサウンドを削除できませんでした。もう一度お試しください。';

  @override
  String get savedSoundDeleteFailedNotOwner => '削除できるのは自分が共有したサウンドだけです。';

  @override
  String get audioPickerTypeGroup => '音声';

  @override
  String get soundUploadRetrySaveAction => 'サウンドへの保存を再試行';

  @override
  String get crosspostingBenefitTitle => 'ループをどこへでも';

  @override
  String get crosspostingBenefitBody =>
      'Divine に一度投稿すれば、そのまま Instagram へシェア。みんなはもう向こうにいるよ — 会いに行こう。送るループには小さなリンクがついてくるから、次のクリエイターにも Divine が見つけてもらえるよ。';

  @override
  String crosspostingBenefitConnect(String platform) {
    return '$platform に接続';
  }

  @override
  String get crosspostingAutoTitle => '一度設定するだけ';

  @override
  String crosspostingAutoBody(String platform) {
    return '新しく投稿するループは自動で $platform にも届くよ — 余計なタップなし。オンにしたあとに公開したループだけが対象だよ。';
  }

  @override
  String get crosspostingAutoEnable => '自動をオンにする';

  @override
  String get settingsAccountTitle => 'アカウント';

  @override
  String get settingsWhatYouSeeTitle => '表示する内容';

  @override
  String get settingsCreateShareTitle => '作成と共有';

  @override
  String get settingsPrivacySafetyTitle => 'プライバシーと安全';

  @override
  String get settingsAppPreferencesTitle => 'アプリの設定';

  @override
  String get settingsConnectionsTitle => '接続';

  @override
  String get settingsHelpAboutTitle => 'ヘルプとDivineについて';

  @override
  String get settingsCreatorToolsSection => 'クリエイターツール';

  @override
  String get settingsNostrNetworkSection => 'Nostrネットワーク';

  @override
  String get settingsAboutDivineSection => 'Divineについて';

  @override
  String get settingsAdvancedSection => '詳細設定';

  @override
  String get settingsAccountSubtitle => 'ログイン、本人情報、鍵、アカウントデータ';

  @override
  String get settingsWhatYouSeeSubtitle => '言語、字幕、動画表示、フィルター';

  @override
  String get settingsCreateShareSubtitle => '録画、投稿、クリエイターツール';

  @override
  String get settingsPrivacySafetySubtitle => '利用データ、モデレーション、ブロックしたアカウント';

  @override
  String get settingsAppPreferencesSubtitle => '外観、言語、ストレージ、詳細設定';

  @override
  String get settingsConnectionsSubtitle => 'アプリ、リレー、メディアサーバー、権限';

  @override
  String get settingsHelpAboutSubtitle => 'サポート、法的情報、アプリの詳細';

  @override
  String get settingsDiscordTitle => 'Discordサーバーに参加';

  @override
  String get settingsDiscordSubtitle => 'Divineのチームやコミュニティと話せます';

  @override
  String get settingsDiscordOpenError => 'Discordを開けませんでした';

  @override
  String listLoopsCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedループ',
    );
    return '$_temp0';
  }

  @override
  String peopleListsPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count人',
    );
    return '$_temp0';
  }

  @override
  String listMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count人のメンバー',
    );
    return '$_temp0';
  }

  @override
  String get peopleListsViewAllMembers => 'すべて見る';

  @override
  String get peopleListsLoadFailed => 'このリストを読み込めませんでした。';

  @override
  String get listStatsSeparator => ' ∙ ';

  @override
  String get peopleListsExplainer =>
      'リストに人を追加すると、その人たちの新着動画が、誰でも見られるひとつのフィードにまとまります。';

  @override
  String get peopleListsPublicNotice =>
      'このリストは公開されます。名前、説明、リスト内のユーザーは誰でも見ることができます。';

  @override
  String get peopleListsPeopleLabel => 'ユーザー';

  @override
  String get peopleListsPeopleNone => 'ユーザーはまだ追加されていません';

  @override
  String get peopleListsSessionChanged =>
      'アカウントまたはリストへのアクセスが変更されました。続けるには、このページを開き直してください。';

  @override
  String get listMemberNamesSeparator => '、';

  @override
  String listCardSemanticLabel(String name, String visibility, String count) {
    String _temp0 = intl.Intl.selectLogic(
      visibility,
      {
        'private': '$name、非公開、$count',
        'other': '$name、$count',
      },
    );
    return '$_temp0';
  }

  @override
  String postPublishCrosspostReconnect(int count, String platforms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '投稿を続けるには、クロス投稿設定で次のアカウントを再接続してください：$platforms。',
      one: '投稿を続けるには、クロス投稿設定で $platforms を再接続してください。',
    );
    return '$_temp0';
  }

  @override
  String get subtitleMachineTranslated => '機械翻訳';

  @override
  String get ideasNeedIdeas => 'アイデアが必要？';

  @override
  String get ideasHide => 'アイデアを閉じる';

  @override
  String get ideasFromVideo => '自分の動画から';

  @override
  String get ideasSurprise => 'おまかせ';

  @override
  String get ideasPrepare => '端末内の提案を準備';

  @override
  String get ideasUnavailable => '動画からのアイデアは今は利用できません。「おまかせ」を試してください。';

  @override
  String get ideasSourceVideo => '動画に基づく提案';

  @override
  String get ideasSourceTranscript => '文字起こしに基づく提案';

  @override
  String get ideasSourcePremade => 'ちょっとしたヒント';

  @override
  String get ideasUseBoth => '両方使う';

  @override
  String get ideasMore => 'ほかのアイデア';

  @override
  String get ideasGenerateTranscript => '文字起こしを生成';

  @override
  String get ideasEditTranscript => '文字起こしを編集';

  @override
  String get ideasTranscript => 'アイデア用の文字起こし';

  @override
  String get ideasTranscriptionNotice =>
      '文字起こしにはDivineのサービスを使い、利用できない場合は端末内で処理します。文章の提案は端末内で生成します。投稿に字幕は追加されません。';

  @override
  String get ideasApplied => 'アイデアを追加しました。自分らしく編集しよう。';

  @override
  String get ideasUndo => '元に戻す';

  @override
  String get ideasTitleOne => '小さなひととき';

  @override
  String get ideasDescriptionOne => 'これをシェアしたくなった。';

  @override
  String get ideasTitleTwo => 'いってみよう';

  @override
  String get ideasDescriptionTwo => '今日のほんのひとコマ。';

  @override
  String get ideasTitleThree => 'ループでどうぞ';

  @override
  String get ideasDescriptionThree => '残しておきたい瞬間。';

  @override
  String get ideasTitleFour => '作ってみた';

  @override
  String get ideasDescriptionFour => '私からのちょっとしたもの。';

  @override
  String get ideasTitleFive => '説明はほどほどに';

  @override
  String get ideasDescriptionFive => 'ただシェアしたかっただけ。';

  @override
  String get ideasTitleSix => '今日のかけら';

  @override
  String get ideasDescriptionSix => 'ここに置いておきます。';

  @override
  String messagesRoomsUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ルーム、未読メッセージ$displayCount件',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomNewCount(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '新着$displayCount件',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '未読メッセージ$displayCount件',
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
      other: '$displayCount人',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomRecentMessages(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'メッセージ$displayCount件',
    );
    return '$_temp0';
  }

  @override
  String get messagesRoomActivityPeriod => '過去24時間';

  @override
  String get messagesRoomLoading => 'アクティビティを確認中…';

  @override
  String get messagesRoomLoadFailed => 'アクティビティを読み込めませんでした。';

  @override
  String get messagesRoomEmpty => '最近のメッセージはありません。あいさつしてみましょう。';

  @override
  String get messagesDirect => 'ダイレクト';

  @override
  String get messagesRooms => 'ルーム';

  @override
  String messagesRoomsWithUnread(String badge) {
    return 'ルーム ($badge)';
  }

  @override
  String get messagesPublicTestRooms => '公開テストルーム';

  @override
  String get messagesPublicTestDisclosure =>
      'これらのテストルームは公開されています。アクセスできる人は誰でもメッセージを読めます。';

  @override
  String get messagesNoRooms => 'まだルームはありません';

  @override
  String get messagesRoomConnectionError =>
      'このルームに接続できませんでした。接続を確認して、もう一度お試しください。';

  @override
  String get followedHashtagsTitle => 'フォロー中のハッシュタグ';

  @override
  String get manageHashtags => 'ハッシュタグを管理';

  @override
  String get followedHashtagsEmpty => 'ハッシュタグのページでフォローすると、ここに表示されます。';

  @override
  String get soundRequestAction => 'このサウンドをリクエスト';

  @override
  String get soundRequestTitle => 'あなたのサウンドを使いたい人がいます';

  @override
  String get soundRequestDescription => 'この動画のサウンドの再利用を許可すると、誰でもリミックスに使えます。';

  @override
  String get soundRequestEnable => 'サウンドの再利用を許可';

  @override
  String get soundRequestSent => 'サウンドをリクエスト済み';

  @override
  String get soundReadyTitle => 'リクエストしたサウンドが使えるようになりました';

  @override
  String get soundReadyDescription => '次の動画で使うか、サウンドライブラリに保存しましょう。';

  @override
  String get soundReadyUse => 'このサウンドを使う';

  @override
  String get soundReadySave => 'マイサウンドに保存';

  @override
  String get soundRequestSaved => '保存済み';

  @override
  String get inboxRequestsMarkAllReadShort => 'すべて既読にする';

  @override
  String get inboxRequestsDismissed => '保留中';

  @override
  String get inboxRequestsDismissedEmpty => '保留中の会話はありません';

  @override
  String get inboxRequestDismiss => '保留にする';

  @override
  String get inboxRequestRestore => '元に戻す';

  @override
  String get inboxThreadMarkRead => '既読にする';

  @override
  String get inboxThreadMarkedRead => '既読にしました';

  @override
  String get videoEditorLayoutLabel => 'レイアウト';

  @override
  String get videoEditorOpenLayoutSemanticLabel => 'クリップを分割画面に並べる';

  @override
  String get videoEditorMakeSquareLabel => '正方形';

  @override
  String get videoEditorMakeVerticalLabel => '縦型';

  @override
  String get videoEditorMakeSquareSemanticLabel => '動画を正方形にする';

  @override
  String get videoEditorMakeVerticalSemanticLabel => '動画を縦型にする';

  @override
  String get videoEditorMadeSquareAnnouncement => '動画が正方形になりました';

  @override
  String get videoEditorMadeVerticalAnnouncement => '動画が縦型になりました';

  @override
  String get videoEditorLayoutTitle => 'レイアウト';

  @override
  String get videoEditorLayoutCloseSemanticLabel => 'レイアウトを閉じる';

  @override
  String get videoEditorLayoutDoneSemanticLabel => 'レイアウトを配置';

  @override
  String get videoEditorLayoutPresetSideBySide => '左右に並べる';

  @override
  String get videoEditorLayoutPresetStacked => '上下に並べる';

  @override
  String get videoEditorLayoutPresetThreeStacked => '3段';

  @override
  String get videoEditorLayoutPresetOneOverTwo => '上に1つ、下に2つ';

  @override
  String get videoEditorLayoutPresetGrid => '4分割';

  @override
  String get videoEditorLayoutPresetThreeColumns => '3列';

  @override
  String get videoEditorLayoutPresetTwoOverOne => '上に2つ、下に1つ';

  @override
  String get videoEditorLayoutPresetOneBesideTwo => '左に1つ、右に2つ';

  @override
  String get videoEditorLayoutPresetTwoBesideOne => '左に2つ、右に1つ';

  @override
  String get videoEditorLayoutPresetOneOverThree => '上に1つ、下に3つ';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopLeft =>
      'ピクチャー・イン・ピクチャー（左上）';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopRight =>
      'ピクチャー・イン・ピクチャー（右上）';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomLeft =>
      'ピクチャー・イン・ピクチャー（左下）';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomRight =>
      'ピクチャー・イン・ピクチャー（右下）';

  @override
  String get videoEditorLayoutPresetSlantedSideBySide => '斜めに左右';

  @override
  String get videoEditorLayoutPresetSlantedStacked => '斜めに上下';

  @override
  String get videoEditorLayoutPresetSlantedThreeStacked => '斜めに3段';

  @override
  String get videoEditorLayoutPresetFourColumns => '4列';

  @override
  String get videoEditorLayoutPresetFourStacked => '4段';

  @override
  String get videoEditorLayoutPresetThreeOverOne => '上に3つ、下に1つ';

  @override
  String get videoEditorLayoutPresetOneBesideThree => '左に1つ、右に3つ';

  @override
  String get videoEditorLayoutPresetThreeBesideOne => '左に3つ、右に1つ';

  @override
  String get videoEditorLayoutPresetCircleTopLeft => '丸いウィンドウ（左上）';

  @override
  String get videoEditorLayoutPresetCircleTopRight => '丸いウィンドウ（右上）';

  @override
  String get videoEditorLayoutPresetCircleBottomLeft => '丸いウィンドウ（左下）';

  @override
  String get videoEditorLayoutPresetCircleBottomRight => '丸いウィンドウ（右下）';

  @override
  String get videoEditorLayoutPresetTwoCircles => '丸いウィンドウ2つ';

  @override
  String get videoEditorLayoutPresetThreeCircles => '丸いウィンドウ3つ';

  @override
  String videoEditorLayoutCellSemanticLabel(String number) {
    return 'セル$number';
  }

  @override
  String videoEditorLayoutCellEmptySemanticLabel(String number) {
    return 'セル$number、空';
  }

  @override
  String get videoEditorLayoutReplaceClipLabel => 'セルのクリップを差し替える';

  @override
  String get videoEditorLayoutRemoveClipLabel => 'セルからクリップを外す';

  @override
  String get videoEditorLayoutGapLabel => '間隔';

  @override
  String get videoEditorLayoutBorderColorLabel => '枠の色';

  @override
  String get videoEditorLayoutApplying => 'レイアウトを配置しています…';

  @override
  String videoEditorLayoutApplyStep(String step, String count) {
    return 'ステップ $step/$count';
  }

  @override
  String get videoEditorLayoutFailed => 'レイアウトを配置できませんでした。もう一度お試しください。';

  @override
  String get videoEditorLayoutClipsDidNotFit =>
      '一部のクリップが入りませんでした。すべてのセルが埋まっています。';

  @override
  String userRowPosted(String time) {
    return '$timeに投稿';
  }

  @override
  String get inboxActionLeaveGroup => 'グループから退出';

  @override
  String get inboxGroupMemberNamesSeparator => '、';

  @override
  String get inboxGroupMembers => 'グループのメンバー';

  @override
  String get inboxRenameGroup => 'グループ名を変更';

  @override
  String get inboxGroupNameLabel => 'グループ名';

  @override
  String get inboxRenameGroupSave => '保存';

  @override
  String get inboxRenameGroupFailed => 'グループ名を変更できませんでした。もう一度お試しください。';

  @override
  String inboxGroupRenamedByYou(String name) {
    return 'グループ名を「$name」に変更しました';
  }

  @override
  String inboxGroupRenamedBy(String sender, String name) {
    return '$senderさんがグループ名を「$name」に変更しました';
  }

  @override
  String inboxGroupRenamed(String name) {
    return 'グループ名が「$name」に変更されました';
  }

  @override
  String get inboxLeaveGroupConfirmTitle => 'グループから退出しますか？';

  @override
  String get inboxLeaveGroupConfirmBody =>
      '受信トレイから消え、新しいメッセージが届いても戻りません。もう一度書き込むと再参加できます。ほかのメンバーには通知されません。';

  @override
  String get inboxLeaveGroupConfirmConfirm => '退出';

  @override
  String get inboxLeftGroup => 'グループから退出しました';

  @override
  String get listPrivateConversionTooLarge =>
      'このリストは大きすぎるため非公開にできません。先に動画をいくつか削除してください。編集内容はここに残っていますが、まだ保存されていません。';

  @override
  String get listsDiscoveryLoadingLabel => 'リストを読み込み中';

  @override
  String get listsDiscoveryEmpty => '今回はリストが見つかりませんでした。引っ張って更新してください。';

  @override
  String get listSearchPeopleUnavailable => '現在、ユーザーリストを利用できません。';

  @override
  String get listSearchVideosUnavailable => '現在、動画リストを利用できません。';

  @override
  String get authAccountCleanupFailed => '前のアカウントのデータを削除できませんでした。もう一度お試しください。';

  @override
  String get peopleListsAddPeopleSearchHint => 'ユーザーを検索';

  @override
  String peopleListsRemovePersonSemanticLabel(String name) {
    return '$nameをリストから削除';
  }

  @override
  String get peopleListsMembershipUpdateFailed => 'リストを更新できませんでした。もう一度お試しください。';

  @override
  String peopleListsAddPersonSemanticLabel(String name) {
    return '$nameをリストに追加';
  }

  @override
  String get listMakePublicLabel => '公開する';

  @override
  String get listMakePublicSubtitle => '他の人もこのリストを見られます';

  @override
  String get listVideoNotAdded => 'リストは作成されましたが、この動画は追加されませんでした。';

  @override
  String get listPrivateCollaboratorsWarning => 'このリストを非公開にすると、共同編集者も削除されます。';

  @override
  String get listVideoPendingSync => 'リストと動画はこの端末に保存されています。動画は同期を待っています。';

  @override
  String get listRetrySync => '今すぐ同期';

  @override
  String get listRelayBlocked => 'リレーがこの変更を拒否しました。編集内容はこの端末に保存されています。';

  @override
  String get listConflictNotice =>
      'このリストは別の場所で変更されました。この端末での編集内容は引き続きここに保存されています。';

  @override
  String get listUseLatestVersion => '最新の同期済みリストを使う';

  @override
  String get listDiscardDraftConfirmation =>
      'この端末での編集内容を破棄し、最新の同期済みリストに置き換えます。';

  @override
  String get listDiscardLocalEdits => 'この端末での編集内容を破棄';

  @override
  String get listPermissionsUnconfirmed => 'この変更を確認できませんでした。もう一度お試しください。';

  @override
  String get listRecoveryPending => 'このリストには同期を待っている変更があります。';

  @override
  String get listPermissionsRecoveryPending =>
      '変更は承認されました。「今すぐ同期」をタップして保存を完了してください。それまでは編集が一時停止されます。';

  @override
  String get listRecoveryReadOnly =>
      '動画リストに保存された一部の変更には復旧が必要です。動画リストは閲覧できますが、編集は一時停止しています。';

  @override
  String get listAddToLists => 'リストに追加';

  @override
  String get accountDeletionProcessingSignOutFailed =>
      'アカウントの削除は処理中ですが、ログアウトを完了できませんでした。もう一度お試しください。';

  @override
  String get accountDeletionCompletedStillSignedIn =>
      'Divineアカウントは削除されましたが、このデバイスではまだログインしたままです。もう一度お試しください。';

  @override
  String get videoEditorLoopRepairSmoothed => 'ループを滑らかにしました';

  @override
  String get videoEditorLoopRepairProgress => 'ループを揃えています…';

  @override
  String videoEditorLoopRepairTrimmed(String seconds) {
    return 'ループを滑らかにしました。$seconds秒を削除しました。';
  }

  @override
  String get notificationFromDivine => 'Divineからのお知らせ';

  @override
  String get announcementUnavailable => 'このお知らせは現在ご覧いただけません。';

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
  String get creatorHighlightLabel => '今日のハイライト';

  @override
  String creatorHighlightCreatedToday(int count) {
    return '今日つくった動画：$count本。';
  }

  @override
  String creatorHighlightCreationDays(int count) {
    return '今週、創作した日数：$count日。この調子で続けましょう。';
  }

  @override
  String creatorHighlightWeeklyViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '今週投稿した動画の、これまでの合計再生回数：$countString回。';
  }

  @override
  String get creatorHighlightTopVideo => '今週投稿した動画で最も再生された動画';

  @override
  String creatorHighlightTopVideoViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'これまでの再生回数：$countString回。まだまだ続きます。';
  }

  @override
  String creatorHighlightWeeklyLikes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '今週投稿した動画の、これまでの合計いいね数：$countString件。';
  }

  @override
  String creatorHighlightWeeklyComments(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '今週投稿した動画の、これまでの合計コメント数：$countString件。';
  }

  @override
  String get creatorHighlightAnalytics => '自分の統計を見る';

  @override
  String get creatorHighlightInvite => '友だちを招待';

  @override
  String get inviteFriendsTitle => '友だちを招待';

  @override
  String get inviteFriendsMessageLabel => 'メッセージ';

  @override
  String get inviteFriendsDefaultMessage => 'Vine、覚えてますか？復活しました！しかもAI禁止です！';

  @override
  String inviteFriendsLinkNote(String url) {
    return '最後にリンクが追加されます：$url';
  }

  @override
  String get inviteFriendsShare => 'シェア';

  @override
  String get inviteFriendsShareFailed => '共有を開けませんでした。もう一度お試しください。';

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
  String get collabRoomInviteDmBody =>
      '一緒に動画を作りましょう！Divine を開いて私のルームに参加し、あなたのパートを撮ってください。';

  @override
  String get collabRoomJoinDmBody => '参加します！自分のパートを撮るのが楽しみです。';

  @override
  String get collabRoomDeclineDmBody => '今回は参加できません。楽しんでください！';

  @override
  String get collabRoomLeaveDmBody => '動画ルームを抜けました。';

  @override
  String get collabRoomStartedDmBody => '撮影開始です！Divine を開いてあなたのパートを撮ってください。';

  @override
  String get collabRoomPostedDmBody => '動画を公開しました！参加してくれてありがとうございます。';

  @override
  String get collabRoomCancelledDmBody => '動画ルームを中止しました。';

  @override
  String get collabRoomUpdatedDmBody => '動画ルームに変更がありました。Divine を開いて確認してください。';

  @override
  String get collabRoomCameraMode => '一緒に';

  @override
  String get collabRoomTitle => 'みんなで作る';

  @override
  String get collabRoomMissing => 'このルームはもうありません。';

  @override
  String get collabRoomYou => 'あなた';

  @override
  String get collabRoomHost => 'ホスト';

  @override
  String get collabRoomStatusInvited => '招待中';

  @override
  String get collabRoomStatusJoined => '参加中';

  @override
  String get collabRoomStatusPartIn => 'パート提出済み';

  @override
  String get collabRoomStatusDeclined => '参加できない';

  @override
  String get collabRoomStatusLeft => '退出';

  @override
  String get collabRoomStatusRemoved => '今回は不参加';

  @override
  String get collabRoomPickLayout => 'レイアウトを選ぶ';

  @override
  String get collabRoomStartButton => '撮影を始める';

  @override
  String get collabRoomStartHint => '誰かが参加したら始められます。その時点で参加していない人は今回は不参加になります。';

  @override
  String get collabRoomWaitingForHost => 'ホストの撮影開始を待っています。';

  @override
  String get collabRoomJoinButton => '参加する';

  @override
  String get collabRoomLeaveButton => 'ルームを抜ける';

  @override
  String get collabRoomFilmPartButton => '自分のパートを撮る';

  @override
  String get collabRoomRefilmPartButton => '撮り直す';

  @override
  String get collabRoomFilmHint => 'それぞれが自分のパートを撮ります。パートはあなたの枠の形に切り取られます。';

  @override
  String get collabRoomComposeButton => 'つなげる';

  @override
  String get collabRoomComposeWaiting => '全員のパートを待っています。';

  @override
  String get collabRoomSoundHint => 'パートをタップするとその音声を使えます。';

  @override
  String get collabRoomSoundSemanticLabel => 'このパートの音声を使う';

  @override
  String get collabRoomRemoveMember => '外す';

  @override
  String get collabRoomCancelButton => '中止する';

  @override
  String get collabRoomCancelConfirmTitle => 'この動画を中止しますか？';

  @override
  String get collabRoomCancelConfirmBody => '全員のルームが閉じます。';

  @override
  String get collabRoomPickNewLayout => '抜けた人がいます。残っている人に合うレイアウトを選んでください。';

  @override
  String get collabRoomPickLayoutForAll => '参加した人がいます。全員に合うレイアウトを選んでください。';

  @override
  String get collabRoomComposing => 'つなげています…';

  @override
  String get collabRoomComposeFailed => '動画をつなげられませんでした。もう一度お試しください。';

  @override
  String get collabRoomPosted => 'この動画は公開されました。みんなお疲れさまでした！';

  @override
  String get collabRoomCancelled => 'このルームは中止されました。';

  @override
  String get collabRoomActionFailed => '送信できませんでした。接続を確認してもう一度お試しください。';

  @override
  String get collabRoomRemovedYou => '今回は参加していません。';

  @override
  String get collabRoomDeclinedYou => '今回は辞退しました。';

  @override
  String get collabRoomPartSent => 'パートを提出しました。ホストが全部をつなげます。';

  @override
  String get collabRoomPartTitle => 'あなたのパート';

  @override
  String get collabRoomPartRendering => 'パートを準備しています…';

  @override
  String get collabRoomPartRenderFailed => 'パートを準備できませんでした。';

  @override
  String get collabRoomPartSendButton => 'パートを送る';

  @override
  String collabRoomPartUploading(String progress) {
    return 'パートをアップロード中… $progress';
  }

  @override
  String get collabRoomPartUploaded => 'アップロード完了。送信できます。';

  @override
  String get collabRoomInviteAgain => 'もう一度招待';

  @override
  String get collabRoomLeaveConfirmTitle => 'このルームを抜けますか？';

  @override
  String get collabRoomLeaveConfirmBody => 'もう一度招待できるのはホストだけです。';

  @override
  String get collabRoomPartSendFailed => 'パートを送信できませんでした。もう一度お試しください。';

  @override
  String get collabRoomLobbyTitle => 'みんなで動画を作る';

  @override
  String get collabRoomLobbyBody =>
      '友達を3人まで招待できます。それぞれが自分のパートを撮り、ひとつの分割画面の動画にまとまります。';

  @override
  String get collabRoomLobbyBodyShort => '友達は3人まで。ひとつの分割画面の動画になります。';

  @override
  String get collabRoomLobbyInvite => '友達を招待';

  @override
  String get collabRoomInvitePickerTitle => '誰が参加する？';

  @override
  String get collabRoomTileHosting => '自分のルーム';

  @override
  String get collabRoomTileGuest => '友達のルーム';

  @override
  String collabRoomTileOwner(String name) {
    return '$nameのルーム';
  }

  @override
  String get collabRoomTileInvited => '招待が届いています';

  @override
  String collabRoomTilePartsIn(String done, String total) {
    return 'パートを撮影中 · $done / $total';
  }

  @override
  String get collabRoomPhaseLobby => '参加者を待っています';

  @override
  String get collabRoomPhaseReady => '撮影を始められます';

  @override
  String get collabRoomPhaseWaitingForHost => 'ホストの撮影開始を待っています';

  @override
  String get collabRoomCreateFailed => '招待を送信できませんでした。もう一度お試しください。';

  @override
  String get collabRoomInviteCardTitle => '一緒に動画を作りましょう';

  @override
  String get collabRoomInviteCardBody => 'ルームに参加すると、それぞれが自分のパートを撮ります。';

  @override
  String get collabRoomOpenButton => 'ルームを開く';

  @override
  String get collabRoomCallMute => 'ミュート';

  @override
  String get collabRoomCallUnmute => 'ミュート解除';

  @override
  String get collabRoomCallCameraOn => 'カメラをオン';

  @override
  String get collabRoomCallCameraOff => 'カメラをオフ';

  @override
  String get collabRoomCallConnecting => '通話に接続しています…';

  @override
  String get collabRoomCallFailed => '通話を開始できませんでした。Divine がマイクを使えるか確認してください。';

  @override
  String get collabRoomCallUnreachable =>
      '他の参加者につながりませんでした。接続を確認してもう一度お試しください。';

  @override
  String get collabRoomCallJoin => '通話に参加';

  @override
  String get collabRoomCallCameraFailed => 'カメラをオンにできませんでした。';

  @override
  String get collabRoomCallMuted => 'ミュート中';

  @override
  String get collabRoomSwapSeatHint => 'レイアウトの2か所をタップすると入れ替わります。';

  @override
  String get collabRoomSwapSeatSemanticLabel => 'この場所を入れ替える';

  @override
  String get collabRoomArrangementSideBySide => '左右に並べる';

  @override
  String get collabRoomArrangementSeries => '順番につなぐ';

  @override
  String get collabRoomPartLengthLabel => '各パートの長さ';

  @override
  String get collabRoomSwapOrderHint => '2つのパートをタップすると順番が入れ替わります。';

  @override
  String collabRoomFilmSeriesHint(String seconds) {
    return 'それぞれが自分のパートを最大$seconds秒で撮ります。パートは順番に再生されます。';
  }

  @override
  String get collabRoomSeriesReadyHint => '全員のパートがそろいました。つなげましょう！';

  @override
  String get badgeDiscoveryTitle => 'バッジで人とつながる';

  @override
  String get badgeDiscoveryBody =>
      '誰でもバッジを作成し、贈ることができます。プロフィールに表示するバッジは自分で選べます。バッジを開いてコミュニティを知り、気になる人をフォローしましょう。';

  @override
  String get badgeDiscoveryMyBadges => '自分のバッジ';

  @override
  String get badgeDiscoveryEmpty => 'コミュニティがまだ見つかりません。下に引っ張って再試行してください。';

  @override
  String get badgeCommunityFollowHint =>
      'コミュニティの動画をフォロー中のフィードに追加します。人のフォローは個別に行います。';

  @override
  String get badgeOfficialLabel => '公式';

  @override
  String badgeDiscoveryCardLabel(String badgeName, String issuerName) {
    return '$badgeName、$issuerName';
  }

  @override
  String badgeDiscoveryOfficialCardLabel(
    String badgeName,
    String issuerName,
    String officialLabel,
  ) {
    return '$badgeName、$issuerName、$officialLabel';
  }

  @override
  String badgeDiscoveryWebsiteLabel(String website) {
    return '詳しくは$websiteへ';
  }

  @override
  String badgeDiscoveryVideosLabel(String badgeName) {
    return '$badgeNameの動画';
  }

  @override
  String get menuBarEdit => '編集';

  @override
  String get menuBarUndo => '取り消す';

  @override
  String get menuBarRedo => 'やり直す';

  @override
  String get menuBarCut => 'カット';

  @override
  String get menuBarCopy => 'コピー';

  @override
  String get menuBarPaste => 'ペースト';

  @override
  String get menuBarSelectAll => 'すべてを選択';

  @override
  String get menuBarView => '表示';

  @override
  String get menuBarVideo => '動画';

  @override
  String get menuBarPreviousVideo => '前の動画';

  @override
  String get menuBarNextVideo => '次の動画';

  @override
  String get menuBarPlayPause => '再生/一時停止';

  @override
  String get menuBarMute => 'ミュート';

  @override
  String get menuBarUnmute => 'ミュートを解除';

  @override
  String get menuBarWindow => 'ウインドウ';

  @override
  String get menuBarHelp => 'ヘルプ';

  @override
  String get emailConfirmationTitle => 'メールアドレスの認証';

  @override
  String emailConfirmationProfileSubtitle(String email) {
    return '$email にリンクを送りました。タップするとメッセージが使えるようになり、いつでもアカウントに戻れるようになります。';
  }

  @override
  String get emailConfirmationResendButton => 'メールを再送信';

  @override
  String emailConfirmationNotice(String email) {
    return '登録できました！$email に届いたメールで、アカウントを認証してください。';
  }

  @override
  String get emailConfirmationResendSent => '確認リクエストを受け付けました。受信トレイをご確認ください。';

  @override
  String get emailConfirmationResendFailed => '送信できませんでした。少し時間をおいてもう一度お試しください。';

  @override
  String get emailConfirmationMessagesTitle => 'メールアドレスを認証して、メッセージを始めましょう';

  @override
  String emailConfirmationMessagesBody(String email) {
    return '$email に送ったリンクをタップしてください。それでメッセージが使えるようになります。';
  }

  @override
  String get emailConfirmationCheckInbox => '受信トレイで確認リンクを探してください。';

  @override
  String get emailConfirmationDone => 'メールアドレスの認証が完了しました。メッセージが使えるようになりました。';

  @override
  String get emailConfirmationLinkConfirmed => 'メールアドレスの認証が完了しました。';

  @override
  String get emailConfirmationAddEmailTitle => 'メールアドレスを追加';

  @override
  String get emailConfirmationAddEmailSubtitle =>
      '現在、アカウントにメールアドレスが登録されていません。いつでもアカウントに戻れるよう、メールアドレスを追加してください。';

  @override
  String get emailConfirmationAddEmailButton => 'メールアドレスを追加';

  @override
  String get emailConfirmationSendBlocked => 'メッセージを送信するには、メールアドレスを認証してください。';

  @override
  String get emailConfirmationCapReached =>
      '新しいアカウントの1時間あたりの上限に達しました。メールアドレスを認証すると、上限が解除されます。';

  @override
  String get findPeopleTitle => 'ユーザーを探す';

  @override
  String get findPeopleDescription => '活動中のクリエイターや復元されたVineアーカイブをフォローしよう。';

  @override
  String get findPeopleSuggested => 'あなたへのおすすめ';

  @override
  String get findPeopleArchive => '復元されたVineアーカイブ';

  @override
  String get findPeopleEmpty => '今のところ他のおすすめはありません。ユーザーを検索してみてください。';

  @override
  String get findPeopleDismiss => 'おすすめを非表示';

  @override
  String get findPeopleLoadMore => 'もっと読み込む';

  @override
  String get findPeopleContinueWatching => '視聴を続ける';

  @override
  String get settingsSearchHint => '設定を検索';

  @override
  String get settingsSearchNoResults => '設定が見つかりません。別の言葉を試してください。';

  @override
  String get settingsSearchTextSizeKeywords =>
      'フォントサイズ テキストサイズ 拡大 縮小 大きい文字 小さい文字 ズーム アクセシビリティ';

  @override
  String get settingsSearchAppearanceKeywords => 'テーマ ダークモード ライトモード 色';

  @override
  String get libraryBackupTitle => 'ライブラリのバックアップ';

  @override
  String get settingsStorageBackupDescription =>
      'クリップと下書きを別のデバイスに移せます。コンテンツ認証情報も一緒に移ります。';

  @override
  String get settingsStorageBackupButton => 'バックアップまたは復元';

  @override
  String get libraryBackupIntro =>
      'クリップと下書きを1つのファイルに保存し、別のデバイスで復元できます。コンテンツ認証情報はクリップに残ります。';

  @override
  String get libraryBackupEncryptionNote => 'ファイルは暗号化されます。開けるのはあなたのアカウントだけです。';

  @override
  String get libraryBackupBackUpButton => 'ライブラリをバックアップ';

  @override
  String get libraryBackupRestoreButton => 'バックアップから復元';

  @override
  String get libraryBackupPreparing => 'ライブラリを準備しています…';

  @override
  String get libraryBackupWriting => 'バックアップを保存しています…';

  @override
  String get libraryBackupReading => 'バックアップを開いています…';

  @override
  String get libraryBackupRestoring => 'ライブラリを復元しています…';

  @override
  String libraryBackupProgress(String done, String total) {
    return '$done / $total';
  }

  @override
  String get libraryBackupKeepOpen => '完了するまでDivineを開いたままにしてください。';

  @override
  String get libraryBackupSavedTitle => 'バックアップを保存しました';

  @override
  String get libraryBackupRestoredTitle => 'ライブラリを復元しました';

  @override
  String get libraryBackupSizeLabel => 'サイズ';

  @override
  String get libraryBackupLeftOutTitle => '一部のクリップは含まれません';

  @override
  String get libraryBackupLeftOutIntro =>
      'バックアップに入るのは、コンテンツ認証情報があるクリップと、すべてのクリップに認証情報がある下書きだけです。復元したものがDivineで撮影されたことを証明し続けられるようにするためです。次のものは含められません：';

  @override
  String get libraryBackupLeftOutLabel => '除外されたクリップ';

  @override
  String get libraryBackupBackUpRestButton => '残りをバックアップ';

  @override
  String get libraryBackupNothingLeft => 'まだバックアップに入れられるものがありません。';

  @override
  String get libraryBackupLeftOutMissingFootage => '動画ファイルがこのデバイスにもうありません。';

  @override
  String get libraryBackupLeftOutSigningUnavailable =>
      '今はコンテンツ認証情報を追加できませんでした。オフラインの可能性があります。後でもう一度バックアップすると含められます。';

  @override
  String get libraryBackupLeftOutSigningUnsupported =>
      'このバージョンのDivineではコンテンツ認証情報を追加できません。';

  @override
  String get libraryBackupLeftOutStopMotion =>
      'ストップモーションのクリップは写真から作られていて、写真にはコンテンツ認証情報を付けられません。';

  @override
  String get libraryBackupLeftOutNoProof =>
      'コンテンツ認証情報がなく、Divineで後から追加することもできません。';

  @override
  String get libraryBackupLeftOutNotVerified =>
      'コンテンツ認証情報から、Divineで撮影されたことを確認できません。';

  @override
  String get libraryBackupLeftOutDraftsLabel => '除外された下書き';

  @override
  String get libraryBackupLeftOutDraftMissingFootage =>
      'クリップの1つがこのデバイスにもうありません。';

  @override
  String get libraryBackupLeftOutDraftSigningUnavailable =>
      'クリップの1つに今はコンテンツ認証情報を追加できませんでした。オフラインの可能性があります。後でもう一度バックアップすると含められます。';

  @override
  String get libraryBackupLeftOutDraftNoProof =>
      'クリップの1つにコンテンツ認証情報がなく、Divineで後から追加することもできません。';

  @override
  String get libraryBackupLeftOutDraftNotVerified =>
      'クリップの1つのコンテンツ認証情報から、Divineで撮影されたことを確認できません。';

  @override
  String get libraryBackupAlreadyHereLabel => 'このデバイスにすでにあります';

  @override
  String get libraryBackupUnreadableLabel => 'スキップ（読み取れません）';

  @override
  String get libraryBackupUnprovenLabel => 'スキップ（有効なコンテンツ認証情報がありません）';

  @override
  String get libraryBackupDoneButton => '完了';

  @override
  String get libraryBackupUnavailable =>
      'アカウントの準備がまだできていません。少し待ってからもう一度お試しください。';

  @override
  String get libraryBackupNothingToBackUp => 'まだバックアップするものがありません。';

  @override
  String get libraryBackupSignerFailed =>
      'アカウントのキーにアクセスできませんでした。接続を確認して、もう一度お試しください。';

  @override
  String get libraryBackupCheckUnavailable =>
      'コンテンツ認証情報を確認できませんでした。インターネットに接続して、もう一度お試しください。';

  @override
  String get libraryBackupWrongAccount =>
      'このバックアップは別のアカウントのものです。復元するには、そのアカウントでサインインしてください。';

  @override
  String get libraryBackupNotABackup => 'このファイルはDivineのバックアップではありません。';

  @override
  String get libraryBackupNewerVersion =>
      'このバックアップは新しいバージョンのDivineで作成されました。アプリをアップデートして、もう一度お試しください。';

  @override
  String get libraryBackupDamaged => 'このバックアップは破損しています。何も復元されていません。';

  @override
  String get libraryBackupStorageFailed =>
      'ファイルを読み書きできませんでした。空き容量を確認して、もう一度お試しください。';

  @override
  String get contentFiltersWebManagedNsfwMessage =>
      'NSFWコンテンツ設定はdivine.videoで管理されます。';

  @override
  String get videoErrorAgeRestrictedWebOnlyBody =>
      'この動画には年齢制限があります。成人向けコンテンツ設定はdivine.videoで管理してください。';

  @override
  String get contentWarningNsfwBadge => 'NSFW';

  @override
  String get authTermsZeroToleranceNotice =>
      ' Divineは不適切なコンテンツや悪質なユーザーを一切容認しません。';

  @override
  String get cameraTipsOpenLabel => '6秒ヒント';

  @override
  String get cameraTipsSheetTitle => '6秒ヒント';

  @override
  String get cameraTipsAttribution => 'チュートリアル：@howtodivine';

  @override
  String get cameraTipsRecommendedSection => 'このツールのヒント';

  @override
  String get cameraTipsMoreSection => 'その他の6秒ヒント';

  @override
  String get cameraTipsAllSection => '6秒チュートリアルを見る';

  @override
  String get cameraTipsLoadErrorTitle => '動画チュートリアルを読み込めませんでした';

  @override
  String get cameraTipsLoadErrorRetry => 'もう一度試す';

  @override
  String get cameraTipsEmptyMessage => '@howtodivine の新しい6秒チュートリアルを近日公開予定です。';

  @override
  String get cameraTipsPlayVideoLabel => 'チュートリアルを再生';

  @override
  String get cameraTipsPauseVideoLabel => 'チュートリアルを一時停止';

  @override
  String get cameraTipsClosePlayerLabel => 'チュートリアル再生を閉じる';

  @override
  String get cameraTipsFullscreenLabel => 'チュートリアルを全画面で見る';

  @override
  String get cameraTipsExitFullscreenLabel => '全画面表示を終了';

  @override
  String get cameraTipsLoadingLabel => 'チュートリアルを読み込み中';

  @override
  String cameraTipsCreditMusicLabel(String work, String author) {
    return '音楽：$authorの$work';
  }

  @override
  String get cameraTipsCreditCreatorLabel => 'クリエイター';

  @override
  String cameraTipsCreditCreatorOnSource(String author, String source) {
    return '$sourceの$author';
  }

  @override
  String get cameraTipsCreditLicenseLabel => 'ライセンス';

  @override
  String get cameraTipsCreditEdited => 'このチュートリアル用に編集しています';

  @override
  String get cameraTipsVideoUnavailable => '現在プレビューを再生できません';

  @override
  String get cameraTipsQuickTipCapture =>
      'シャッターをタップまたは長押しして最大6秒のクリップを撮影し、エディタで仕上げられます。';

  @override
  String get cameraTipsQuickTipStopMotion =>
      'シャッターをタップして1コマずつ撮影し、ループアニメーションを作れます。';

  @override
  String get cameraTipsQuickTipTogether => '友だちを招待して、分割画面の6秒ループを一緒に撮影できます。';

  @override
  String get cameraTipsQuickTipClassic =>
      '正方形プレビューのどこでも長押しすると、その場で6秒ループを撮影できます。';

  @override
  String get cameraTipsQuickTipUpload =>
      'Divineの動画はすべてアプリ内で撮影され、人による本物のフィードを保っています。';

  @override
  String get cameraTipsQuickTipEditorMain =>
      'クリップのトリミング、サウンド追加、描画、ステッカー配置を試しても下書きは安全に保たれます。';

  @override
  String get cameraTipsQuickTipEditorText => 'テキストのスタイルを整え、画面内の好きな場所へドラッグできます。';

  @override
  String get cameraTipsQuickTipEditorDraw =>
      '動画に直接描き込んだり、注目部分を強調したり、隠したい箇所を覆ったりできます。';

  @override
  String get cameraTipsQuickTipEditorStickers =>
      'メンション、お題、返信ステッカーを追加して、他の人をループに巻き込めます。';

  @override
  String get cameraTipsQuickTipEditorAudio =>
      '音楽やカスタム音声、ボイスオーバーを重ねてクリップに合わせてタイミング調整できます。';

  @override
  String get cameraTipsQuickTipEditorLayout =>
      'クリップを分割レイアウトに並べたり、浮かぶオーバーレイとして切り離したりできます。';

  @override
  String get cameraTipsQuickTipEditorEffects =>
      'エフェクト、フィルター、色調整を組み合わせてループに独自の雰囲気を出せます。';

  @override
  String get videoRecorderShutterHintCapture => 'タップまたは長押しで撮影';

  @override
  String get videoRecorderShutterHintStopMotion => 'タップして1コマ撮影';

  @override
  String get videoRecorderShutterHintClassic => '画面のどこでも長押しして撮影';

  @override
  String get walletTitle => 'ウォレット';

  @override
  String get walletSettingsSubtitle => 'Cashu ecash と Zap';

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
  String get walletDisabledMessage => 'このアカウントではウォレットを利用できません。';

  @override
  String get walletApprovalNeededTitle => 'ウォレット設定を承認';

  @override
  String get walletApprovalNeededBody => 'Cashuウォレットを設定するには署名アプリの許可が必要です。';

  @override
  String get walletApprovalNeededAction => '再試行';

  @override
  String get walletPendingRecoveryNotice =>
      '以前の支払いをバックグラウンドで確認しています。残高が不足している場合は更新してください。';

  @override
  String get walletRefreshTooltip => 'ウォレットを更新';

  @override
  String get walletDepositAction => '入金';

  @override
  String get walletWithdrawAction => '出金';

  @override
  String get walletReceiveTokenAction => 'トークン受取';

  @override
  String get walletSendTokenAction => 'トークン送信';

  @override
  String get walletDepositTitle => 'Lightningで入金';

  @override
  String get walletAmountSatsLabel => '金額 (sats)';

  @override
  String get walletCreateInvoiceAction => 'インボイス作成';

  @override
  String get walletInvoiceReadyTitle => 'Lightningインボイス';

  @override
  String get walletCopyInvoiceAction => 'インボイスをコピー';

  @override
  String get walletInvoiceCopied => 'インボイスをコピーしました';

  @override
  String get walletCheckPaymentAction => '支払いを確認';

  @override
  String get walletDismissAction => '閉じる';

  @override
  String get walletWithdrawTitle => 'Lightningインボイスを支払う';

  @override
  String get walletInvoiceInputLabel => 'BOLT11インボイス';

  @override
  String get walletPayInvoiceAction => '支払う';

  @override
  String get walletReceiveTokenTitle => 'Cashuトークンを受け取る';

  @override
  String get walletTokenInputLabel => 'Cashuトークン (cashuB...)';

  @override
  String get walletRedeemAction => '受け取る';

  @override
  String get walletSendTokenTitle => 'Cashuトークンを作成';

  @override
  String get walletExportTokenAction => 'トークン作成';

  @override
  String get walletExportedTokenTitle => 'Cashuトークンの準備完了';

  @override
  String get walletCopyTokenAction => 'トークンをコピー';

  @override
  String get walletTokenCopied => 'トークンをコピーしました';

  @override
  String get walletLightningAddressCopied => 'Lightningアドレスをコピーしました';

  @override
  String get walletMintsSectionTitle => 'ミント';

  @override
  String get walletNoMintsConfigured => 'ミントがまだ設定されていません。';

  @override
  String get walletAddMintAction => 'ミントを追加';

  @override
  String get walletAddMintTitle => 'Cashuミントを追加';

  @override
  String get walletMintUrlLabel => 'ミントURL';

  @override
  String get walletHistorySectionTitle => '最近の履歴';

  @override
  String get walletHistoryEmpty => 'ウォレットの履歴はまだありません。';

  @override
  String get walletHistoryReceived => '受取';

  @override
  String get walletHistorySent => '送金';

  @override
  String walletFeedbackDepositClaimed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ウォレットに $count sats を追加しました',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackDepositPending =>
      'インボイスはまだ支払われていません。支払い後に再確認してください。';

  @override
  String walletFeedbackTokenRedeemed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats を受け取りました',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackTokenExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats のトークンを作成しました',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackWithdrawPaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats を支払いました',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackWithdrawPending => '支払いの確認待ちです。';

  @override
  String get walletFeedbackWithdrawUncertain =>
      '支払い状況が不明です。処理中の可能性があるため、再試行する前にウォレットを更新してください。';

  @override
  String get walletFeedbackMintAdded => 'ミントを追加しました';

  @override
  String get walletPaymentInsufficientBalance => '金額と手数料を支払うための sats が足りません。';

  @override
  String get zapRecipientWalletUnavailable => 'この相手は Zap を受け取れません。';

  @override
  String get walletGenericError => 'ウォレット操作に失敗しました';

  @override
  String get walletNotReadyError =>
      'ウォレットの準備が完了していません。設定からウォレットを開いてセットアップを完了してください。';

  @override
  String get zapActionLabel => 'Zap';

  @override
  String zapSheetTitle(String recipient) {
    return '$recipient にZap';
  }

  @override
  String get zapSheetTitleFallback => 'Zapを送る';

  @override
  String get zapCustomAmountLabel => 'カスタム金額 (sats)';

  @override
  String get zapCommentLabel => 'メモ（公開される場合があります）';

  @override
  String zapSendButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats をZap',
    );
    return '$_temp0';
  }

  @override
  String get zapInsufficientBalance =>
      '残高が不足しています。続けるにはLightningでsatsを入金してください。';

  @override
  String get zapAddSatsAction => 'Lightningでsatsを追加';

  @override
  String get zapSendingLabel => 'Zapを送信中...';

  @override
  String zapSuccessTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats をZapしました',
    );
    return '$_temp0';
  }

  @override
  String get zapPendingTitle => 'Zap確認待ち';

  @override
  String get zapUncertainTitle => 'Zapの状況が不明です';

  @override
  String get zapUncertainBody =>
      'この支払いはまだ処理中の可能性があります。すぐに再送せず、ウォレットを更新して確認してください。';

  @override
  String get zapFailedTitle => 'Zapに失敗しました';

  @override
  String get zapDoneAction => '完了';

  @override
  String get zapRetryAction => '再試行';

  @override
  String get zapCancelAction => 'キャンセル';

  @override
  String get walletPaymentSendingDisabled => 'このアカウントではZapの送信が無効になっています。';

  @override
  String get walletPaymentInvalidInput => 'インボイスまたはトークンを確認して、もう一度お試しください。';

  @override
  String get walletDeleteAccountBlockedTitle => '先にウォレットの残高を移動してください';

  @override
  String get walletDeleteAccountBlockedBalance =>
      'ウォレットにecashのsatが残っています。アカウントを削除する前に残高を出金またはエクスポートしてください — 削除した署名鍵は復元できません。';

  @override
  String get walletDeleteAccountBlockedPending =>
      'ウォレットの支払いがバックグラウンドで処理中です。アカウントを削除する前に、ウォレットを開いて完了するまで更新してください。';

  @override
  String get walletDeleteAccountBlockedExport =>
      'まだ受け取られていないエクスポート済みのCashuトークンがあります。アカウントを削除する前に状態を確認するか取り戻してください。';

  @override
  String get walletDeleteAccountBlockedUnreadable =>
      'この端末にローカルウォレットファイルが存在しますが、暗号化キーを読み取れませんでした。アカウントを削除する前にウォレットを確認してください。';

  @override
  String get walletOpenWalletAction => 'ウォレットを開く';

  @override
  String get walletCustodyDisclosure =>
      'ecash残高はDivineではなくお使いのCashuミントによって保管されます。ミントが停止したりトークンの換金を中止した場合、Divineは資金を復旧できません。';

  @override
  String get walletWithdrawOnlyNotice =>
      'このアカウントではZapの送信と新規入金が無効です。残っている残高の出金とエクスポートは引き続き行えます。';

  @override
  String get walletTakeBackTokenAction => '取り戻す';

  @override
  String get walletReviewPaymentAction => '支払いを確認';

  @override
  String get walletReviewTokenAction => 'トークンを確認';

  @override
  String get walletPreviewAmountLabel => '金額';

  @override
  String get walletWithdrawFeeReserveLabel => '最大手数料リザーブ';

  @override
  String get walletPreviewMintLabel => 'ミント';

  @override
  String get walletEditInputAction => '編集';

  @override
  String walletUnfamiliarMintWarning(String mintHost) {
    return 'このトークンは未登録のミント（$mintHost）から発行されています。信頼できるミントのトークンのみ受け取ってください。';
  }

  @override
  String get walletDeleteAccountBlockedDeposit =>
      'まだ有効期限内のLightning入金インボイスがあります。アカウントを削除する前にウォレットを開いて支払い状況を確認してください。';

  @override
  String walletDeleteAccountBlockedBalanceAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'ウォレットにまだ $count sats が残っています。アカウントを削除する前に残高を出金またはエクスポートしてください — 削除した署名鍵は復元できません。',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountAnywayAction => 'このまま削除';

  @override
  String get walletDeleteAccountForfeitTitle => 'ウォレット残高を永久に失いますか？';

  @override
  String get walletDeleteAccountForfeitWarning =>
      'このアカウントを削除すると署名鍵が永久に消去されます。残っているecash残高や処理中の支払いは永久に失われ、Divineでも復旧できません。';

  @override
  String walletDeleteAccountForfeitWarningAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'このアカウントを削除すると署名鍵が永久に消去されます。残りの $count sats は永久に失われ、Divineでも復旧できません。',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountConfirmForfeitAction => '残高を放棄して削除';

  @override
  String get yearInReviewTitle => 'ループで振り返る2026年';

  @override
  String get yearInReviewUnavailable => '振り返りを表示できません。';

  @override
  String yearInReviewThrough(String date) {
    return '$dateまで';
  }

  @override
  String get yearInReviewIncludeStats => '自分の数字を表示';

  @override
  String yearInReviewTopVideos(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '私の動画の「いいね」数トップ$countString';
  }

  @override
  String get yearInReviewTagline => '次のループでまた会いましょう。';

  @override
  String get yearInReviewPreview => '振り返りを作る';

  @override
  String get yearInReviewSharePost => '投稿をシェア';

  @override
  String get yearInReviewPublicPost => '誰でもこの投稿を視聴してシェアできます。';

  @override
  String get yearInReviewPost => 'Divineに投稿';

  @override
  String get yearInReviewCommunity => 'ループで振り返るDivineの一年';

  @override
  String get yearInReviewPosts => '投稿した動画';

  @override
  String yearInReviewApproximateValue(String count) {
    return '≈$count';
  }

  @override
  String yearInReviewViewersSince(String date) {
    return '$date以降に見てくれた人';
  }

  @override
  String get yearInReviewClipsUnavailable => '利用できない動画があったため、振り返りから除外しました。';

  @override
  String get watchHistoryTitle => '視聴履歴';

  @override
  String get watchHistorySettingsSubtitle => 'このデバイスで見た動画';

  @override
  String get watchHistoryEmptyTitle => 'まだ何も見ていません';

  @override
  String get watchHistoryEmptyMessage => '見た動画がここに表示されるので、あとからまた探せます。';

  @override
  String get watchHistoryClearLabel => '視聴履歴を消去';

  @override
  String get watchHistoryClearConfirmTitle => '視聴履歴を消去しますか？';

  @override
  String get watchHistoryClearConfirmMessage =>
      'このデバイスから削除され、元に戻せません。すでに見た動画がフィードにまた表示されることがあります。';

  @override
  String get watchHistoryClearConfirmButton => '消去';

  @override
  String get watchHistoryClearFailed => '視聴履歴を消去できませんでした。もう一度お試しください。';

  @override
  String get desktopRailActivity => 'アクティビティ';

  @override
  String get desktopRailLibrary => 'ライブラリ';

  @override
  String get desktopRailCreate => '作成';

  @override
  String get desktopToggleAutoAdvance => '自動送り';

  @override
  String get desktopToggleReactions => 'リアクション';

  @override
  String get desktopAboutMadeWith => '一緒に作った人';

  @override
  String get desktopProvenanceVerified => '確認済み';

  @override
  String get desktopProvenanceRecordedInDivine =>
      'Divineのカメラで撮影し、端末上で署名されています。';

  @override
  String get desktopProvenanceHowWeVerify => '確認方法';

  @override
  String get desktopMenuComment => 'コメント';

  @override
  String get desktopCopyLink => 'リンクをコピー';

  @override
  String get desktopShareTitle => 'ループをシェア';

  @override
  String get desktopShareSendTo => '送信先';

  @override
  String get desktopShareSaveToLibrary => 'ライブラリに保存';

  @override
  String get desktopShareEscToClose => 'Escで閉じる';

  @override
  String get desktopCreatorLatestLoops => '最新のループ';

  @override
  String get desktopCreatorOpenProfile => 'プロフィールを開く';

  @override
  String desktopCreatorFollowedByOne(String name) {
    return '$nameさんがフォロー中';
  }

  @override
  String desktopCreatorFollowedByTwo(String first, String second) {
    return '$firstさんと$secondさんがフォロー中';
  }

  @override
  String desktopCreatorFollowedByMore(
    String first,
    String second,
    String count,
  ) {
    return '$firstさん、$secondさん、他$count人がフォロー中';
  }

  @override
  String get profileConfirmedBadgeTitle => '確認済みプロフィール';

  @override
  String get profileConfirmedBadgeSemanticHint => 'このプロフィールの確認方法を表示します';

  @override
  String get profileConfirmedSheetSubtitle => 'このプロフィールは以下のアカウントの管理を確認済みです。';

  @override
  String get profileConfirmedAccountControlDisclaimer =>
      'Divine Confirmationは連携済みアカウントの管理を確認するものであり、法的な本人確認ではありません。';

  @override
  String profileConfirmedAccountOpenSemanticLabel(
    String platform,
    String identity,
  ) {
    return '$identityの$platformプロフィールを開く';
  }

  @override
  String get profileLinkedAccountsHeading => '連携済みアカウント';
}
