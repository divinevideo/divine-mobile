// ABOUTME: Pins that every Maestro flow and suite removes the account it signs
// ABOUTME: in. The key outlives clearState, so the next run would inherit it.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

const _maestroDir = 'e2e/maestro';

/// The flow that removes the signed-in account's key from the device.
const _teardown = 'tests/removeKeys.yaml';

/// The shared sign-in tests. `flows/loginEmailPwd.yaml` signs in with commands
/// of its own, which this guard does not see.
const _signIns = {
  'tests/loginFreshInstall.yaml',
  'tests/loginExistingKeys.yaml',
};

/// Every sign-in and teardown [source] reaches through `runFlow:`, in run
/// order. [directory] is where its relative references start, below
/// [_maestroDir].
List<String> _accountStepsIn(String source, String directory) {
  final steps = <String>[];

  void visit(Object? node) {
    if (node is YamlList) {
      node.forEach(visit);
    } else if (node is YamlMap) {
      final target = node['runFlow'];
      final file = target is YamlMap ? target['file'] : target;
      if (file is String) {
        final path = p.posix.normalize(p.posix.join(directory, file));
        if (path == _teardown || _signIns.contains(path)) {
          steps.add(path);
        } else {
          steps.addAll(_accountStepsOf(path));
        }
      } else {
        node.values.forEach(visit);
      }
    }
  }

  // The last document is the command list; the one before it is the header.
  visit(loadYamlDocuments(source).last.contents.value);
  return steps;
}

List<String> _accountStepsOf(String path) => _accountStepsIn(
  File(p.join(_maestroDir, path)).readAsStringSync(),
  p.posix.dirname(path),
);

/// The sign-ins in [steps] that no teardown follows before the next sign-in or
/// the end of the run.
List<String> _leftSignedIn(List<String> steps) => [
  for (final (index, step) in steps.indexed)
    if (step != _teardown && steps.elementAtOrNull(index + 1) != _teardown)
      step,
];

void main() {
  group('Maestro account teardown', () {
    final entryPoints = [
      for (final directory in const ['flows', 'suites'])
        for (final file in Directory(p.join(_maestroDir, directory)).listSync())
          if (file.path.endsWith('.yaml'))
            p.posix.join(directory, p.basename(file.path)),
    ]..sort();

    test('every flow and suite removes each account it signs in', () {
      expect(
        entryPoints.expand(_accountStepsOf),
        containsAll(_signIns),
        reason: 'no flow signs in any more, so this guard checks nothing',
      );

      for (final entryPoint in entryPoints) {
        expect(
          _leftSignedIn(_accountStepsOf(entryPoint)),
          isEmpty,
          reason:
              '$entryPoint signs in and then starts over or ends without '
              '$_teardown. The key survives clearState and an uninstall on '
              'iOS, so the next sign-in meets "Continue as" instead of a '
              'fresh install. Run utils/relaunchAndRemoveKeys.yaml first '
              '(#8829).',
        );
      }
    });

    group('detector', () {
      test('reports a sign-in that the next sign-in or the end follows', () {
        final steps = _accountStepsIn('''
appId: co.openvine.app.staging
---
- runFlow: ../tests/loginFreshInstall.yaml
- runFlow: ../tests/accountSwitching.yaml
- runFlow:
    file: ../tests/loginExistingKeys.yaml
- killApp
''', 'suites');

        expect(_leftSignedIn(steps), [
          'tests/loginFreshInstall.yaml',
          'tests/loginExistingKeys.yaml',
        ]);
      });

      test('accepts a teardown reached through a utility', () {
        final steps = _accountStepsIn('''
appId: co.openvine.app.staging
---
- runFlow: ../tests/loginFreshInstall.yaml
- runFlow: ../utils/relaunchAndRemoveKeys.yaml
''', 'flows');

        expect(steps, ['tests/loginFreshInstall.yaml', _teardown]);
        expect(_leftSignedIn(steps), isEmpty);
      });
    });
  });
}
