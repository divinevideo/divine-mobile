import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:unified_logger/unified_logger.dart';

/// Strips EXIF metadata (GPS, device info, timestamps) from images.
///
/// Path-based APIs are native-only — `dart:io` `File` cannot be constructed
/// from an `image_picker` blob URL on web. Web callers must use
/// [stripMetadataBytes], which runs in pure Dart over raw bytes.
class ImageMetadataStripper {
  static const _channel = MethodChannel('image_metadata_stripper');

  /// Strips all EXIF metadata from the image at [inputPath] and writes
  /// the cleaned image to [outputPath]. Native-only — use
  /// [stripMetadataBytes] on web.
  ///
  /// Throws [PlatformException] if the native call fails.
  static Future<void> stripMetadata({
    required String inputPath,
    required String outputPath,
  }) async {
    await _channel.invokeMethod<void>('stripImageMetadata', {
      'inputPath': inputPath,
      'outputPath': outputPath,
    });
  }

  /// Convenience: strips metadata in-place by writing to a temp file
  /// and replacing the original.
  ///
  /// Non-PNG images are re-encoded as JPEG by the native strippers, so
  /// this method also renames the file to `.jpg` when the original
  /// extension is not `.png` to keep the extension consistent with the
  /// actual content.
  ///
  /// Returns the resulting [File] (path may differ from input).
  /// On failure, logs the error and returns the unmodified [imageFile]
  /// so the upload can proceed with metadata intact rather than crashing.
  /// Callers that must not send the original on failure must use
  /// [stripMetadataInPlaceOrThrow] instead.
  static Future<File> stripMetadataInPlace(File imageFile) async {
    try {
      return await stripMetadataInPlaceOrThrow(imageFile);
    } on Exception catch (e, stackTrace) {
      Log.error(
        'Failed to strip image metadata',
        name: 'ImageMetadataStripper',
        category: LogCategory.storage,
        error: e,
        stackTrace: stackTrace,
      );
      return imageFile;
    }
  }

  /// Fail-closed variant of [stripMetadataInPlace].
  ///
  /// Throws instead of returning the original when stripping fails, so a
  /// privacy-sensitive caller can drop the attachment rather than send bytes
  /// whose metadata it could not confirm was removed. Never returns the
  /// original once stripping has failed.
  ///
  /// PNG uses the bytes sanitizer to preserve samples regardless of filename.
  /// Other files use native processing where available, falling back to the
  /// same fail-closed bytes sanitizer when no platform plugin is registered.
  static Future<File> stripMetadataInPlaceOrThrow(File imageFile) async {
    final tempPath = '${imageFile.path}.stripped';
    try {
      final tempFile = File(tempPath);
      final input = await imageFile.readAsBytes();
      ({Uint8List bytes, String filename})? processed;
      if (input.length >= 8 && img.PngDecoder().isValidFile(input)) {
        processed = await stripMetadataBytesInBackground(
          bytes: input,
          filename: imageFile.path,
        );
      } else {
        try {
          await stripMetadata(inputPath: imageFile.path, outputPath: tempPath);
        } on MissingPluginException {
          processed = await stripMetadataBytesInBackground(
            bytes: input,
            filename: imageFile.path,
          );
        }
      }
      if (processed != null) {
        await tempFile.writeAsBytes(processed.bytes, flush: true);
      }
      if (!tempFile.existsSync() || tempFile.lengthSync() == 0) {
        throw FileSystemException(
          'Metadata stripper produced no output for ${imageFile.path}',
        );
      }

      // Native output uses PNG for a .png input path, JPEG otherwise.
      // The bytes path instead names the encoding detected from its content.
      final isPng = imageFile.path.toLowerCase().endsWith('.png');
      final targetPath =
          processed?.filename ??
          (isPng ? imageFile.path : '${withoutExtension(imageFile.path)}.jpg');
      final targetFile = await tempFile.rename(targetPath);

      // Remove the original if it had a different path.
      if (targetFile.path != imageFile.path && imageFile.existsSync()) {
        await imageFile.delete();
      }

      return targetFile;
    } on Exception {
      await _deleteTempFile(tempPath);
      rethrow;
    }
  }

  static Future<void> _deleteTempFile(String tempPath) async {
    try {
      final tempFile = File(tempPath);
      if (tempFile.existsSync()) await tempFile.delete();
    } on Exception catch (_) {
      // Best-effort cleanup of a partially written temp file.
    }
  }

