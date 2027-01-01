// ABOUTME: Tests that a failed launch is reported as false on every platform.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/utils/launch_external_url.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../helpers/url_launcher_test_double.dart';

void main() {
  group('launchExternalUrl', () {
    final uri = Uri.parse('https://example.com');
    late UrlLauncherPlatform originalPlatform;

    setUp(() => originalPlatform = UrlLauncherPlatform.instance);
    tearDown(() => UrlLauncherPlatform.instance = originalPlatform);

    test('opens the link in another app', () async {
      final launcher = UrlLauncherTestDouble();
      UrlLauncherPlatform.instance = launcher;

      expect(await launchExternalUrl(uri), isTrue);
      expect(launcher.launched.single.url, equals('https://example.com'));
      expect(launcher.launched.single.useExternalApplication, isTrue);
    });

    test('returns false when the platform refuses the link', () async {
      UrlLauncherPlatform.instance = UrlLauncherTestDouble(launchResult: false);

      expect(await launchExternalUrl(uri), isFalse);
    });

    test('returns false when Android finds no app for the link', () async {
      UrlLauncherPlatform.instance = UrlLauncherTestDouble(
        launchError: PlatformException(code: 'ACTIVITY_NOT_FOUND'),
      );

      expect(await launchExternalUrl(uri), isFalse);
    });
  });
}
