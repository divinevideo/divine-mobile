// ABOUTME: Static guards for how long the iOS camera meters at a tapped point
// ABOUTME: A changed scene, another camera and a resumed preview release it

import 'package:flutter_test/flutter_test.dart';

import 'helpers/native_source.dart';

void main() {
  group('iOS tap metering contract', () {
    late final String controller;

    setUpAll(() {
      controller = iosOnly(readDarwinNativeSource('CameraController.swift'));
    });

    // AVFoundation keeps a point of interest until it is set again, and only
    // reports a changed scene while monitoring is on. Without either half, a
    // clip filmed after panning away stays exposed for the old spot.
    test('a tap is watched and released once the scene changes', () {
      final tap = declarationAt(controller, 'func setFocusPoint(');
      expect(
        tap,
        contains('device.isSubjectAreaChangeMonitoringEnabled = true'),
      );

      final observer = declarationAt(
        controller,
        'private func registerSubjectAreaChangeObserver(',
      );
      expect(
        observer,
        contains('AVCaptureDevice.subjectAreaDidChangeNotification'),
      );
      expect(
        observer,
        contains('#selector(handleSubjectAreaChange(_:))'),
      );
      expect(
        declarationAt(controller, '    init(\n        textureRegistry:'),
        contains('registerSubjectAreaChangeObserver()'),
      );
      expect(
        declarationAt(controller, 'func handleSubjectAreaChange('),
        contains('self.endTap()'),
      );
      expect(
        declarationAt(controller, 'private func endTap('),
        contains('releaseTappedPoint(on: device)'),
      );
    });

    // The notification arrives on another thread, so a tap can land between it
    // and the release on main. That tap belongs to the new scene.
    test('a changed scene does not release a newer tap', () {
      final handler = declarationAt(
        controller,
        'func handleSubjectAreaChange(',
      );
      final readAt = handler.indexOf('let tap = tapCount');
      final hopAt = handler.indexOf('DispatchQueue.main.async');
      expect(readAt, isNonNegative);
      expect(hopAt, greaterThan(readAt));
      expect(handler.indexOf('self.tapCount == tap'), greaterThan(hopAt));
    });

    // Counted rather than compared by point: VoiceOver always taps the same
    // one.
    test('every tap counts as a new one', () {
      for (final signature in [
        'func setFocusPoint(',
        'func setExposurePoint(',
      ]) {
        expect(declarationAt(controller, signature), contains('countTap()'));
      }
    });

    // Dart keeps its locks and manual values when a tap fails, so the camera
    // has to keep them too.
    test('a tap the camera refuses keeps what is held', () {
      for (final signature in [
        'func setFocusPoint(',
        'func setExposurePoint(',
      ]) {
        final tap = declarationAt(controller, signature);
        final lockedAt = tap.indexOf('try device.lockForConfiguration()');
        expect(lockedAt, isNonNegative);
        expect(
          tap.indexOf('pictureExposureLocked = false'),
          greaterThan(lockedAt),
        );
        expect(
          tap.indexOf('manualExposureSetting.clear()'),
          greaterThan(lockedAt),
        );
      }
      final focus = declarationAt(controller, 'func setFocusPoint(');
      expect(
        focus.indexOf('focusAutoCancelWorkItem?.cancel()'),
        greaterThan(focus.indexOf('try device.lockForConfiguration()')),
      );
    });

    // VoiceOver taps the exact middle, which moves neither point.
    test('a tap in the middle is released too', () {
      expect(
        declarationAt(controller, 'private func releaseTappedPoint('),
        contains('guard device.isSubjectAreaChangeMonitoringEnabled ||'),
      );
    });

    test('releasing moves both points back to the middle', () {
      final center = declarationAt(
        controller,
        'private func centerMeteringPoints(',
      );
      expect(
        center,
        contains('device.focusPointOfInterest = MeteringPoint.center'),
      );
      expect(
        center,
        contains('device.exposurePointOfInterest = MeteringPoint.center'),
      );
    });

    // A point of interest only takes effect with the next mode, so it has to
    // move before the mode is set.
    test('releasing moves the points before it sets the modes', () {
      final release = declarationAt(
        controller,
        'private func releaseTappedPoint(',
      );
      final centerAt = release.indexOf('centerMeteringPoints(on: device)');
      expect(centerAt, isNonNegative);
      expect(
        release.indexOf('resumeContinuousMetering(on: device)'),
        greaterThan(centerAt),
      );
    });

    test('going back to auto leaves a held focus or exposure alone', () {
      final resume = declarationAt(
        controller,
        'private func resumeContinuousMetering(',
      );
      expect(resume, contains('if !holdsFocus,'));
      expect(resume, contains('if !holdsExposure,'));
    });

    // Another lens can hold a focus lock that the tapped one never had.
    test('the timer of a tap only touches the camera that was tapped', () {
      final timer = declarationAt(
        controller,
        'private func returnToContinuousAutoFocus(',
      );
      expect(timer, contains('guard device === videoDevice'));
      expect(timer, contains('resumeContinuousMetering(on: device)'));
    });

    // The three-second timer does nothing once its camera is left, and a Mac
    // reports no changed scene that would release the point later.
    test('a camera used again on a Mac starts from the middle', () {
      final open = declarationAt(
        macOnly(readDarwinNativeSource('CameraController.swift')),
        'private func updateCameraProperties(',
      );
      final centerAt = open.indexOf('centerMeteringPoints(on: device)');
      expect(centerAt, isNonNegative);
      expect(
        open.indexOf('resumeContinuousMetering(on: device)'),
        greaterThan(centerAt),
      );
    });

    test('another camera and a resumed preview start from the middle', () {
      expect(
        declarationAt(controller, 'private func updateCameraProperties('),
        contains('releaseTappedPoint(on: device)'),
      );
      expect(
        declarationAt(controller, 'func resumePreview('),
        contains('endTap()'),
      );
    });
  });
}