  /// Processes bytes off the UI isolate on native platforms.
  ///
  /// Uses Flutter's [compute]; on web it runs on the main isolate, following
  /// Flutter's compute contract.
  ///
  /// Throws [FormatException] on processing failure.
  static Future<({Uint8List bytes, String filename})>
  stripMetadataBytesInBackground({
    required Uint8List bytes,
    required String filename,
  }) => compute(
    _stripBytesWorker,
    (bytes: bytes, filename: filename),
    debugLabel: 'image_metadata_stripping',
  );

  static ({Uint8List bytes, String filename}) _stripBytesWorker(
    ({Uint8List bytes, String filename}) input,
  ) => stripMetadataBytes(bytes: input.bytes, filename: input.filename);

  /// Strips EXIF metadata from raw image bytes using pure Dart.
  ///
  /// Designed for the web upload path where `dart:io` `File` cannot be used
  /// against an `image_picker` blob URL. Native callers that already hold a
  /// real filesystem path should prefer [stripMetadataInPlaceOrThrow] so the
  /// hardware-accelerated platform stripper runs.
  ///
  /// Detects the format from the bytes, not the filename. Copies only oriented
  /// pixels into a new image so EXIF, text and other source metadata cannot be
  /// carried through by the encoder. PNG stays lossless and keeps transparency;
  /// other supported formats are re-encoded as JPEG at quality 95. Only the
  /// first frame is retained, as with the native strippers.
  ///
  /// The returned `filename` mirrors [stripMetadataInPlace]'s rename rule:
  /// PNG uses `.png`; everything re-encoded as JPEG uses `.jpg` or `.jpeg`.
  /// Throws [FormatException] when processing fails. Never returns the original
  /// bytes as a fallback: callers must not upload an unprocessed image.
  static ({Uint8List bytes, String filename}) stripMetadataBytes({
    required Uint8List bytes,
    required String filename,
  }) {
    try {
      final decoder = img.findDecoderForData(bytes);
      final pngExif = decoder is img.PngDecoder ? _readPngExif(bytes) : null;
      final decoded = decoder?.decode(bytes, frame: 0);
      if (decoded == null || !decoded.isValid) {
        throw const FormatException('Unsupported or invalid image');
      }

      final isPng = decoder is img.PngDecoder;
      if (decoder is img.PngDecoder) {
        if (pngExif != null) decoded.exif = pngExif;
        _restorePngTransparency(decoded, decoder.info);
      }
      // Normalize channels to RGBA before rotating so two-channel
      // grayscale-alpha pixels preserve their alpha channel under rotation.
      final orientation = decoded.exif.imageIfd.orientation;
      final rgba = decoded.convert(
        format: isPng && decoded.format == img.Format.uint16
            ? img.Format.uint16
            : img.Format.uint8,
        numChannels: 4,
      );
      if (orientation != null) rgba.exif.imageIfd.orientation = orientation;
      // image's combined flip skips an odd middle row. Its copy rotation
      // visits every pixel, including a single-row image.
      final oriented = switch (orientation) {
        null || 1 => rgba,
        3 => img.copyRotate(rgba, angle: 180),
        _ => img.bakeOrientation(rgba),
      };
      final pixels = oriented.getBytes(order: img.ChannelOrder.rgba);
      // Image.from/clone retain metadata; construct from pixel bytes instead.
      final clean = img.Image.fromBytes(
        width: oriented.width,
        height: oriented.height,
        bytes: pixels.buffer,
        bytesOffset: pixels.offsetInBytes,
        format: oriented.format,
        numChannels: 4,
        order: img.ChannelOrder.rgba,
      );
      final lower = filename.toLowerCase();
      final extensionMatches = isPng
          ? lower.endsWith('.png')
          : lower.endsWith('.jpg') || lower.endsWith('.jpeg');
      return (
        bytes: isPng ? img.encodePng(clean) : img.encodeJpg(clean, quality: 95),
        filename: extensionMatches
            ? filename
            : '${withoutExtension(filename)}.${isPng ? 'png' : 'jpg'}',
      );
    } on Object {
      // Some codec probes throw Errors rather than returning null for malformed
      // input. Translate those too, but never recover by returning the source.
      throw const FormatException('Image metadata removal failed');
    }
  }

