import 'dart:convert';

import 'package:app_version_client/app_version_client.dart';
import 'package:test/test.dart';

void main() {
  group('parseRequiredAppVersion', () {
    const androidEntry = {
      'minimum_version': '1.0.45',
      'enforcement': 'soft',
      'google_play_version_code': 1030,
      'minimum_android_sdk': 28,
    };
    const iosEntry = {'minimum_version': '1.0.45', 'enforcement': 'hard'};

    String document({Object? android, Object? ios, Object? schema = 1}) =>
        jsonEncode({'schema_version': schema, 'android': android, 'ios': ios});

    RequiredAppVersion? parse(
      String body, [
      RequiredVersionPlatform platform = RequiredVersionPlatform.android,
    ]) => parseRequiredAppVersion(body, platform: platform);

    test('reads the requirement of each platform', () {
      final body = document(android: androidEntry, ios: iosEntry);

      expect(
        parse(body),
        equals(
          const RequiredAppVersion(
            minimumVersion: '1.0.45',
            googlePlayVersionCode: 1030,
            minimumAndroidSdk: 28,
          ),
        ),
      );
      expect(
        parse(body, RequiredVersionPlatform.ios),
        equals(
          const RequiredAppVersion(
            minimumVersion: '1.0.45',
            enforcement: RequiredVersionEnforcement.hard,
          ),
        ),
      );
    });

    test('returns null for a platform without a requirement', () {
      final body = document(android: androidEntry);

      expect(parse(body, RequiredVersionPlatform.ios), isNull);
      expect(parse(body), isNotNull);
    });

    test('is not affected by a mistake in the other platform', () {
      final body = document(
        android: {'minimum_version': 'latest'},
        ios: iosEntry,
      );

      expect(
        parse(body, RequiredVersionPlatform.ios)?.minimumVersion,
        equals('1.0.45'),
      );
    });

    final broken = {
      'a web page served in its place': '<!DOCTYPE html><html></html>',
      'a document that is not an object': '[]',
      'an unknown schema': document(android: androidEntry, schema: 2),
      'a missing platform entry': jsonEncode({'schema_version': 1}),
      'an entry that is not an object': document(android: '1.0.45'),
      'a missing version': document(
        android: {...androidEntry}..remove('minimum_version'),
      ),
      'a version with a prefix': document(
        android: {...androidEntry, 'minimum_version': 'v1.0.45'},
      ),
      'an incomplete version': document(
        android: {...androidEntry, 'minimum_version': '1.0'},
      ),
      'a missing enforcement': document(
        android: {...androidEntry}..remove('enforcement'),
      ),
      'an unknown enforcement': document(
        android: {...androidEntry, 'enforcement': 'strict'},
      ),
      'a missing Play version code': document(
        android: {...androidEntry}..remove('google_play_version_code'),
      ),
      'a Play version code in quotes': document(
        android: {...androidEntry, 'google_play_version_code': '1030'},
      ),
      'a missing Android API level': document(
        android: {...androidEntry}..remove('minimum_android_sdk'),
      ),
    };
    for (final MapEntry(key: name, value: body) in broken.entries) {
      test('throws on $name', () {
        expect(() => parse(body), throwsFormatException);
      });
    }
  });
}
