// ABOUTME: Static guards for lens switching on iOS multi-lens back cameras.
// ABOUTME: Pins that the lens changes with the zoom, never with the focus.

import 'package:flutter_test/flutter_test.dart';

import 'helpers/native_source.dart';

void main() {
  group('iOS lens switching contract', () {
    late final String restrictLensSwitching;
    late final String autoLensSwitchBranch;

    setUpAll(() {
      final controllerSource = readDarwinNativeSource('CameraController.swift');
      restrictLensSwitching = declarationAt(
        controllerSource,
        'private func restrictLensSwitchingToZoom(',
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
      expect(restrictLensSwitching, contains('.restricted,'));
      expect(
        restrictLensSwitching,
        contains('restrictedSwitchingBehaviorConditions: .videoZoomChanged'),
      );
      expect(restrictLensSwitching, isNot(contains('.focusModeChanged')));
      expect(restrictLensSwitching, isNot(contains('.exposureModeChanged')));
    });

    test('skips single-lens cameras, where setting a behavior raises', () {
      final guarded = restrictLensSwitching.indexOf(
        'guard device.primaryConstituentDeviceSwitchingBehavior '
        '!= .unsupported else { return }',
      );
      final restricted = restrictLensSwitching.indexOf(
        'setPrimaryConstituentDeviceSwitchingBehavior(',
      );
      expect(guarded, greaterThan(-1));
      expect(restricted, greaterThan(guarded));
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
