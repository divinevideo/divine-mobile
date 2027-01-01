// ABOUTME: Canonical route path constants and builders for every named route, plus the auth query keys
// ABOUTME: Leaf module with no imports, so non-UI layers can read paths without pulling in screens

/// Canonical location strings for the app's named routes.
///
/// These used to live as `static const path` members on the screen widgets
/// themselves, which forced anything that needed a path — including the route
/// parser in `page_context_provider.dart` — to import 57 screens, and through
/// them the `app_providers` barrel. Keeping the strings here instead lets the
/// parser, and the providers that watch it, stay free of UI imports.
///
/// Screens still expose their own `path` members as thin delegates to these
/// values, so existing `SomeScreen.path` call sites are unaffected.
abstract final class RoutePaths {
  static const challenge = '/challenges/:naddr';
  static const challenges = '/challenges';
  static String challengeFor(String naddr) =>
      '/challenges/${Uri.encodeComponent(naddr)}';
  static const shortLink = '/l/:code';
  static String shortLinkForCode(String code) => '/l/$code';
  static const profileUsername = '/u/:username';
  static String profileUsernameFor(String username) => '/u/$username';
  static const accountDeletionRecovery = '/account-deletion-recovery';
  static const announcementDetailBase = '/announcements';
  static const appLanguage = '/app-language';
  static const appearanceSettings = '/appearance-settings';
  static const appsDirectory = '/apps';
  static const badges = '/badges';
  static const blossomSettings = '/blossom-settings';
  static const blueskySettings = '/bluesky-settings';
  static const chat = '/chat';
  static const clipRecovery = '/clip-recovery';
  static const collabRoomBase = '/collab-room';
  static const collabRoom = '$collabRoomBase/:roomId';
  static const collabRoomPart = '$collabRoom/part';
  static const contentFilters = '/content-filters';
  static const contentPreferences = '/content-preferences';
  static const createPeopleList = '/people-lists/new';
  static const creatorAnalytics = '/creator-analytics';
  static const yearInReview = '/year-in-review';

  /// Every series a creator made, behind "See all" on their profile's
  /// series shelf.
  static const creatorSeries = '/series/:pubkey';

  /// Adds the signed-in creator's published videos to one of their series.
  static const seriesAddEpisodes = '/series/:pubkey/:listId/add-episodes';

  /// Reorders, removes and adds the episodes of one of the signed-in creator's
  /// series.
  static const seriesManageEpisodes = '/series/:pubkey/:listId/episodes';
  static const crosspostingSettings = '/crossposting-settings';
  static const curatedListFeedBase = '/list';
  static const developerOptions = '/developer-options';
  static const discoverLists = '/discover-lists';

  /// PROTOTYPE (#8076). Remove with the prototype.
  static const dmInboxTabsPrototype = '/developer-options/dm-inbox-tabs';
  static const emailVerification = '/verify-email';
  static const explore = '/explore';
  static const explorePopular = '$explore/tab/popular';
  static const followersBase = '/followers';
  static const followedHashtags = '/followed-hashtags';
  static const followingBase = '/following';

  /// Subject segment of [followingNew].
  ///
  /// The route parses as a `RouteType.following` context whose subject is
  /// this literal, so callers that must recognize the campaign landing
  /// compare against this instead of a bare string.
  static const followingNewSubject = 'new';
  static const followingNew = '$followingBase/$followingNewSubject';
  static const generalSettings = '/general-settings';
  static const hashtagBase = '/hashtag';
  static const inbox = '/inbox';
  static const inviteFriends = '/invite-friends';
  static const keyImport = '/import-key';
  static const keyManagement = '/key-management';
  static const legal = '/legal';
  static const libraryBackup = '/library-backup';
  static const libraryClips = '/clips';
  static const libraryClipsOnly = '/clips-only';
  static const libraryDrafts = '/drafts';
  static const librarySeriesGuide = '/library/series-guide';
  static const libraryNewSeries = '/library/new-series';
  static const librarySounds = '/sounds';
  static const addSound = '$librarySounds/$addSoundSubpath';
  static const addSoundSubpath = 'add';
  static const messageRequests = '/inbox/message-requests';
  static const minorAccountReview = '/account-review';
  static const minorAccountReviewWelcome = '/account-review/welcome';
  static const monetizationLinksSettings = '/settings/monetization-links';
  static const monetizationLinksSettingsSubpath = 'monetization-links';
  static const nip05Settings = '/nostr-settings/$nip05SettingsSubpath';
  static const nip05SettingsSubpath = 'nip05';
  static const nostrConnect = '/nostr-connect';
  static const nostrSettings = '/nostr-settings';
  static const notificationSettings = '/notification-settings';
  static const notifications = '/notifications';
  static const originalSoundDetailBase = '/original-sound';
  static const otherProfile = '/profile-view';
  static const pooledFullscreenVideoFeed = '/pooled-video-feed';
  static const privacySettings = '/settings/privacy';

