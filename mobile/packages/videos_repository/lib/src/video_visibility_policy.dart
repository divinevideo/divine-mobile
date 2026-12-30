// ABOUTME: Decides which videos a viewer sees, the same way for videos read
// ABOUTME: from a relay and from the Funnelcake REST API.

import 'package:models/models.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:videos_repository/videos_repository.dart';

/// Reasons a feed can safely explain without retaining any hidden posts.
enum FeedHiddenReason {
  /// No accepted camera proof.
  camera,

  /// Media served outside Divine.
  hosting,

  /// Content labels or safety rules.
  content,

  /// The viewer limits the feed to square videos.
  shape,

  /// A block or mute the viewer can undo.
  blocked,

  /// Nothing the viewer can change: deleted, expired, unplayable, a reply only
  /// its thread shows, or a block they cannot undo.
  unavailable,
}

/// The rules of [VideoVisibilityPolicy], in the order it checks them.
enum VideoVisibilityRule {
  /// The author, or an account that reposted the video, is blocked or muted.
  blocked,

  /// A reply its creator kept out of feeds.
  threadOnlyReply,

  /// The video names no media.
  missingMedia,

  /// The media is not served over HTTPS, so no released app can load it.
  insecureMedia,

  /// The NIP-40 expiration has passed.
  expired,

  /// This device found the media gone.
  unavailable,

  /// The viewer turned off where the video comes from: media Divine does not
  /// host, or footage no camera vouches for.
  source,

  /// A content label the viewer's settings or age, or Divine itself, hides.
  contentLabel,

  /// The viewer turned off the video's shape.
  feedShape;

  /// Whether this rule follows from what the viewer chose to see, rather than
  /// from the video itself or from a block.
  bool get isViewerSetting => switch (this) {
    source || contentLabel || feedShape => true,
    blocked ||
    threadOnlyReply ||
    missingMedia ||
    insecureMedia ||
    expired ||
    unavailable => false,
  };
}

/// What [VideoVisibilityPolicy] decides about a video.
///
/// `visible` is the video carrying the labels its warning overlay names, or
/// null when `hiddenBy` names the first rule that hides it.
typedef VideoVisibilityDecision = ({
  VideoEvent? visible,
  VideoVisibilityRule? hiddenBy,
});

/// Decides whether a video's content labels hide it, and which of them its
/// warning overlay names when they do not.
typedef VideoLabelResolver =
    ({bool hide, List<String> warnLabels}) Function(VideoEvent video);

/// Decides which videos the viewer sees.
///
/// Relay and REST reads both ask this policy, so the same rules decide
/// whichever way a video arrives. A rule can only judge what the read carried:
/// some API lists leave out a video's tags. The rules are the values of
/// [VideoVisibilityRule] and are checked in that order. The app supplies the
/// ones that depend on the viewer; a rule it leaves out hides nothing.
///
/// A deleted video is not judged here: whoever holds the deletions drops it.
class VideoVisibilityPolicy {
  /// Creates a policy from the rules that depend on the viewer.
  ///
  /// Each callback reads the viewer's current settings when it is called, so
  /// one policy stays correct while they change.
  const VideoVisibilityPolicy({
    BlockedVideoFilter? isAuthorBlocked,
    BlockedVideoFilter? isReposterBlocked,
    BlockedVideoFilter? canUnblock,
    bool Function(String videoId)? isUnavailable,
    VideoContentFilter? isSourceHidden,
    FeedHiddenReason Function(VideoEvent)? hiddenSourceReason,
    VideoLabelResolver? resolveLabels,
    VideoContentFilter? isShapeHidden,
    bool Function(Event repost)? isRepostHiddenByLabels,
  }) : _isAuthorBlocked = isAuthorBlocked,
       _isReposterBlocked = isReposterBlocked,
       _canUnblock = canUnblock,
       _isUnavailable = isUnavailable,
       _isSourceHidden = isSourceHidden,
       _hiddenSourceReason = hiddenSourceReason,
       _resolveLabels = resolveLabels,
       _isShapeHidden = isShapeHidden,
       _isRepostHiddenByLabels = isRepostHiddenByLabels;

