// ABOUTME: Tests for the iOS background task platform channel service.
// ABOUTME: Verifies acquire/release, idempotency, non-iOS no-ops, and error safety.

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/ios_background_task_service.dart';
import 'package:unified_logger/unified_logger.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channelName = 'divine/background_task';
  const defaultChannel = MethodChannel(channelName);
  const testChannel = MethodChannel('divine/background_task_test');

  Future<void> withPlatform(
    TargetPlatform platform,
    Future<void> Function() body,
  ) async {
    debugDefaultTargetPlatformOverride = platform;
    try {
      await body();
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  }

  group(IosBackgroundTaskService, () {
    setUp(() => LogCaptureService().clearAllLogs());

    tearDown(() async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(defaultChannel, null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(testChannel, null);
      debugDefaultTargetPlatformOverride = null;
      await LogCaptureService().clearAllLogs();
    });

    test('begins and ends a background task on iOS idempotently', () async {
      await withPlatform(TargetPlatform.iOS, () async {
        final calls = <MethodCall>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(testChannel, (call) async {
              calls.add(call);
              if (call.method == 'begin') return 7;
              return null;
            });

        const service = IosBackgroundTaskService(channel: testChannel);
        final handle = await service.begin('notification_activity_background');

        expect(handle, isNotNull);
        expect(calls, hasLength(1));
        expect(calls.single.method, 'begin');
        expect(calls.single.arguments, {
          'name': 'notification_activity_background',
        });

        await handle!.end();
        await handle.end();

        expect(calls, hasLength(2));
        expect(calls.last.method, 'end');
        expect(calls.last.arguments, {'taskId': 7});
      });
    });

    test('returns null when iOS declines a background task', () async {
      await withPlatform(TargetPlatform.iOS, () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(testChannel, (_) async => null);

        final handle = await const IosBackgroundTaskService(
          channel: testChannel,
        ).begin('notification_activity_background');

        expect(handle, isNull);
      });
    });

    test('defaults to the channel name registered in AppDelegate', () async {
      await withPlatform(TargetPlatform.iOS, () async {
        final calls = <MethodCall>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(defaultChannel, (call) async {
              calls.add(call);
              if (call.method == 'begin') return 1;
              return null;
            });

        final handle = await const IosBackgroundTaskService().begin(
          'notification_activity_background',
        );
        await handle!.end();

        expect(calls.map((c) => c.method), ['begin', 'end']);

        final appDelegate = File(
          'ios/Runner/AppDelegate.swift',
        ).readAsStringSync();
        expect(appDelegate, contains('channelName = "$channelName"'));
        expect(appDelegate, contains('BackgroundTaskChannel.setup('));
      });
    });

    test('is a no-op on non-iOS platforms including Android', () async {
      for (final platform in [TargetPlatform.android, TargetPlatform.macOS]) {
        await withPlatform(platform, () async {
          var callCount = 0;
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(testChannel, (_) async {
                callCount++;
                return 1;
              });

          final handle = await const IosBackgroundTaskService(
            channel: testChannel,
          ).begin('notification_activity_background');

          expect(handle, isNull);
          expect(callCount, 0);
        });
      }
    });

    test('logs and swallows PlatformException on begin and end', () async {
      await withPlatform(TargetPlatform.iOS, () async {
        var failBegin = true;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(testChannel, (call) async {
              if (call.method == 'begin') {
                if (failBegin) {
                  throw PlatformException(
                    code: 'BEGIN_FAILED',
                    message: 'Background task rejected',
                  );
                }
                return 3;
              }
              throw PlatformException(
                code: 'END_FAILED',
                message: 'Background task end failed',
              );
            });

        const service = IosBackgroundTaskService(channel: testChannel);
        expect(await service.begin('task_a'), isNull);

        failBegin = false;
        final handle = await service.begin('task_b');
        expect(handle, isNotNull);
        await expectLater(handle!.end(), completes);

        final warnings = LogCaptureService().getRecentLogs();
        expect(
          warnings.any(
            (log) => log.message.contains('Background task rejected'),
          ),
          isTrue,
        );
        expect(
          warnings.any(
            (log) => log.message.contains('Background task end failed'),
          ),
          isTrue,
        );
      });
    });

    test(
      'swallows MissingPluginException when native channel is absent',
      () async {
        await withPlatform(TargetPlatform.iOS, () async {
          final handle = await const IosBackgroundTaskService(
            channel: testChannel,
          ).begin('notification_activity_background');

          expect(handle, isNull);
        });
      },
    );
  });
}
