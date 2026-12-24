import 'package:app_update_repository/app_update_repository.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/services/update_device_service.dart';

class _MockDeviceInfoPlugin extends Mock implements DeviceInfoPlugin {}

class _MockAndroidDeviceInfo extends Mock implements AndroidDeviceInfo {}

class _MockAndroidBuildVersion extends Mock implements AndroidBuildVersion {}

class _MockIosDeviceInfo extends Mock implements IosDeviceInfo {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(UpdateDeviceService, () {
    const channel = MethodChannel('divine/install_source');
    late _MockDeviceInfoPlugin deviceInfo;
    late UpdateDeviceService service;

    setUp(() {
      deviceInfo = _MockDeviceInfoPlugin();
      service = UpdateDeviceService(deviceInfo: deviceInfo);
    });

    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    group('read', () {
      test('reads the API level, ABIs and signature on Android', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        final version = _MockAndroidBuildVersion();
        when(() => version.sdkInt).thenReturn(34);
        final android = _MockAndroidDeviceInfo();
        when(() => android.version).thenReturn(version);
        when(() => android.supportedAbis).thenReturn(['arm64-v8a']);
        when(() => deviceInfo.androidInfo).thenAnswer((_) async => android);
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              channel,
              (call) async =>
                  call.method == 'getSigningCertificateSha256' ? 'abc' : null,
            );

        expect(
          await service.read(),
          equals(
            const UpdateDevice(
              androidSdk: 34,
              androidAbis: ['arm64-v8a'],
              signingCertificateSha256: 'abc',
            ),
          ),
        );
      });

      test('reads the iOS version on iOS', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        final ios = _MockIosDeviceInfo();
        when(() => ios.systemVersion).thenReturn('18.1');
        when(() => deviceInfo.iosInfo).thenAnswer((_) async => ios);

        expect(
          await service.read(),
          equals(const UpdateDevice(iosVersion: '18.1')),
        );
      });
    });
  });
}