  /// Hosts that may serve plain HTTP, for the local development stack.
  ///
  /// Matches what the native configs allow:
  ///   - mobile/android/app/src/main/res/xml/network_security_config.xml
  ///   - mobile/ios/Runner/Info.plist (NSAllowsLocalNetworking)
  ///   - mobile/macos/Runner/Info.plist (NSAllowsLocalNetworking)
  static const _loopbackHosts = {'10.0.2.2', 'localhost', '127.0.0.1'};

  final BlockedVideoFilter? _isAuthorBlocked;
  final BlockedVideoFilter? _isReposterBlocked;
  final BlockedVideoFilter? _canUnblock;
  final bool Function(String videoId)? _isUnavailable;
  final VideoContentFilter? _isSourceHidden;
  final FeedHiddenReason Function(VideoEvent)? _hiddenSourceReason;

  final VideoLabelResolver? _resolveLabels;
  final VideoContentFilter? _isShapeHidden;
  final bool Function(Event repost)? _isRepostHiddenByLabels;

  /// Explains a decision already made for [video]. The app owns the two
  /// independent source preferences, so only it can name the matching one.
  FeedHiddenReason hiddenReasonFor(
    VideoEvent video,
    VideoVisibilityRule rule,
  ) => switch (rule) {
    VideoVisibilityRule.source =>
      _hiddenSourceReason?.call(video) ?? FeedHiddenReason.content,
    VideoVisibilityRule.contentLabel => FeedHiddenReason.content,
    VideoVisibilityRule.feedShape => FeedHiddenReason.shape,
    // The viewer must never learn that someone else blocked them.
    VideoVisibilityRule.blocked =>
      _isBlockedByViewer(video)
          ? FeedHiddenReason.blocked
          : FeedHiddenReason.unavailable,
    VideoVisibilityRule.threadOnlyReply ||
    VideoVisibilityRule.missingMedia ||
    VideoVisibilityRule.insecureMedia ||
    VideoVisibilityRule.expired ||
    VideoVisibilityRule.unavailable => FeedHiddenReason.unavailable,
  };

  /// Whether videos by [pubkey] are hidden, for a caller that can skip an
  /// event before parsing it.
  bool isAuthorBlocked(String pubkey) =>
      pubkey.isNotEmpty && (_isAuthorBlocked?.call(pubkey) ?? false);

  /// Whether a block or mute hides [video], and no other rule: what still
  /// applies to a video the viewer chose to see past their settings.
  bool isBlocked(VideoEvent video) =>
      isAuthorBlocked(video.pubkey) || _reposters(video).any(_isReposterHidden);

  static List<String> _reposters(VideoEvent video) => [
    ?video.reposterPubkey,
    ...?video.reposterPubkeys,
  ];

  bool _isReposterHidden(String pubkey) =>
      pubkey.isNotEmpty && (_isReposterBlocked?.call(pubkey) ?? false);

  /// Whether the viewer's own block or mute hides [video].
  bool _isBlockedByViewer(VideoEvent video) {
    final canUnblock = _canUnblock;
    if (canUnblock == null) return false;
    return (isAuthorBlocked(video.pubkey) && canUnblock(video.pubkey)) ||
        _reposters(video).where(_isReposterHidden).any(canUnblock);
  }

  /// Whether a block, a mute or the viewer's source settings hide [video], and
  /// no other rule: what applies to a video shown on its own, such as one
  /// shared in a chat or already playing.
  bool isBlockedOrSourceHidden(VideoEvent video) =>
      isBlocked(video) || _comesFromHiddenSource(video);

  /// Whether [video] names both the root and the parent it answers, and its
  /// creator did not also share it to feeds, whatever the other rules say.
  static bool isThreadOnlyReply(VideoEvent video) {
    if (video.eventKind != EventKind.videoVertical) return false;
    final tags = video.rawTags;
    bool names(String tag) => tags[tag]?.isNotEmpty ?? false;
    return (names('E') || names('A')) &&
        (names('e') || names('a')) &&
        tags[videoReplyVisibilityTagName] != videoReplyVisibilityFeedValue;
  }

  /// Whether the content labels on [video] hide it, whatever the other rules
  /// say: which loaded videos go when the viewer withdraws the 18+
  /// confirmation.
  bool isHiddenByLabels(VideoEvent video) =>
      _resolveLabels?.call(video).hide ?? false;

