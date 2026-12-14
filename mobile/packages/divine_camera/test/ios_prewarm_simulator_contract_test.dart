// ABOUTME: Static guard keeping camera framework pre-warming off iOS simulators.
// ABOUTME: Prevents utility-QoS AVAssetWriter pre-warm from stalling simulator media services.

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
      final assetWriter = preWarm.indexOf('AVAssetWriter(');
      final audioSession = preWarm.indexOf('AVAudioSession.sharedInstance()');

      expect(simulatorGuard, greaterThanOrEqualTo(0));
      expect(elseBranch, greaterThan(simulatorGuard));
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
        greaterThan(elseBranch),
        reason:
            'Simulator must not mutate the shared AVAudioSession at launch.',
      );
      expect(
        assetWriter,
        greaterThan(elseBranch),
        reason: 'Physical devices keep VideoToolbox pre-warming in #else.',
      );
    });
  });
}
