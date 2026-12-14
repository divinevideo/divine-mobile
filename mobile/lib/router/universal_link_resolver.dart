// ABOUTME: Pure resolvers from universal-link and divine:// URIs to GoRouter paths
// ABOUTME: Shared source of truth used by the router redirect and tests

import 'package:openvine/features/challenges/challenge_test_build.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/curated_list_by_author_screen.dart';
import 'package:openvine/screens/curated_list_feed_screen.dart';
import 'package:openvine/screens/hashtag_screen_router.dart';
import 'package:openvine/screens/profile_screen_router.dart';
import 'package:openvine/screens/saved_videos_screen.dart';
import 'package:openvine/screens/search_results/view/search_results_page.dart';
import 'package:openvine/screens/video_detail_screen.dart';
import 'package:openvine/services/deep_link_service.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:profile_repository/profile_repository.dart'
    show DivineUsernameValid, validateDivineUsername;

/// Infrastructure and non-user subdomains under `divine.video` that must not
/// be treated as creator profile hosts.
const _reservedDivineSubdomains = <String>{
  'www',
  'login',
  'api',
  'api-relay-prod',
  'api-relay-staging',
  'media',
  'media-b2',
  'relay',
  'about',
  'docs',
  'status',
  'app',
  'apps',
  'announcements',
  'badges',
  'staging',
  'cdn',
  'blossom',
  'chat-reports',
  'crossposter',
  'gateway',
  'invite',
  'support',
  'supporters',
  'blog',
  'help',
  'mail',
  'admin',
  'dev',
  'test',
  'beta',
  'alpha',
  'auth',
  'oauth',
  'sso',
  'keycast',
  'funnelcake',
  'moderation-api',
  'proofsign',
  'short',
  'stream',
  'links',
  'assets',
  'static',
  'images',
  'img',
  'files',
  'upload',
  'uploads',
  'download',
  'downloads',
  'pay',
  'billing',
  'shop',
  'store',
  'press',
  'legal',
  'privacy',
  'terms',
  'safety',
  'security',
  'trust',
  'mod',
  'moderation',
  'verifier',
  'verify',
  'verifyer',
  'webmail',
  'ns1',
  'ns2',
  'mx',
  'ftp',
  'smtp',
  'imap',
  'pop',
};

/// NIP-19 entity prefixes that must never be treated as Divine usernames
/// (in particular, 63-char `nsec1...` private keys pass DNS-label validation
/// and must never be queried via NIP-05 / DNS / TLS SNI).
const _nip19EntityPrefixes = <String>[
  'nsec1',
  'ncryptsec1',
  'npub1',
  'nprofile1',
  'note1',
  'nevent1',
  'naddr1',
];

bool _looksLikeNip19Entity(String value) =>
    _nip19EntityPrefixes.any(value.startsWith);

bool _isHttpScheme(Uri uri) => uri.scheme == 'http' || uri.scheme == 'https';

/// Returns the normalized creator username if [host] is a creator subdomain
/// (`<username>.divine.video`), or null otherwise.
String? _creatorSubdomainForHost(String host) {
  const suffix = '.divine.video';
  final lower = host.toLowerCase();
  if (!lower.endsWith(suffix)) return null;
  final label = lower.substring(0, lower.length - suffix.length);
  if (label.isEmpty || label.contains('.')) return null;
  final validation = validateDivineUsername(label);
  if (validation is! DivineUsernameValid) return null;
  final normalized = validation.normalized;
  if (label != normalized) return null;
  if (_reservedDivineSubdomains.contains(normalized)) return null;
  if (_looksLikeNip19Entity(normalized)) return null;
  return normalized;
}

/// Whether [host] is a Divine content host (`divine.video`, `www.divine.video`,
/// or a valid creator subdomain `<username>.divine.video`).
bool isDivineContentHost(String host) {
  final lower = host.toLowerCase();
  return lower == 'divine.video' ||
      lower == 'www.divine.video' ||
      _creatorSubdomainForHost(lower) != null;
}

