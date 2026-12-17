// ABOUTME: Picks images for a sandboxed app's file input and strips their
// ABOUTME: metadata first, shared by the Android chooser and the Apple panel.

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_metadata_stripper/image_metadata_stripper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:unified_logger/unified_logger.dart';

/// Removes metadata from a picked image, returning the cleaned file.
typedef SandboxImageMetadataStripper = Future<File> Function(File imageFile);

/// Picks images for a sandboxed app and strips their metadata, so the app
/// never receives GPS or device EXIF (#6260, #9074).
///
/// Picks one image from the camera when [fromCamera] is set, several from the
/// library when [multiple] is set, and one from the library otherwise. Returns
/// the paths of the stripped copies, or an empty list when the user cancels,
/// picking fails, or any image cannot be stripped: an image whose metadata
/// could not be removed never reaches the app.
Future<List<String>> pickStrippedSandboxImages(
  ImagePicker picker, {
  required bool multiple,
  required bool fromCamera,
  SandboxImageMetadataStripper? metadataStripper,
}) async {
  final stripMetadata =
      metadataStripper ?? ImageMetadataStripper.stripMetadataInPlaceOrThrow;

  try {
    final List<XFile> picked;
    if (multiple && !fromCamera) {
      picked = await picker.pickMultiImage(requestFullMetadata: false);
    } else {
      final file = await picker.pickImage(
        source: fromCamera ? ImageSource.camera : ImageSource.gallery,
        requestFullMetadata: false,
      );
      picked = [?file];
    }

    if (picked.isEmpty) {
      return const <String>[];
    }

    // Strip a copy: on macOS the picker hands back the user's own file, and
    // stripping it in place would rewrite their photo.
    final uploadDirectory = await Directory.systemTemp.createTemp(
      'sandbox_upload_',
    );
    final strippedPaths = <String>[];
    for (final (index, file) in picked.indexed) {
      final copyDirectory = await Directory(
        '${uploadDirectory.path}/$index',
      ).create();
      final copy = await File(
        file.path,
      ).copy('${copyDirectory.path}/${file.name}');
      final stripped = await stripMetadata(copy);
      strippedPaths.add(stripped.path);
    }
    return strippedPaths;
  } catch (error, stackTrace) {
    // Expected, user-driven paths land here too (e.g. denying the camera
    // permission throws PlatformException), so log at warning, not error.
    Log.log(
      'Sandbox WebView file selection failed: $error',
      name: 'SandboxImageSelection',
      category: LogCategory.ui,
      level: LogLevel.warning,
      error: error,
      stackTrace: stackTrace,
    );
    return const <String>[];
  }
}

/// What WebKit's open panel asks for when a sandboxed page activates a file
/// input (iOS 18.4+ and macOS).
///
/// `WKOpenPanelParameters` carries no accept types and no `capture` flag, so
/// these two flags are all the app learns about the input.
@immutable
class SandboxOpenPanelRequest {
  /// Creates a request.
  const SandboxOpenPanelRequest({
    required this.allowsMultipleSelection,
    required this.allowsDirectories,
  });

  /// Reads a request from the native `openPanel` call's arguments. A missing
  /// or malformed flag reads as `false`.
  factory SandboxOpenPanelRequest.fromArguments(Object? arguments) {
    final map = arguments is Map ? arguments : const <Object?, Object?>{};
    return SandboxOpenPanelRequest(
      allowsMultipleSelection: map['allowsMultipleSelection'] == true,
      allowsDirectories: map['allowsDirectories'] == true,
    );
  }

  /// Whether the input takes more than one file.
  final bool allowsMultipleSelection;

  /// Whether the input asks for a directory (`webkitdirectory`).
  final bool allowsDirectories;
}

/// Answers WebKit's open panel for a sandboxed app with stripped library
/// images, matching the Android chooser's rule (#9074).
///
/// A directory input is refused. Every other input gets the photo library,
/// because the panel cannot say whether the page wanted an image or a camera.
/// Returns file paths for the native side to hand back to WebKit.
Future<List<String>> sandboxAppleFileSelector(
  SandboxOpenPanelRequest request,
  ImagePicker picker, {
  SandboxImageMetadataStripper? metadataStripper,
}) async {
  if (request.allowsDirectories) {
    return const <String>[];
  }
  return pickStrippedSandboxImages(
    picker,
    multiple: request.allowsMultipleSelection,
    fromCamera: false,
    metadataStripper: metadataStripper,
  );
}
