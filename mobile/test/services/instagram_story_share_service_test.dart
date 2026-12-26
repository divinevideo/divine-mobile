// ABOUTME: Tests for InstagramStoryShareService: when the share is offered,
// ABOUTME: what reaches the native channel, and how its failures are classified.

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/config/app_config.dart';
import 'package:openvine/services/instagram_story_share_service.dart';
import 'package:openvine/services/temp_render_janitor.dart';
import 'package:unified_logger/unified_logger.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(InstagramStoryShareService, () {
    const channel = MethodChannel('divine/instagram_story_share');
    const appId = '1234567890';
    late List<MethodCall> calls;

    void stubChannel(Future<Object?> Function(MethodCall call) handler) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) {
            calls.add(call);
            return handler(call);
          });
    }

    Matcher throwsShareFailure(InstagramStoryShareFailure failure) => throwsA(
      isA<InstagramStoryShareException>().having(
        (e) => e.failure,
        'failure',
        failure,
      ),
    );

    setUp(() {
      calls = [];
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    });

    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    group('isAvailable', () {
      test('is true when Instagram is installed', () async {
        stubChannel((_) async => true);

        final available = await const InstagramStoryShareService(
          appId: appId,
        ).isAvailable();

        expect(available, isTrue);
        expect(calls.single.method, equals('isAvailable'));
      });

      test('is false when Instagram is not installed', () async {
        stubChannel((_) async => false);

        final available = await const InstagramStoryShareService(
          appId: appId,
        ).isAvailable();

        expect(available, isFalse);
        expect(calls, hasLength(1));
      });

      test('is false without asking when the build has no app id', () async {
        stubChannel((_) async => true);

        // Test builds set no META_APP_ID, so the default service has none.
        expect(AppConfig.metaAppId, isEmpty);
        final available = await const InstagramStoryShareService()
            .isAvailable();

        expect(available, isFalse);
        expect(calls, isEmpty);
      });

      test('is false without asking off iOS and Android', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
        stubChannel((_) async => true);

        final available = await const InstagramStoryShareService(
          appId: appId,
        ).isAvailable();

        expect(available, isFalse);
        expect(calls, isEmpty);
      });

      test('asks the native side on Android', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        stubChannel((_) async => true);

        final available = await const InstagramStoryShareService(
          appId: appId,
        ).isAvailable();

        expect(available, isTrue);
        expect(calls.single.method, equals('isAvailable'));
      });

      test('is false, and logs why, when the lookup fails', () async {
        await LogCaptureService().clearAllLogs();
        addTearDown(LogCaptureService().clearAllLogs);
        stubChannel((_) async => throw PlatformException(code: 'BOOM'));

        final available = await const InstagramStoryShareService(
          appId: appId,
        ).isAvailable();

        expect(available, isFalse);
        expect(calls, hasLength(1));
        expect(
          LogCaptureService().getRecentLogs().map((entry) => entry.message),
          contains(contains('Could not ask whether Instagram')),
        );
      });

      test('is false when the native side answers nothing', () async {
        stubChannel((_) async => null);

        final available = await const InstagramStoryShareService(
          appId: appId,
        ).isAvailable();

        expect(available, isFalse);
        expect(calls, hasLength(1));
      });

      test('is false when no native side is registered', () async {
        final available = await const InstagramStoryShareService(
          appId: appId,
        ).isAvailable();

        expect(available, isFalse);
      });
    });

    group('shareVideo', () {
      test('hands the video path and the app id to Instagram', () async {
        stubChannel((_) async => null);

        await const InstagramStoryShareService(
          appId: appId,
        ).shareVideo('/tmp/watermarked.mp4');

        expect(calls.single.method, equals('shareVideo'));
        expect(
          calls.single.arguments,
          equals({'path': '/tmp/watermarked.mp4', 'appId': appId}),
        );
      });

      test('throws unavailable without calling out when the build has no '
          'app id', () async {
        stubChannel((_) async => null);

        // Test builds set no META_APP_ID, so the default service has none.
        expect(AppConfig.metaAppId, isEmpty);
        await expectLater(
          const InstagramStoryShareService().shareVideo('/tmp/v.mp4'),
          throwsShareFailure(InstagramStoryShareFailure.unavailable),
        );
        expect(calls, isEmpty);
      });

      test('throws unavailable when Instagram is not installed', () async {
        stubChannel((_) async => throw PlatformException(code: 'UNAVAILABLE'));

        await expectLater(
          const InstagramStoryShareService(
            appId: appId,
          ).shareVideo('/tmp/v.mp4'),
          throwsShareFailure(InstagramStoryShareFailure.unavailable),
        );
      });

      test('throws fileUnreadable when the video cannot be read', () async {
        stubChannel(
          (_) async => throw PlatformException(code: 'FILE_UNREADABLE'),
        );

        await expectLater(
          const InstagramStoryShareService(
            appId: appId,
          ).shareVideo('/tmp/v.mp4'),
          throwsShareFailure(InstagramStoryShareFailure.fileUnreadable),
        );
      });

      test('throws launchFailed for any other native failure', () async {
        stubChannel(
          (_) async => throw PlatformException(code: 'LAUNCH_FAILED'),
        );

        await expectLater(
          const InstagramStoryShareService(
            appId: appId,
          ).shareVideo('/tmp/v.mp4'),
          throwsShareFailure(InstagramStoryShareFailure.launchFailed),
        );
      });

      test('keeps what the native side said went wrong', () async {
        stubChannel(
          (_) async => throw PlatformException(
            code: 'FILE_UNREADABLE',
            message: 'IOException: The video file is empty',
          ),
        );

        await expectLater(
          const InstagramStoryShareService(
            appId: appId,
          ).shareVideo('/tmp/v.mp4'),
          throwsA(
            isA<InstagramStoryShareException>()
                .having((e) => e.code, 'code', 'FILE_UNREADABLE')
                .having(
                  (e) => e.message,
                  'message',
                  'IOException: The video file is empty',
                )
                .having(
                  (e) => e.toString(),
                  'toString',
                  allOf(
                    contains('FILE_UNREADABLE'),
                    contains('IOException: The video file is empty'),
                  ),
                ),
          ),
        );
      });

      test(
        'tells two native causes of one failure apart by their code',
        () async {
          final codes = <String?>[];
          for (final code in ['LAUNCH_FAILED', 'INVALID_ARGUMENT']) {
            stubChannel((_) async => throw PlatformException(code: code));
            try {
              await const InstagramStoryShareService(
                appId: appId,
              ).shareVideo('/tmp/v.mp4');
            } on InstagramStoryShareException catch (e) {
              expect(
                e.failure,
                equals(InstagramStoryShareFailure.launchFailed),
              );
              codes.add(e.code);
            }
          }

          expect(codes, equals(['LAUNCH_FAILED', 'INVALID_ARGUMENT']));
        },
      );

      test('throws unavailable when no native side is registered', () async {
        await expectLater(
          const InstagramStoryShareService(
            appId: appId,
          ).shareVideo('/tmp/v.mp4'),
          throwsShareFailure(InstagramStoryShareFailure.unavailable),
        );
      });
    });

    // No CI job runs the app-level Android JUnit tests, so these entries are
    // pinned here as well: dropping either hides or breaks the share on
    // Android with every Dart test green.
    group('Android manifest', () {
      String readManifest() =>
          File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

      test('lets the app see whether Instagram is installed', () {
        expect(
          readManifest(),
          contains('<package android:name="com.instagram.android" />'),
        );
      });

      test('serves the share folder through an unexported provider', () {
        final provider = RegExp(
          r'<provider[^>]*InstagramStoryShareFileProvider[\s\S]*?</provider>',
        ).firstMatch(readManifest())?.group(0);

        expect(provider, isNotNull);
        expect(
          provider,
          allOf(
            contains(
              r'android:authorities="${applicationId}.instagram_story_share"',
            ),
            contains('android:exported="false"'),
            contains('android:grantUriPermissions="true"'),
            contains('@xml/instagram_story_share_paths'),
          ),
        );
      });
    });

    // Both native sides accept only the watermarked render, by its name, so
    // renaming the render would stop every share on a device with every
    // native test still green.
    group('native render name', () {
      const render = TempRenderPatterns.watermarkedVideo;

      String constant(String path, String declaration) =>
          RegExp('$declaration = "([^"]*)"')
              .firstMatch(File(path).readAsStringSync())
              ?.group(1) ??
          '<missing>';

      test('Android accepts the name the render is given', () {
        const plugin =
            'android/app/src/main/kotlin/co/openvine/app/'
            'InstagramStorySharePlugin.kt';

        expect(
          constant(plugin, 'const val WATERMARKED_RENDER_PREFIX'),
          equals(render.prefix),
        );
        expect(
          constant(plugin, 'const val WATERMARKED_RENDER_EXTENSION'),
          equals(render.extension),
        );
      });

      test('iOS accepts the name the render is given', () {
        const appDelegate = 'ios/Runner/AppDelegate.swift';

        expect(
          constant(appDelegate, 'static let renderFilePrefix'),
          equals(render.prefix),
        );
        expect(
          constant(appDelegate, 'static let renderFileExtension'),
          equals(render.extension),
        );
      });
    });
  });
}