/// Extracts a Divine username from a profile URL that needs NIP-05 lookup:
/// - `https://<username>.divine.video` (root or `/play`)
/// - `https://divine.video/u/<username>` (or `/u/<username>/play`)
///
/// Returns null when the URI is not a username profile link, uses a reserved
/// service subdomain, or cannot be decoded.
String? divineProfileUsernameForUri(Uri uri) {
  if (!_isHttpScheme(uri)) return null;
  final host = uri.host.toLowerCase();
  final List<String> segments;
  try {
    segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  } on FormatException {
    return null;
  }

  final subdomain = _creatorSubdomainForHost(host);
  if (subdomain != null) {
    if (segments.isEmpty ||
        (segments.length == 1 && segments.single == 'play')) {
      return subdomain;
    }
    return null;
  }

  if (host != 'divine.video' && host != 'www.divine.video') return null;
  if ((segments.length == 2 ||
          (segments.length == 3 && segments[2] == 'play')) &&
      segments.first == 'u') {
    final candidate = segments[1].toLowerCase();
    final validation = validateDivineUsername(candidate);
    if (validation is! DivineUsernameValid) return null;
    final normalized = validation.normalized;
    // Reject whitespace-padded segments rather than letting `.trim()` turn
    // `/u/%20nsec1...` or `/u/%20about` into a username lookup.
    if (candidate != normalized) return null;
    if (_reservedDivineSubdomains.contains(normalized)) return null;
    if (_looksLikeNip19Entity(normalized)) return null;
    return normalized;
  }

  return null;
}

/// Returns the canonical Divine NIP-05 (`_@<username>.divine.video`) for a
/// username profile URL, or null if [uri] is not one.
String? divineProfileNip05ForUri(Uri uri) {
  final username = divineProfileUsernameForUri(uri);
  return username == null ? null : '_@$username.divine.video';
}

/// Converts a Divine web URL into an internal drill-down route path.
///
/// Unlike [universalLinkToRouterPath], this helper includes video links
/// because callers such as DM bubbles and linkified text want to `push` the
/// detail page on top of the current stack rather than defer to the app-wide
/// deep-link listener.
String? divineUrlToPushRoute(Uri uri) {
  if (!_isHttpScheme(uri)) return null;
  if (!isDivineContentHost(uri.host)) return null;

  final deepLink = DeepLinkService.parseDeepLink(uri.toString());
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
      );
    case DeepLinkType.peopleList:
      return peopleListDeepLinkToRouterPath(deepLink);
    case DeepLinkType.series:
      final creator = deepLink.listPubkey;
      if (creator == null || creator.isEmpty) return null;
      return RoutePaths.creatorSeriesFor(creator);
    // savedVideos only arrives over divine://, and the callers that can see it
    // — customSchemeToRouterPath and the deep-link coordinator — route it
    // themselves.
    case DeepLinkType.savedVideos:
    case DeepLinkType.signerCallback:
    case DeepLinkType.unknown:
      return null;
  }
}

/// Converts a `divine://` custom-scheme app-route link into an internal path.
///
/// Returns null for everything else, including NIP-46 signer callbacks. A
/// custom scheme can be opened by any app on the device, so only saved videos
/// and the AASA-parity route prefixes resolve to a location here.
String? customSchemeToRouterPath(Uri uri) {
  if (uri.scheme != 'divine') return null;

  final deepLink = DeepLinkService.parseDeepLink(uri.toString());
  if (deepLink.type == DeepLinkType.savedVideos) {
    return SavedVideosScreen.path;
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
  // Challenge, series, and short-link routes require a validated identifier;
  // do not send malformed or unrelated links to the raw fallback.
  if (segments.first == 'challenges' ||
      segments.first == 'series' ||
      segments.first == 'l') {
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
/// Only canonical Divine web hosts are accepted here, mirroring
/// [DeepLinkService.parseDeepLink]. Paths on `login.divine.video`
/// (OAuth callbacks) already match internal GoRoutes by coincidence of path
/// (e.g. `/reset-password`, `/verify-email`) so no rewrite is needed for them.
String? universalLinkToRouterPath(Uri uri) {
  if (!_isHttpScheme(uri)) return null;
  final host = uri.host.toLowerCase();
  if (host != 'divine.video' && host != 'www.divine.video') return null;

  final deepLink = DeepLinkService.parseDeepLink(uri.toString());
  final route = deepLinkRouterPath(deepLink);
  switch (deepLink.type) {
    case DeepLinkType.video:
      // Canonical `/video/:id` already matches the registered GoRoute, so
      // defer to the deep-link listener (which stacks it on top of home).
      // Alias shapes such as `/v/:legacyVineId` and root `/{note|nevent|naddr}`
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
    case DeepLinkType.signerCallback:
    case DeepLinkType.unknown:
      return _invalidPeopleListRoute(uri, deepLink);
    case DeepLinkType.challenge:
    case DeepLinkType.profile:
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
