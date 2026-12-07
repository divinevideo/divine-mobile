// ABOUTME: Static guards for lens switching on iOS multi-lens back cameras.
// ABOUTME: Pins that the lens changes with the zoom, never with the focus.

import 'package:flutter_test/flutter_test.dart';

import 'helpers/native_source.dart';

void main() {
  group('iOS lens switching contract', () {
    late final String restrictLensSwitching;
    late final String lensConfiguration;
    late final String autoLensSwitchBranch;

    setUpAll(() {
      final controllerSource = readDarwinNativeSource('CameraController.swift');
      restrictLensSwitching = declarationAt(
        controllerSource,
        'private func restrictLensSwitchingToZoom(',
      );
      lensConfiguration = readDarwinNativeSource(
        'LensSwitchingConfiguration.swift',
      );
      autoLensSwitchBranch = declarationAt(
        declarationAt(
          controllerSource,
          'private func updateCameraProperties(',
        ),
        'if autoLensSwitchRequested {',
      );
    });

    test('lets the lens change only when the zoom changes', () {
      // The iOS default, .auto, also moves to the ultra-wide when the subject
      // is too close for the main lens to focus, and the picture jumps.
      expect(lensConfiguration, contains('.restricted,'));
      expect(
        lensConfiguration,
        contains('restrictedSwitchingBehaviorConditions: .videoZoomChanged'),
      );
      expect(lensConfiguration, isNot(contains('.focusModeChanged')));
      expect(lensConfiguration, isNot(contains('.exposureModeChanged')));
    });

    test('uses the native capability check before configuring switching', () {
      expect(
        restrictLensSwitching,
        contains(
          'try LensSwitchingConfiguration.restrictToZoom(device: device)',
        ),
      );
      expect(
        restrictLensSwitching,
        isNot(contains('setPrimaryConstituentDeviceSwitchingBehavior(')),
      );
    });

    test('applies to every camera the auto lens switch opens', () {
      // updateCameraProperties runs for every device change: opening the
      // camera, flipping it, and leaving dual-camera mode.
      expect(
        autoLensSwitchBranch,
        contains('restrictLensSwitchingToZoom(device: device)'),
      );
    });
  });
}