  /// One of the viewer's own hidden videos, by its `d` value.
  static const privateVideo = '/private-video/:dTag';
  static const profile = '/profile';
  static const profileUnavailablePins = '/profile/:npub/unavailable-pins';

  /// Searches the videos of one profile.
  static const profileVideoSearch = '/profile-search/:pubkey';
  static const profileSetupEdit = '/edit-profile';
  static const relayDiagnostic = '/relay-diagnostic';
  static const relaySettings = '/relay-settings';
  static const resetPassword = '/reset-password';

  /// The router's redirect and route normalizer decide where this lands.
  static const root = '/';

  static const findPeople = '/find-people';

  static const safetySettings = '/safety-settings';
  static const secureAccount = '/secure-account';
  static const settings = '/settings';
  static const settingsAccount = '/settings/account';
  static const settingsAppPreferences = '/settings/app-preferences';
  static const settingsViewing = '/settings/viewing';
  static const settingsCreating = '/settings/creating';
  static const settingsConnections = '/settings/connections';
  static const settingsNostrNetwork = '/settings/connections/nostr';
  static const settingsHelpAbout = '/settings/help-about';
  static const soundDetailBase = '/sound';
  static const storageManagement = '/storage-management';
  static const storageFixProblems =
      '$storageManagement/$storageFixProblemsSubpath';
  static const storageFixProblemsSubpath = 'fix-problems';
  static const storageVideoCache =
      '$storageManagement/$storageVideoCacheSubpath';
  static const storageVideoCacheSubpath = 'video-cache';
  static const subtitleEditor = '/subtitle-edit';
  static const accountStatus = '/settings/account-status';
  static const accountStatusSubpath = 'account-status';
  static const questionAnswerBase = '/question-answer';
  static const questionAnswer = '$questionAnswerBase/:pubkey';
  static const supportCenter = '/support-center';
  static const supportReportBug = '/support-center/report-bug';
  static const videoDetailBase = '/video';

  /// Query that holds a video route to one author.
  ///
  /// The same name as `divineVideoAuthorQueryParameter` in `package:models`,
  /// which share links carry; this module stays import-free, so a test pins
  /// the two together.
  static const videoAuthorQueryParameter = 'author';

  /// Where the editor saves a published series as one video. Below
  /// [videoMetadata], so it counts as the same step of the creation flow.
  static const seriesVideoSave = '$videoMetadata/series-video';
  static const videoEditor = '/video-editor';
  static const videoMetadata = '/video-metadata';
  static const videoMetadataEdit = '/video-edit';
  static const videoRecorder = '/video-recorder';
  static const videoRepliesBase = '/video-replies';
  static const videoReplies = '$videoRepliesBase/:videoId';
  static const wallet = '/wallet';

  /// The videos the viewer watched on this device.
  static const watchHistory = '/watch-history';
  static const welcome = '/welcome';
  static const welcomeLoginOptions = '/welcome/login-options';
  static const welcomeResetPassword = '$welcomeLoginOptions/reset-password';

  static String announcementDetailForId(String id) =>
      '$announcementDetailBase/${Uri.encodeComponent(id)}';
  static String appDetailForSlug(String slug) => '$appsDirectory/$slug';
  static String categoryGalleryFor(String categoryName) {
    return '/categories/${Uri.encodeComponent(categoryName)}';
  }

