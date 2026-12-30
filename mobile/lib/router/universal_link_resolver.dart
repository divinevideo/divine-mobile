// ABOUTME: Pure resolvers from universal-link and divine:// URIs to GoRouter paths
// ABOUTME: Shared source of truth used by the router redirect and tests

import 'package:clock/clock.dart';
import 'package:openvine/features/challenges/challenge_test_build.dart';
import 'package:openvine/features/six_at_six/six_at_six.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/curated_list_by_author_screen.dart';
import 'package:openvine/screens/curated_list_feed_screen.dart';
import 'package:openvine/screens/hashtag_screen_router.dart';
import 'package:openvine/screens/profile_screen_router.dart';
import 'package:openvine/screens/saved_videos_screen.dart';
import 'package:openvine/screens/search_results/view/search_results_page.dart';
import 'package:openvine/screens/video_detail_screen.dart';
import 'package:openvine/services/deep_link_service.dart';
import 'package:openvine/utils/divine_profile_url.dart';
import 'package:openvine/utils/nostr_key_utils.dart';

/// Converts a Divine web URL into an internal drill-down route path.
///
/// Unlike [universalLinkToRouterPath], this helper includes video links
/// because callers such as DM bubbles and linkified text want to `push` the
/// detail page on top of the current stack rather than defer to the app-wide
/// deep-link listener. Username profile URLs (`DeepLinkType.profileUsername`)
/// return `null` here so in-app tap handlers resolve them via NIP-05 and fall
/// back to the browser when unregistered.
String? divineUrlToPushRoute(Uri uri) {
  if (!isHttpOrHttpsUri(uri)) return null;
  if (!isDivineContentHost(uri.host)) return null;
  final edition = SixAtSix.current.route(uri, clock.now());
  if (edition != null) return edition;

  final deepLink = DeepLinkService.parseDeepLink(uri.toString());
  if (deepLink.type == DeepLinkType.profileUsername) return null;
  return deepLinkRouterPath(deepLink) ?? _invalidPeopleListRoute(uri, deepLink);
}

/// The in-app location [deepLink] addresses, or null when it names none.
///
/// The router redirect and the deep-link coordinator both navigate with this
/// mapping, so a link reaches one location whichever of them delivers it.
String? deepLinkRouterPath(DeepLink deepLink) {
  switch (deepLink.type) {
    case DeepLinkType.challenge:
      final naddr = deepLink.challengeNaddr;
      return !challengesTestEnabled || naddr == null
          ? null
          : RoutePaths.challengeFor(naddr);
    case DeepLinkType.shortLink:
      final code = deepLink.shortCode;
      return code == null ? null : RoutePaths.shortLinkForCode(code);
    case DeepLinkType.video:
      final videoRef = deepLink.videoRef;
      if (videoRef == null || videoRef.isEmpty) return null;
      return VideoDetailScreen.pathForId(
        videoRef,
        author: deepLink.videoAuthor,
      );
    case DeepLinkType.profile:
      final rawNpub = deepLink.npub;
      if (rawNpub == null || rawNpub.isEmpty) return null;
      // The segment arrives already decoded from the link, so it is arbitrary
      // UTF-8. These builders take a pre-encoded value — page_context_provider
      // encodes before calling them the same way — and raw, a `?` or `/` here
      // binds npub to a prefix and names a different profile.
      final npub = Uri.encodeComponent(rawNpub);
      final index = deepLink.index;
      if (index != null) {
        return ProfileScreenRouter.pathForIndex(npub, index);
      }
      return ProfileScreenRouter.pathForNpub(npub);
    case DeepLinkType.profileUsername:
      final username = deepLink.username;
      final canonical = username == null
          ? null
          : validateRoutableDivineUsername(username);
      if (canonical == null) return null;
      return RoutePaths.profileUsernameFor(canonical);
    case DeepLinkType.hashtag:
      final tag = deepLink.hashtag;
      if (tag == null || tag.isEmpty) return null;
      return HashtagScreenRouter.pathForTag(tag);
    case DeepLinkType.search:
      final term = deepLink.searchTerm;
      if (term == null || term.isEmpty) return null;
      return SearchResultsPage.pathForQuery(term, requestFocusOnMount: false);
    case DeepLinkType.list:
      final listPubkey = deepLink.listPubkey;
      final listId = deepLink.listId;
      if (listId == null || listId.isEmpty) return null;
      if (listPubkey == null || listPubkey.isEmpty) {
        return CuratedListFeedScreen.pathForId(listId);
      }
      return CuratedListByAuthorScreen.pathFor(
        pubkey: listPubkey,
        listId: listId,
        play: deepLink.index,
      );
    case DeepLinkType.peopleList:
      return peopleListDeepLinkToRouterPath(deepLink);
    case DeepLinkType.series:
      final creator = deepLink.listPubkey;
      if (creator == null || creator.isEmpty) return null;
      return RoutePaths.creatorSeriesFor(creator);
    // savedVideos and postAnalytics only arrive over divine://, and the
    // callers that can see them — customSchemeToRouterPath and the deep-link
    // coordinator — route them themselves.
    case DeepLinkType.savedVideos:
    case DeepLinkType.postAnalytics:
    case DeepLinkType.signerCallback:
    case DeepLinkType.unknown:
      return null;
  }
}

