import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/screens/apps/sandbox_image_selection.dart';
import 'package:unified_logger/unified_logger.dart';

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

    Future<List<String>> selectFiles(
      SandboxOpenPanelRequest request, {
      SandboxImageMetadataStripper? metadataStripper,
    }) {
      final selection = SandboxImageSelection(
        picker,
        metadataStripper: metadataStripper,
      );
      addTearDown(selection.close);
      return sandboxAppleFileSelector(request, selection);
    }

    Future<File> renameToStripped(File imageFile) async =>
        File('${imageFile.path}.stripped.jpg');

    test('returns the stripped copy of a single gallery pick', () async {
      when(
        () => picker.pickImage(
          source: ImageSource.gallery,
          requestFullMetadata: false,
        ),
      ).thenAnswer((_) async => XFile(pickedFile('picked.heic')));

      final result = await selectFiles(
        const SandboxOpenPanelRequest(
          allowsMultipleSelection: false,
          allowsDirectories: false,
        ),
        metadataStripper: renameToStripped,
      );

      expect(result, [isUploadCopy('image-1.heic.stripped.jpg')]);
    });

    test("never hands the page the picked file's own name", () async {
      when(() => picker.pickMultiImage(requestFullMetadata: false)).thenAnswer(
        (_) async => [
          XFile(pickedFile('PXL_20261201_101112345.jpg')),
          XFile(pickedFile('Jane Example passport.PNG')),
        ],
      );

      final result = await selectFiles(
        const SandboxOpenPanelRequest(
          allowsMultipleSelection: true,
          allowsDirectories: false,
        ),
        metadataStripper: (copy) async => copy,
      );

      expect(result, [
        isUploadCopy('image-1.jpg'),
        isUploadCopy('image-2.png'),
      ]);
    });

    test('strips every image of a multiple-selection pick', () async {
      when(() => picker.pickMultiImage(requestFullMetadata: false)).thenAnswer(
        (_) async => [
          XFile(pickedFile('one.jpg')),
          XFile(pickedFile('two.png')),
        ],
      );

      final result = await selectFiles(
        const SandboxOpenPanelRequest(
          allowsMultipleSelection: true,
          allowsDirectories: false,
        ),
        metadataStripper: renameToStripped,
      );

      expect(
        result,
        [
          isUploadCopy('image-1.jpg.stripped.jpg'),
          isUploadCopy('image-2.png.stripped.jpg'),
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

      await selectFiles(
        const SandboxOpenPanelRequest(
          allowsMultipleSelection: false,
          allowsDirectories: false,
        ),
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
      final result = await selectFiles(
        const SandboxOpenPanelRequest(
          allowsMultipleSelection: true,
          allowsDirectories: true,
        ),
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

      final result = await selectFiles(
        const SandboxOpenPanelRequest(
          allowsMultipleSelection: false,
          allowsDirectories: false,
        ),
        metadataStripper: renameToStripped,
      );

      expect(result, isEmpty);
    });

    test('omits the picked filename from copy failure logs', () async {
      const filename = 'private-photo.jpg';
      when(
        () => picker.pickImage(
          source: ImageSource.gallery,
          requestFullMetadata: false,
        ),
      ).thenAnswer((_) async => XFile('${pickedDirectory.path}/$filename'));

      final result = await selectFiles(
        const SandboxOpenPanelRequest(
          allowsMultipleSelection: false,
          allowsDirectories: false,
        ),
      );

      expect(result, isEmpty);
      final warning = LogCaptureService().getRecentLogs().lastWhere(
        (entry) =>
            entry.name == 'SandboxImageSelection' &&
            entry.message == 'Sandbox WebView file selection failed',
      );
      expect(warning.error, isNot(contains(filename)));
      expect(warning.error, contains('OS error'));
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

      final result = await selectFiles(
        const SandboxOpenPanelRequest(
          allowsMultipleSelection: false,
          allowsDirectories: false,
        ),
        metadataStripper: stripInPlace,
      );

      expect(await original.readAsString(), 'original bytes with GPS');
      expect(result, hasLength(1));
      expect(result.single, isNot(original.path));
      expect(await File(result.single).readAsString(), 'stripped bytes');
    });

    test('keeps a ready upload until the sandbox closes', () async {
      final original = File(pickedFile('original.jpg'));
      when(
        () => picker.pickImage(
          source: ImageSource.gallery,
          requestFullMetadata: false,
        ),
      ).thenAnswer((_) async => XFile(original.path));
      final selection = SandboxImageSelection(
        picker,
        metadataStripper: (copy) => copy.writeAsString('stripped image'),
      );
      addTearDown(selection.close);

      final paths = await selection.pick(multiple: false, fromCamera: false);
      final upload = File(paths.single);
      expect(await upload.readAsString(), 'stripped image');

      await selection.close();

      expect(upload.existsSync(), isFalse);
      expect(original.existsSync(), isTrue);
    });

    test('deletes the raw picker copy inside the mobile cache', () async {
      final picked = File(pickedFile('cache-copy.jpg'));
      when(
        () => picker.pickImage(
          source: ImageSource.gallery,
          requestFullMetadata: false,
        ),
      ).thenAnswer((_) async => XFile(picked.path));
      final selection = SandboxImageSelection(
        picker,
        pickerCacheDirectory: () async => pickedDirectory,
        metadataStripper: (copy) => copy.writeAsString('stripped image'),
      );
      addTearDown(selection.close);

      final paths = await selection.pick(multiple: false, fromCamera: false);

      expect(await File(paths.single).readAsString(), 'stripped image');
      expect(picked.existsSync(), isFalse);
    });

    test('keeps a picked file that is outside the picker cache', () async {
      final userFile = File(pickedFile('user-photo.jpg'));
      final otherCache = await Directory.systemTemp.createTemp(
        'sandbox_picker_cache_',
      );
      addTearDown(() => otherCache.delete(recursive: true));
      when(
        () => picker.pickImage(
          source: ImageSource.gallery,
          requestFullMetadata: false,
        ),
      ).thenAnswer((_) async => XFile(userFile.path));
      final selection = SandboxImageSelection(
        picker,
        pickerCacheDirectory: () async => otherCache,
        metadataStripper: (copy) => copy.writeAsString('stripped image'),
      );
      addTearDown(selection.close);

      final paths = await selection.pick(multiple: false, fromCamera: false);

      expect(await File(paths.single).readAsString(), 'stripped image');
      expect(userFile.existsSync(), isTrue);
    });

    test('copies nothing when the sandbox closes during a pick', () async {
      final pick = Completer<XFile?>();
      when(
        () => picker.pickImage(
          source: ImageSource.gallery,
          requestFullMetadata: false,
        ),
      ).thenAnswer((_) => pick.future);
      var stripCalls = 0;
      final selection = SandboxImageSelection(
        picker,
        metadataStripper: (copy) async {
          stripCalls++;
          return copy;
        },
      );

      final paths = selection.pick(multiple: false, fromCamera: false);
      await selection.close();
      pick.complete(XFile(pickedFile('late.jpg')));

      expect(await paths, isEmpty);
      expect(stripCalls, 0);
    });

    test('removes the copy when the sandbox closes during stripping', () async {
      final original = File(pickedFile('original.jpg'));
      when(
        () => picker.pickImage(
          source: ImageSource.gallery,
          requestFullMetadata: false,
        ),
      ).thenAnswer((_) async => XFile(original.path));
      final copies = <File>[];
      late final SandboxImageSelection selection;
      selection = SandboxImageSelection(
        picker,
        metadataStripper: (copy) async {
          copies.add(copy);
          await selection.close();
          return copy.writeAsString('stripped image');
        },
      );

      final paths = await selection.pick(multiple: false, fromCamera: false);

      expect(paths, isEmpty);
      expect(copies.single.existsSync(), isFalse);
      expect(original.existsSync(), isTrue);
    });

    test('removes all working copies when a batch fails midway', () async {
      final first = File(pickedFile('first.jpg'));
      final second = File(pickedFile('second.jpg'));
      when(() => picker.pickMultiImage(requestFullMetadata: false)).thenAnswer(
        (_) async => [XFile(first.path), XFile(second.path)],
      );
      final copies = <File>[];

      final paths = await selectFiles(
        const SandboxOpenPanelRequest(
          allowsMultipleSelection: true,
          allowsDirectories: false,
        ),
        metadataStripper: (copy) async {
          copies.add(copy);
          if (copies.length == 2) throw const FormatException('Invalid image');
          return copy.writeAsString('stripped image');
        },
      );

      expect(paths, isEmpty);
      expect(copies, hasLength(2));
      addTearDown(() {
        final uploadDirectory = copies.first.parent.parent;
        if (uploadDirectory.existsSync()) {
          uploadDirectory.deleteSync(recursive: true);
        }
      });
      for (final copy in copies) {
        expect(copy.existsSync(), isFalse);
      }
      expect(first.existsSync(), isTrue);
      expect(second.existsSync(), isTrue);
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

      final result = await selectFiles(
        const SandboxOpenPanelRequest(
          allowsMultipleSelection: false,
          allowsDirectories: false,
        ),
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
