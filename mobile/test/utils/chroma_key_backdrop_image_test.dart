// ABOUTME: Tests the chroma-key backdrop photo: an upright copy kept in the
// ABOUTME: documents directory and proven as a photo the camera took.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/utils/chroma_key_backdrop_image.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import '../mocks/mock_path_provider_platform.dart';

class _MockImagePicker extends Mock implements ImagePicker {}

void main() {
  group('captureChromaKeyBackdropImage', () {
    late Directory directory;
    late PathProviderPlatform originalPathProvider;
    late _MockImagePicker picker;

    setUpAll(() => registerFallbackValue(ImageSource.camera));

    setUp(() {
      directory = Directory.systemTemp.createTempSync('chroma_backdrop_test_');
      originalPathProvider = PathProviderPlatform.instance;
      PathProviderPlatform.instance = MockPathProviderPlatform()
        ..setApplicationDocumentsPath(directory.path);
      picker = _MockImagePicker();
    });

    tearDown(() {
      PathProviderPlatform.instance = originalPathProvider;
      directory.deleteSync(recursive: true);
    });

    test('proves the copy it keeps as a photo the camera took', () async {
      final shot = File('${directory.path}/picked.jpg')
        ..writeAsBytesSync(img.encodeJpg(img.Image(width: 2, height: 2)));
      when(
        () => picker.pickImage(source: any(named: 'source')),
      ).thenAnswer((_) async => XFile(shot.path));
      final proven = <String>[];

      final path = await captureChromaKeyBackdropImage(
        ownerId: 'clip',
        picker: picker,
        recordProof: (path) async => proven.add(path),
      );

      expect(path, isNotNull);
      expect(File(path!).existsSync(), isTrue);
      expect(proven, [path]);
    });
  });
}
