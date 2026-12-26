// ABOUTME: Tests for which platforms the desktop layout sizes the window on,
// ABOUTME: and that it leaves the window alone everywhere else

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/startup/window_size_constants.dart';
import 'package:openvine/ui/desktop/desktop_layout.dart';
import 'package:openvine/ui/desktop/desktop_window.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('managesDesktopWindow', () {
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    for (final platform in [TargetPlatform.macOS, TargetPlatform.linux]) {
      test('is true on $platform, where startup sets the window up', () {
        debugDefaultTargetPlatformOverride = platform;

        expect(managesDesktopWindow, isTrue);
      });
    }

    for (final platform in [
      TargetPlatform.windows,
      TargetPlatform.iOS,
      TargetPlatform.android,
    ]) {
      test('is false on $platform', () {
        debugDefaultTargetPlatformOverride = platform;

        expect(managesDesktopWindow, isFalse);
      });
    }
  });

  group('applyDesktopLayoutWindowSize', () {
    const channel = MethodChannel('window_manager');
    late List<MethodCall> calls;

    setUp(() {
      calls = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return null;
          });
    });

    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    for (final enabled in [true, false]) {
      test('leaves the window alone on a phone (enabled: $enabled)', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

        await applyDesktopLayoutWindowSize(enabled: enabled);

        expect(calls, isEmpty);
      });
    }

    group('on macOS, once startup has set the window up', () {
      /// The window's size as the plugin reports it.
      late Size window;

      Size sizeOf(MethodCall call) {
        final arguments = (call.arguments as Map).cast<String, dynamic>();
        return Size(
          (arguments['width'] as num).toDouble(),
          (arguments['height'] as num).toDouble(),
        );
      }

      Iterable<MethodCall> callsTo(String method) =>
          calls.where((call) => call.method == method);

      setUp(() {
        debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
        markInitialWindowSetupDone();
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              calls.add(call);
              if (call.method == 'getBounds') {
                return <String, dynamic>{
                  'x': 0.0,
                  'y': 0.0,
                  'width': window.width,
                  'height': window.height,
                };
              }
              return null;
            });
      });

      test('raises the minimum and grows a window too small for the '
          'layout to its default size', () async {
        window = const Size(750, 950);

        await applyDesktopLayoutWindowSize(enabled: true);

        expect(
          sizeOf(callsTo('setMinimumSize').single),
          equals(DesktopLayoutMetrics.minWindowSize),
        );
        expect(
          sizeOf(callsTo('setBounds').first),
          equals(DesktopLayoutMetrics.defaultWindowSize),
        );
      });

      test('keeps the size of a window that already fits', () async {
        window = const Size(1600, 1000);

        await applyDesktopLayoutWindowSize(enabled: true);

        expect(
          sizeOf(callsTo('setMinimumSize').single),
          equals(DesktopLayoutMetrics.minWindowSize),
        );
        expect(callsTo('setBounds'), isEmpty);
      });

      test('gives back the usual minimum, and keeps the size, when the '
          'layout is switched off', () async {
        window = const Size(1440, 900);

        await applyDesktopLayoutWindowSize(enabled: false);

        expect(
          sizeOf(callsTo('setMinimumSize').single),
          equals(
            const Size(
              WindowSizeConstants.baseWidth,
              WindowSizeConstants.baseHeight,
            ),
          ),
        );
        expect(callsTo('setBounds'), isEmpty);
      });
    });
  });
}
