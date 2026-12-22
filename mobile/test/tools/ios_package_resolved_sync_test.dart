// ABOUTME: Tests for the guard that keeps the two iOS Package.resolved files
// ABOUTME: pinned to the same Swift packages
// ABOUTME: (scripts/check_ios_package_resolved_sync.sh, #12350).

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Drives `scripts/check_ios_package_resolved_sync.sh` against synthetic
/// lockfiles. Flutter resolves the project file and Xcode builds from the
/// workspace file, so a pin raised in only one of them goes unnoticed.
void main() {
  group('check_ios_package_resolved_sync', () {
    late Directory tmp;
    late String projectPath;
    late String workspacePath;

    Map<String, Object?> pin(
      String identity, {
      String? version = '1.0.0',
      String? branch,
      String revision = 'aaaa',
      String? location,
    }) => {
      'identity': identity,
      'kind': 'remoteSourceControl',
      'location': location ?? 'https://example.com/$identity.git',
      'state': {
        'revision': revision,
        'version': ?version,
        'branch': ?branch,
      },
    };

    void writeResolved(
      String path,
      List<Map<String, Object?>> pins, {
      String? originHash,
    }) {
      File(path).writeAsStringSync(
        jsonEncode({
          'originHash': ?originHash,
          'pins': pins,
          'version': originHash == null ? 2 : 3,
        }),
      );
    }

    ProcessResult run() => Process.runSync('bash', [
      '${Directory.current.path}/scripts/check_ios_package_resolved_sync.sh',
      projectPath,
      workspacePath,
    ]);

    setUp(() {
      tmp = Directory.systemTemp.createTempSync('ios_package_resolved_');
      projectPath = '${tmp.path}/project.resolved';
      workspacePath = '${tmp.path}/workspace.resolved';
    });

    tearDown(() => tmp.deleteSync(recursive: true));

    group('passes', () {
      test('when only the order and the file metadata differ', () {
        writeResolved(projectPath, [pin('a'), pin('b')], originHash: 'one');
        writeResolved(workspacePath, [pin('b'), pin('a')]);

        final result = run();

        expect(result.exitCode, 0, reason: '${result.stdout}${result.stderr}');
        expect(result.stdout, contains('2 Swift packages'));
      });
    });

    group('fails', () {
      test('naming the package and both versions when a version differs', () {
        writeResolved(projectPath, [
          pin('same'),
          pin('swift-asn1', version: '1.7.5', revision: 'bbbb'),
        ]);
        writeResolved(workspacePath, [
          pin('same'),
          pin('swift-asn1', version: '1.7.2'),
        ]);

        final result = run();

        expect(result.exitCode, 1);
        expect(
          result.stdout,
          contains('swift-asn1: project 1.7.5 (bbbb), workspace 1.7.2 (aaaa)'),
        );
        expect(result.stdout, isNot(contains('same:')));
        expect(result.stdout, contains('cp $workspacePath $projectPath'));
      });

      test('when one version points at two revisions', () {
        writeResolved(projectPath, [pin('a', revision: 'bbbb')]);
        writeResolved(workspacePath, [pin('a')]);

        final result = run();

        expect(result.exitCode, 1);
        expect(
          result.stdout,
          contains('a: project 1.0.0 (bbbb), workspace 1.0.0 (aaaa)'),
        );
      });

      test('when a package comes from two repositories', () {
        writeResolved(projectPath, [
          pin('a', location: 'https://example.com/fork.git'),
        ]);
        writeResolved(workspacePath, [pin('a')]);

        final result = run();

        expect(result.exitCode, 1);
        expect(result.stdout, contains('https://example.com/fork.git'));
        expect(result.stdout, contains('https://example.com/a.git'));
      });

      test('when either file lacks a package the other pins', () {
        writeResolved(projectPath, [
          pin('both'),
          pin('project-only', version: null, branch: 'main'),
        ]);
        writeResolved(workspacePath, [pin('both'), pin('workspace-only')]);

        final result = run();

        expect(result.exitCode, 1);
        expect(
          result.stdout,
          contains('project-only: project main (aaaa), workspace not pinned'),
        );
        expect(
          result.stdout,
          contains('workspace-only: project not pinned, workspace 1.0.0'),
        );
      });

      test('when a file is missing, malformed or pins nothing', () {
        writeResolved(projectPath, [pin('a')]);
        expect(run().exitCode, 1);
        expect(run().stdout, contains('missing $workspacePath'));

        for (final contents in ['<<<<<<< HEAD', '[]', '{}', '{"pins": []}']) {
          File(workspacePath).writeAsStringSync(contents);
          File(projectPath).writeAsStringSync(contents);

          final result = run();

          expect(result.exitCode, 1, reason: contents);
          expect(result.stdout, contains(projectPath), reason: contents);
        }
      });
    });

    test('the tracked files agree', () {
      projectPath =
          'ios/Runner.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/'
          'Package.resolved';
      workspacePath =
          'ios/Runner.xcworkspace/xcshareddata/swiftpm/Package.resolved';

      final result = run();

      expect(result.exitCode, 0, reason: '${result.stdout}${result.stderr}');
    });
  });
}