/// Converts a `divine://` custom-scheme app-route link into an internal path.
///
/// Returns null for everything else, including NIP-46 signer callbacks. A
/// custom scheme can be opened by any app on the device, so only saved videos,
/// post analytics and the AASA-parity route prefixes resolve to a location
/// here.
String? customSchemeToRouterPath(Uri uri) {
  if (uri.scheme != 'divine') return null;

  final deepLink = DeepLinkService.parseDeepLink(uri.toString());
  if (deepLink.type == DeepLinkType.savedVideos) {
    return SavedVideosScreen.path;
  }
  if (deepLink.type == DeepLinkType.postAnalytics) {
    final eventId = deepLink.postEventId;
    if (eventId == null) return null;
    return RoutePaths.postAnalytics(
      eventId,
      coordinate: deepLink.postCoordinate,
    );
  }

  // Only the authority-less form addresses app routes. Anything else is a
  // signer callback or untrusted input, and belongs to
  // divineSchemeRedirectTarget.
  if (uri.host.isNotEmpty) return null;

  final List<String> segments;
  try {
    segments = uri.pathSegments.where((segment) => segment.isNotEmpty).toList();
  } on FormatException {
    return null;
  }
  // Every allow-listed prefix is a `/prefix/value` shape, so a bare prefix
  // names no destination and must not fall through to the matcher.
  if (segments.length < 2 ||
      !DeepLinkService.customSchemeRoutablePrefixes.contains(segments.first)) {
    return null;
  }

  // Resolve through the https table so the two schemes cannot drift. It
  // covers both the paths DeepLinkService models (/search/* becomes
  // /search-results/:query) and deeper ones it does not (/video/:id/likers),
  // which fall through to the path verbatim.
  // queryParametersAll keeps a repeated key, so the https parser can reject
  // an ambiguous owner. Reading it decodes, which throws on bad escapes.
  final Map<String, List<String>> query;
  try {
    query = uri.queryParametersAll;
  } on FormatException {
    return null;
  }
  final canonical = Uri(
    scheme: 'https',
    host: 'divine.video',
    pathSegments: segments,
    queryParameters: query.isEmpty ? null : query,
  );
  final canonicalLink = DeepLinkService.parseDeepLink(canonical.toString());
  final mapped = deepLinkRouterPath(canonicalLink);
  // Challenge, series, short-link, and username-profile routes require a
  // validated identifier; do not send malformed or unrelated links to the raw
  // fallback.
  if (segments.first == 'challenges' ||
      segments.first == 'series' ||
      segments.first == 'l' ||
      segments.first == 'u') {
    return mapped;
  }
  // A people-list path the https parser rejects names the viewer's own list
  // or one of its editors, which a link from another app must not open.
  if (segments.first == 'people-lists') {
    return mapped ?? _invalidPeopleListRoute(canonical, canonicalLink);
  }
  if (mapped != null) return mapped;
  return canonical.hasQuery
      ? '${canonical.path}?${canonical.query}'
      : canonical.path;
}

