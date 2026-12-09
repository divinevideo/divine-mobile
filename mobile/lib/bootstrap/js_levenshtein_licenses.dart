import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:openvine/bootstrap/bundled_licenses.dart';

/// The edit distance of the video editor's local search
/// (`lib/utils/levenshtein.dart`) is a port of js-levenshtein. Ported source
/// is outside Flutter's generated NOTICES, so its MIT license is registered
/// here.
const _jsLevenshteinLicenses = <BundledLicense>[
  (
    packages: <String>['js-levenshtein'],
    assetPath: 'assets/licenses/js-levenshtein-MIT.txt',
  ),
];

/// Yields the license of the ported js-levenshtein code.
Stream<LicenseEntry> jsLevenshteinLicenseEntries(AssetBundle bundle) =>
    bundledLicenseEntries(bundle, _jsLevenshteinLicenses);

/// Registers the js-levenshtein license with the global [LicenseRegistry].
///
/// Registration is lazy: the asset loads only when the license page enumerates
/// the registry.
void registerJsLevenshteinLicenses() {
  LicenseRegistry.addLicense(() => jsLevenshteinLicenseEntries(rootBundle));
}
