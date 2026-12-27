// ABOUTME: Tests Mobile CI and QA scope detection across GitHub event types.
// ABOUTME: Pins focused classifications and every fail-open API boundary.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// One detector invocation: its process result, the parsed $GITHUB_OUTPUT,
/// and the argument line of every `gh` call it made.
typedef DetectorRun = ({
  ProcessResult result,
  Map<String, String> outputs,
  List<String> ghCalls,
});

void main() {
  group('detect_mobile_ci_scope.sh', () {
    late Directory sandbox;
    late String scriptPath;
    late String outputPath;

    setUp(() {
      sandbox = Directory.systemTemp.createTempSync('mobile_ci_scope_');
      scriptPath = File(
        p.join(
          Directory.current.path,
          'scripts',
          'ci',
          'detect_mobile_ci_scope.sh',
        ),
      ).absolute.path;
      outputPath = p.join(sandbox.path, 'github-output');

      final fakeGh = File(p.join(sandbox.path, 'bin', 'gh'))
        ..parent.createSync(recursive: true)
        ..writeAsStringSync(
          '#!/usr/bin/env bash\n'
          r'''
set -euo pipefail

if [ -n "${FAKE_GH_LOG:-}" ]; then
  printf '%s\n' "$*" >> "$FAKE_GH_LOG"
fi

emit_files() {
  if [ -n "${FAKE_CHANGED_FILES:-}" ]; then
    printf '%s\n' "$FAKE_CHANGED_FILES"
  fi
}

case "$*" in
  *"/files"*) emit_files ;;
  *".changed_files"*) printf '%s\n' "${FAKE_CHANGED_TOTAL:-0}" ;;
  *"/compare/"*) emit_files ;;
  *) echo "Unexpected gh invocation: $*" >&2; exit 2 ;;
esac
''',
        );
      Process.runSync('chmod', ['+x', fakeGh.path]);
    });

    tearDown(() {
      if (sandbox.existsSync()) sandbox.deleteSync(recursive: true);
    });

    DetectorRun runDetector({
      required String event,
      List<String> changedFiles = const [],
      int changedTotal = 0,
      String pushBeforeSha = 'push-before',
      String pushAfterSha = 'push-after',
    }) {
      final ghLogPath = p.join(sandbox.path, 'gh-calls');
      final result = Process.runSync(
        'bash',
        [scriptPath],
        environment: {
          'FAKE_GH_LOG': ghLogPath,
          'PATH':
              '${p.join(sandbox.path, 'bin')}:${Platform.environment['PATH']}',
          'GITHUB_EVENT_NAME': event,
          'GITHUB_REPOSITORY': 'divinevideo/divine-mobile',
          'GITHUB_OUTPUT': outputPath,
          'PR_NUMBER': '7058',
          'QUEUE_BASE_SHA': 'base-sha',
          'QUEUE_HEAD_SHA': 'head-sha',
          'PUSH_BEFORE_SHA': pushBeforeSha,
          'PUSH_AFTER_SHA': pushAfterSha,
          'FAKE_CHANGED_FILES': changedFiles.join('\n'),
          'FAKE_CHANGED_TOTAL': '$changedTotal',
        },
      );

      final outputs = <String, String>{};
      final outputFile = File(outputPath);
      if (outputFile.existsSync()) {
        for (final line in outputFile.readAsLinesSync()) {
          final separator = line.indexOf('=');
          if (separator > 0) {
            outputs[line.substring(0, separator)] = line.substring(
              separator + 1,
            );
          }
        }
      }
      final ghLog = File(ghLogPath);
      return (
        result: result,
        outputs: outputs,
        ghCalls: ghLog.existsSync()
            ? ghLog.readAsLinesSync()
            : const <String>[],
      );
    }

    void expectScope(
      DetectorRun run, {
      required bool app,
      required bool native,
      Map<String, bool> also = const {},
    }) {
      expect(run.result.exitCode, 0, reason: run.result.stderr.toString());
      expect(run.outputs['app'], '$app');
      expect(run.outputs['native'], '$native');
      expect(
        run.outputs.keys,
        containsAll(<String>{
          'docs_only',
          'app',
          'native',
          'ios_native',
          'android_native',
          'android',
          'ios',
          'service',
          'maestro_static',
          'smoke',
          'performance',
          'ci_config',
        }),
      );
      for (final entry in also.entries) {
        expect(run.outputs[entry.key], '${entry.value}', reason: entry.key);
      }
    }

    for (final event in ['pull_request', 'merge_group']) {
      group(event, () {
        test('runs app CI for app code', () {
          expectScope(
            runDetector(
              event: event,
              changedFiles: ['mobile/lib/main.dart'],
              changedTotal: 1,
            ),
            app: true,
            native: false,
            also: const {
              'docs_only': false,
              'ios_native': false,
              'android_native': false,
              'android': true,
              'ios': true,
              'smoke': true,
            },
          );
        });

        test('runs app CI for an analytics contract lock-only change', () {
          expectScope(
            runDetector(
              event: event,
              changedFiles: ['analytics-contract.lock'],
              changedTotal: 1,
            ),
            app: true,
            native: false,
          );
        });

        test('runs app CI for an analytics contract manifest-only change', () {
          expectScope(
            runDetector(
              event: event,
              changedFiles: ['analytics-contract.manifest.json'],
              changedTotal: 1,
            ),
            app: true,
            native: false,
          );
        });

        test('skips app CI for a codemagic.yaml-only change', () {
          // Intentionally out of app-scope so a config-only edit does not
          // drag the full matrix. The Codemagic group guard must therefore
          // be required through the Mobile CI aggregator, not this detector.
          expectScope(
            runDetector(
              event: event,
              changedFiles: ['codemagic.yaml'],
              changedTotal: 1,
            ),
            app: false,
            native: false,
            also: const {
              'docs_only': false,
              'maestro_static': true,
              'ci_config': true,
            },
          );
        });

        test('skips app CI for docs-only changes', () {
          expectScope(
            runDetector(
              event: event,
              changedFiles: ['docs/merge-queue.md'],
              changedTotal: 1,
            ),
            app: false,
            native: false,
            also: const {'docs_only': true},
          );
        });

        test('runs app and native checks for native configuration', () {
          expectScope(
            runDetector(
              event: event,
              changedFiles: ['mobile/ios/Runner/Info.plist'],
              changedTotal: 1,
            ),
            app: true,
            native: true,
            also: const {
              'ios_native': true,
              'android': false,
              'ios': true,
              'smoke': true,
            },
          );
        });
      });
    }

    test('merge group falls open when compare output is empty', () {
      final run = runDetector(event: 'merge_group');

      expectScope(run, app: true, native: true);
      expect(run.result.stdout, contains('returned 0 files'));
    });

    test('merge group falls open at the 300-file compare cap', () {
      final run = runDetector(
        event: 'merge_group',
        changedFiles: [for (var i = 0; i < 300; i++) 'docs/file_$i.md'],
      );

      expectScope(run, app: true, native: true);
      expect(run.result.stdout, contains('returned 300 files'));
    });

    test('pull request falls open above the 3000-file API cap', () {
      final run = runDetector(
        event: 'pull_request',
        changedFiles: ['docs/only.md'],
        changedTotal: 3001,
      );

      expectScope(run, app: true, native: true);
      expect(run.result.stdout, contains('touches 3001 files'));
    });

    test('pull request falls open when files output is empty', () {
      final run = runDetector(event: 'pull_request', changedTotal: 1);

      expectScope(run, app: true, native: true);
      expect(
        run.result.stdout,
        contains('returned 0 files but reported 1 changed files'),
      );
    });

    test('pull request falls open when files output is truncated', () {
      final run = runDetector(
        event: 'pull_request',
        changedFiles: ['docs/only.md'],
        changedTotal: 2,
      );

      expectScope(run, app: true, native: true);
      expect(
        run.result.stdout,
        contains('returned 1 files but reported 2 changed files'),
      );
    });

    test('plugin Darwin sources run the native iOS tests', () {
      // RunnerTests links every plugin's Swift into the Runner target, but a
      // package's native directory is outside the `native` guard scope and
      // outside the `ios` smoke scope (#9381).
      const plugin =
          'mobile/packages/background_uploader/darwin/background_uploader/'
          'Sources/background_uploader/BackgroundUploaderPlugin.swift';
      expectScope(
        runDetector(
          event: 'pull_request',
          changedFiles: [plugin],
          changedTotal: 1,
        ),
        app: true,
        native: false,
        also: const {'ios_native': true, 'ios': false, 'smoke': false},
      );
    });

    test('a lockfile change runs the native iOS and Android tests', () {
      // Both jobs build the plugin versions the lock pins, so a bump that
      // breaks either platform fails here rather than on Codemagic after
      // merge.
      expectScope(
        runDetector(
          event: 'pull_request',
          changedFiles: ['mobile/pubspec.lock'],
          changedTotal: 1,
        ),
        app: true,
        native: false,
        also: const {
          'ios_native': true,
          'android_native': true,
          'ios': true,
          'smoke': true,
        },
      );
    });

    test('repo-root script changes run app CI', () {
      // mobile/test/tools/ only runs in the app matrix, so a scripts/-only PR
      // must not skip the one job that tests it (#8761).
      expectScope(
        runDetector(
          event: 'pull_request',
          changedFiles: ['scripts/prune-merged-branches.sh'],
          changedTotal: 1,
        ),
        app: true,
        native: false,
      );
    });

    test('detector changes run native checks', () {
      expectScope(
        runDetector(
          event: 'pull_request',
          changedFiles: ['mobile/scripts/ci/detect_mobile_ci_scope.sh'],
          changedTotal: 1,
        ),
        app: true,
        native: true,
        also: const {
          'ios_native': true,
          'android_native': true,
          'android': true,
          'ios': true,
          'service': true,
          'maestro_static': true,
          'smoke': true,
          'performance': true,
          'ci_config': true,
        },
      );
    });

    test('native guard script changes run native checks', () {
      // These guards read only native files and their own script, so a change
      // to the script alone must still schedule the native-gated step that
      // runs it (#7201) -- otherwise editing the guard could not re-verify it.
      for (final path in [
        'mobile/scripts/check_gradle_wrapper_checksum.sh',
        'mobile/scripts/check_ios_package_resolved_sync.sh',
      ]) {
        expectScope(
          runDetector(
            event: 'pull_request',
            changedFiles: [path],
            changedTotal: 1,
          ),
          app: true,
          native: true,
        );
      }
    });

    test('guard manifest and driver changes run native checks', () {
      // The manifest carries the `native` flag per guard and the driver
      // applies it, so either file can change which native-gated guards run.
      // Both are under mobile/scripts/ci/, which alone only turns on `app`
      // and `ci_config`.
      for (final path in [
        'mobile/scripts/ci/guards.tsv',
        'mobile/scripts/ci/run_guards.sh',
      ]) {
        expectScope(
          runDetector(
            event: 'pull_request',
            changedFiles: [path],
            changedTotal: 1,
          ),
          app: true,
          native: true,
          also: const {'ci_config': true},
        );
      }
    });

    test('gitattributes changes run wrapper checks', () {
      // The tracked wrapper launchers depend on their root-level line-ending
      // attributes, so changing that file must run the app and native gates.
      expectScope(
        runDetector(
          event: 'pull_request',
          changedFiles: ['.gitattributes'],
          changedTotal: 1,
        ),
        app: true,
        native: true,
      );
    });

    test('push runs services for an apt mirror helper-only change', () {
      expectScope(
        runDetector(
          event: 'push',
          changedFiles: ['.github/scripts/use_ubuntu_archive_mirror.py'],
        ),
        app: false,
        native: false,
        also: const {'service': true},
      );
    });

    test('push compares github.event.before against github.sha', () {
      // The compared range is the whole point of the push path, and nothing
      // else observes it: the fake gh answers any /compare/ URL, so swapping
      // the two SHAs, or passing the merge-group pair instead, produces an
      // identical $GITHUB_OUTPUT. In production a reversed range three-dot
      // resolves to before-vs-before, returns 0 files, and falls open to
      // every scope on every merge to main — green, and silently the
      // opposite of what this PR is for.
      final run = runDetector(
        event: 'push',
        changedFiles: ['mobile/lib/main.dart'],
      );

      expect(
        run.ghCalls.singleWhere((call) => call.contains('/compare/')),
        contains('/compare/push-before...push-after'),
      );
      expectScope(
        run,
        app: true,
        native: false,
        also: const {
          'docs_only': false,
          'android': true,
          'ios': true,
          'service': true,
          'smoke': true,
        },
      );
    });

    test('push classifies a docs-only merge as docs-only', () {
      expectScope(
        runDetector(event: 'push', changedFiles: ['docs/release-notes.md']),
        app: false,
        native: false,
        also: const {'docs_only': true, 'smoke': false},
      );
    });

    test('push falls open when the before SHA is all zeroes', () {
      // A docs-only file, so the zero-file fall-open cannot fire and stand in
      // for the zeroes guard: without it this test passed unchanged when the
      // guard was deleted, because the default empty file list falls open on
      // its own. The stdout reason is what distinguishes the two.
      final run = runDetector(
        event: 'push',
        changedFiles: ['docs/release-notes.md'],
        pushBeforeSha: '0000000000000000000000000000000000000000',
      );

      expect(run.result.stdout, contains('no comparable before SHA'));
      expectScope(
        run,
        app: true,
        native: true,
        also: const {
          'docs_only': false,
          'android': true,
          'ios': true,
          'service': true,
          'maestro_static': true,
          'smoke': true,
          'performance': true,
          'ci_config': true,
        },
      );
    });

    // One path per row, and the complete set of scopes it must turn on —
    // everything else is asserted false. The test this replaced passed three
    // paths at once, one of them .github/workflows/mobile_ci.yaml, which hits
    // the arm that sets every scope true; the other two contributed nothing,
    // so deleting the performance block, the maestro pattern and the goldens
    // screens pattern together left it green.
    const allScopes = {
      'app',
      'native',
      'ios_native',
      'android_native',
      'android',
      'ios',
      'service',
      'maestro_static',
      'smoke',
      'performance',
      'ci_config',
    };

    const scopeArms = <String, Set<String>>{
      'mobile/lib/screens/feed/video_feed_page.dart': {
        'app',
        'android',
        'ios',
        'service',
        'smoke',
        'performance',
      },
      'mobile/e2e/maestro/flows/feed.yaml': {
        'app',
        'maestro_static',
        'performance',
      },
      'mobile/packages/dm_repository/lib/src/dm_repository.dart': {
        'app',
        'service',
      },
      'mobile/test/goldens/widgets/notification_rows_golden_test.dart': {'app'},
      'mobile/scripts/golden.sh': {'app'},
      'mobile/packages/divine_ui/lib/src/divine_button.dart': {
        'app',
        'service',
      },
      'mobile/lib/widgets/user_avatar.dart': {
        'app',
        'android',
        'ios',
        'service',
        'smoke',
      },
      'mobile/fonts/Roboto.ttf': {'app', 'android', 'ios', 'smoke'},
      'mobile/android/app/build.gradle.kts': {
        'app',
        'native',
        'android_native',
        'android',
        'smoke',
      },
      'mobile/ios/Runner/Info.plist': {
        'app',
        'native',
        'ios_native',
        'ios',
        'smoke',
      },
      // The app's own pubspec picks the plugins both native builds compile.
      'mobile/pubspec.yaml': {
        'app',
        'ios_native',
        'android_native',
        'android',
        'ios',
        'service',
        'smoke',
      },
      // A plugin's own pubspec decides its registration on both platforms, and
      // a pub workspace member never appears in mobile/pubspec.lock.
      'mobile/packages/divine_camera/pubspec.yaml': {
        'app',
        'ios_native',
        'android_native',
        'service',
      },
      // Gradle compiles a plugin's Kotlin into the app, so the Android App
      // Unit Tests job covers it (#12359).
      'mobile/packages/divine_camera/android/build.gradle': {
        'app',
        'android_native',
        'service',
      },
      // Runs inside the iOS Native Tests job, so a change to it must still
      // schedule that job.
      'mobile/scripts/ensure_ios_swift_package_floor.rb': {
        'app',
        'ios_native',
      },
      // `*` spans `/` in a case glob; nothing compiles a package's example
      // app, so it must not reach the macOS runner.
      'mobile/packages/divine_camera/example/ios/Runner/Info.plist': {
        'app',
        'service',
      },
      'mobile/packages/divine_camera/example/android/build.gradle.kts': {
        'app',
        'service',
      },
      '.github/workflows/badge_repository.yaml': {'app', 'ci_config'},
      '.github/scripts/install_apt_packages.sh': {'service'},
      '.github/scripts/use_ubuntu_archive_mirror.py': {'service'},
      '.github/scripts/tests/test_mobile_service_apt_mirror.py': {},
      // `app` is what keeps mobile/test/tools/ running — the contract test
      // that pins this very workflow lives there, so without it the test
      // could not fire on a change to its own subject.
      '.github/workflows/mobile_service_integration_tests.yaml': {
        'app',
        'service',
        'ci_config',
      },
    };

    for (final entry in scopeArms.entries) {
      test('${entry.key} turns on exactly its own scopes', () {
        final run = runDetector(
          event: 'pull_request',
          changedFiles: [entry.key],
          changedTotal: 1,
        );

        expect(run.result.exitCode, 0, reason: run.result.stderr.toString());
        expect(run.outputs['docs_only'], 'false');
        for (final scope in allScopes) {
          expect(
            run.outputs[scope],
            entry.value.contains(scope) ? 'true' : 'false',
            reason: '$scope for ${entry.key}',
          );
        }
      });
    }

    test('a mobile_ci.yaml change runs every scope', () {
      expectScope(
        runDetector(
          event: 'pull_request',
          changedFiles: ['.github/workflows/mobile_ci.yaml'],
          changedTotal: 1,
        ),
        app: true,
        native: true,
        also: const {
          'docs_only': false,
          'ios_native': true,
          'android_native': true,
          'android': true,
          'ios': true,
          'service': true,
          'maestro_static': true,
          'smoke': true,
          'performance': true,
          'ci_config': true,
        },
      );
    });
  });
}
