import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:image_metadata_stripper/image_metadata_stripper.dart';

Uint8List _chunk(String type, List<int> data) {
  final bytes = Uint8List(data.length + 12);
  ByteData.sublistView(bytes)
    ..setUint32(0, data.length)
    ..setUint32(data.length + 8, getCrc32([...ascii.encode(type), ...data]));
  bytes
    ..setRange(4, 8, ascii.encode(type))
    ..setRange(8, 8 + data.length, data);
  return bytes;
}

Uint8List _orientedPng({bool littleEndian = false, int orientation = 6}) {
  final pixels = img.Image(width: 2, height: 3, numChannels: 4)
    ..setPixelRgba(0, 0, 255, 0, 0, 255)
    ..setPixelRgba(1, 0, 0, 0, 255, 255)
    ..setPixelRgba(0, 1, 255, 255, 0, 255)
    ..setPixelRgba(1, 1, 0, 255, 255, 255)
    ..setPixelRgba(0, 2, 255, 0, 255, 255)
    ..setPixelRgba(1, 2, 0, 255, 0, 255);
  final png = img.encodePng(pixels);
  final exif = img.ExifData()..imageIfd.orientation = orientation;
  exif.imageIfd['ImageDescription'] = img.IfdValueAscii('synthetic-image');
  final buffer = img.OutputBuffer();
  exif.write(buffer);
  final payload = littleEndian
      ? <int>[
          0x49,
          0x49,
          42,
          0,
          8,
          0,
          0,
          0,
          1,
          0,
          0x12,
          0x01,
          3,
          0,
          1,
          0,
          0,
          0,
          orientation,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
        ]
      : buffer.getBytes();
  return Uint8List.fromList([
    ...png.take(33),
    ..._chunk('eXIf', payload),
    ...png.skip(33),
  ]);
}

Uint8List _keyedGrayscalePng({List<int> key = const [0x12, 0x34]}) {
  final header = Uint8List(13);
  ByteData.sublistView(header)
    ..setUint32(0, 2)
    ..setUint32(4, 1);
  header[8] = 16;
  return Uint8List.fromList([
    137,
    80,
    78,
    71,
    13,
    10,
    26,
    10,
    ..._chunk('IHDR', header),
    ..._chunk('tRNS', key),
    ..._chunk('IDAT', zlib.encode([0, 0x12, 0x34, 0x56, 0x78])),
    ..._chunk('IEND', []),
  ]);
}

Uint8List _withExif(List<int> payload) {
  final png = img.encodePng(img.Image(width: 2, height: 3));
  return Uint8List.fromList([
    ...png.take(33),
    ..._chunk('eXIf', payload),
    ...png.skip(33),
  ]);
}

