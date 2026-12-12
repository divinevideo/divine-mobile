import 'dart:convert';
import 'dart:io';

/// Fixture directories relative to the package (CI and the pre-push hook) and
/// to `mobile/`, since a run can start in either.
const _fixtureDirs = [
  'test/fixtures',
  'packages/quest_api_client/test/fixtures',
];

/// Reads `test/fixtures/<name>` as text, byte for byte.
String loadFixtureText(String name) => _fixtureDirs
    .map((dir) => File('$dir/$name'))
    .firstWhere(
      (file) => file.existsSync(),
      orElse: () => throw StateError('fixture $name not found'),
    )
    .readAsStringSync();

/// Reads and decodes `test/fixtures/<name>`.
Object? loadFixture(String name) => jsonDecode(loadFixtureText(name));

/// Reads `test/fixtures/<name>` as a mutable JSON map.
Map<String, Object?> loadFixtureMap(String name) =>
    loadFixture(name)! as Map<String, Object?>;
