import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:unified_logger/unified_logger.dart';

/// Strips EXIF metadata (GPS, device info, timestamps) from images.
///
/// Path-based APIs ([stripMetadata], [stripMetadataInPlace]) use platform
/// channels and are native-only — `dart:io` `File` cannot be constructed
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
  static Future<File> stripMetadataInPlaceOrThrow(File imageFile) async {
    final tempPath = '${imageFile.path}.stripped';
    try {
      await stripMetadata(inputPath: imageFile.path, outputPath: tempPath);
      final tempFile = File(tempPath);
      if (!tempFile.existsSync() || tempFile.lengthSync() == 0) {
        throw FileSystemException(
          'Metadata stripper produced no output for ${imageFile.path}',
        );
      }

      // The native strippers output JPEG for every format except PNG.
      // Rename the file so the extension matches the actual content.
      final isPng = imageFile.path.toLowerCase().endsWith('.png');
      final targetFile = isPng
          ? await tempFile.rename(imageFile.path)
          : await tempFile.rename('${withoutExtension(imageFile.path)}.jpg');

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
      final decoded = decoder?.decode(bytes, frame: 0);
      if (decoded == null || !decoded.isValid) {
        throw const FormatException('Unsupported or invalid image');
      }

      final isPng = decoder is img.PngDecoder;
      final oriented = img
          .bakeOrientation(decoded)
          .convert(
            format: isPng && decoded.format == img.Format.uint16
                ? img.Format.uint16
                : img.Format.uint8,
            numChannels: 4,
          );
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

  /// Returns [path] without its file extension (including the dot).
  @visibleForTesting
  static String withoutExtension(String path) {
    final dotIndex = path.lastIndexOf('.');
    if (dotIndex < 0) return path;
    return path.substring(0, dotIndex);
  }
}