  // image 4.7.2 ignores PNG eXIf and misreads the high byte of a 16-bit
  // grayscale tRNS key. Recover these before discarding source metadata.
  static img.ExifData? _readPngExif(Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    // Skip the PNG signature.
    var offset = 8;
    img.ExifData? exif;
    while (offset + 12 <= bytes.length) {
      final length = data.getUint32(offset);
      final end = offset + 8 + length;
      if (end + 4 > bytes.length) {
        throw const FormatException('Incomplete PNG chunk');
      }
      final type = data.getUint32(offset + 4);
      if (type == 0x65584966) {
        // eXIf
        if (exif != null) {
          throw const FormatException('Multiple PNG EXIF chunks');
        }
        if (getCrc32(Uint8List.sublistView(bytes, offset + 4, end)) !=
            data.getUint32(end)) {
          throw const FormatException('Invalid PNG EXIF checksum');
        }
        final payload = Uint8List.sublistView(bytes, offset + 8, end);
        final orientation = _pngOrientation(payload);
        exif = img.ExifData();
        if (orientation != null) exif.imageIfd.orientation = orientation;
      }
      offset = end + 4;
      // IEND.
      if (type == 0x49454e44) break;
    }
    return exif;
  }

  // Read only the fixed-size IFD0 orientation entry. Discard other metadata
  // without following untrusted sub-IFD or next-directory pointers.
  static int? _pngOrientation(Uint8List payload) {
    if (payload.length < 8) {
      throw const FormatException('Invalid PNG EXIF data');
    }
    final data = ByteData.sublistView(payload);
    final order = data.getUint16(0);
    final endian = order == 0x4949 ? Endian.little : Endian.big;
    if ((order != 0x4949 && order != 0x4d4d) ||
        data.getUint16(2, endian) != 42) {
      throw const FormatException('Invalid PNG EXIF data');
    }
    final directory = data.getUint32(4, endian);
    if (directory == 0) return null;
    if (directory < 8 || directory + 2 > payload.length) {
      throw const FormatException('Invalid PNG EXIF directory');
    }
    final count = data.getUint16(directory, endian);
    if (directory + 2 + count * 12 + 4 > payload.length) {
      throw const FormatException('Incomplete PNG EXIF directory');
    }
    int? orientation;
    for (var index = 0; index < count; index++) {
      final entry = directory + 2 + index * 12;
      if (data.getUint16(entry, endian) != 0x0112) continue;
      if (orientation != null ||
          data.getUint16(entry + 2, endian) != 3 ||
          data.getUint32(entry + 4, endian) != 1) {
        throw const FormatException('Invalid PNG orientation entry');
      }
      orientation = data.getUint16(entry + 8, endian);
      if (orientation < 1 || orientation > 8) {
        throw const FormatException('Invalid PNG orientation');
      }
    }
    return orientation;
  }

  static void _restorePngTransparency(img.Image decoded, img.PngInfo info) {
    final transparency = info.transparency;
    if (info.colorType == img.PngColorType.grayscale &&
        info.bits == 16 &&
        transparency != null) {
      if (transparency.length != 2) {
        throw const FormatException('Invalid PNG transparency key');
      }
      final key = (transparency[0] << 8) | transparency[1];
      for (final pixel in decoded) {
        pixel.a = pixel.r.toInt() == key ? 0 : pixel.maxChannelValue;
      }
    } else if (info.colorType == img.PngColorType.rgb && transparency != null) {
      if (transparency.length != 6) {
        throw const FormatException('Invalid PNG RGB transparency key');
      }
      final red = (transparency[0] << 8) | transparency[1];
      final green = (transparency[2] << 8) | transparency[3];
      final blue = (transparency[4] << 8) | transparency[5];
      for (final pixel in decoded) {
        pixel.a =
            pixel.r.toInt() == red &&
                pixel.g.toInt() == green &&
                pixel.b.toInt() == blue
            ? 0
            : pixel.maxChannelValue;
      }
    }
  }

  /// Returns [path] without its file extension (including the dot).
  @visibleForTesting
  static String withoutExtension(String path) {
    final dotIndex = path.lastIndexOf('.');
    final filenameStart = path.lastIndexOf(RegExp(r'[/\\]')) + 1;
    if (dotIndex <= filenameStart) return path;
    return path.substring(0, dotIndex);
  }
}
