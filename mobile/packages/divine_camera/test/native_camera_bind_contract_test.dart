// ABOUTME: Static guards for how often the native camera binds: the saved
// ABOUTME: stabilization mode rides the first bind, and pause really unbinds.

import 'package:flutter_test/flutter_test.dart';

import 'helpers/native_source.dart';

void main() {
  group('native camera bind contract', () {
    late final String androidPlugin;
    late final String androidController;
    late final String iosPlugin;
    late final String iosController;

    setUpAll(() {
      androidPlugin = readAndroidNativeSource('DivineCameraPlugin.kt');
      androidController = readAndroidNativeSource('CameraController.kt');
      iosPlugin = readDarwinNativeSource('DivineCameraPlugin.swift');
      iosController = readDarwinNativeSource('CameraController.swift');
    });

    // The preview texture is black until then, and the recorder shows it as
    // soon as the camera counts as started. iOS waits for its first frame too.
    test('Android reports a started camera once its picture shows', () {
      final initialize = declarationAt(
        androidController,
        '    fun initialize(',
      );
      expect(initialize, contains('completeOnSettledFrames(callback)'));
      expect(initialize, isNot(contains('startCamera(callback)')));
    });

    group('initial stabilization mode', () {
      test('both plugins read it off the channel', () {
        // A key dropped here would silently open unstabilized: the recorder
        // no longer re-applies the saved mode after start.
        expect(
          androidPlugin,
          contains('call.argument<String>("videoStabilizationMode")'),
        );
        expect(iosPlugin, contains('args["videoStabilizationMode"]'));
      });

      test('Android resolves it before the first bind', () {
        final initialize = declarationAt(
          androidController,
          '    fun initialize(',
        );
        final modeAt = initialize.indexOf('requestedStabilizationMode =');
        final bindAt = initialize.indexOf('ProcessCameraProvider.getInstance');
        expect(modeAt, isNonNegative);
        expect(modeAt, lessThan(bindAt));
      });

      // A lens that cannot apply the mode records with off, but the request
      // survives: opening on such a lens (often the front one) and flipping
      // to one that can must turn stabilization on.
      test('Android keeps an unsupported mode for the next lens', () {
        final initialize = declarationAt(
          androidController,
          '    fun initialize(',
        );
        expect(initialize, contains('isCanonicalStabilizationMode('));
        expect(initialize, isNot(contains('stabilizationSupport()')));

        final resolve = declarationAt(
          androidController,
          'private fun resolvedCamera2StabilizationMode(',
        );
        expect(resolve, contains('stabilizationSupport()'));

        final state = declarationAt(
          androidController,
          '    fun getCameraState(',
        );
        expect(state, contains('reportedStabilizationMode('));
      });

      test('iOS keeps the request and reports off where it is rejected', () {
        expect(
          iosController,
          isNot(contains('requestedStabilizationMode = .off')),
        );
        expect(
          iosController,
          contains('requestedStabilizationApplied = applied'),
        );
        final reported = declarationAt(
          iosController,
          'private func reportedStabilizationString(',
        );
        expect(
          reported,
          contains(
            'if requestedStabilizationMode != .off && '
            '!requestedStabilizationApplied {',
          ),
        );
      });
    });

    group('Android pause', () {
      late final String pause;
      late final String resume;

      setUpAll(() {
        pause = declarationAt(androidController, '    fun pausePreview(');
        resume = declarationAt(androidController, '    fun resumePreview(');
      });

      test('the plugin forwards whether the pause releases the camera', () {
        expect(
          androidPlugin,
          contains('call.argument<Boolean>("releaseAudio") ?: true'),
        );
        expect(
          androidPlugin,
          contains('pausePreview(releaseCamera = releaseAudio)'),
        );
      });

      test('a releasing pause unbinds the use cases', () {
        expect(pause, contains('unbindCameras(provider)'));
        expect(pause, contains('isPaused = true'));
        // The helper also closes a slow-motion high-speed session, which
        // CameraX does not own.
        final unbind = declarationAt(
          androidController,
          'private fun unbindCameras(',
        );
        expect(unbind, contains('provider.unbindAll()'));
        expect(unbind, contains('closeHighSpeed()'));
      });

      test('a transient pause keeps the camera bound', () {
        expect(pause, contains('if (!releaseCamera || isPaused) return'));
      });

      test('a recording in progress is never interrupted', () {
        final guardAt = pause.indexOf('if (isRecording || recording != null)');
        expect(guardAt, isNonNegative);
        expect(guardAt, lessThan(pause.indexOf('unbindCameras(provider)')));
      });

      test('resume rebinds only after a releasing pause', () {
        expect(resume, contains('if (isPaused) {'));
        expect(resume, contains('rebindAfterPause(provider)'));
      });

      test('the rebind restores zoom and torch', () {
        final rebind = declarationAt(
          androidController,
          'private fun rebindAfterPause(',
        );
        expect(rebind, contains('setZoomRatio(currentZoom)'));
        expect(rebind, contains('enableTorch(true)'));
      });
    });

    test('Android scans the cameras once per process', () {
      final check = declarationAt(
        androidController,
        'private fun checkCameraAvailability(',
      );
      expect(
        check,
        startsWith(
          'private fun checkCameraAvailability() {\n'
          '        cachedInventory?.let {',
        ),
      );
      expect(check, contains('cachedInventory = CameraInventory('));
    });
  });
}
