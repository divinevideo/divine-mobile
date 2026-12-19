import 'dart:convert';
import 'dart:io';

/// Fixture directories relative to the package (CI and the pre-push hook) and
/// to `mobile/`, since a run can start in either.
const _fixtureDirs = [
  'test/fixtures',
  'packages/quest_api_client/test/fixtures',
];

/// Reads and decodes `test/fixtures/<name>`.
Object? loadFixture(String name) {
  final file = _fixtureDirs
      .map((dir) => File('$dir/$name'))
      .firstWhere(
        (file) => file.existsSync(),
        orElse: () => throw StateError('fixture $name not found'),
      );
  return jsonDecode(file.readAsStringSync());
}

/// Reads `test/fixtures/<name>` as a mutable JSON map.
Map<String, Object?> loadFixtureMap(String name) =>
    loadFixture(name)! as Map<String, Object?>;