  static String collabRoomFor(String roomId) => '$collabRoomBase/$roomId';
  static String collabRoomPartFor(String roomId) =>
      '$collabRoomBase/$roomId/part';
  static String conversationForId(String id) => '$inbox/conversation/$id';

  /// The members of the group conversation [id].
  static String groupMembersForId(String id) =>
      '${conversationForId(id)}/members';

  /// The screen that renames the group conversation [id].
  static String renameGroupForId(String id) => '${conversationForId(id)}/name';

  /// A curated list at the web's address, `/list/{pubkey}/{listId}`. With
  /// [play], the list opens playing the video at that position in the list as
  /// stored, which is not the order a regular list is shown in.
  static String curatedListByAuthorFor({
    required String pubkey,
    required String listId,
    int? play,
  }) {
    final path =
        '$curatedListFeedBase/${Uri.encodeComponent(pubkey)}'
        '/${Uri.encodeComponent(listId)}';
    return play == null ? path : '$path?play=$play';
  }

  /// Every series by the creator with [pubkey], `/series/{pubkey}`.
  static String creatorSeriesFor(String pubkey) =>
      '/series/${Uri.encodeComponent(pubkey)}';

  /// The picker that adds published videos to the series [listId] of the
  /// signed-in creator [pubkey].
  static String seriesAddEpisodesFor({
    required String pubkey,
    required String listId,
  }) =>
      '${creatorSeriesFor(pubkey)}/${Uri.encodeComponent(listId)}'
      '/add-episodes';

  /// The list that reorders, removes and adds episodes of the series [listId]
  /// of the signed-in creator [pubkey].
  static String seriesManageEpisodesFor({
    required String pubkey,
    required String listId,
  }) => '${creatorSeriesFor(pubkey)}/${Uri.encodeComponent(listId)}/episodes';

  /// A people list at the web's address, `/people-lists/{pubkey}/{listId}`,
  /// beside [curatedListByAuthorFor]: the shape `divine.video` routes and the
  /// one the Share action sends. It is not an in-app location; the deep-link
  /// service maps a link in this shape onto [peopleListForId] with the author
  /// as its `owner` query.
  static String peopleListByAuthorFor({
    required String pubkey,
    required String listId,
  }) {
    return '/people-lists/${Uri.encodeComponent(pubkey)}'
        '/${Uri.encodeComponent(listId)}';
  }

  /// Members view of a people list. [ownerPubkey] (lowercase hex) rides as
  /// a query param so a discovered list — one the viewer does not own — can
  /// be resolved from relays instead of the owner-scoped local state.
  static String peopleListForId(String listId, {String? ownerPubkey}) {
    final base = '/people-lists/${Uri.encodeComponent(listId)}';
    if (ownerPubkey == null) return base;
    return '$base?owner=${Uri.encodeComponent(ownerPubkey)}';
  }

  /// Full roster of a people list, behind the list's "View all".
  /// [ownerPubkey] rides along exactly as for [peopleListForId].
  static String peopleListMembersForId(String listId, {String? ownerPubkey}) {
    final base = '/people-lists/${Uri.encodeComponent(listId)}/members';
    if (ownerPubkey == null) return base;
    return '$base?owner=${Uri.encodeComponent(ownerPubkey)}';
  }

  /// Full-screen own-list picker. Encode the original d-tag exactly once.
  static String peopleListAddPeopleForId(String listId) =>
      '/people-lists/${Uri.encodeComponent(listId)}/add-people';

  /// Metadata editor for the viewer's own people list.
  static String peopleListEditForId(String listId) =>
      '/people-lists/${Uri.encodeComponent(listId)}/edit';

  static String curatedListFeedForId(String listId) {
    final encodedId = Uri.encodeComponent(listId);
    return '$curatedListFeedBase/$encodedId';
  }

  static String exploreForIndex(int? index) =>
      index == null ? explore : '$explore/$index';

