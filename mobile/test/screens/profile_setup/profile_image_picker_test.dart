// ABOUTME: Unit tests for the profile image-picker platform routing helper and
// ABOUTME: the pre-crop validation that rejects missing/empty picker output.

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:openvine/screens/profile_setup/widgets/profile_image_picker.dart';

import '../../helpers/image_picker_stub.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('isDesktopImagePickerPlatform', () {
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    test('returns false for mobile platforms', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(isDesktopImagePickerPlatform(), isFalse);
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(isDesktopImagePickerPlatform(), isFalse);
    });

    test('returns true for desktop platforms', () {
      for (final platform in const [
        TargetPlatform.macOS,
        TargetPlatform.windows,
        TargetPlatform.linux,
      ]) {
        debugDefaultTargetPlatformOverride = platform;
        expect(isDesktopImagePickerPlatform(), isTrue, reason: '$platform');
      }
    });
  });

  group('resolveProfileImageSelection', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('profile_image_picker');
    });

    tearDown(() async {
      if (tempDir.existsSync()) await tempDir.delete(recursive: true);
    });

    test('resolves an existing decodable image file', () async {
      final file = File('${tempDir.path}/picked.png')
        ..writeAsBytesSync(validTestPngBytes);

      final selection = await resolveProfileImageSelection(XFile(file.path));

      expect(selection, isNotNull);
      expect(selection!.file?.path, file.path);
      expect(selection.bytes, isNull);
    });

    test('rejects a non-empty file with invalid image bytes', () async {
      final file = File('${tempDir.path}/corrupt.jpg')
        ..writeAsBytesSync([1, 2, 3, 4]);

      final selection = await resolveProfileImageSelection(XFile(file.path));

      expect(selection, isNull);
    });

    test('rejects a truncated JPEG file', () async {
      final file = File('${tempDir.path}/truncated.jpg')
        ..writeAsBytesSync([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10]);

      final selection = await resolveProfileImageSelection(XFile(file.path));

      expect(selection, isNull);
    });

    test('rejects a PNG with a valid header and corrupt pixel data', () async {
      final corruptPng = List<int>.of(validTestPngBytes);
      // Corrupt the IDAT zlib payload while keeping the PNG signature and IHDR
      // intact so header inspection alone would accept it.
      corruptPng[41] ^= 0xFF;
      corruptPng[42] ^= 0xFF;
      final file = File('${tempDir.path}/corrupt_idat.png')
        ..writeAsBytesSync(corruptPng);

      final selection = await resolveProfileImageSelection(XFile(file.path));

      expect(selection, isNull);
    });

    test('rejects a file the picker never wrote', () async {
      // Stat throws for a missing path; the caller must still get a
      // recoverable null rather than an uncaught exception.
      final selection = await resolveProfileImageSelection(
        XFile('${tempDir.path}/gone.jpg'),
      );

      expect(selection, isNull);
    });

    test('rejects a zero-byte file', () async {
      // The iOS crash: image_picker hands back a temporary JPEG with no bytes.
      final file = File('${tempDir.path}/empty.jpg')..writeAsBytesSync([]);

      final selection = await resolveProfileImageSelection(XFile(file.path));

      expect(selection, isNull);
    });

    test('maps an I/O failure to null rather than throwing', () async {
      // Traversing through a regular file fails with ENOTDIR on every POSIX
      // platform — a FileSystemException that is *not* PathNotFoundException,
      // so it exercises the catch-all rather than the missing-file branch.
      final file = File('${tempDir.path}/not_a_dir.jpg')
        ..writeAsBytesSync([1, 2, 3]);

      final selection = await resolveProfileImageSelection(
        XFile('${file.path}/picked.jpg'),
      );

      expect(selection, isNull);
    });
  });

  group('canDecodeProfileImageBytes', () {
    test('accepts valid PNG bytes', () async {
      expect(
        await canDecodeProfileImageBytes(Uint8List.fromList(validTestPngBytes)),
        isTrue,
      );
    });

    test('rejects invalid image bytes', () async {
      expect(
        await canDecodeProfileImageBytes(Uint8List.fromList([1, 2, 3, 4])),
        isFalse,
      );
    });

    test('rejects a PNG with a valid header and corrupt pixel data', () async {
      final corruptPng = Uint8List.fromList(validTestPngBytes);
      corruptPng[41] ^= 0xFF;
      corruptPng[42] ^= 0xFF;

      expect(await canDecodeProfileImageBytes(corruptPng), isFalse);
    });
  });
}
