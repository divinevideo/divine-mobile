// ABOUTME: Service for handling universal/deep links from divine.video URLs
// ABOUTME: Parses video and profile URLs and routes to appropriate screens

import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:models/models.dart'
    show NIP71VideoKinds, NostrHexUtils, divineVideoAuthorQueryParameter;
import 'package:nostr_sdk/nip19/nip19_tlv.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:openvine/features/challenges/challenge_link.dart';
import 'package:openvine/features/challenges/challenge_test_build.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/divine_profile_url.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/utils/people_list_owner.dart';
import 'package:openvine/utils/public_identifier_normalizer.dart';
import 'package:openvine/utils/relay_url_utils.dart';
import 'package:openvine/utils/sensitive_uri_for_logs.dart';
import 'package:openvine/utils/short_link_url.dart';
import 'package:people_lists_repository/people_lists_repository.dart'
    show Nip51PeopleListCodec;
import 'package:unified_logger/unified_logger.dart';

/// Types of deep links supported by the app
enum DeepLinkType {
  challenge,
  shortLink,
  video,
  profile,
  profileUsername,
  hashtag,
  search,
  list,
  peopleList,
  series,
  savedVideos,
  postAnalytics,
  signerCallback,
  unknown,
}

/// The addressed view of a people list. Canonical author/d-tag URLs always
/// select detail, even when their d-tag is `members` or `add-people`.
enum PeopleListLinkView { detail, members, addPeople }

/// [value] with any Nostr private key in it redacted, for [DeepLink.toString].
///
/// Link segments are untrusted input, and a pasted nsec can sit where a
/// public id belongs (#10385). A `Log` line needs nothing extra, because the
/// log sink redacts keys itself; `toString` can be printed anywhere.
String _forLogs(String? value) =>
    value == null ? 'null' : redactNostrPrivateKeys(value);

/// Represents a parsed deep link
class DeepLink {
  const DeepLink({
    required this.type,
    this.videoRef,
    this.videoAuthor,
    this.challengeNaddr,
    this.shortCode,
    this.npub,
    this.username,
    this.hashtag,
    this.searchTerm,
    this.listPubkey,
    this.listId,
    this.postEventId,
    this.postCoordinate,
    this.peopleListView = PeopleListLinkView.detail,
    this.signerCallbackRelay,
    this.index,
    this.autoOpenComments = false,
  });

  final DeepLinkType type;
  final String? shortCode;
  final String? challengeNaddr;

  /// Raw `/video/:id` route reference from the incoming URL.
  ///
  /// This may be a hex event ID, a first-party stable ID / d-tag, or a
  /// NIP-19 reference such as `note1`, `nevent1`, or `naddr1`.
  final String? videoRef;

  /// Lowercase hex author a `/video/:id?author=` link names, so the video
  /// opens from that account rather than from whichever account posted last
  /// under the same `d` tag (#10929). Null when absent or not a hex pubkey.
  final String? videoAuthor;
  final String? npub;

  /// Canonical Divine username from `/u/{username}` or `{username}.divine.video`.
  final String? username;
  final String? hashtag;
  final String? searchTerm;

  /// Author pubkey of a `/list/:pubkey/:listId` link, or the creator of a
  /// `/series/:pubkey` link, normalized to lowercase hex (NIP-51 kind 30005
  /// lists are addressed by author + d-tag).
  final String? listPubkey;

  /// The d-tag identifier of an authored video-list or people-list link.
  final String? listId;

  /// Hex event id of a `divine:///post-analytics/:id` link: the post's first
  /// event, as the Live Activity knew it.
  final String? postEventId;

  /// The post's `kind:pubkey:d-tag` address from that link's `coordinate`
  /// query, which still resolves after an edit retires [postEventId]. Null
  /// when absent or not shaped like an address.
  final String? postCoordinate;

  /// Query-qualified internal-shaped links may address the roster or picker.
  final PeopleListLinkView peopleListView;
  final String? signerCallbackRelay;
  final int? index; // Optional starting video index for playback.

  /// When true the video detail screen should open the comments section
  /// automatically (e.g. navigating from a reply notification).
  final bool autoOpenComments;

