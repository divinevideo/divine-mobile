// ABOUTME: Verifies platform locale declarations stay aligned with app l10n.
// ABOUTME: Keeps Android/iOS language pickers in sync with shipped locales.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:xml/xml.dart';

void main() {
  group('platform locale declarations', () {
    final appLocaleCodes = AppLocalizations.supportedLocales
        .map((locale) => locale.languageCode)
        .toSet();

    test('includes Bulgarian in app-supported locales', () {
      expect(appLocaleCodes, contains('bg'));
    });

    test('includes Amharic in app-supported locales', () {
      expect(appLocaleCodes, contains('am'));
    });

    test('includes Vietnamese in app-supported locales', () {
      expect(appLocaleCodes, contains('vi'));
    });

    test('includes Urdu in app-supported locales', () {
      expect(appLocaleCodes, contains('ur'));
    });

    test('includes Chinese in app-supported locales', () {
      expect(appLocaleCodes, contains('zh'));
    });

    test('includes Malay in app-supported locales', () {
      expect(appLocaleCodes, contains('ms'));
    });

    test('includes Telugu in app-supported locales', () {
      expect(appLocaleCodes, contains('te'));
    });

    test('Android per-app language config includes all app locales', () {
      final androidConfig = File(
        'android/app/src/main/res/xml/locales_config.xml',
      ).readAsStringSync();

      for (final localeCode in appLocaleCodes) {
        expect(
          androidConfig,
          contains('android:name="$localeCode"'),
          reason: 'Android locale config is missing $localeCode',
        );
      }
    });

    test('Android string resources translate every app locale', () {
      // Native screens such as the missing-engine recovery run without
      // Flutter, so their text comes from Android resources, not ARB files.
      final englishNames = _androidStringNames('values');
      expect(englishNames, isNotEmpty);

      for (final localeCode in appLocaleCodes.where((code) => code != 'en')) {
        // Three-letter codes need Android's BCP 47 qualifier form.
        final directory = localeCode.length == 3
            ? 'values-b+$localeCode'
            : 'values-$localeCode';
        expect(
          _androidStringNames(directory),
          containsAll(englishNames),
          reason: 'Android $directory/strings.xml is missing a translation',
        );
      }
    });

    test('iOS Info.plist declares all app locales', () {
      final infoPlist = File('ios/Runner/Info.plist').readAsStringSync();

      for (final localeCode in appLocaleCodes) {
        expect(
          infoPlist,
          contains('<string>$localeCode</string>'),
          reason: 'CFBundleLocalizations is missing $localeCode',
        );
      }
    });

    test('macOS Info.plist declares all app locales', () {
      final infoPlist = File('macos/Runner/Info.plist').readAsStringSync();

      for (final localeCode in appLocaleCodes) {
        expect(
          infoPlist,
          contains('<string>$localeCode</string>'),
          reason: 'macOS CFBundleLocalizations is missing $localeCode',
        );
      }
    });

    test('Xcode knownRegions includes all app locales', () {
      final projectFile = File('ios/Runner.xcodeproj/project.pbxproj')
          .readAsStringSync();

      for (final localeCode in appLocaleCodes) {
        expect(
          projectFile,
          contains(RegExp('\\b${RegExp.escape(localeCode)},')),
          reason: 'Xcode knownRegions is missing $localeCode',
        );
      }
    });
  });
}

/// Names of the translatable strings in one Android `values*` directory.
Set<String> _androidStringNames(String directory) {
  final file = File('android/app/src/main/res/$directory/strings.xml');
  if (!file.existsSync()) return const {};
  return XmlDocument.parse(file.readAsStringSync())
      .findAllElements('string')
      .where((string) => string.getAttribute('translatable') != 'false')
      .map((string) => string.getAttribute('name'))
      .whereType<String>()
      .toSet();
}