  /// Whether the content labels on [repost] itself, a kind 16 event, hide it.
  ///
  /// The video it names carries its own labels and is judged on its own.
  bool isRepostHiddenByLabels(Event repost) =>
      _isRepostHiddenByLabels?.call(repost) ?? false;

  /// Applies every rule to [video], as a feed does.
  ///
  /// The flags leave one rule out each, for a surface it does not suit:
  /// * [ignoreBlocks]: a link the viewer opened, whose screen explains the
  ///   block itself.
  /// * [includeReplyOnly]: a thread, a profile, or a store of loaded videos
  ///   that such surfaces read.
  /// * [includeUnavailable]: a read that keeps what it loaded, because the
  ///   list showing it asks again and the media can come back.
  /// * [includeFeedShape]: false where the viewer, or a list's author, picked
  ///   the videos.
  ///
  /// With [applySettings] false, the rules that follow the viewer's settings
  /// are left to a later [decideBySettings]: a read that learns a video's
  /// proof verdict only after parsing it judges them once it knows.
  ///
  /// [now] is when to judge expiry; it defaults to the current time.
  VideoVisibilityDecision decide(
    VideoEvent video, {
    bool ignoreBlocks = false,
    bool includeReplyOnly = false,
    bool includeUnavailable = false,
    bool includeFeedShape = true,
    bool applySettings = true,
    DateTime? now,
  }) {
    if (!ignoreBlocks && isBlocked(video)) {
      return _hiddenBy(VideoVisibilityRule.blocked);
    }
    if (!includeReplyOnly && isThreadOnlyReply(video)) {
      return _hiddenBy(VideoVisibilityRule.threadOnlyReply);
    }
    if (!video.hasVideo) return _hiddenBy(VideoVisibilityRule.missingMedia);
    if (!_isLoadable(video.videoUrl!)) {
      return _hiddenBy(VideoVisibilityRule.insecureMedia);
    }
    if (_isExpired(video, now ?? DateTime.now())) {
      return _hiddenBy(VideoVisibilityRule.expired);
    }
    if (!includeUnavailable && (_isUnavailable?.call(video.id) ?? false)) {
      return _hiddenBy(VideoVisibilityRule.unavailable);
    }
    if (!applySettings) return (visible: video, hiddenBy: null);
    return decideBySettings(video, includeFeedShape: includeFeedShape);
  }

  /// Applies only the rules that follow the viewer's settings, for a video
  /// the other rules already allowed or do not concern.
  VideoVisibilityDecision decideBySettings(
    VideoEvent video, {
    bool includeFeedShape = true,
  }) {
    if (_comesFromHiddenSource(video)) {
      return _hiddenBy(VideoVisibilityRule.source);
    }
    final labels = _resolveLabels?.call(video);
    if (labels?.hide ?? false) {
      return _hiddenBy(VideoVisibilityRule.contentLabel);
    }
    if (includeFeedShape && (_isShapeHidden?.call(video) ?? false)) {
      return _hiddenBy(VideoVisibilityRule.feedShape);
    }
    return (
      visible: _withWarnings(video, labels?.warnLabels ?? const []),
      hiddenBy: null,
    );
  }

  static VideoVisibilityDecision _hiddenBy(VideoVisibilityRule rule) =>
      (visible: null, hiddenBy: rule);

  bool _comesFromHiddenSource(VideoEvent video) =>
      _isSourceHidden?.call(video) ?? false;

  /// Whether a released app may request [url].
  ///
  /// Android, iOS and macOS refuse plain HTTP to any host but loopback
  /// (#3358). The player takes that refusal for a passing failure and would
  /// keep an unplayable video on screen, so it is hidden instead (#3836).
  static bool _isLoadable(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.host.isEmpty) return false;
    return uri.isScheme('https') ||
        (uri.isScheme('http') && _loopbackHosts.contains(uri.host));
  }

  static bool _isExpired(VideoEvent video, DateTime now) {
    final expiration = video.expirationTimestamp;
    return expiration != null &&
        now.millisecondsSinceEpoch ~/ 1000 >= expiration;
  }

  static VideoEvent _withWarnings(VideoEvent video, List<String> labels) {
    final current = video.warnLabels;
    final isCurrent =
        current.length == labels.length &&
        current.indexed.every((entry) => entry.$2 == labels[entry.$1]);
    return isCurrent ? video : video.copyWith(warnLabels: labels);
  }
}
