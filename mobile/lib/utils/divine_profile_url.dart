// ABOUTME: Pure host and path helpers for Divine creator profile and content URLs.
// ABOUTME: Rejects reserved service hosts, whitespace-padded inputs, and NIP-19 keys.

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

/// Whether [uri] uses the standard `http` or `https` scheme.
bool isHttpOrHttpsUri(Uri uri) => uri.scheme == 'http' || uri.scheme == 'https';

/// Validates [raw] as a routable Divine creator username, returning its
/// lowercase canonical form or `null` if invalid, whitespace-padded, reserved,
/// or NIP-19-prefixed.
String? validateRoutableDivineUsername(String raw) {
  final candidate = raw.toLowerCase();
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

/// Returns the normalized creator username if [host] is a creator subdomain
/// (`<username>.divine.video`), or null otherwise.
String? _creatorSubdomainForHost(String host) {
  const suffix = '.divine.video';
  final lower = host.toLowerCase();
  if (!lower.endsWith(suffix)) return null;
  final label = lower.substring(0, lower.length - suffix.length);
  if (label.isEmpty || label.contains('.')) return null;
  return validateRoutableDivineUsername(label);
}

/// Whether [host] is a Divine content host (`divine.video`, `www.divine.video`,
/// or a valid creator subdomain `<username>.divine.video`).
bool isDivineContentHost(String host) {
  final lower = host.toLowerCase();
  return lower == 'divine.video' ||
      lower == 'www.divine.video' ||
      _creatorSubdomainForHost(lower) != null;
}

/// Whether a web URL requests profile compilation playback.
bool isDivineProfilePlaybackUrl(Uri uri) {
  if (!isHttpOrHttpsUri(uri)) return false;
  try {
    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    final hasPlaySuffix = segments.isNotEmpty && segments.last == 'play';
    if (hasPlaySuffix) segments.removeLast();

    final host = uri.host;
    final isProfile = host == 'divine.video' || host == 'www.divine.video'
        ? segments.length == 2 &&
              (segments.first == 'u' || segments.first == 'profile')
        : segments.isEmpty && _creatorSubdomainForHost(host) != null;
    return isProfile &&
        (hasPlaySuffix || uri.queryParameters['play'] == 'compilation');
  } on FormatException {
    return false;
  }
}

/// Extracts a Divine username from a profile URL that needs NIP-05 lookup:
/// - `https://<username>.divine.video` (root or `/play`)
/// - `https://divine.video/u/<username>` (or `/u/<username>/play`)
///
/// Returns null when the URI is not a username profile link, uses a reserved
/// service subdomain, carries a NIP-19 prefix, has userinfo/port, or cannot
/// be decoded.
String? divineProfileUsernameForUri(Uri uri) {
  if (!isHttpOrHttpsUri(uri) || uri.userInfo.isNotEmpty || uri.hasPort) {
    return null;
  }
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
    return validateRoutableDivineUsername(segments[1]);
  }

  return null;
}