Uint8List _interlacedRgbPng({List<int> key = const [0, 0, 0, 0, 0, 0]}) {
  final header = Uint8List(13);
  ByteData.sublistView(header)
    ..setUint32(0, 8)
    ..setUint32(4, 8);
  header[8] = 8;
  header[9] = 2;
  header[12] = 1;
  const startsX = [0, 4, 0, 2, 0, 1, 0];
  const startsY = [0, 0, 4, 0, 2, 0, 1];
  const stepsX = [8, 8, 4, 4, 2, 2, 1];
  const stepsY = [8, 8, 8, 4, 4, 2, 2];
  final raw = <int>[];
  for (var pass = 0; pass < 7; pass++) {
    for (var y = startsY[pass]; y < 8; y += stepsY[pass]) {
      raw.add(0);
      for (var x = startsX[pass]; x < 8; x += stepsX[pass]) {
        raw.addAll(x == 4 && y == 0 ? [0, 0, 0] : [255, 0, 0]);
      }
    }
  }
  return Uint8List.fromList([
    137,
    80,
    78,
    71,
    13,
    10,
    26,
    10,
    ..._chunk('IHDR', header),
    ..._chunk('tRNS', key),
    ..._chunk('IDAT', zlib.encode(raw)),
    ..._chunk('IEND', []),
  ]);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PNG sample and orientation preservation', () {
    const red = 0xff0000;
    const blue = 0x0000ff;
    const yellow = 0xffff00;
    const cyan = 0x00ffff;
    const magenta = 0xff00ff;
    const green = 0x00ff00;
    const orientedColors = [
      [red, blue, yellow, cyan, magenta, green],
      [blue, red, cyan, yellow, green, magenta],
      [green, magenta, cyan, yellow, blue, red],
      [magenta, green, yellow, cyan, red, blue],
      [red, yellow, magenta, blue, cyan, green],
      [magenta, yellow, red, green, cyan, blue],
      [green, cyan, blue, magenta, yellow, red],
      [blue, cyan, green, red, yellow, magenta],
    ];
    for (var orientation = 1; orientation <= 8; orientation++) {
      test('applies EXIF orientation $orientation on an odd-height image', () {
        final result = ImageMetadataStripper.stripMetadataBytes(
          bytes: _orientedPng(orientation: orientation),
          filename: 'image.png',
        );
        final output = img.decodePng(result.bytes)!;
        expect(output.width, orientation >= 5 ? 3 : 2);
        expect(output.height, orientation >= 5 ? 2 : 3);
        expect(
          output
              .map(
                (p) => (p.r.toInt() << 16) | (p.g.toInt() << 8) | p.b.toInt(),
              )
              .toList(),
          orientedColors[orientation - 1],
        );
        expect(output.exif.isEmpty, isTrue);
      });
    }

    test(
      'background failures remain typed instead of returning input',
      () async {
        await expectLater(
          ImageMetadataStripper.stripMetadataBytesInBackground(
            bytes: Uint8List.fromList([0, 1, 2]),
            filename: 'invalid.png',
          ),
          throwsFormatException,
        );
      },
    );

    test('rejects malformed RGB transparency keys', () {
      expect(
        () => ImageMetadataStripper.stripMetadataBytes(
          bytes: _interlacedRgbPng(key: List<int>.filled(7, 0)),
          filename: 'image.png',
        ),
        throwsFormatException,
      );
    });

    test('preserves 16-bit RGB keyed alpha and opaque sample precision', () {
      final header = Uint8List(13);
      ByteData.sublistView(header)
        ..setUint32(0, 2)
        ..setUint32(4, 1);
      header[8] = 16;
      header[9] = 2;
      final input = Uint8List.fromList([
        137,
        80,
        78,
        71,
        13,
        10,
        26,
        10,
        ..._chunk('IHDR', header),
        ..._chunk('tRNS', [0x12, 0x34, 0x56, 0x78, 0x9a, 0xbc]),
        ..._chunk(
          'IDAT',
          zlib.encode([
            0,
            0x12,
            0x34,
            0x56,
            0x78,
            0x9a,
            0xbc,
            0,
            0,
            0x56,
            0x78,
            0x9a,
            0xbc,
          ]),
        ),
        ..._chunk('IEND', []),
      ]);
      final result = ImageMetadataStripper.stripMetadataBytes(
        bytes: input,
        filename: 'image.png',
      );
      final output = img.decodePng(result.bytes)!;
      expect(output.format, img.Format.uint16);
      expect(output.getPixel(0, 0).r, 0x1234);
      expect(output.getPixel(0, 0).a, 0);
      expect(output.getPixel(1, 0).g, 0x5678);
      expect(output.getPixel(1, 0).a, 0xffff);
    });

    test(
      'background sanitizer applies orientation and removes metadata',
      () async {
        final result =
            await ImageMetadataStripper.stripMetadataBytesInBackground(
              bytes: _orientedPng(),
              filename: 'image.png',
            );
        final output = img.decodePng(result.bytes)!;
        expect(output.width, 3);
        expect(output.height, 2);
        expect(output.getPixel(2, 0).r, 255);
        expect(output.exif.isEmpty, isTrue);
      },
    );

    test('preserves keyed RGB alpha across Adam7 passes', () {
      final result = ImageMetadataStripper.stripMetadataBytes(
        bytes: _interlacedRgbPng(),
        filename: 'image.png',
      );
      final output = img.decodePng(result.bytes)!;
      expect(output.getPixel(0, 0).r, 255);
      expect(output.getPixel(0, 0).a, 255);
      expect(output.getPixel(4, 0).r, 0);
      expect(output.getPixel(4, 0).a, 0);
    });

    test('bakes PNG eXIf orientation into asymmetric pixels', () {
      final result = ImageMetadataStripper.stripMetadataBytes(
        bytes: _orientedPng(),
        filename: 'image.png',
      );
      final output = img.decodePng(result.bytes)!;
      expect(output.width, 3);
      expect(output.height, 2);
      expect(output.getPixel(2, 0).r, 255);
      expect(output.getPixel(0, 1).g, 255);
      expect(output.exif.isEmpty, isTrue);
    });

    test('reads PNG orientation from little-endian TIFF data', () {
      final result = ImageMetadataStripper.stripMetadataBytes(
        bytes: _orientedPng(littleEndian: true),
        filename: 'image.png',
      );
      final output = img.decodePng(result.bytes)!;
      expect(output.width, 3);
      expect(output.height, 2);
      expect(output.getPixel(2, 0).r, 255);
      expect(output.getPixel(0, 1).g, 255);
    });

    test('preserves a 16-bit grayscale transparency key with a high byte', () {
      final result = ImageMetadataStripper.stripMetadataBytes(
        bytes: _keyedGrayscalePng(),
        filename: 'image.png',
      );
      final output = img.decodePng(result.bytes)!;
      expect(output.format, img.Format.uint16);
      expect(output.getPixel(0, 0).r, 0x1234);
      expect(output.getPixel(0, 0).a, 0);
      expect(output.getPixel(1, 0).r, 0x5678);
      expect(output.getPixel(1, 0).a, 0xffff);
    });

    test('rejects a PNG with an invalid EXIF checksum', () {
      final input = _orientedPng();
      final length = ByteData.sublistView(input).getUint32(33);
      input[33 + 8 + length] ^= 1;
      expect(
        () => ImageMetadataStripper.stripMetadataBytes(
          bytes: input,
          filename: 'image.png',
        ),
        throwsFormatException,
      );
    });

    test('rejects truncated PNG chunk contents', () {
      final input = _orientedPng();
      ByteData.sublistView(input).setUint32(33, input.length);
      expect(
        () => ImageMetadataStripper.stripMetadataBytes(
          bytes: input,
          filename: 'image.png',
        ),
        throwsFormatException,
      );
    });

    test('rejects undecodable PNG EXIF instead of discarding orientation', () {
      for (final payload in [
        [0],
        List<int>.filled(8, 0),
        [0x49, 0x49, 0, 0, 0, 0, 0, 0],
        [0x4d, 0x4d, 0, 42, 0xff, 0xff, 0xff, 0xff],
        [0x49, 0x49, 42, 0, 8, 0, 0, 0, 1, 0],
      ]) {
        expect(
          () => ImageMetadataStripper.stripMetadataBytes(
            bytes: _withExif(payload),
            filename: 'image.png',
          ),
          throwsFormatException,
        );
      }
    });

    test('accepts an EXIF header with no orientation directory', () {
      final result = ImageMetadataStripper.stripMetadataBytes(
        bytes: _withExif([0x49, 0x49, 42, 0, 0, 0, 0, 0]),
        filename: 'image.png',
      );
      final output = img.decodePng(result.bytes)!;
      expect(output.width, 2);
      expect(output.height, 3);
      expect(output.exif.isEmpty, isTrue);
    });

    test('rejects invalid TIFF orientation fields', () {
      const header = [0x49, 0x49, 42, 0, 8, 0, 0, 0];
      const entry = [0x12, 0x01, 3, 0, 1, 0, 0, 0, 6, 0, 0, 0];
      final badType = [...entry]..[2] = 4;
      final badCount = [...entry]..[4] = 2;
      final badOrientation = [...entry]..[8] = 9;
      for (final payload in [
        [...header, 1, 0, ...badType, 0, 0, 0, 0],
        [...header, 1, 0, ...badCount, 0, 0, 0, 0],
        [...header, 1, 0, ...badOrientation, 0, 0, 0, 0],
        [...header, 2, 0, ...entry, ...entry, 0, 0, 0, 0],
      ]) {
        expect(
          () => ImageMetadataStripper.stripMetadataBytes(
            bytes: _withExif(payload),
            filename: 'image.png',
          ),
          throwsFormatException,
        );
      }
    });

    test('rejects conflicting duplicate PNG EXIF chunks', () {
      final png = _orientedPng();
      final length = ByteData.sublistView(png).getUint32(33);
      final exifChunk = png.sublist(33, 33 + length + 12);
      final input = Uint8List.fromList([
        ...png.take(33),
        ...exifChunk,
        ...png.skip(33),
      ]);
      expect(
        () => ImageMetadataStripper.stripMetadataBytes(
          bytes: input,
          filename: 'image.png',
        ),
        throwsFormatException,
      );
    });

    test('rejects a malformed 16-bit grayscale transparency key', () {
      expect(
        () => ImageMetadataStripper.stripMetadataBytes(
          bytes: _keyedGrayscalePng(key: [0x12, 0x34, 0x56]),
          filename: 'image.png',
        ),
        throwsFormatException,
      );
    });

    test('preserves alpha when rotating a grayscale-alpha PNG', () {
      final header = Uint8List(13);
      ByteData.sublistView(header)
        ..setUint32(0, 2)
        ..setUint32(4, 1);
      header[8] = 8;
      header[9] = 4; // grayscale + alpha
      final buffer = img.OutputBuffer();
      (img.ExifData()..imageIfd.orientation = 6).write(buffer);
      final input = Uint8List.fromList([
        137,
        80,
        78,
        71,
        13,
        10,
        26,
        10,
        ..._chunk('IHDR', header),
        ..._chunk('eXIf', buffer.getBytes()),
        ..._chunk('IDAT', zlib.encode([0, 220, 0, 25, 255])),
        ..._chunk('IEND', []),
      ]);
      final result = ImageMetadataStripper.stripMetadataBytes(
        bytes: input,
        filename: 'image.png',
      );
      final output = img.decodePng(result.bytes)!;
      expect(output.width, 1);
      expect(output.height, 2);
      expect(output.getPixel(0, 0).r, 220);
      expect(output.getPixel(0, 0).a, 0);
      expect(output.getPixel(0, 1).r, 25);
      expect(output.getPixel(0, 1).a, 255);
      expect(output.exif.isEmpty, isTrue);
    });

    test('sanitizes a narrow interlaced Adam7 PNG with empty passes', () {
      final header = Uint8List(13);
      ByteData.sublistView(header)
        ..setUint32(0, 1)
        ..setUint32(4, 3);
      header[8] = 8;
      header[9] = 2; // RGB
      header[12] = 1; // Adam7 interlace
      // For a 1x3 image, only passes 1 (y=0), 5 (y=2), and 7 (y=1) have
      // pixels; passes 2, 3, 4, and 6 are empty and carry no filter bytes.
      final raw = <int>[
        0, 255, 0, 0, // pass 1: (0, 0) red
        0, 0, 0, 255, // pass 5: (0, 2) blue
        0, 0, 255, 0, // pass 7: (0, 1) green
      ];
      final input = Uint8List.fromList([
        137,
        80,
        78,
        71,
        13,
        10,
        26,
        10,
        ..._chunk('IHDR', header),
        ..._chunk('IDAT', zlib.encode(raw)),
        ..._chunk('IEND', []),
      ]);
      final result = ImageMetadataStripper.stripMetadataBytes(
        bytes: input,
        filename: 'narrow.png',
      );
      final output = img.decodePng(result.bytes)!;
      expect(output.width, 1);
      expect(output.height, 3);
      expect(output.getPixel(0, 0).r, 255);
      expect(output.getPixel(0, 1).g, 255);
      expect(output.getPixel(0, 2).b, 255);
    });
  });

  group('File sanitization platform and content handling', () {
    const channel = MethodChannel('image_metadata_stripper');
    late Directory directory;

    setUp(() async {
      directory = await Directory.systemTemp.createTemp('image_sanitization_');
    });
    tearDown(() async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      await directory.delete(recursive: true);
    });

    test(
      'rotates a single-row PNG by 180 degrees before dropping EXIF',
      () async {
        final source = img.Image(width: 2, height: 1, numChannels: 4)
          ..setPixelRgba(0, 0, 255, 0, 0, 255)
          ..setPixelRgba(1, 0, 0, 0, 255, 255);
        final pixels = img.encodePng(source);
        final buffer = img.OutputBuffer();
        (img.ExifData()..imageIfd.orientation = 3).write(buffer);
        final file = File('${directory.path}/image.png');
        await file.writeAsBytes([
          ...pixels.take(33),
          ..._chunk('eXIf', buffer.getBytes()),
          ...pixels.skip(33),
        ]);
        final result = await ImageMetadataStripper.stripMetadataInPlaceOrThrow(
          file,
        );
        final output = img.decodePng(await result.readAsBytes())!;
        expect(output.width, 2);
        expect(output.height, 1);
        expect(output.getPixel(0, 0).b, 255);
        expect(output.getPixel(1, 0).r, 255);
        expect(output.exif.isEmpty, isTrue);
      },
    );

    test(
      'keeps interlaced PNG key pixels transparent in the file path',
      () async {
        final file = File('${directory.path}/image.png');
        await file.writeAsBytes(_interlacedRgbPng());
        final result = await ImageMetadataStripper.stripMetadataInPlaceOrThrow(
          file,
        );
        final output = img.decodePng(await result.readAsBytes())!;
        expect(output.getPixel(0, 0).r, 255);
        expect(output.getPixel(0, 0).a, 255);
        expect(output.getPixel(4, 0).r, 0);
        expect(output.getPixel(4, 0).a, 0);
      },
    );

    test(
      'sanitizes a valid file when the native plugin is unavailable',
      () async {
        final image = img.Image(width: 2, height: 3);
        image.exif.gpsIfd['GPSLatitudeRef'] = img.IfdValueAscii('N');
        final file = File('${directory.path}/image.jpg');
        await file.writeAsBytes(img.encodeJpg(image));
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (_) async {
              throw MissingPluginException();
            });

        final result = await ImageMetadataStripper.stripMetadataInPlaceOrThrow(
          file,
        );

        final bytes = await result.readAsBytes();
        expect(img.decodeJpg(bytes), isNotNull);
        expect(img.decodeJpgExif(bytes)?.gpsIfd['GPSLatitudeRef'], isNull);
      },
    );

    test(
      'uses content for mislabeled PNG files and preserves samples',
      () async {
        final file = File('${directory.path}/image.jpg');
        await file.writeAsBytes(_keyedGrayscalePng());
        var nativeCalls = 0;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (_) async {
              nativeCalls++;
              throw PlatformException(code: 'UNEXPECTED_NATIVE_PNG');
            });

        final result = await ImageMetadataStripper.stripMetadataInPlaceOrThrow(
          file,
        );

        expect(result.path, '${directory.path}/image.png');
        expect(file.existsSync(), isFalse);
        expect(nativeCalls, 0);
        final output = img.decodePng(await result.readAsBytes())!;
        expect(output.format, img.Format.uint16);
        expect(output.getPixel(0, 0).a, 0);
        expect(output.getPixel(1, 0).a, 0xffff);
      },
    );
  });
}
