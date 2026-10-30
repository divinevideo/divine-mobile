import 'dart:io';

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockDio extends Mock implements Dio {}

class _AuthProvider extends BlossomAuthProvider {
  @override
  bool get isAuthenticated => true;

  @override
  Future<BlossomSignedEvent?> createAndSignEvent({
    required int kind,
    required String content,
    required List<List<String>> tags,
  }) async => const BlossomSignedEvent(json: {});
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Image upload privacy', () {
    const channel = MethodChannel('image_metadata_stripper');
    const pubkey =
        '0223456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
    late _MockDio dio;
    late BlossomUploadService service;
    late Directory directory;

    setUpAll(() {
      registerFallbackValue(Options());
    });

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      dio = _MockDio();
      // A permissive server makes a stripping bypass observable as success.
      // No real network endpoint is used by these tests.
      when(
        () => dio.head<dynamic>(any(), options: any(named: 'options')),
      ).thenAnswer(
        (_) async => Response<dynamic>(
          requestOptions: RequestOptions(path: '/upload'),
          statusCode: 200,
        ),
      );
      when(
        () => dio.put<dynamic>(
          any(),
          data: any(named: 'data'),
          options: any(named: 'options'),
          onSendProgress: any(named: 'onSendProgress'),
        ),
      ).thenAnswer(
        (_) async => Response<dynamic>(
          requestOptions: RequestOptions(path: '/upload'),
          statusCode: 200,
          data: <String, dynamic>{'url': 'https://example.com/image.jpg'},
        ),
      );
      service = BlossomUploadService(authProvider: _AuthProvider(), dio: dio);
      directory = await Directory.systemTemp.createTemp(
        'image_upload_privacy_',
      );
    });

    tearDown(() async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      await directory.delete(recursive: true);
    });

    test('does not contact a server when native stripping fails', () async {
      final file = File('${directory.path}/image.jpg');
      final original = Uint8List.fromList([0xff, 0xd8, 0xff, 0xd9]);
      await file.writeAsBytes(original);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (_) async {
            throw PlatformException(code: 'STRIP_FAILED');
          });

      final result = await service.uploadImage(
        imageFile: file,
        nostrPubkey: pubkey,
      );

      expect(result.success, isFalse);
      expect(await file.readAsBytes(), original);
      verifyZeroInteractions(dio);
    });

    test('does not contact a server when native output is missing', () async {
      final file = File('${directory.path}/image.jpg');
      await file.writeAsBytes([0xff, 0xd8, 0xff, 0xd9]);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (_) async => null);

      final result = await service.uploadImage(
        imageFile: file,
        nostrPubkey: pubkey,
      );

      expect(result.success, isFalse);
      verifyZeroInteractions(dio);
    });

    test('does not contact a server when native output is empty', () async {
      final file = File('${directory.path}/image.jpg');
      await file.writeAsBytes([0xff, 0xd8, 0xff, 0xd9]);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            final arguments = call.arguments as Map;
            await File(arguments['outputPath'] as String).create();
            return null;
          });

      final result = await service.uploadImage(
        imageFile: file,
        nostrPubkey: pubkey,
      );

      expect(result.success, isFalse);
      expect(File('${file.path}.stripped').existsSync(), isFalse);
      verifyZeroInteractions(dio);
    });

    test(
      'uploads sanitized PNG bytes with their actual content type',
      () async {
        final original = img.encodePng(
          img.Image(
            width: 2,
            height: 3,
            textData: {'Comment': 'synthetic-private-marker'},
          ),
        );

        final result = await service.uploadImageBytes(
          bytes: original,
          filename: 'image.jpg',
          nostrPubkey: pubkey,
        );

        expect(result.success, isTrue);
        final captured = verify(
          () => dio.put<dynamic>(
            any(),
            data: captureAny(named: 'data'),
            options: captureAny(named: 'options'),
            onSendProgress: any(named: 'onSendProgress'),
          ),
        ).captured;
        final bytes = captured[0] as Uint8List;
        final options = captured[1] as Options;
        expect(img.decodePng(bytes)!.textData, isNull);
        expect(options.headers!['Content-Type'], 'image/png');
      },
    );

    test('uses the native PNG output content type', () async {
      final file = File('${directory.path}/image.png');
      final pixels = img.encodePng(img.Image(width: 2, height: 2));
      await file.writeAsBytes(pixels);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            final arguments = call.arguments as Map;
            await File(arguments['outputPath'] as String).writeAsBytes(pixels);
            return null;
          });

      final result = await service.uploadImage(
        imageFile: file,
        nostrPubkey: pubkey,
      );

      expect(result.success, isTrue);
      final options =
          verify(
                () => dio.put<dynamic>(
                  any(),
                  data: any(named: 'data'),
                  options: captureAny(named: 'options'),
                  onSendProgress: any(named: 'onSendProgress'),
                ),
              ).captured.single
              as Options;
      expect(options.headers!['Content-Type'], 'image/png');
      expect(result.videoId, HashUtil.sha256Hash(pixels));
    });

    for (final filename in ['image.jpg', 'image.png', 'image.bin']) {
      test('does not upload undecodable bytes named $filename', () async {
        final result = await service.uploadImageBytes(
          bytes: Uint8List.fromList([0xff, 0xd8, 0xff, 0xd9]),
          nostrPubkey: pubkey,
          filename: filename,
          maxAttempts: 1,
        );

        expect(result.success, isFalse);
        verifyZeroInteractions(dio);
      });
    }
  });
}
