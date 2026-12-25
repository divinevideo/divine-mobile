// ABOUTME: Pins how scripts/lib/package_flutter_reach_detector.dart classifies
// ABOUTME: each workspace package's path to the Flutter SDK (#3338).

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

// ignore: avoid_relative_lib_imports, scripts are outside lib/ and not importable through package:openvine.
import '../../scripts/lib/package_flutter_reach_detector.dart';

void main() {
  group('classifyFlutterReach', () {
    /// Resolved packages outside the workspace, with their runtime deps.
    const hosted = <String, List<String>>{
      'flutter': ['sky_engine'],
      'flutter_web_plugins': ['flutter'],
      'sky_engine': [],
      'engine_wrapper': ['sky_engine'],
      'prefs_plugin': ['flutter'],
      'pure_hosted': [],
      'wraps_prefs': ['prefs_plugin'],
    };

    List<String> classify(Map<String, List<String>> workspace) =>
        classifyFlutterReach(
          runtimeDependencies: {...hosted, ...workspace},
          workspacePackages: workspace.keys.toSet(),
        ).map((entry) => entry.key).toList();

    test('marks a package declaring the Flutter SDK as sdk', () {
      expect(
        classify({
          'ui': ['flutter'],
        }),
        equals(['ui:sdk']),
      );
    });

    test('marks a flutter_web_plugins declaration as sdk', () {
      expect(
        classify({
          'web': ['flutter_web_plugins'],
        }),
        equals(['web:sdk']),
      );
    });

    test('finds direct and transitive paths to the Flutter engine', () {
      expect(
        classify({
          'pixels': ['sky_engine'],
          'repo': ['engine_wrapper'],
        }),
        equals(['pixels:sdk', 'repo:plugin']),
      );
    });

    test('marks a direct Flutter-bound hosted dependency as plugin', () {
      expect(
        classify({
          'repo': ['prefs_plugin', 'pure_hosted'],
        }),
        equals(['repo:plugin']),
      );
    });

    test('follows hosted dependencies to Flutter transitively', () {
      expect(
        classify({
          'repo': ['wraps_prefs'],
        }),
        equals(['repo:plugin']),
      );
    });

    test(
      'marks a package reaching Flutter only through the workspace as via',
      () {
        expect(
          classify({
            'ui': ['flutter'],
            'feature': ['ui'],
          }),
          equals(['feature:via', 'ui:sdk']),
        );
      },
    );

    test('keeps the strongest kind when a package has several paths', () {
      expect(
        classify({
          'ui': ['flutter'],
          'repo': ['ui', 'prefs_plugin'],
        }),
        equals(['repo:plugin', 'ui:sdk']),
      );
    });

    test('omits packages whose runtime dependencies never reach Flutter', () {
      expect(
        classify({
          'pure': ['pure_hosted'],
          'leaf': [],
        }),
        isEmpty,
      );
    });

    test('terminates on a dependency cycle and still finds Flutter', () {
      final entries = classifyFlutterReach(
        runtimeDependencies: {
          'flutter': [],
          'a': ['b'],
          'b': ['a'],
          'c': ['d'],
          'd': ['c', 'flutter'],
        },
        workspacePackages: {'a', 'c'},
      );

      expect(entries.map((entry) => entry.key), equals(['c:plugin']));
    });

    test('names the direct dependencies that carry a package to Flutter', () {
      final entries = classifyFlutterReach(
        runtimeDependencies: {
          ...hosted,
          'ui': ['flutter'],
          'repo': ['ui', 'prefs_plugin', 'pure_hosted'],
        },
        workspacePackages: {'ui', 'repo'},
      );

      expect(
        entries.singleWhere((entry) => entry.name == 'repo').carriers,
        equals(['prefs_plugin', 'ui']),
      );
    });
  });

  group('declaredRuntimeDependencies', () {
    test('reads only the keys of the top-level dependencies block', () {
      const pubspec = '''
name: repo
environment:
  sdk: ^3.11.0
  flutter: ^3.47.0

dependencies:
  flutter:
    sdk: flutter
  # pretend_package: a comment must not count
  models:
    path: ../models
  shared_preferences: ^2.5.3
  account_state_repository:

dev_dependencies:
  flutter_test:
    sdk: flutter

dependency_overrides:
  meta: ^1.18.0

flutter:
  plugin:
    platforms:
      ios:
        pluginClass: Example
''';

      expect(
        declaredRuntimeDependencies(loadYaml(pubspec) as YamlMap),
        equals({
          'flutter',
          'models',
          'shared_preferences',
          'account_state_repository',
        }),
      );
    });

    test('returns an empty set when there is no dependencies block', () {
      final pubspec = loadYaml('name: native_only\n') as YamlMap;
      expect(declaredRuntimeDependencies(pubspec), isEmpty);
    });
  });

  group('detectFlutterReach', () {
    late Directory mobile;

    setUp(() {
      mobile = Directory.systemTemp.createTempSync('flutter_reach');
    });

    tearDown(() {
      if (mobile.existsSync()) mobile.deleteSync(recursive: true);
    });

    void writePubspec(
      String name,
      List<String> dependencies, {
      String? directory,
    }) {
      File('${mobile.path}/packages/${directory ?? name}/pubspec.yaml')
        ..createSync(recursive: true)
        ..writeAsStringSync(
          'name: $name\n\ndependencies:\n'
          '${dependencies.map((dependency) => '  $dependency: any\n').join()}',
        );
    }

    void writeGraph(
      Map<String, List<String>> runtimeDependencies, {
      Map<String, List<String>> devDependencies = const {},
    }) {
      File('${mobile.path}/.dart_tool/package_graph.json')
        ..createSync(recursive: true)
        ..writeAsStringSync(
          jsonEncode({
            'roots': ['openvine'],
            'packages': [
              for (final MapEntry(key: name, value: dependencies)
                  in runtimeDependencies.entries)
                {
                  'name': name,
                  'version': '0.0.0',
                  'dependencies': dependencies,
                  'devDependencies': ?devDependencies[name],
                },
            ],
            'configVersion': 1,
          }),
        );
    }

    Matcher failsClosedNaming(String text) => throwsA(
      isA<FlutterGraphException>().having(
        (exception) => exception.message,
        'message',
        allOf(contains(text), contains('flutter pub get')),
      ),
    );

    test('classifies the workspace from a graph matching its pubspecs', () {
      writePubspec('repo', ['prefs_plugin']);
      writePubspec('pure', []);
      writeGraph({
        'repo': ['prefs_plugin'],
        'pure': [],
        'prefs_plugin': ['flutter'],
        'flutter': [],
      });

      expect(
        detectFlutterReach(mobile).map((entry) => entry.key),
        equals(['repo:plugin']),
      );
    });

    test('reads quoted package names and inline dependency maps', () {
      final pubspec = File('${mobile.path}/packages/repo_dir/pubspec.yaml');
      pubspec
        ..createSync(recursive: true)
        ..writeAsStringSync('''
name: "repo"
dependencies: {prefs_plugin: any}
dev_dependencies: {flutter_test: any}
''');
      writeGraph({
        'repo': ['prefs_plugin'],
        'prefs_plugin': ['flutter'],
        'flutter': [],
      });

      expect(
        detectFlutterReach(mobile).map((entry) => entry.key),
        equals(['repo_dir:plugin']),
      );
    });

    test('fails closed when package_graph.json is missing', () {
      writePubspec('repo', []);

      expect(
        () => detectFlutterReach(mobile),
        failsClosedNaming('package_graph.json'),
      );
    });

    test('fails closed when a workspace package is missing from the graph', () {
      writePubspec('repo', []);
      writePubspec('added_since', []);
      writeGraph({'repo': [], 'flutter': []});

      expect(
        () => detectFlutterReach(mobile),
        failsClosedNaming('added_since'),
      );
    });

    test('fails closed when a referenced hosted package is missing', () {
      writePubspec('repo', ['prefs_plugin']);
      writeGraph({
        'repo': ['prefs_plugin'],
        'flutter': [],
      });

      expect(
        () => detectFlutterReach(mobile),
        failsClosedNaming('prefs_plugin'),
      );
    });

    test(
      'fails closed when a pubspec declares a dependency the graph lacks',
      () {
        writePubspec('repo', ['prefs_plugin']);
        writeGraph({
          'repo': [],
          'prefs_plugin': ['flutter'],
          'flutter': [],
        });

        expect(() => detectFlutterReach(mobile), failsClosedNaming('repo'));
      },
    );

    test('fails closed when a pubspec and the graph name different '
        'dependencies', () {
      writePubspec('repo', ['pure_hosted']);
      writeGraph({
        'repo': ['prefs_plugin'],
        'pure_hosted': [],
        'prefs_plugin': ['flutter'],
        'flutter': [],
      });

      expect(() => detectFlutterReach(mobile), failsClosedNaming('repo'));
    });

    test('keys a package by its directory when its pubspec names it '
        'differently', () {
      writePubspec('repo', ['prefs_plugin'], directory: 'repo_dir');
      writeGraph({
        'repo': ['prefs_plugin'],
        'prefs_plugin': ['flutter'],
        'flutter': [],
      });

      expect(
        detectFlutterReach(mobile).map((entry) => entry.key),
        equals(['repo_dir:plugin']),
      );
    });

    test('ignores devDependencies recorded in the graph', () {
      writePubspec('repo', []);
      writeGraph(
        {
          'repo': [],
          'flutter_test': ['flutter'],
          'flutter': [],
        },
        devDependencies: {
          'repo': ['flutter_test'],
        },
      );

      expect(detectFlutterReach(mobile), isEmpty);
    });
  });
}