  /// One post's analytics, nested under [creatorAnalytics]. [coordinate] is
  /// the post's `kind:pubkey:d-tag` address, for when its event id no longer
  /// resolves after an edit.
  static String postAnalytics(String videoId, {String? coordinate}) {
    final base = '$creatorAnalytics/${Uri.encodeComponent(videoId)}';
    if (coordinate == null) return base;
    return '$base?coordinate=${Uri.encodeQueryComponent(coordinate)}';
  }

  /// The featured Explore tab bound to the campaign feed [feedId], which shows
  /// that feed or an unavailable state and never another featured feed.
  ///
  /// `featured` is the internal tab name, not a server slug; Explore ignores
  /// that segment while `campaignFeedId` is set.
  static String exploreFeaturedCampaign(String feedId) => Uri(
    path: '$explore/tab/featured',
    queryParameters: {ExploreQueryParameters.campaignFeedId: feedId},
  ).toString();

  static String followersForPubkey(String pubkey) => '$followersBase/$pubkey';
  static String followingForPubkey(String pubkey) => '$followingBase/$pubkey';
  static String hashtagForTag(String tag) {
    final encodedTag = Uri.encodeComponent(tag);
    return '$hashtagBase/$encodedTag';
  }

  static String notificationsForIndex([int? index]) =>
      index == null ? notifications : '$notifications/$index';
  static String originalSoundDetailForPubkey(String pubkey) =>
      '$originalSoundDetailBase/$pubkey';
  static String otherProfileForNpub(String npub) => '$otherProfile/$npub';
  static String profileForIndex(String npub, int index) =>
      '$profile/$npub/$index';
  static String profileForNpub(String npub) => '$profile/$npub';

  static String questionAnswerFor(String pubkey) =>
      '$questionAnswerBase/${Uri.encodeComponent(pubkey)}';

  static String privateVideoFor(String dTag) =>
      '/private-video/${Uri.encodeComponent(dTag)}';

  static String profileVideoSearchFor(String pubkey) =>
      '/profile-search/${Uri.encodeComponent(pubkey)}';

  static String profileUnavailablePinsForNpub(String npub) =>
      '$profile/$npub/unavailable-pins';
  static String soundDetailForId(String id) =>
      '$soundDetailBase/${Uri.encodeComponent(id)}';
  static String subtitleEditorFor(String videoId) =>
      '$subtitleEditor/${Uri.encodeComponent(videoId)}';

  /// The detail route for [id], held to [author] when one is given.
  ///
  /// [author] goes in the same `author` query a shared link carries, so the
  /// lookup cannot answer with another account's video under the same `d`
  /// tag (#10929).
  static String videoDetailForId(String id, {String? author}) {
    final path = '$videoDetailBase/${Uri.encodeComponent(id)}';
    if (author == null || author.isEmpty) return path;
    return '$path?$videoAuthorQueryParameter='
        '${Uri.encodeQueryComponent(author)}';
  }

  static String videoFeedForIndex(int index) => '/home/$index';
  static String videoRepliesFor(String videoId) =>
      '$videoRepliesBase/${Uri.encodeComponent(videoId)}';
  static String videoMetadataEditFor(String videoId) =>
      '$videoMetadataEdit/${Uri.encodeComponent(videoId)}';
}

/// Query-parameter keys the Explore routes read.
abstract final class ExploreQueryParameters {
  /// Featured-feed configuration id a campaign push requires.
  static const campaignFeedId = 'campaignFeedId';
}

/// Query-parameter keys the authentication routes read and write.
///
/// Reset emails link with `token` and `email`, and verification emails with
/// `token`, so change those only together with the backend that sends them.
/// They live here because the deep-link services may import this file and
/// nothing else in `router/`.
abstract final class AuthQueryParameters {
  static const attempt = 'attempt';
  static const selectedPubkey = 'selectedPubkey';
  static const email = 'email';
  static const recovery = 'recovery';
  static const method = 'method';
  static const error = 'error';
  static const token = 'token';
  static const deviceCode = 'deviceCode';
  static const verifier = 'verifier';
  static const restored = 'restored';
}
