// ABOUTME: Keeps camera framework pre-warming off iOS simulators.
// ABOUTME: Stops utility-QoS AVAssetWriter pre-warm from stalling media setup.

import 'package:flutter_test/flutter_test.dart';

import 'helpers/native_source.dart';

void main() {
  group('iOS camera simulator pre-warm guard', () {
    late final String preWarm;

    setUpAll(() {
      preWarm = declarationAt(
        readDarwinNativeSource('DivineCameraPlugin.swift'),
        'private static func preWarmFrameworks()',
      );
    });

    test('skips framework pre-warming on the simulator', () {
      expect(preWarm, contains('#if targetEnvironment(simulator)'));
      expect(preWarm, contains('#else'));
      expect(preWarm, contains('#endif'));

      final simulatorGuard = preWarm.indexOf(
        '#if targetEnvironment(simulator)',
      );
      final elseBranch = preWarm.indexOf('#else');
      final endIf = preWarm.lastIndexOf('#endif');
      final assetWriter = preWarm.indexOf('AVAssetWriter(');
      final audioSession = preWarm.indexOf('AVAudioSession.sharedInstance()');

      expect(simulatorGuard, greaterThanOrEqualTo(0));
      expect(elseBranch, greaterThan(simulatorGuard));
      expect(endIf, greaterThan(elseBranch));
      expect(
        preWarm.substring(simulatorGuard, elseBranch),
        contains('return'),
        reason:
            'The iOS Simulator has no hardware camera or VideoToolbox encoder '
            'to pre-warm; returning early avoids stalling mediaserverd under '
            'utility-QoS AVAssetWriter setup.',
      );
      expect(
        audioSession,
        allOf(greaterThan(elseBranch), lessThan(endIf)),
        reason:
            'Simulator must not mutate the shared AVAudioSession at launch.',
      );
      expect(
        assetWriter,
        allOf(greaterThan(elseBranch), lessThan(endIf)),
        reason: 'Physical devices keep VideoToolbox pre-warming in #else.',
      );
    });
  });
}
