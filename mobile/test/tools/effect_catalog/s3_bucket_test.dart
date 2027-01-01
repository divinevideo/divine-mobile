// ABOUTME: Checks the upload signature against the examples AWS publishes for
// ABOUTME: Signature Version 4, which Cloudflare R2 checks the same way.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import '../../../tools/effect_catalog/s3_bucket.dart';

void main() {
  group('signedS3Headers', () {
    // https://docs.aws.amazon.com/AmazonS3/latest/API/sig-v4-header-based-auth.html
    const S3Credentials credentials = (
      accessKeyId: 'AKIAIOSFODNN7EXAMPLE',
      secretAccessKey: 'wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY',
      sessionToken: null,
    );
    final time = DateTime.utc(2013, 5, 24);

    test("signs AWS's example of an upload", () {
      final headers = signedS3Headers(
        method: 'PUT',
        address: Uri.parse(
          'https://examplebucket.s3.amazonaws.com/test%24file.text',
        ),
        headers: {
          'date': 'Fri, 24 May 2013 00:00:00 GMT',
          'x-amz-storage-class': 'REDUCED_REDUNDANCY',
        },
        body: utf8.encode('Welcome to Amazon S3.'),
        credentials: credentials,
        time: time,
        region: 'us-east-1',
      );

      expect(
        headers['authorization'],
        equals(
          'AWS4-HMAC-SHA256 '
          'Credential=AKIAIOSFODNN7EXAMPLE/20130524/us-east-1/s3/aws4_request, '
          'SignedHeaders=date;host;x-amz-content-sha256;x-amz-date;'
          'x-amz-storage-class, '
          'Signature='
          '98ad721746da40c64f1a55b78f14c238d841ea1380cd77a1b5971af0ece108bd',
        ),
      );
    });

    test('covers the token of a temporary key', () {
      final headers = signedS3Headers(
        method: 'PUT',
        address: Uri.parse('https://bucket.example/assets/catalog.json'),
        headers: const {},
        body: const [],
        credentials: (
          accessKeyId: credentials.accessKeyId,
          secretAccessKey: credentials.secretAccessKey,
          sessionToken: 'token',
        ),
        time: time,
      );

      expect(headers['x-amz-security-token'], equals('token'));
      expect(headers['authorization'], contains(';x-amz-security-token,'));
    });
  });
}
