// ABOUTME: Picks images for a sandboxed app's file input and strips their
// ABOUTME: metadata first, shared by the Android chooser and the Apple panel.

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_metadata_stripper/image_metadata_stripper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:unified_logger/unified_logger.dart';

/// Removes metadata from a picked image, returning the cleaned file.
typedef SandboxImageMetadataStripper = Future<File> Function(File imageFile);

/// Picks and strips images for one sandbox, keeping the resulting files
/// available until the sandbox closes.
class SandboxImageSelection {
  /// Uses [picker] to select photos and optionally overrides the stripper.
  SandboxImageSelection(
    this._picker, {
    SandboxImageMetadataStripper? metadataStripper,
  }) : _stripMetadata =
           metadataStripper ??
           ImageMetadataStripper.stripMetadataInPlaceOrThrow;

  final ImagePicker _picker;
  final SandboxImageMetadataStripper _stripMetadata;
  final _readyUploads = <Directory>[];
  bool _closed = false;

  /// Picks one image from the camera when [fromCamera] is set, several from
  /// the library when [multiple] is set, and one from the library otherwise.
  /// Returns no files if picking or stripping any image fails.
  Future<List<String>> pick({
    required bool multiple,
    required bool fromCamera,
  }) async {
    if (_closed) return const <String>[];

    Directory? workingDirectory;
    try {
      final List<XFile> picked;
      if (multiple && !fromCamera) {
        picked = await _picker.pickMultiImage(requestFullMetadata: false);
      } else {
        final file = await _picker.pickImage(
          source: fromCamera ? ImageSource.camera : ImageSource.gallery,
          requestFullMetadata: false,
        );
        picked = [?file];
      }

      if (_closed || picked.isEmpty) return const <String>[];

      // On macOS the picker returns the user's own file, so strip a copy.
      final uploadDirectory = await Directory.systemTemp.createTemp(
        'sandbox_upload_',
      );
      workingDirectory = uploadDirectory;
      final strippedPaths = <String>[];
      for (final (index, file) in picked.indexed) {
        final copyDirectory = await Directory(
          '${uploadDirectory.path}/$index',
        ).create();
        final copy = await File(
          file.path,
        ).copy('${copyDirectory.path}/${file.name}');
        final stripped = await _stripMetadata(copy);
        strippedPaths.add(stripped.path);
      }
      if (_closed) return const <String>[];

      _readyUploads.add(uploadDirectory);
      workingDirectory = null;
      return strippedPaths;
    } catch (error, stackTrace) {
      // Denied camera permission is an expected picker failure.
      Log.warning(
        'Sandbox WebView file selection failed',
        name: 'SandboxImageSelection',
        category: LogCategory.ui,
        error: error,
        stackTrace: stackTrace,
      );
      return const <String>[];
    } finally {
      if (workingDirectory != null) await _deleteUpload(workingDirectory);
    }
  }

  /// Removes completed uploads and cancels delivery of pending selections.
  Future<void> close() async {
    _closed = true;
    final uploads = _readyUploads.toList();
    _readyUploads.clear();
    await Future.wait(uploads.map(_deleteUpload));
  }

  Future<void> _deleteUpload(Directory directory) async {
    try {
      await directory.delete(recursive: true);
    } on PathNotFoundException {
      // The OS may already have removed the temporary directory.
    } on FileSystemException catch (error, stackTrace) {
      Log.warning(
        'Could not remove sandbox upload copies',
        name: 'SandboxImageSelection',
        category: LogCategory.storage,
        error: error,
        stackTrace: stackTrace,
      );
    }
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
  SandboxImageSelection selection,
) async {
  if (request.allowsDirectories) {
    return const <String>[];
  }
  return selection.pick(
    multiple: request.allowsMultipleSelection,
    fromCamera: false,
  );
}
