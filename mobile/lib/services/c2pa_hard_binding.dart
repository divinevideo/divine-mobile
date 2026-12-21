// ABOUTME: Digests the assertion that ties a C2PA manifest to its file, so a
// ABOUTME: creator binding can name the one manifest it was made for.

import 'dart:convert';

import 'package:c2pa_flutter/c2pa.dart';
import 'package:c2pa_flutter/c2pa_platform_interface.dart';
import 'package:crypto/crypto.dart';

/// Reads the detailed C2PA report of the file at `filePath`, the only report
/// that lists a manifest's hard binding.
typedef C2paDetailedReportReader = Future<String?> Function(String filePath);

/// The digest of a manifest's hard binding.
///
/// A manifest carries one `c2pa.hash.*` assertion, its hard binding: the hash
/// of the file it sits in and the parts that hash leaves out. The hash also
/// depends on how large the manifest is, so manifests of different sizes over
/// the same footage have different hard bindings. A creator binding signs the
/// digest of that assertion, which a verifier can recompute from the file
/// alone, for the active manifest and for every manifest in its history.
///
/// The claim's own hash of the assertion cannot stand in for the digest: C2PA
/// salts every assertion anew each time it signs, so the two passes of
/// `C2paCreatorBindingSigner` never agree on it.
abstract final class C2paHardBinding {
  static const _labelPrefix = 'c2pa.hash.';

  /// Fields that say nothing about which bytes the hash covers: a name, and
  /// zeros that keep the assertion's size. A reader is free to shorten them,
  /// so the digest leaves them out.
  static const _descriptiveFields = {'name', 'pad', 'pad2'};

  /// Only parses the manifest store. Whoever trusts the file has validated it
  /// already, and the file of a layout pass carries no valid signature.
  static final String _parseOnlySettings = jsonEncode({
    'version': 1,
    'verify': {
      'verify_after_reading': false,
      'remote_manifest_fetch': false,
      'ocsp_fetch': false,
    },
  });

  /// The digest of every manifest in the detailed [report], by its label.
  ///
  /// A manifest without exactly one hard binding is left out: with none or
  /// several there is no telling which file it was made for.
  static Map<String, String> digestsByManifest(Map<String, dynamic> report) {
    final manifests = report['manifests'];
    if (manifests is! Map<String, dynamic>) return const {};
    return {
      for (final MapEntry(key: label, value: manifest) in manifests.entries)
        label: ?_digestOf(manifest),
    };
  }

  /// The digest of the active manifest in the detailed [report], or null when
  /// it has none.
  static String? activeDigest(Map<String, dynamic> report) =>
      digestsByManifest(report)[report['active_manifest']];

  static String? _digestOf(Object? manifest) {
    if (manifest is! Map<String, dynamic>) return null;
    final assertions = manifest['assertion_store'];
    if (assertions is! Map<String, dynamic>) return null;
    final hardBindings = assertions.entries
        .where((entry) => entry.key.startsWith(_labelPrefix))
        .toList();
    if (hardBindings.length != 1) return null;
    final MapEntry(key: label, value: assertion) = hardBindings.single;
    if (assertion is! Map<String, dynamic>) return null;
    final canonical = jsonEncode(
      _canonical({
        'label': label,
        'assertion': {
          for (final MapEntry(:key, :value) in assertion.entries)
            if (!_descriptiveFields.contains(key)) key: value,
        },
      }),
    );
    return sha256.convert(utf8.encode(canonical)).toString();
  }

  /// [value] with its keys sorted and its byte strings in one notation, so the
  /// digest does not depend on how a reader version prints the assertion.
  ///
  /// The reader prints bytes as `b64'<base64>'`. A list of numbers, the other
  /// way to write them in JSON, counts as the same bytes.
  static Object? _canonical(Object? value) => switch (value) {
    final Map<String, dynamic> map => {
      for (final key in map.keys.toList()..sort()) key: _canonical(map[key]),
    },
    final List<dynamic> list when list.every(_isByte) =>
      "b64'${base64Encode(list.cast<int>())}'",
    final List<dynamic> list => list.map(_canonical).toList(),
    _ => value,
  };

  static bool _isByte(Object? value) =>
      value is int && value >= 0 && value <= 255;

  /// Reads the detailed report of [filePath] with the c2pa plugin.
  static Future<String?> readDetailedReport(String filePath) async {
    final settings = await C2paSettings.create();
    try {
      await settings.updateFromString(_parseOnlySettings, 'json');
      final context = await C2paContext.fromSettings(settings);
      try {
        return await C2paPlatform.instance.readFileDetailed(
          filePath,
          true,
          contextHandle: context.handle,
        );
      } finally {
        await context.dispose();
      }
    } finally {
      await settings.dispose();
    }
  }
}
