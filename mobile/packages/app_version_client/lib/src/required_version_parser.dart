import 'dart:convert';

import 'package:app_version_client/src/models/required_app_version.dart';

final _releaseVersion = RegExp(r'^\d+\.\d+\.\d+$');

/// Reads what the required-version document in [body] says for [platform].
///
/// Returns null when it sets no requirement for [platform].
///
/// Anything else that is not a complete, well-formed requirement throws a
/// [FormatException], so a typo or an unrelated page served in its place is
/// never taken for "no requirement". Only [platform]'s own entry is read: a
/// mistake in the other one does not matter here.
RequiredAppVersion? parseRequiredAppVersion(
  String body, {
  required RequiredVersionPlatform platform,
}) {
  final document = jsonDecode(body);
  if (document is! Map<String, dynamic>) {
    throw const FormatException('Not a required-version document');
  }
  if (document['schema_version'] != 1) {
    throw const FormatException('Unknown required-version schema');
  }
  if (!document.containsKey(platform.name)) {
    throw FormatException('No entry for ${platform.name}');
  }

  final entry = document[platform.name];
  if (entry == null) return null;
  if (entry is! Map<String, dynamic>) {
    throw FormatException('Malformed entry for ${platform.name}');
  }

  final minimumVersion = entry['minimum_version'];
  if (minimumVersion is! String || !_releaseVersion.hasMatch(minimumVersion)) {
    throw FormatException('Malformed minimum_version for ${platform.name}');
  }
  final enforcement = RequiredVersionEnforcement.values
      .asNameMap()[entry['enforcement']];
  if (enforcement == null) {
    throw FormatException('Malformed enforcement for ${platform.name}');
  }

  return switch (platform) {
    RequiredVersionPlatform.ios => RequiredAppVersion(
      minimumVersion: minimumVersion,
      enforcement: enforcement,
    ),
    RequiredVersionPlatform.android => RequiredAppVersion(
      minimumVersion: minimumVersion,
      enforcement: enforcement,
      googlePlayVersionCode: _positiveInt(entry, 'google_play_version_code'),
      minimumAndroidSdk: _positiveInt(entry, 'minimum_android_sdk'),
    ),
  };
}

int _positiveInt(Map<String, dynamic> entry, String key) {
  final value = entry[key];
  if (value is! int || value <= 0) throw FormatException('Malformed $key');
  return value;
}