  @override
  String toString() {
    final indexStr = index != null ? ', index: $index' : '';
    switch (type) {
      case DeepLinkType.challenge:
        return 'DeepLink(type: challenge, naddr: ${_forLogs(challengeNaddr)})';
      case DeepLinkType.shortLink:
        return 'DeepLink(type: shortLink, code: ${_forLogs(shortCode)})';
      case DeepLinkType.video:
        final commentsStr = autoOpenComments ? ', autoOpenComments: true' : '';
        final authorStr = videoAuthor == null
            ? ''
            : ', videoAuthor: ${pubkeyForLogs(videoAuthor)}';
        return 'DeepLink(type: video, videoRef: ${_forLogs(videoRef)}'
            '$authorStr$commentsStr)';
      case DeepLinkType.profile:
        return 'DeepLink(type: profile, npub: ${pubkeyForLogs(npub)}$indexStr)';
      case DeepLinkType.profileUsername:
        return 'DeepLink(type: profileUsername, username: ${_forLogs(username)})';
      case DeepLinkType.hashtag:
        return 'DeepLink(type: hashtag, hashtag: ${_forLogs(hashtag)}$indexStr)';
      case DeepLinkType.search:
        return 'DeepLink(type: search, '
            'searchTerm: ${_forLogs(searchTerm)}$indexStr)';
      case DeepLinkType.list:
        return 'DeepLink(type: list, '
            'listPubkey: ${pubkeyForLogs(listPubkey)}, '
            'listId: ${_forLogs(listId)}$indexStr)';
      case DeepLinkType.peopleList:
        return 'DeepLink(type: peopleList, '
            'listPubkey: ${pubkeyForLogs(listPubkey)}, '
            'listId: ${_forLogs(listId)})';
      case DeepLinkType.series:
        return 'DeepLink(type: series, '
            'listPubkey: ${pubkeyForLogs(listPubkey)})';
      case DeepLinkType.savedVideos:
        return 'DeepLink(type: savedVideos)';
      case DeepLinkType.postAnalytics:
        return 'DeepLink(type: postAnalytics, '
            'postEventId: ${_forLogs(postEventId)}, '
            'postCoordinate: ${_forLogs(postCoordinate)})';
      case DeepLinkType.signerCallback:
        return 'DeepLink(type: signerCallback)';
      case DeepLinkType.unknown:
        return 'DeepLink(type: unknown)';
    }
  }
}

/// Service for handling universal/deep links
class DeepLinkService {
  DeepLinkService();

  final _appLinks = AppLinks();
  StreamSubscription? _subscription;
  final _controller = StreamController<DeepLink>.broadcast();

  /// Stream of parsed deep links
  Stream<DeepLink> get linkStream => _controller.stream;

