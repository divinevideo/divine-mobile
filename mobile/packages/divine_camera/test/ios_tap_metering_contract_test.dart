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
        declarationAt(controller, 'func handleSubjectAreaChange('),
        contains('releaseTappedPoint(on: device)'),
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
        release.indexOf('device.focusMode = .continuousAutoFocus'),
        greaterThan(centerAt),
      );
      expect(
        release.indexOf('device.exposureMode = .continuousAutoExposure'),
        greaterThan(centerAt),
      );
    });

    test('releasing leaves a held focus or exposure alone', () {
      final release = declarationAt(
        controller,
        'private func releaseTappedPoint(',
      );
      expect(release, contains('if movesFocus, !holdsFocus,'));
      expect(release, contains('if movesExposure, !holdsExposure,'));
    });

    test('another camera and a resumed preview start from the middle', () {
      expect(
        declarationAt(controller, 'private func updateCameraProperties('),
        contains('releaseTappedPoint(on: device)'),
      );
      expect(
        declarationAt(controller, 'func resumePreview('),
        contains('releaseTappedPoint(on: device)'),
      );
    });
  });
}
