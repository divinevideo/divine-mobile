// ABOUTME: Strict Cashu mint URL normalizer matching Vector 8 and cashu-ts.
// ABOUTME: Includes pure-Dart RFC 3492 Punycode IDNA host encoding and HTTPS.

import 'package:cashu_client/src/exceptions/cashu_exception.dart';

final RegExp _nonCanonicalPathCharacter = RegExp(r'[%\x80-\uffff]');
final RegExp _schemePattern = RegExp(r'^([a-zA-Z][a-zA-Z0-9+.-]*):\/\/(.*)$');
final RegExp _strictDigitsPattern = RegExp(r'^[0-9]+$');
final RegExp _asciiHostLabelPattern = RegExp(r'^[a-z0-9-]+$');
final RegExp _disallowedUrlCharsPattern = RegExp(r'[\x00-\x20\x7f\\]');

/// Normalizes a Cashu mint URL according to the shared cross-client contract
/// (Section 2.1 / Vector 8):
///
/// 1. Trims surrounding whitespace.
/// 2. Requires `https://` (allows `http://localhost` and `http://127.0.0.1`
///    only when [allowInsecureLocalhost] is `true`).
/// 3. Rejects query strings (including empty `?`), fragments (including `#`),
///    credentials (`user:pw@`), and percent or non-ASCII characters in paths.
/// 4. Lowercases scheme and host, applies RFC 3492 Punycode to non-ASCII host
///    labels, preserves trailing dots on hosts, drops default `:443` / `:80`
///    ports, and preserves non-default ports.
/// 5. Preserves path case and inner slashes while stripping trailing `/`.
///    Rejects paths that Dart URI parsing would rewrite.
///
/// Throws [InvalidMintUrlException] for any rejected URL.
String normalizeMintUrl(
  String rawUrl, {
  bool allowInsecureLocalhost = false,
}) {
  final trimmed = rawUrl.trim();
  if (trimmed.isEmpty) {
    throw const InvalidMintUrlException('Mint URL must not be empty');
  }

  final schemeMatch = _schemePattern.firstMatch(trimmed);
  if (schemeMatch == null) {
    throw InvalidMintUrlException('Invalid mint URL: "$rawUrl"');
  }

  final scheme = schemeMatch.group(1)!.toLowerCase();
  if (scheme != 'https' && scheme != 'http') {
    throw InvalidMintUrlException(
      'Invalid mint URL scheme "$scheme": expected https',
    );
  }

  final remainder = schemeMatch.group(2)!;
  if (_disallowedUrlCharsPattern.hasMatch(remainder)) {
    throw const InvalidMintUrlException(
      'Mint URL must not contain whitespace, control characters, '
      'or backslashes',
    );
  }
  if (remainder.contains('?')) {
    throw const InvalidMintUrlException(
      'Mint URL must not contain query parameters',
    );
  }
  if (remainder.contains('#')) {
    throw const InvalidMintUrlException('Mint URL must not contain a fragment');
  }

  final firstSlash = remainder.indexOf('/');
  final authority = firstSlash == -1
      ? remainder
      : remainder.substring(0, firstSlash);
  final rawPath = firstSlash == -1 ? '' : remainder.substring(firstSlash);

  if (authority.isEmpty) {
    throw InvalidMintUrlException('Mint URL missing host: "$rawUrl"');
  }
  if (authority.contains('@')) {
    throw const InvalidMintUrlException(
      'Mint URL must not contain credentials',
    );
  }
  if (_nonCanonicalPathCharacter.hasMatch(rawPath)) {
    throw const InvalidMintUrlException(
      'Mint URL path must be ASCII and contain no percent signs',
    );
  }

  final (rawHost, port) = _splitHostAndPort(authority);
  if (rawHost.isEmpty) {
    throw InvalidMintUrlException('Mint URL missing host: "$rawUrl"');
  }

  final normalizedHost = _normalizeHost(rawHost);

  if (scheme == 'http') {
    final isLocalhost =
        normalizedHost == 'localhost' || normalizedHost == '127.0.0.1';
    if (!allowInsecureLocalhost || !isLocalhost) {
      throw const InvalidMintUrlException(
        'Insecure http:// mint URLs are not allowed',
      );
    }
  }

  final isDefaultPort =
      (scheme == 'https' && port == 443) || (scheme == 'http' && port == 80);
  final portSegment = (port != null && !isDefaultPort) ? ':$port' : '';

  var path = rawPath;
  while (path.endsWith('/')) {
    path = path.substring(0, path.length - 1);
  }

  final normalized = '$scheme://$normalizedHost$portSegment$path';
  if (Uri.tryParse(normalized)?.path != path) {
    throw const InvalidMintUrlException('Mint URL path must be canonical');
  }
  return normalized;
}

(String, int?) _splitHostAndPort(String authority) {
  if (authority.startsWith('[')) {
    final closeIdx = authority.indexOf(']');
    if (closeIdx == -1) {
      throw InvalidMintUrlException('Invalid IPv6 host in "$authority"');
    }
    final host = authority.substring(0, closeIdx + 1);
    final rest = authority.substring(closeIdx + 1);
    if (rest.isEmpty) return (host, null);
    if (!rest.startsWith(':')) {
      throw InvalidMintUrlException('Invalid authority "$authority"');
    }
    return (host, _parsePort(rest.substring(1)));
  }

  final colonIdx = authority.lastIndexOf(':');
  if (colonIdx == -1) return (authority, null);
  if (authority.indexOf(':') != colonIdx) {
    throw InvalidMintUrlException('Invalid authority "$authority"');
  }
  final host = authority.substring(0, colonIdx);
  final portStr = authority.substring(colonIdx + 1);
  if (portStr.isEmpty) {
    throw InvalidMintUrlException('Empty port in "$authority"');
  }
  return (host, _parsePort(portStr));
}