  /// Initialize deep link handling
  Future<void> initialize() async {
    try {
      // Check if app was opened via deep link
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) {
        Log.info(
          '📱 App opened with deep link: ${redactUriStringForLogs(initialUri.toString())}',
          name: 'DeepLinkService',
          category: LogCategory.ui,
        );
        final deepLink = DeepLinkService.parseDeepLink(initialUri.toString());
        _controller.add(deepLink);
      } else {
        Log.debug(
          'No initial deep link present at startup',
          name: 'DeepLinkService',
          category: LogCategory.ui,
        );
      }

      // Listen for deep links while app is running
      _subscription = _appLinks.uriLinkStream.listen(
        (uri) {
          Log.info(
            '📱 Received deep link while running: ${redactUriStringForLogs(uri.toString())}',
            name: 'DeepLinkService',
            category: LogCategory.ui,
          );
          final deepLink = DeepLinkService.parseDeepLink(uri.toString());
          _controller.add(deepLink);
        },
        onError: (Object error, StackTrace stackTrace) {
          // The error's text can carry the raw link; its type is enough.
          Log.error(
            'Deep link stream error: ${error.runtimeType}',
            name: 'DeepLinkService',
            category: LogCategory.ui,
          );
        },
      );
    } catch (e) {
      Log.error(
        'Error initializing deep link service: $e',
        name: 'DeepLinkService',
        category: LogCategory.ui,
      );
    }
  }

  /// Parse a divine.video URL into a [DeepLink].
  ///
  /// Pure: no instance state is touched, safe to call from route redirects.
  static DeepLink parseDeepLink(String url) {
    try {
      final uri = Uri.parse(url);

      // The divine:// scheme splits on the authority. Every callback anyone
      // emits carries one — Divine mints `divine://nostrconnect`, and NIP-46
      // gives signers no say over the callback string beyond appending query
      // parameters — so the empty authority is free to address app routes.
      if (uri.scheme == 'divine') {
        if (uri.host.isEmpty) {
          return _parseCustomSchemeAppRoute(uri);
        }
        if (uri.host != _signerCallbackHost) {
          // Any app can open a custom scheme, so an authority we never mint
          // is untrusted input rather than a callback — classifying it as one
          // would hand a stranger the signer-callback side effects (#6733).
          Log.warning(
            'Ignoring divine:// URL with an unrecognised authority: '
            '${_describeUriForLogs(uri)}',
            name: 'DeepLinkService',
            category: LogCategory.ui,
          );
          return const DeepLink(type: DeepLinkType.unknown);
        }
        // Signer apps open this scheme to bring our app back to foreground
        // after the user approves the connection. We emit signerCallback so
        // listeners can trigger relay reconnection for the nostrconnect
        // session.
        Log.info(
          'Received NIP-46 signer callback: ${redactUriStringForLogs(url)}',
          name: 'DeepLinkService',
          category: LogCategory.auth,
        );
        return DeepLink(
          type: DeepLinkType.signerCallback,
          signerCallbackRelay: _validSignerCallbackRelay(
            uri.queryParameters['relay'],
          ),
        );
      }

      if (_isInternalAppRoute(uri, url)) {
        Log.debug(
          'Skipping internal app route during deep-link parse: '
          '${_describeUriForLogs(uri)}',
          name: 'DeepLinkService',
          category: LogCategory.ui,
        );
        return const DeepLink(type: DeepLinkType.unknown);
      }

      // Accept divine.video itself plus any subdomain
      // (login.divine.video, staging.divine.video, etc.). Sibling and
      // lookalike hosts like notdivine.video or divine.video.evil.com
      // must still be rejected.
      final host = uri.host.toLowerCase();
      final isDivineHost =
          host == 'divine.video' || host.endsWith('.divine.video');
      if (!isDivineHost) {
        final embeddedUri = _extractEmbeddedUri(uri);
        final wrappedTargetSuffix = embeddedUri == null
            ? ''
            : ', embeddedTarget=${_describeUriForLogs(embeddedUri)}';
        Log.warning(
          'Ignoring deep link from non-divine host: '
          '${_describeUriForLogs(uri)}$wrappedTargetSuffix',
          name: 'DeepLinkService',
          category: LogCategory.ui,
        );
        return const DeepLink(type: DeepLinkType.unknown);
      }

      final pathSegments = uri.pathSegments;
      if (challengesTestEnabled &&
          pathSegments.length == 2 &&
          pathSegments.first == 'challenges' &&
          (host == 'divine.video' || host == 'www.divine.video') &&
          ChallengeLink.parse(pathSegments[1]) != null) {
        return DeepLink(
          type: DeepLinkType.challenge,
          challengeNaddr: pathSegments[1],
        );
      }

      final shortCode = shortLinkCodeFor(uri);
      if (shortCode != null) {
        return DeepLink(type: DeepLinkType.shortLink, shortCode: shortCode);
      }

      // Handle /video/{videoRef} and legacy Vine /v/{legacyVineId}. The path
      // segment is preserved verbatim; downstream resolution accepts raw IDs,
      // stable IDs / d-tags, and NIP-19 refs.
      if (pathSegments.length == 2 &&
          (pathSegments[0] == 'video' || pathSegments[0] == 'v') &&
          pathSegments[1].isNotEmpty) {
        final videoRef = pathSegments[1];
        final author = uri.queryParameters[divineVideoAuthorQueryParameter];
        final videoAuthor = NostrHexUtils.isValidPubkey(author)
            ? author!.toLowerCase()
            : null;
        Log.info(
          '📱 Parsed video deep link ref: $videoRef, '
          'author: ${pubkeyForLogs(videoAuthor, whenNull: 'none')}',
          name: 'DeepLinkService',
          category: LogCategory.ui,
        );
        return DeepLink(
          type: DeepLinkType.video,
          videoRef: videoRef,
          videoAuthor: videoAuthor,
        );
      }

      // Handle /u/{userId} or /u/{userId}/play (with optional trailing slash):
      // - Public Nostr identifiers (npub, nprofile, 64-char hex) resolve
      //   synchronously to DeepLinkType.profile.
      // - Validated Divine usernames resolve asynchronously via
      //   DeepLinkType.profileUsername (/u/:username).
      final nonEmptySegments = pathSegments.where((s) => s.isNotEmpty).toList();
      if ((nonEmptySegments.length == 2 ||
              (nonEmptySegments.length == 3 &&
                  nonEmptySegments[2] == 'play')) &&
          nonEmptySegments[0] == 'u') {
        final normalized = normalizePublicIdentifier(
          nonEmptySegments[1].toLowerCase(),
        );
        if (normalized != null) {
          final npub = NostrKeyUtils.encodePubKey(normalized.hexPubkey);
          Log.info(
            '📱 Parsed /u/ profile deep link: ${pubkeyForLogs(npub)}',
            name: 'DeepLinkService',
            category: LogCategory.ui,
          );
          return DeepLink(type: DeepLinkType.profile, npub: npub);
        }
      }

      // Handle creator username profile URLs (`https://<username>.divine.video`
      // and `https://divine.video/u/<username>`, plus optional `/play`).
      final profileUsername = divineProfileUsernameForUri(uri);
      if (profileUsername != null) {
        Log.info(
          '📱 Parsed username profile deep link: $profileUsername',
          name: 'DeepLinkService',
          category: LogCategory.ui,
        );
        return DeepLink(
          type: DeepLinkType.profileUsername,
          username: profileUsername,
        );
      }

      // Handle /profile/{npub} or /profile/{npub}/{index}
      if ((pathSegments.length == 2 || pathSegments.length == 3) &&
          pathSegments[0] == 'profile') {
        final npub = pathSegments[1];
        final index = pathSegments.length == 3
            ? int.tryParse(pathSegments[2])
            : null;
        Log.info(
          '📱 Parsed profile deep link: ${pubkeyForLogs(npub)}'
          '${index != null ? " (index: $index)" : ""}',
          name: 'DeepLinkService',
          category: LogCategory.ui,
        );
        return DeepLink(type: DeepLinkType.profile, npub: npub, index: index);
      }

      // Handle /hashtag/{tag} or /hashtag/{tag}/{index}
      if ((pathSegments.length == 2 || pathSegments.length == 3) &&
          pathSegments[0] == 'hashtag') {
        final hashtag = pathSegments[1];
        final index = pathSegments.length == 3
            ? int.tryParse(pathSegments[2])
            : null;
        Log.info(
          '📱 Parsed hashtag deep link: $hashtag'
          '${index != null ? " (index: $index)" : ""}',
          name: 'DeepLinkService',
          category: LogCategory.ui,
        );
        return DeepLink(
          type: DeepLinkType.hashtag,
          hashtag: hashtag,
          index: index,
        );
      }

      // Handle /search/{term} or /search/{term}/{index}
      if ((pathSegments.length == 2 || pathSegments.length == 3) &&
          pathSegments[0] == 'search') {
        final searchTerm = pathSegments[1];
        final index = pathSegments.length == 3
            ? int.tryParse(pathSegments[2])
            : null;
        Log.info(
          '📱 Parsed search deep link: $searchTerm'
          '${index != null ? " (index: $index)" : ""}',
          name: 'DeepLinkService',
          category: LogCategory.ui,
        );
        return DeepLink(
          type: DeepLinkType.search,
          searchTerm: searchTerm,
          index: index,
        );
      }

      // Handle /list/{listId} links to locally known lists.
      if (pathSegments.length == 2 && pathSegments[0] == 'list') {
        final listId = pathSegments[1];
        if (listId.isEmpty) {
          return const DeepLink(type: DeepLinkType.unknown);
        }
        Log.info(
          '📱 Parsed list deep link id: $listId',
          name: 'DeepLinkService',
          category: LogCategory.ui,
        );
        return DeepLink(type: DeepLinkType.list, listId: listId);
      }

      // Handle /list/{pubkey}/{listId} (and web compilation /list/{pubkey}/{listId}/play)
      // — NIP-51 kind 30005 curated video lists, addressed by author + d-tag.
      // The author segment accepts hex, npub, or nprofile and is normalized to
      // lowercase hex for relay filters.
      if ((pathSegments.length == 3 ||
              (pathSegments.length == 4 && pathSegments[3] == 'play')) &&
          pathSegments[0] == 'list') {
        final listPubkey = normalizePublicIdentifier(
          pathSegments[1],
        )?.hexPubkey.toLowerCase();
        final listId = pathSegments[2];
        if (listPubkey == null || listId.isEmpty) {
          Log.warning(
            'Ignoring list deep link with invalid author or id: '
            '${_describeUriForLogs(uri)}',
            name: 'DeepLinkService',
            category: LogCategory.ui,
          );
          return const DeepLink(type: DeepLinkType.unknown);
        }
        Log.info(
          '📱 Parsed list deep link: ${pubkeyForLogs(listPubkey)}/$listId',
          name: 'DeepLinkService',
          category: LogCategory.ui,
        );
        return DeepLink(
          type: DeepLinkType.list,
          listPubkey: listPubkey,
          listId: listId,
          index: pathSegments.length == 4 ? _webListPlaybackIndex(uri) : null,
        );
      }

      // Handle /series/{pubkey} — every series a creator made. The creator
      // segment accepts hex, npub, or nprofile and is normalized to lowercase
      // hex for relay filters.
      if (pathSegments.length == 2 && pathSegments[0] == 'series') {
        final creator = normalizePublicIdentifier(
          pathSegments[1],
        )?.hexPubkey.toLowerCase();
        if (creator == null) {
          Log.warning(
            'Ignoring series deep link with an invalid creator: '
            '${_describeUriForLogs(uri)}',
            name: 'DeepLinkService',
            category: LogCategory.ui,
          );
          return const DeepLink(type: DeepLinkType.unknown);
        }
        Log.info(
          '📱 Parsed series deep link: ${pubkeyForLogs(creator)}',
          name: 'DeepLinkService',
          category: LogCategory.ui,
        );
        return DeepLink(type: DeepLinkType.series, listPubkey: creator);
      }

      // Handle /people-lists/{listId}?owner={pubkey} — NIP-51 kind 30000
      // people lists in the in-app route's own shape, addressed by author +
      // d-tag like the video lists above, with the author in the query.
      // Without an owner the path names the viewer's own list, which nobody
      // else can open, so it is not a link worth following.
      final owners = uri.queryParametersAll['owner'];
      final queryQualifiedPeopleListView =
          pathSegments.length == 3 &&
          owners != null &&
          (pathSegments[2] == 'members' || pathSegments[2] == 'add-people');
      if ((pathSegments.length == 2 || queryQualifiedPeopleListView) &&
          pathSegments[0] == 'people-lists') {
        final listId = pathSegments[1];
        final listPubkey = owners != null && owners.length == 1
            ? normalizePeopleListOwner(owners.single)
            : null;
        if (listId.isEmpty || listPubkey == null) {
          Log.warning(
            'Ignoring people list deep link with invalid owner or id: '
            '${_describeUriForLogs(uri)}',
            name: 'DeepLinkService',
            category: LogCategory.ui,
          );
          return const DeepLink(type: DeepLinkType.unknown);
        }
        Log.info(
          '📱 Parsed people list deep link: '
          '${pubkeyForLogs(listPubkey)}/$listId',
          name: 'DeepLinkService',
          category: LogCategory.ui,
        );
        return DeepLink(
          type: DeepLinkType.peopleList,
          listPubkey: listPubkey,
          listId: listId,
          peopleListView: !queryQualifiedPeopleListView
              ? PeopleListLinkView.detail
              : pathSegments[2] == 'members'
              ? PeopleListLinkView.members
              : PeopleListLinkView.addPeople,
        );
      }

      // Handle /people-lists/{pubkey}/{listId} — the same list at the web's
      // address, mirroring /list/{pubkey}/{listId}: the shape the Share
      // action sends and divine.video routes. It lands on the in-app route
      // above with the author moved into the query.
      if (pathSegments.length == 3 && pathSegments[0] == 'people-lists') {
        final listPubkey = normalizePeopleListOwner(pathSegments[1]);
        final listId = pathSegments[2];
        if (listPubkey == null || listId.isEmpty) {
          Log.warning(
            'Ignoring people list deep link with invalid author or id: '
            '${_describeUriForLogs(uri)}',
            name: 'DeepLinkService',
            category: LogCategory.ui,
          );
          return const DeepLink(type: DeepLinkType.unknown);
        }
        Log.info(
          '📱 Parsed people list deep link: '
          '${pubkeyForLogs(listPubkey)}/$listId',
          name: 'DeepLinkService',
          category: LogCategory.ui,
        );
        return DeepLink(
          type: DeepLinkType.peopleList,
          listPubkey: listPubkey,
          listId: listId,
        );
      }

      // Handle web root /{nip19} links with a supported native destination
      // on apex and www hosts.
      if (pathSegments.length == 1 &&
          (host == 'divine.video' || host == 'www.divine.video')) {
        final nip19DeepLink = _parseRootNip19Segment(pathSegments.single);
        if (nip19DeepLink != null) {
          return nip19DeepLink;
        }
      }

      // Redacted: a legacy /invite/<code> link no longer matches a branch
      // above, so it lands here. The raw path would carry the code into
      // diagnostics for as long as iOS keeps claiming those links.
      Log.warning(
        'Unknown deep link: ${redactUriStringForLogs(uri.toString())}',
        name: 'DeepLinkService',
        category: LogCategory.ui,
      );
      return const DeepLink(type: DeepLinkType.unknown);
    } catch (e) {
      Log.error(
        'Error parsing deep link: $e',
        name: 'DeepLinkService',
        category: LogCategory.ui,
      );
      return const DeepLink(type: DeepLinkType.unknown);
    }
  }

  /// Dispose the service
  void dispose() {
    if (_subscription != null) {
      runDetached(
        _subscription!.cancel(),
        'cancel the deep-link subscription',
        logName: 'DeepLinkService',
        category: LogCategory.ui,
      );
      _subscription = null;
    }
    runDetached(
      _controller.close(),
      'close the deep-link stream',
      logName: 'DeepLinkService',
      category: LogCategory.ui,
    );
  }

  /// Programmatically push a [DeepLink] into the stream.
  ///
  /// Use this when a navigation intent is received outside of the OS
  /// universal-link / custom-scheme channel (e.g. from an FCM payload or a
  /// local notification tap) so that the same [deepLinksProvider] listener in
  /// the widget tree can handle it uniformly.
  void pushLink(DeepLink link) {
    _controller.add(link);
  }

  /// The only authority Divine mints on its NIP-46 callback.
  ///
  /// See `NostrConnectCoordinator`, which embeds `divine://nostrconnect`.
  static const _signerCallbackHost = 'nostrconnect';

  /// Routes the authority-less `divine:///<route>` form may open.
  ///
  /// Deny-by-default: any app on the device can open a custom scheme, so a
  /// route is only reachable this way by being listed here.
  static const _customSchemeAppRoutes = <String, DeepLinkType>{
    'saved-videos': DeepLinkType.savedVideos,
  };

  /// Path prefixes the `divine://` scheme may address beyond `saved-videos`.
  ///
  /// Mirrors the universal-link claims in the served apple-app-site-association
  /// files, so the custom scheme reaches exactly what a web page can already
  /// reach over https. Challenge links are an explicit test-build exception;
  /// their hosting/browser fallback and OS delivery are not yet shipped.
  /// `series` lands here ahead of divine-web claiming `/series/*`: it opens
  /// a read-only grid of a creator's public series, which exposes nothing a
  /// profile link does not.
  static const customSchemeRoutablePrefixes = <String>{
    if (challengesTestEnabled) 'challenges',
    'l',
    'u',
    'video',
    'profile',
    'hashtag',
    'search',
    'list',
    'people-lists',
    'series',
  };

  /// The one custom-scheme route with its own exact shape instead of an
  /// entry in [_customSchemeAppRoutes] or [customSchemeRoutablePrefixes]: the
  /// post Live Activity's tap link, `divine:///post-analytics/<event id>`.
  ///
  /// It is not allow-listed as a prefix (#11017), so no other id-shaped
  /// segment can ride it. The route only shows the signed-in account's own
  /// numbers; another account's post fails to load.
  static const _postAnalyticsRoute = 'post-analytics';

  static final _eventIdPattern = RegExp(r'^[0-9a-f]{64}$');

  /// `kind:pubkey:d-tag`. The d-tag may be empty or hold colons.
  static final _coordinatePattern = RegExp(r'^\d+:[0-9a-f]{64}:');

  static DeepLink? _parsePostAnalyticsLink(Uri uri) {
    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    if (segments.length != 2 ||
        segments.first != _postAnalyticsRoute ||
        !_eventIdPattern.hasMatch(segments[1])) {
      return null;
    }
    // A garbled escape (`%FF`) makes `queryParameters` throw; that must cost
    // the coordinate, not the whole link, which still opens by id.
    String? coordinate;
    try {
      coordinate = uri.queryParameters['coordinate'];
    } on FormatException {
      coordinate = null;
    }
    return DeepLink(
      type: DeepLinkType.postAnalytics,
      postEventId: segments[1],
      postCoordinate:
          coordinate != null && _coordinatePattern.hasMatch(coordinate)
          ? coordinate
          : null,
    );
  }

  static const _reservedPeopleListDTags = <String>{
    ...Nip51PeopleListCodec.reservedDTags,
    ...Nip51PeopleListCodec.machineryDTags,
    'allow',
    'pinned',
    'bookmarks',
  };

  static int _webListPlaybackIndex(Uri uri) {
    // Web compilation links use a one-based fragment (e.g. #1 is the first
    // video); the legacy start query and the mobile route are zero-based.
    final fragment = uri.fragment;
    if (RegExp(r'^[1-9][0-9]*$').hasMatch(fragment)) {
      final position = int.tryParse(fragment);
      if (position != null) return position - 1;
    }
    final start = int.tryParse(uri.queryParameters['start'] ?? '');
    return start != null && start >= 0 ? start : 0;
  }

  static DeepLink? _parseRootNip19Segment(String segment) {
    final lower = segment.toLowerCase();
    if (lower.startsWith('npub1') || lower.startsWith('nprofile1')) {
      final normalized = normalizePublicIdentifier(lower);
      if (normalized == null) return null;
      final npub = NostrKeyUtils.encodePubKey(normalized.hexPubkey);
      Log.info(
        '📱 Parsed root NIP-19 profile deep link: ${pubkeyForLogs(npub)}',
        name: 'DeepLinkService',
        category: LogCategory.ui,
      );
      return DeepLink(type: DeepLinkType.profile, npub: npub);
    }

    // At the root, note1 and kindless nevent1 may point to any Nostr event.
    // Leave them to the web resolver, which can inspect the event's kind.
    if (lower.startsWith('nevent1')) {
      final decoded = NIP19Tlv.decodeNevent(lower);
      if (decoded == null || decoded.id.length != 64) return null;
      final kind = decoded.kind;
      if (kind == null || !NIP71VideoKinds.isAcceptableVideoKind(kind)) {
        return null;
      }
      return DeepLink(type: DeepLinkType.video, videoRef: lower);
    }

    if (lower.startsWith('naddr1')) {
      final decoded = NIP19Tlv.decodeNaddr(lower);
      if (decoded == null || decoded.id.isEmpty) return null;
      final author = normalizePublicIdentifier(
        decoded.author,
      )?.hexPubkey.toLowerCase();
      if (author == null) return null;
      if (NIP71VideoKinds.isAddressableVideoKind(decoded.kind)) {
        return DeepLink(type: DeepLinkType.video, videoRef: lower);
      }
      if (decoded.kind == 30005) {
        return DeepLink(
          type: DeepLinkType.list,
          listPubkey: author,
          listId: decoded.id,
        );
      }
      if (decoded.kind == Nip51PeopleListCodec.kind &&
          !_reservedPeopleListDTags.contains(decoded.id.toLowerCase())) {
        return DeepLink(
          type: DeepLinkType.peopleList,
          listPubkey: author,
          listId: decoded.id,
        );
      }
    }

    return null;
  }

  static DeepLink _parseCustomSchemeAppRoute(Uri uri) {
    final postAnalytics = _parsePostAnalyticsLink(uri);
    if (postAnalytics != null) return postAnalytics;
    final segments = uri.pathSegments;
    if (challengesTestEnabled &&
        segments.length == 2 &&
        segments.first == 'challenges' &&
        ChallengeLink.parse(segments[1]) != null) {
      return DeepLink(
        type: DeepLinkType.challenge,
        challengeNaddr: segments[1],
      );
    }
    final routeSegments = segments.where((s) => s.isNotEmpty).toList();
    if (routeSegments.length >= 2 &&
        routeSegments.first != 'challenges' &&
        customSchemeRoutablePrefixes.contains(routeSegments.first)) {
      // Typed here rather than left to the router: on iOS and macOS the link
      // arrives through the deep-link stream, never as the router's location,
      // so an untyped one was dropped. Parsed as the https link it mirrors so
      // the two forms cannot drift.
      return parseDeepLink(
        Uri(
          scheme: 'https',
          host: 'divine.video',
          pathSegments: routeSegments,
          queryParameters: uri.queryParametersAll.isEmpty
              ? null
              : uri.queryParametersAll,
        ).toString(),
      );
    }
    final type = segments.length == 1
        ? _customSchemeAppRoutes[segments.single]
        : null;

    if (type == null) {
      // Not a warning, and not necessarily the end of the road: where the
      // divine:// URI becomes the router's location (Android), the router's
      // allow-list resolves the universal-link claim paths that carry no
      // DeepLinkType of their own. On iOS and macOS the link arrives only
      // through this stream, so an untyped path is dropped here.
      // `AppRouter` logs the outcome either way.
      Log.debug(
        'No DeepLinkType for divine:// route, deferring to the router '
        'allow-list where the URI becomes a location: '
        '${_describeUriForLogs(uri)}',
        name: 'DeepLinkService',
        category: LogCategory.ui,
      );
      return const DeepLink(type: DeepLinkType.unknown);
    }

    Log.info(
      '📱 Parsed app-route deep link: /${segments.single}',
      name: 'DeepLinkService',
      category: LogCategory.ui,
    );
    return DeepLink(type: type);
  }

  static bool _isInternalAppRoute(Uri uri, String rawUrl) {
    return uri.scheme.isEmpty &&
        uri.host.isEmpty &&
        rawUrl.startsWith('/') &&
        uri.path.startsWith('/');
  }

  static Uri? _extractEmbeddedUri(Uri uri) {
    const candidateKeys = <String>[
      'url',
      'u',
      'target',
      'link',
      'redirect',
      'redirect_url',
      'redirectUrl',
      'deep_link',
      'deepLink',
    ];

    for (final key in candidateKeys) {
      final value = uri.queryParameters[key];
      if (value == null || value.isEmpty) continue;
      final parsed = Uri.tryParse(value);
      if (parsed == null) continue;
      if (parsed.hasScheme || parsed.host.isNotEmpty) {
        return parsed;
      }
    }

    return null;
  }

  /// The relay a signer named in its callback, or null when we may not dial it.
  ///
  /// Any app can open this scheme, so the hint is only as trustworthy as the
  /// caller. Dropping it leaves the callback itself intact: the pairing
  /// handoff still reconnects the relays the session advertised.
  static String? _validSignerCallbackRelay(String? relay) {
    final trimmed = relay?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    if (!isSignerCallbackRelayUrlAllowed(trimmed)) {
      Log.warning(
        'Refused signer callback relay ${redactUriStringForLogs(trimmed)}',
        name: 'DeepLinkService',
        category: LogCategory.auth,
      );
      return null;
    }
    return trimmed;
  }

  static String _describeUriForLogs(Uri uri) {
    final scheme = uri.scheme.isEmpty ? '(none)' : uri.scheme;
    final host = uri.host.isEmpty ? '(none)' : uri.host;
    final primaryRoute = uri.pathSegments.isEmpty
        ? '(root)'
        : '/${uri.pathSegments.first}${uri.pathSegments.length > 1 ? '/*' : ''}';
    final queryKeys = uri.queryParameters.keys.toList()..sort();
    return 'scheme=$scheme, host=$host, route=$primaryRoute, '
        'segments=${uri.pathSegments.length}, queryKeys=$queryKeys';
  }
}
