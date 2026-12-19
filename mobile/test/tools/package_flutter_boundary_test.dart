// ABOUTME: Tests scripts/check_package_flutter_boundary.sh, the #3338 ratchet on
// ABOUTME: how each package reaches Flutter, against fixture repos with a graph.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Pins the rules of the Flutter boundary ratchet (#3338).
///
/// The baseline lists every package whose runtime dependencies reach the
/// Flutter SDK, keyed `name:kind`: `sdk` when it declares Flutter itself,
/// `plugin` when a direct dependency outside the workspace reaches Flutter,
/// and `via` when it reaches Flutter only through other workspace packages.
/// These tests run the real guard against a temp repo whose
/// `.dart_tool/package_graph.json` matches its fixture pubspecs, because the
/// guard reads the resolved graph rather than the pubspecs alone.
void main() {
  group('package_flutter_boundary', () {
    late Directory tmp;
    late Directory repoRoot;

    /// Resolved packages outside the workspace, with their runtime deps.
    const hostedPackages = <String, List<String>>{
      'flutter': [],
      'prefs_plugin': ['flutter'],
      'pure_hosted': [],
    };

    /// The base commit's workspace: one package of each kind and a pure one.
    const baseWorkspace = <String, List<String>>{
      'existing_ui': ['flutter'],
      'listed_plugin': ['prefs_plugin'],
      'listed_via': ['existing_ui'],
      'pure_repo': ['pure_hosted'],
    };

    const baseBaseline = [
      'existing_ui:sdk',
      'listed_plugin:plugin',
      'listed_via:via',
    ];

    const pluginBlock = '''
flutter: # Flutter package metadata
  plugin: # Native registration
    platforms:
      ios:
        pluginClass: FixturePlugin
''';

    void git(List<String> arguments) {
      final result = Process.runSync('git', [
        '-C',
        repoRoot.path,
        ...arguments,
      ]);
      expect(
        result.exitCode,
        0,
        reason: 'git ${arguments.join(' ')}: ${result.stderr}',
      );
    }

    void commit(String message) {
      git(['add', '-A']);
      git([
        '-c',
        'user.email=boundary-test@example.invalid',
        '-c',
        'user.name=Boundary Test',
        '-c',
        'commit.gpgsign=false',
        'commit',
        '-q',
        '-m',
        message,
      ]);
    }

    /// Writes [workspace]'s pubspecs and a package graph that resolves them.
    void writeWorkspace(
      Map<String, List<String>> workspace, {
      Set<String> plugins = const {},
    }) {
      final packages = Directory('${repoRoot.path}/mobile/packages');
      if (packages.existsSync()) packages.deleteSync(recursive: true);
      for (final MapEntry(key: name, value: dependencies)
          in workspace.entries) {
        final pubspec = StringBuffer('name: $name\n\ndependencies:\n');
        for (final dependency in dependencies) {
          pubspec.write(
            dependency == 'flutter'
                ? '  flutter:\n    sdk: flutter\n'
                : '  $dependency: any\n',
          );
        }
        if (plugins.contains(name)) pubspec.write(pluginBlock);
        File('${packages.path}/$name/pubspec.yaml')
          ..createSync(recursive: true)
          ..writeAsStringSync(pubspec.toString());
      }
      File('${repoRoot.path}/mobile/.dart_tool/package_graph.json')
        ..createSync(recursive: true)
        ..writeAsStringSync(
          jsonEncode({
            'roots': ['openvine', ...workspace.keys],
            'packages': [
              for (final MapEntry(key: name, value: dependencies) in {
                ...hostedPackages,
                ...workspace,
              }.entries)
                {
                  'name': name,
                  'version': '0.0.0',
                  'dependencies': dependencies,
                },
            ],
            'configVersion': 1,
          }),
        );
    }

    void writeBaseline(List<String> entries) {
      File(
          '${repoRoot.path}/mobile/scripts/baseline/package_flutter_reach.txt',
        )
        ..createSync(recursive: true)
        ..writeAsStringSync('# fixture baseline\n${entries.join('\n')}\n');
    }

    ProcessResult runGuard() => Process.runSync(
      'bash',
      ['${repoRoot.path}/mobile/scripts/check_package_flutter_boundary.sh'],
      environment: {'PACKAGE_FLUTTER_BASELINE_BASE_REF': 'HEAD'},
    );

    String outputOf(ProcessResult result) => '${result.stdout}${result.stderr}';

    setUp(() {
      tmp = Directory.systemTemp.createTempSync('package_flutter_boundary');
      repoRoot = Directory('${tmp.path}/repo')..createSync(recursive: true);

      for (final relative in const [
        'scripts/check_package_flutter_boundary.sh',
        'scripts/lib/list_ratchet.sh',
        'scripts/lib/package_flutter_reach_detector.dart',
      ]) {
        File(relative).copySync(
          (File(
            '${repoRoot.path}/mobile/$relative',
          )..createSync(recursive: true)).path,
        );
      }

      writeWorkspace(baseWorkspace);
      // The copied detector uses the workspace's resolved YAML package.
      File('.dart_tool/package_config.json').copySync(
        '${repoRoot.path}/mobile/.dart_tool/package_config.json',
      );
      writeBaseline(baseBaseline);
      git(['init', '-q']);
      commit('base');
    });

    tearDown(() {
      if (tmp.existsSync()) tmp.deleteSync(recursive: true);
    });

    group('accepts', () {
      test('a workspace whose Flutter-reaching packages are all listed', () {
        final result = runGuard();

        expect(result.exitCode, 0, reason: outputOf(result));
        expect(result.stdout, contains('OK [package_flutter_boundary]'));
      });

      test('a listed package dropping to a weaker kind in the baseline', () {
        writeWorkspace({
          ...baseWorkspace,
          'listed_plugin': ['existing_ui'],
        });
        writeBaseline([
          'existing_ui:sdk',
          'listed_plugin:via',
          'listed_via:via',
        ]);

        final result = runGuard();

        expect(result.exitCode, 0, reason: outputOf(result));
      });

      test('a new package reaching Flutter only through listed packages', () {
        writeWorkspace({
          ...baseWorkspace,
          'new_feature': ['listed_via'],
        });
        writeBaseline([...baseBaseline, 'new_feature:via']);

        final result = runGuard();

        expect(result.exitCode, 0, reason: outputOf(result));
      });

      test('a new package that ships its own flutter: plugin: block', () {
        writeWorkspace(
          {
            ...baseWorkspace,
            'new_plugin': ['flutter'],
          },
          plugins: {'new_plugin'},
        );
        writeBaseline([...baseBaseline, 'new_plugin:sdk']);

        final result = runGuard();

        expect(result.exitCode, 0, reason: outputOf(result));
      });
    });

    group('rejects', () {
      test('an existing package that starts depending on a Flutter plugin', () {
        writeWorkspace({
          ...baseWorkspace,
          'pure_repo': ['pure_hosted', 'prefs_plugin'],
        });

        final result = runGuard();

        expect(result.exitCode, isNot(0));
        expect(result.stdout, contains('pure_repo:plugin'));
      });

      test('an existing package that starts depending on a Flutter plugin '
          'even when the baseline is updated', () {
        writeWorkspace({
          ...baseWorkspace,
          'pure_repo': ['pure_hosted', 'prefs_plugin'],
        });
        writeBaseline([...baseBaseline, 'pure_repo:plugin']);

        final result = runGuard();

        expect(result.exitCode, isNot(0));
        expect(result.stdout, contains('baseline GREW'));
        expect(result.stdout, contains('pure_repo:plugin'));
      });

      test('an existing package that starts reaching Flutter through the '
          'workspace even when the baseline is updated', () {
        writeWorkspace({
          ...baseWorkspace,
          'pure_repo': ['pure_hosted', 'listed_via'],
        });
        writeBaseline([...baseBaseline, 'pure_repo:via']);

        final result = runGuard();

        expect(result.exitCode, isNot(0));
        expect(result.stdout, contains('baseline GREW'));
        expect(result.stdout, contains('pure_repo:via'));
      });

      test('a listed package moving to a stronger kind even when the '
          'baseline is updated', () {
        writeWorkspace({
          ...baseWorkspace,
          'listed_via': ['existing_ui', 'flutter'],
        });
        writeBaseline([
          'existing_ui:sdk',
          'listed_plugin:plugin',
          'listed_via:sdk',
        ]);

        final result = runGuard();

        expect(result.exitCode, isNot(0));
        expect(result.stdout, contains('baseline GREW'));
        expect(result.stdout, contains('listed_via:sdk'));
      });

      test('a listed package moving to a stronger kind, and advises removing '
          'the dependency rather than regenerating', () {
        writeWorkspace({
          ...baseWorkspace,
          'listed_via': ['existing_ui', 'flutter'],
        });

        final result = runGuard();

        expect(result.exitCode, isNot(0));
        expect(result.stdout, contains('listed_via:sdk'));
        expect(result.stdout, contains('listed_via:via'));
        expect(result.stdout, contains('otherwise remove the dependency'));
        expect(result.stdout, isNot(contains('more weakly')));
      });

      test('a new package that depends on a Flutter plugin directly', () {
        writeWorkspace({
          ...baseWorkspace,
          'new_prefs': ['prefs_plugin'],
        });
        writeBaseline([...baseBaseline, 'new_prefs:plugin']);

        final result = runGuard();

        expect(result.exitCode, isNot(0));
        expect(result.stdout, contains('baseline GREW'));
        expect(result.stdout, contains('new_prefs:plugin'));
      });

      test('a new package declaring the Flutter SDK without a plugin '
          'block', () {
        writeWorkspace({
          ...baseWorkspace,
          'new_widgets': ['flutter'],
        });
        writeBaseline([...baseBaseline, 'new_widgets:sdk']);

        final result = runGuard();

        expect(result.exitCode, isNot(0));
        expect(result.stdout, contains('baseline GREW'));
        expect(result.stdout, contains('new_widgets:sdk'));
      });

      test('an existing plugin package re-growing its baseline entry', () {
        writeWorkspace(
          {
            ...baseWorkspace,
            'existing_plugin': ['flutter'],
          },
          plugins: {'existing_plugin'},
        );
        commit('add an existing plugin without a baseline entry');
        writeBaseline([...baseBaseline, 'existing_plugin:sdk']);

        final result = runGuard();

        expect(result.exitCode, isNot(0));
        expect(result.stdout, contains('baseline GREW'));
        expect(result.stdout, contains('existing_plugin:sdk'));
      });

      test('a workspace whose package_graph.json is missing', () {
        File(
          '${repoRoot.path}/mobile/.dart_tool/package_graph.json',
        ).deleteSync();

        final result = runGuard();

        expect(result.exitCode, isNot(0));
        expect(outputOf(result), contains('flutter pub get'));
      });

      test('a workspace whose package_config.json is missing', () {
        File(
          '${repoRoot.path}/mobile/.dart_tool/package_config.json',
        ).deleteSync();

        final result = runGuard();

        expect(result.exitCode, 2);
        expect(result.stderr, contains('Run flutter pub get'));
      });
    });
  });
}
