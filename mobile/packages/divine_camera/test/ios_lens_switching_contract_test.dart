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
        contains('conditions: .videoZoomChanged'),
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
        'DivineCameraLensSwitching.setSwitchingBehavior(',
      );
      expect(guarded, greaterThan(-1));
      expect(restricted, greaterThan(guarded));
    });

    test('sets the behavior through the helper that catches a rejection', () {
      // A camera can pass the guard and still raise for the behavior
      // (#11860). Swift cannot catch that exception, so a direct call kills
      // the app every time the camera opens.
      expect(
        restrictLensSwitching,
        contains('DivineCameraLensSwitching.setSwitchingBehavior('),
      );
      expect(
        restrictLensSwitching,
        isNot(contains('setPrimaryConstituentDeviceSwitchingBehavior(')),
      );
    });

    test('releases the configuration lock when the camera rejects it', () {
      final locked = restrictLensSwitching.indexOf(
        'try device.lockForConfiguration()',
      );
      // The defer must follow the lock-failure return: inside the lock's
      // `do` it would unlock the camera before the call.
      final lockFailed = restrictLensSwitching.indexOf('return', locked);
      final released = restrictLensSwitching.indexOf(
        'defer { device.unlockForConfiguration() }',
      );
      final restricted = restrictLensSwitching.indexOf(
        'DivineCameraLensSwitching.setSwitchingBehavior(',
      );
      expect(locked, greaterThan(-1));
      expect(lockFailed, greaterThan(locked));
      expect(released, greaterThan(lockFailed));
      expect(restricted, greaterThan(released));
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
