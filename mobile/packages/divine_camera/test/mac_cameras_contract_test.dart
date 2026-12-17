// ABOUTME: Static guards for the cameras a Mac may record with.
// ABOUTME: Pins that only its own camera and an iPhone are ever opened.

import 'package:divine_camera/divine_camera.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/native_source.dart';

void main() {
  group('Mac cameras contract', () {
    late final String cameras;
    late final String controllerSource;
    late final String pluginSource;

    setUpAll(() {
      cameras = readDarwinNativeSource('MacCameras.swift');
      controllerSource = readDarwinNativeSource('CameraController.swift');
      pluginSource = readDarwinNativeSource('DivineCameraPlugin.swift');
    });

    test('lists the built-in camera first and then iPhones, nothing else', () {
      expect(
        declarationAt(cameras, 'static func allowed()'),
        contains(
          'return cameras.filter(isBuiltIn) '
          r'+ cameras.filter(\.isContinuityCamera)',
        ),
      );
    });

    test('does not take the type a camera reports as proof it is built in', () {
      // Before macOS 14, and without an Info.plist key after it, an iPhone
      // reports the built-in type as well.
      final isBuiltIn = declarationAt(
        cameras,
        'private static func isBuiltIn(',
      );

      // Both conditions, joined by `&&`: either one alone lets a webcam in.
      expect(
        isBuiltIn,
        contains(
          RegExp(
            r'!camera\.isContinuityCamera\s*&& camera\.transportType == '
            r'Int32\(kIOAudioDeviceTransportTypeBuiltIn\)',
          ),
        ),
      );
      expect(isBuiltIn, isNot(contains('deviceType')));
    });

    test('asks macOS who provides every camera', () {
      // A virtual camera declares its own transport type and identifier, so
      // nothing it says about itself can rule it out.
      // Joined by `&&`: with `||`, any camera that is awake skips the check.
      expect(
        declarationAt(cameras, 'static func allowed()'),
        contains(
          RegExp(
            r'!\$0\.isSuspended\s*&& isProvidedBySystem\(uniqueID: '
            r'\$0\.uniqueID\)',
          ),
        ),
      );
      final isProvidedBySystem = declarationAt(
        cameras,
        'private static func isProvidedBySystem(',
      );
      // The providers of this camera, not of every other one.
      expect(
        isProvidedBySystem,
        contains(r'string(kCMIODevicePropertyDeviceUID, of: $0) == uniqueID'),
      );
      expect(isProvidedBySystem, contains('kCMIOPlugInPropertyBundleID'));
      expect(cameras, contains('systemProviderPrefix = "com.apple."'));
    });

    test('leaves out a camera that cannot film, as with the lid closed', () {
      expect(
        declarationAt(cameras, 'static func allowed()'),
        contains(r'!$0.isSuspended'),
      );
    });

    test('requires every matching device to have an Apple provider', () {
      final isProvidedBySystem = declarationAt(
        cameras,
        'private static func isProvidedBySystem(',
      );
      expect(
        isProvidedBySystem,
        contains(
          RegExp(
            r'return !providers\.isEmpty\s*&& providers\.allSatisfy\s*\{'
            r'\s*\$0\?\.hasPrefix\(systemProviderPrefix\) \?\? false\s*\}',
          ),
        ),
      );
    });

    test('opens no camera outside that list', () {
      // Everything that compiles on a Mac, not one function: a second way to
      // a camera would bypass the list.
      expect(macOnly(controllerSource), contains('MacCameras.allowed()'));
      final sources = readAllDarwinNativeSources()..remove('MacCameras.swift');
      expect(sources, contains('CameraController.swift'));
      for (final MapEntry(key: name, value: source) in sources.entries) {
        final macSource = macOnly(source);
        final defaults = RegExp(
          r'AVCaptureDevice\.default\(([^)]*)\)',
        ).allMatches(macSource).map((match) => match.group(1));

        expect(macSource, isNot(contains('DiscoverySession(')), reason: name);
        expect(
          macSource,
          isNot(contains('AVCaptureDevice(uniqueID')),
          reason: name,
        );
        expect(
          macSource,
          isNot(contains('AVCaptureDevice.devices(')),
          reason: name,
        );
        expect(defaults, everyElement('for: .audio'), reason: name);
      }
    });

    test('reads the shape of the picture once the session runs', () {
      // Before that the format is the one the camera had last, and a 16:9
      // picture was drawn 4:3 the first time a camera opened.
      const read = 'updateCameraProperties(device: ';
      final setup = macOnly(
        declarationAt(controllerSource, 'private func setupCamera('),
      );
      expect(
        setup.lastIndexOf(read),
        greaterThan(setup.indexOf('session.startRunning()')),
      );

      final change = macOnly(
        declarationAt(controllerSource, 'func switchCamera('),
      );
      expect(
        change.lastIndexOf(read),
        greaterThan(change.lastIndexOf('session.commitConfiguration()')),
      );
    });

    test('keeps the lens in use until a new camera input attaches', () {
      final change = macOnly(
        declarationAt(controllerSource, 'func switchCamera('),
      );
      final attached = change.lastIndexOf('session.addInput(newInput)');
      final rejected = change.indexOf('Cannot add video input for new camera');
      final updates = RegExp(
        r'self\.currentLens(?:Type)? = ',
      ).allMatches(change).map((match) => match.start);

      expect(attached, greaterThan(-1));
      expect(rejected, greaterThan(attached));
      expect(updates, hasLength(2));
      expect(updates, everyElement(greaterThan(rejected)));
      expect(
        change.indexOf('self.applyVideoConnectionSettings()'),
        greaterThan(updates.last),
      );
    });

    test('resets the picture settings on the thread that writes them', () {
      // `setPictureSettings` writes them on main while a flip is in flight, so
      // a reset on the session queue would be a second, concurrent writer.
      final change = declarationAt(controllerSource, 'func switchCamera(');
      const reset = 'resetPictureSettings()';

      expect(change.indexOf(reset), greaterThan(-1));
      expect(
        change.lastIndexOf(reset),
        lessThan(change.indexOf('sessionQueue.async')),
      );
      expect(
        declarationAt(
          pluginSource,
          'private func setPictureSettings(',
        ),
        isNot(contains('.async')),
      );
    });

    test('reports a Mac without one under the code Dart looks for', () {
      final initialize = macOnly(
        declarationAt(pluginSource, 'private func initializeCamera('),
      );
      final refused = initialize.indexOf('MacCameras.allowed().isEmpty');

      expect(refused, greaterThan(-1));
      expect(
        initialize.indexOf('"${DivineCameraErrorCode.noAllowedCamera}"'),
        greaterThan(refused),
      );
      expect(
        initialize.indexOf('cameraController?.initialize('),
        greaterThan(refused),
      );
    });

    test('keeps the Mac camera policy out of the iOS build', () {
      for (final source in [controllerSource, pluginSource]) {
        expect(iosOnly(source), isNot(contains('MacCameras')));
      }
      expect(cameras, contains('#if os(macOS)\nimport AVFoundation'));
    });
  });
}
