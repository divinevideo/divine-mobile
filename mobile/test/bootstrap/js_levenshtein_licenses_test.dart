import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/bootstrap/js_levenshtein_licenses.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('jsLevenshteinLicenseEntries', () {
    test("loads js-levenshtein's MIT license", () async {
      final entries = await jsLevenshteinLicenseEntries(rootBundle).toList();

      expect(entries.single.packages, equals(['js-levenshtein']));
      final text = entries.single.paragraphs
          .map((paragraph) => paragraph.text)
          .join('\n');
      expect(text, contains('MIT License'));
      expect(text, contains('Copyright (c) 2017 Gustaf Andersson'));
    });
  });

  group('registerJsLevenshteinLicenses', () {
    tearDown(LicenseRegistry.reset);

    test('adds the js-levenshtein license to the global registry', () async {
      registerJsLevenshteinLicenses();

      final entries = await LicenseRegistry.licenses
          .where((entry) => entry.packages.contains('js-levenshtein'))
          .toList();

      expect(entries, hasLength(1));
    });
  });
}
