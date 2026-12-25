// ABOUTME: Picks images for a sandboxed app's file input and strips their
// ABOUTME: metadata first, shared by the Android chooser and the Apple panel.

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_metadata_stripper/image_metadata_stripper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:unified_logger/unified_logger.dart';

/// Removes metadata from a picked image, returning the cleaned file.
typedef SandboxImageMetadataStripper = Future<File> Function(File imageFile);

/// Picks and strips images for one sandbox, keeping the resulting files
/// available until the sandbox closes.
class SandboxImageSelection {
  /// Uses the picker and optionally overrides stripping and cache lookup.
  SandboxImageSelection(
    this._picker, {
    SandboxImageMetadataStripper? metadataStripper,
    Future<Directory?> Function()? pickerCacheDirectory,
  }) : _stripMetadata =
           metadataStripper ??
           ImageMetadataStripper.stripMetadataInPlaceOrThrow,
       _pickerCacheDirectory = pickerCacheDirectory ?? _mobilePickerCache;

  final ImagePicker _picker;
  final SandboxImageMetadataStripper _stripMetadata;
  final Future<Directory?> Function() _pickerCacheDirectory;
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

      if (picked.isEmpty) return const <String>[];

      final Directory uploadDirectory;
      final strippedPaths = <String>[];
      try {
        if (_closed) return const <String>[];

        // On macOS the picker returns the user's own file, so strip a copy.
        uploadDirectory = await Directory.systemTemp.createTemp(
          'sandbox_upload_',
        );
        workingDirectory = uploadDirectory;
        for (final (index, file) in picked.indexed) {
          final copyDirectory = await Directory(
            '${uploadDirectory.path}/$index',
          ).create();
          // The page reads the file's name too. A picked name can be the
          // user's own filename on macOS or a camera name with the capture
          // time on Android, so hand over a generic one.
          final extension = path.extension(file.name).toLowerCase();
          final copy = await File(
            file.path,
          ).copy('${copyDirectory.path}/image-${index + 1}$extension');
          final stripped = await _stripMetadata(copy);
          strippedPaths.add(stripped.path);
        }
      } finally {
        await _deletePickerCopies(picked);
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
        error: _pickerErrorDetails(error),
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

  static Future<Directory?> _mobilePickerCache() async {
    // image_picker writes selected photos to app-owned temporary storage on
    // Android and iOS. On macOS the path is the user's own file.
    if (Platform.isAndroid) return getTemporaryDirectory();
    if (Platform.isIOS) return Directory.systemTemp;
    return null;
  }

  // Picker and file errors may contain the original path or filename.
  static String _pickerErrorDetails(Object error) => switch (error) {
    FileSystemException(:final osError?) =>
      '${error.runtimeType} (OS error ${osError.errorCode})',
    PlatformException(:final code) => 'PlatformException ($code)',
    _ => error.runtimeType.toString(),
  };

  Future<void> _deletePickerCopies(List<XFile> picked) async {
    try {
      final cache = await _pickerCacheDirectory();
      if (cache == null) return;
      final cachePath = await cache.resolveSymbolicLinks();
      await Future.wait(
        picked.map((file) async {
          final copy = File(file.path);
          try {
            final resolved = await copy.resolveSymbolicLinks();
            if (path.isWithin(cachePath, resolved)) await copy.delete();
          } on PathNotFoundException {
            // The OS may already have evicted the picker copy.
          }
        }),
      );
    } on Object catch (error, stackTrace) {
      Log.warning(
        'Could not remove mobile picker copies',
        name: 'SandboxImageSelection',
        category: LogCategory.storage,
        error: _pickerErrorDetails(error),
        stackTrace: stackTrace,
      );
    }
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
/// A directory input is refused. Other inputs open the iOS photo library or
/// the macOS image file picker because the panel cannot report accept types or
/// camera capture.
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
