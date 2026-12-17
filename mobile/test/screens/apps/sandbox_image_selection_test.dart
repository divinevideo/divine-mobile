import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/screens/apps/sandbox_image_selection.dart';

class _MockImagePicker extends Mock implements ImagePicker {}

void main() {
  group('sandboxAppleFileSelector', () {
    late _MockImagePicker picker;

    late Directory pickedDirectory;

    String pickedFile(String name) {
      final file = File('${pickedDirectory.path}/$name')
        ..writeAsStringSync('image bytes');
      return file.path;
    }

    Matcher isUploadCopy(String name) =>
        allOf(endsWith('/$name'), isNot(contains(pickedDirectory.path)));

    setUp(() async {
      picker = _MockImagePicker();
      pickedDirectory = await Directory.systemTemp.createTemp(
        'sandbox_picked_',
      );
      addTearDown(() => pickedDirectory.delete(recursive: true));
    });

    Future<File> renameToStripped(File imageFile) async =>
        File('${imageFile.path}.stripped.jpg');

    test('returns the stripped copy of a single gallery pick', () async {
      when(
        () => picker.pickImage(
          source: ImageSource.gallery,
          requestFullMetadata: false,
        ),
      ).thenAnswer((_) async => XFile(pickedFile('picked.heic')));

      final result = await sandboxAppleFileSelector(
        const SandboxOpenPanelRequest(
          allowsMultipleSelection: false,
          allowsDirectories: false,
        ),
        picker,
        metadataStripper: renameToStripped,
      );

      expect(result, [isUploadCopy('picked.heic.stripped.jpg')]);
    });

    test('strips every image of a multiple-selection pick', () async {
      when(() => picker.pickMultiImage(requestFullMetadata: false)).thenAnswer(
        (_) async => [
          XFile(pickedFile('one.jpg')),
          XFile(pickedFile('two.png')),
        ],
      );

      final result = await sandboxAppleFileSelector(
        const SandboxOpenPanelRequest(
          allowsMultipleSelection: true,
          allowsDirectories: false,
        ),
        picker,
        metadataStripper: renameToStripped,
      );

      expect(
        result,
        [
          isUploadCopy('one.jpg.stripped.jpg'),
          isUploadCopy('two.png.stripped.jpg'),
        ],
      );
    });

    test('never opens the camera, which the panel cannot ask for', () async {
      when(
        () => picker.pickImage(
          source: ImageSource.gallery,
          requestFullMetadata: false,
        ),
      ).thenAnswer((_) async => XFile(pickedFile('picked.jpg')));

      await sandboxAppleFileSelector(
        const SandboxOpenPanelRequest(
          allowsMultipleSelection: false,
          allowsDirectories: false,
        ),
        picker,
        metadataStripper: renameToStripped,
      );

      verifyNever(
        () => picker.pickImage(
          source: ImageSource.camera,
          requestFullMetadata: any(named: 'requestFullMetadata'),
        ),
      );
    });

    test('refuses a directory input without opening the picker', () async {
      final result = await sandboxAppleFileSelector(
        const SandboxOpenPanelRequest(
          allowsMultipleSelection: true,
          allowsDirectories: true,
        ),
        picker,
        metadataStripper: renameToStripped,
      );

      expect(result, isEmpty);
      verifyZeroInteractions(picker);
    });

    test('returns no file when the user cancels the picker', () async {
      when(
        () => picker.pickImage(
          source: ImageSource.gallery,
          requestFullMetadata: false,
        ),
      ).thenAnswer((_) async => null);

      final result = await sandboxAppleFileSelector(
        const SandboxOpenPanelRequest(
          allowsMultipleSelection: false,
          allowsDirectories: false,
        ),
        picker,
        metadataStripper: renameToStripped,
      );

      expect(result, isEmpty);
    });

    test('strips a copy and leaves the picked original untouched', () async {
      // macOS's picker returns the user's own file, not a temporary copy.
      final directory = await Directory.systemTemp.createTemp(
        'sandbox_apple_original_',
      );
      addTearDown(() => directory.delete(recursive: true));
      final original = File('${directory.path}/holiday.jpg');
      await original.writeAsString('original bytes with GPS');
      when(
        () => picker.pickImage(
          source: ImageSource.gallery,
          requestFullMetadata: false,
        ),
      ).thenAnswer((_) async => XFile(original.path));
      Future<File> stripInPlace(File imageFile) async =>
          imageFile.writeAsString('stripped bytes');

      final result = await sandboxAppleFileSelector(
        const SandboxOpenPanelRequest(
          allowsMultipleSelection: false,
          allowsDirectories: false,
        ),
        picker,
        metadataStripper: stripInPlace,
      );

      expect(await original.readAsString(), 'original bytes with GPS');
      expect(result, hasLength(1));
      expect(result.single, isNot(original.path));
      expect(await File(result.single).readAsString(), 'stripped bytes');
    });

    test('returns no file when native stripping fails', () async {
      final directory = await Directory.systemTemp.createTemp(
        'sandbox_apple_privacy_',
      );
      const channel = MethodChannel('image_metadata_stripper');
      addTearDown(() async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
        await directory.delete(recursive: true);
      });
      final file = File('${directory.path}/image.jpg');
      final original = img.encodeJpg(img.Image(width: 2, height: 2));
      await file.writeAsBytes(original);
      when(
        () => picker.pickImage(
          source: ImageSource.gallery,
          requestFullMetadata: false,
        ),
      ).thenAnswer((_) async => XFile(file.path));
      var nativeCalls = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (_) async {
            nativeCalls++;
            throw PlatformException(code: 'STRIP_FAILED');
          });

      final result = await sandboxAppleFileSelector(
        const SandboxOpenPanelRequest(
          allowsMultipleSelection: false,
          allowsDirectories: false,
        ),
        picker,
      );

      expect(nativeCalls, 1);
      expect(result, isEmpty);
      expect(await file.readAsBytes(), original);
    });
  });

  group('SandboxOpenPanelRequest.fromArguments', () {
    test('reads both flags from the native call', () {
      final request = SandboxOpenPanelRequest.fromArguments(const {
        'allowsMultipleSelection': true,
        'allowsDirectories': true,
      });

      expect(request.allowsMultipleSelection, isTrue);
      expect(request.allowsDirectories, isTrue);
    });

    test('treats missing or malformed flags as false', () {
      final request = SandboxOpenPanelRequest.fromArguments(const {
        'allowsMultipleSelection': 'yes',
      });

      expect(request.allowsMultipleSelection, isFalse);
      expect(request.allowsDirectories, isFalse);
    });
  });
}
