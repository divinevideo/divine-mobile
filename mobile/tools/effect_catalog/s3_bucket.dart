// ABOUTME: Uploads files to a bucket over the S3 API, with their cache headers.
// ABOUTME: A key limited to one bucket works nowhere else on Cloudflare R2.

import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import 'effect_sources.dart';
import 'published_catalog.dart' show requestTimeout;

/// A key to a bucket. [sessionToken] comes with a temporary one.
typedef S3Credentials = ({
  String accessKeyId,
  String secretAccessKey,
  String? sessionToken,
});

/// A bucket at [endpoint], an address without a slash at the end.
class S3Bucket {
  const S3Bucket({
    required this.endpoint,
    required this.name,
    required this.credentials,
    required http.Client client,
  }) : _client = client;

  final String endpoint;
  final String name;
  final S3Credentials credentials;
  final http.Client _client;

  /// Writes [bytes] to [key], over a file that is there already.
  ///
  /// Throws [CatalogProblems] when the bucket refuses.
  Future<void> put(
    String key,
    Uint8List bytes, {
    required String contentType,
    required String cacheControl,
  }) async {
    final address = Uri.parse('$endpoint/$name/$key');
    final request = http.Request('PUT', address)
      ..bodyBytes = bytes
      ..headers.addAll({
        // Proxies may rewrite it, so the signature leaves it out, as the AWS
        // SDKs do.
        'cache-control': cacheControl,
        ...signedS3Headers(
          method: 'PUT',
          address: address,
          headers: {'content-type': contentType},
          body: bytes,
          credentials: credentials,
          time: DateTime.now(),
        ),
      });
    final response = await http.Response.fromStream(
      await _client.send(request).timeout(requestTimeout),
    );
    if (response.statusCode != 200) {
      final reason = RegExp('<(?:Code|Message)>([^<]*)')
          .allMatches(response.body)
          .map((match) => match.group(1))
          .join(': ');
      throw CatalogProblems.single(
        'Upload of $key: status ${response.statusCode} $reason'.trimRight(),
      );
    }
  }
}

/// [headers] with the ones that sign a request for S3 (Signature Version 4).
///
/// [address] has to be percent-encoded already and [headers] in lower case.
/// `auto` is the only [region] Cloudflare R2 has.
Map<String, String> signedS3Headers({
  required String method,
  required Uri address,
  required Map<String, String> headers,
  required List<int> body,
  required S3Credentials credentials,
  required DateTime time,
  String region = 'auto',
}) {
  final stamp = time.toUtc().toIso8601String().replaceAll(
    RegExp(r'[-:]|\.\d+'),
    '',
  );
  final scope = '${stamp.substring(0, 8)}/$region/s3/aws4_request';
  final bodyHash = sha256.convert(body).toString();
  final signed = {
    ...headers,
    'x-amz-content-sha256': bodyHash,
    'x-amz-date': stamp,
    'x-amz-security-token': ?credentials.sessionToken,
  };
  final canonical = {...signed, 'host': address.authority};
  final names = canonical.keys.toList()..sort();
  final request = [
    method,
    address.path,
    address.query,
    for (final name in names) '$name:${canonical[name]!.trim()}',
    '',
    names.join(';'),
    bodyHash,
  ].join('\n');
  final toSign = [
    'AWS4-HMAC-SHA256',
    stamp,
    scope,
    sha256.convert(utf8.encode(request)),
  ].join('\n');
  var key = utf8.encode('AWS4${credentials.secretAccessKey}') as List<int>;
  for (final part in scope.split('/')) {
    key = _hmac(key, part);
  }
  final signature = Digest(_hmac(key, toSign));
  return {
    ...signed,
    'authorization':
        'AWS4-HMAC-SHA256 Credential=${credentials.accessKeyId}/$scope, '
        'SignedHeaders=${names.join(';')}, Signature=$signature',
  };
}

List<int> _hmac(List<int> key, String text) =>
    Hmac(sha256, key).convert(utf8.encode(text)).bytes;