int _parsePort(String portStr) {
  if (!_strictDigitsPattern.hasMatch(portStr)) {
    throw InvalidMintUrlException('Invalid port "$portStr"');
  }
  final port = int.tryParse(portStr);
  if (port == null || port < 1 || port > 65535) {
    throw InvalidMintUrlException('Invalid port "$portStr"');
  }
  return port;
}

String _normalizeHost(String rawHost) {
  if (rawHost.startsWith('[')) {
    if (!rawHost.endsWith(']') || rawHost.length <= 2) {
      throw InvalidMintUrlException('Invalid IPv6 host "$rawHost"');
    }
    final inner = rawHost.substring(1, rawHost.length - 1);
    try {
      Uri.parseIPv6Address(inner);
    } on FormatException catch (error) {
      throw InvalidMintUrlException('Invalid IPv6 host "$rawHost"', error);
    }
    return rawHost.toLowerCase();
  }
  if (rawHost.contains('[') || rawHost.contains(']')) {
    throw InvalidMintUrlException('Invalid host "$rawHost"');
  }
  final labels = rawHost.toLowerCase().split('.');
  final encodedLabels = <String>[];
  for (var i = 0; i < labels.length; i++) {
    final label = labels[i];
    // Allow a single trailing empty label (preserves trailing dot per Vector 8)
    // while rejecting interior empty labels like "a..b".
    if (label.isEmpty) {
      if (i == labels.length - 1 && labels.length > 1) {
        encodedLabels.add('');
        continue;
      }
      throw InvalidMintUrlException('Invalid empty host label in "$rawHost"');
    }
    final isAscii = label.codeUnits.every((c) => c < 0x80);
    if (isAscii) {
      if (!_asciiHostLabelPattern.hasMatch(label)) {
        throw InvalidMintUrlException('Invalid host label "$label"');
      }
      encodedLabels.add(label);
    } else {
      for (final cp in label.runes) {
        if (cp < 0x80 && !_isValidAsciiHostChar(cp)) {
          throw InvalidMintUrlException('Invalid host label "$label"');
        }
      }
      encodedLabels.add('xn--${_encodePunycode(label)}');
    }
  }
  return encodedLabels.join('.');
}

bool _isValidAsciiHostChar(int cp) =>
    (cp >= 0x61 && cp <= 0x7a) || (cp >= 0x30 && cp <= 0x39) || cp == 0x2d;

// RFC 3492 Punycode encoder for IDNA domain labels.
String _encodePunycode(String input) {
  const base = 36;
  const tMin = 1;
  const tMax = 26;
  const skew = 38;
  const damp = 700;
  const initialBias = 72;
  const initialN = 128;

  final codePoints = input.runes.toList(growable: false);
  final output = StringBuffer();

  for (final cp in codePoints) {
    if (cp < 0x80) {
      output.writeCharCode(cp);
    }
  }

  final basicCount = output.length;
  var handled = basicCount;
  if (basicCount > 0) {
    output.write('-');
  }

  var n = initialN;
  var delta = 0;
  var bias = initialBias;

  while (handled < codePoints.length) {
    var minCp = 0x110000;
    for (final cp in codePoints) {
      if (cp >= n && cp < minCp) {
        minCp = cp;
      }
    }

    delta += (minCp - n) * (handled + 1);
    n = minCp;

    for (final cp in codePoints) {
      if (cp < n) {
        delta++;
      } else if (cp == n) {
        var q = delta;
        for (var k = base; ; k += base) {
          final t = k <= bias ? tMin : (k >= bias + tMax ? tMax : k - bias);
          if (q < t) break;
          final digit = t + ((q - t) % (base - t));
          output.writeCharCode(_punycodeDigitToBasic(digit));
          q = (q - t) ~/ (base - t);
        }
        output.writeCharCode(_punycodeDigitToBasic(q));
        bias = _adaptBias(
          delta,
          handled + 1,
          handled == basicCount,
          base: base,
          tMin: tMin,
          tMax: tMax,
          skew: skew,
          damp: damp,
        );
        delta = 0;
        handled++;
      }
    }
    delta++;
    n++;
  }

  return output.toString();
}

int _punycodeDigitToBasic(int digit) =>
    digit < 26 ? digit + 97 : digit - 26 + 48;

int _adaptBias(
  int delta,
  int numPoints,
  bool firstTime, {
  required int base,
  required int tMin,
  required int tMax,
  required int skew,
  required int damp,
}) {
  var d = firstTime ? delta ~/ damp : delta >> 1;
  d += d ~/ numPoints;
  var k = 0;
  final threshold = ((base - tMin) * tMax) ~/ 2;
  while (d > threshold) {
    d ~/= base - tMin;
    k += base;
  }
  return k + (((base - tMin + 1) * d) ~/ (d + skew));
}
