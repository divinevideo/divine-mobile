import 'dart:io';

import 'package:app_update_repository/app_update_repository.dart';
import 'package:app_version_client/app_version_client.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/startup/required_update_setup.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockAppVersionClient extends Mock implements AppVersionClient {}

void main() {
  group('createRequiredUpdateRepository', () {
    late _MockAppVersionClient client;
    late SharedPreferences prefs;

    setUpAll(() {
      registerFallbackValue(Uri());
      registerFallbackValue(RequiredVersionPlatform.android);
    });

    setUp(() async {
      client = _MockAppVersionClient();
      when(
        () => client.fetchRequiredVersion(
          any(),
          platform: any(named: 'platform'),
        ),
      ).thenAnswer((_) async => null);
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    tearDown(() => debugDefaultTargetPlatformOverride = null);

    /// What a build of [platform] asks for, or null when it never asks.
    Future<(Uri, RequiredVersionPlatform)?> asks(
      TargetPlatform platform, {
      required bool isReleaseBuild,
      String urlOverride = '',
    }) async {
      debugDefaultTargetPlatformOverride = platform;
      final repository = createRequiredUpdateRepository(
        sharedPreferences: prefs,
        currentVersion: '1.0.44',
        installSource: InstallSource.sideload,
        urlOverride: urlOverride,
        isReleaseBuild: isReleaseBuild,
        appVersionClient: client,
      );
      if (await repository.check() == RequiredUpdateCheck.skipped) return null;
      final arguments = verify(
        () => client.fetchRequiredVersion(
          captureAny(),
          platform: captureAny(named: 'platform'),
        ),
      ).captured;
      return (
        arguments.first as Uri,
        arguments.last as RequiredVersionPlatform,
      );
    }

    test('reads the hosted document in store builds', () async {
      final url = Uri.parse(
        'https://app.divine.video/required_app_version.json',
      );

      expect(
        await asks(TargetPlatform.android, isReleaseBuild: true),
        equals((url, RequiredVersionPlatform.android)),
      );
      expect(
        await asks(TargetPlatform.iOS, isReleaseBuild: true),
        equals((url, RequiredVersionPlatform.ios)),
      );
    });

    test('never asks on desktop', () async {
      expect(await asks(TargetPlatform.macOS, isReleaseBuild: true), isNull);
    });

    test('asks in a local build only when it names a document', () async {
      expect(await asks(TargetPlatform.iOS, isReleaseBuild: false), isNull);
      expect(
        await asks(
          TargetPlatform.iOS,
          isReleaseBuild: false,
          urlOverride: 'http://localhost:8080/required_app_version.json',
        ),
        equals((
          Uri.parse('http://localhost:8080/required_app_version.json'),
          RequiredVersionPlatform.ios,
        )),
      );
    });
  });

  // This file goes live with the next web deployment after a merge, so a
  // mistake in it has to fail here.
  group('web/required_app_version.json', () {
    final document = File('web/required_app_version.json').readAsStringSync();

    for (final platform in RequiredVersionPlatform.values) {
      test('is readable for ${platform.name}', () {
        expect(
          () => parseRequiredAppVersion(document, platform: platform),
          returnsNormally,
        );
      });
    }

    test('names the Android API level the app is built for', () {
      final minimumAndroidSdk = parseRequiredAppVersion(
        document,
        platform: RequiredVersionPlatform.android,
      )?.minimumAndroidSdk;
      final gradle = File('android/app/build.gradle.kts').readAsStringSync();
      final minSdk = RegExp(r'minSdk = (\d+)').firstMatch(gradle)!.group(1)!;

      expect(minimumAndroidSdk ?? int.parse(minSdk), equals(int.parse(minSdk)));
    });
  });
}