/// Converts a universal-link [uri] into an internal GoRouter path.
///
/// Returns the internal path (e.g. `/search-results/music`) when the URI is a
/// divine.video universal link that maps to an in-app destination and the
/// mapping should be applied at the router layer. Returns `null` otherwise —
/// either because the URI is not a universal link, or because its handling is
/// deferred to the [DeepLinkService] stream listener.
///
/// Resolving to a path is not the same as being allowed to reach it: the
/// returned path is a *destination*, which [appRouterRedirect] then runs
/// through the auth and minor-account-review gates like any other location.
/// Returning it from the redirect instead was terminal, and let a
/// restricted-minor account reach `/profile`, `/hashtag`, `/search` and
/// `/list` by opening the shared https link (#7146).
///
/// Video deep links (`/video/:id`) intentionally return `null`: the listener
/// uses `router.push` to keep the home feed underneath the detail page so
/// back-navigation returns to the main screen. Rewriting in the router
/// redirect would replace the stack instead of stacking on top.
///
/// Accepts the apex, `www`, and creator subdomains. OAuth callback paths on
/// `login.divine.video` already match internal routes by path.
String? universalLinkToRouterPath(Uri uri) {
  if (!isHttpOrHttpsUri(uri)) return null;
  if (!isDivineContentHost(uri.host)) return null;
  final edition = SixAtSix.current.route(uri, clock.now());
  if (edition != null) return edition;

  final deepLink = DeepLinkService.parseDeepLink(uri.toString());
  final route = deepLinkRouterPath(deepLink);
  switch (deepLink.type) {
    case DeepLinkType.video:
      // Canonical `/video/:id` already matches the registered GoRoute, so
      // defer to the deep-link listener (which stacks it on top of home).
      // Alias shapes such as `/v/:legacyVineId` and root video NIP-19 links
      // have no GoRoute of their own and must rewrite to `/video/:id`.
      final List<String> segments;
      try {
        segments = uri.pathSegments;
      } on FormatException {
        return null;
      }
      if (segments.isNotEmpty && segments.first == 'video') {
        return null;
      }
      return route;
    case DeepLinkType.savedVideos:
    case DeepLinkType.postAnalytics:
    case DeepLinkType.signerCallback:
    case DeepLinkType.unknown:
      return _invalidPeopleListRoute(uri, deepLink);
    case DeepLinkType.challenge:
    case DeepLinkType.profile:
    case DeepLinkType.profileUsername:
    case DeepLinkType.hashtag:
    case DeepLinkType.search:
    case DeepLinkType.list:
    case DeepLinkType.peopleList:
    case DeepLinkType.series:
    case DeepLinkType.shortLink:
      return route;
  }
}

/// Shared by cold router resolution and the running app's link listener so a
/// query-qualified roster or picker never silently becomes a detail view.
String? peopleListDeepLinkToRouterPath(DeepLink deepLink) {
  final owner = deepLink.listPubkey;
  final id = deepLink.listId;
  if (deepLink.type != DeepLinkType.peopleList ||
      id == null ||
      id.isEmpty ||
      owner == null ||
      !NostrKeyUtils.isValidKey(owner)) {
    return null;
  }
  final canonicalOwner = owner.toLowerCase();
  return switch (deepLink.peopleListView) {
    PeopleListLinkView.detail => RoutePaths.peopleListForId(
      id,
      ownerPubkey: canonicalOwner,
    ),
    PeopleListLinkView.members => RoutePaths.peopleListMembersForId(
      id,
      ownerPubkey: canonicalOwner,
    ),
    PeopleListLinkView.addPeople =>
      '${RoutePaths.peopleListAddPeopleForId(id)}'
          '?owner=${Uri.encodeComponent(canonicalOwner)}',
  };
}

/// A malformed public coordinate must not reach the legacy own-list matcher
/// merely because its d-tag coincides with a roster/picker suffix. An explicit
/// empty owner uses the same localized route error as other invalid authors.
/// Bare IDs and path-only in-app routes remain the legacy navigation contract.
String? _invalidPeopleListRoute(Uri uri, DeepLink deepLink) {
  if (deepLink.type != DeepLinkType.unknown) return null;
  final List<String> segments;
  final bool hasOwner;
  try {
    segments = uri.pathSegments;
    hasOwner = uri.queryParametersAll.containsKey('owner');
  } on FormatException {
    // Uri decodes on read and throws on an escape that is not valid UTF-8.
    return null;
  }
  if (segments.isEmpty || segments.first != 'people-lists') return null;
  if (segments.length == 3 || (segments.length == 2 && hasOwner)) {
    final id = hasOwner ? segments[1] : segments.last;
    return RoutePaths.peopleListForId(id, ownerPubkey: '');
  }
  return null;
}
