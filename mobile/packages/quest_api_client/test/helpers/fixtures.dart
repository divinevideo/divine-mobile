import 'dart:convert';
import 'dart:io';

/// Reads and decodes `test/fixtures/<name>`.
Object? loadFixture(String name) =>
    jsonDecode(File('test/fixtures/$name').readAsStringSync());

/// Reads `test/fixtures/<name>` as a mutable JSON map.
Map<String, Object?> loadFixtureMap(String name) =>
    loadFixture(name)! as Map<String, Object?>;
