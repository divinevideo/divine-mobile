// ABOUTME: Points the shared image_picker channel at a real file on disk.
// ABOUTME: The canonical handler answers with a path that was never written,
// ABOUTME: which flows validating the pick reject before any crop/upload runs.

import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'shared_channel_override.dart';

const MethodChannel imagePickerChannel = MethodChannel(
  'plugins.flutter.io/image_picker',
);

/// Minimal valid 1x1 transparent PNG for tests exercising decodable picks.
const List<int> validTestPngBytes = <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, // PNG signature
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, // IHDR length & type
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, // 1x1
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, // 8-bit RGBA + CRC
  0x89,
  0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41, 0x54, // IDAT length & type
  0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00, 0x05, // zlib stream
  0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, // CRC
  0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, // IEND length & type
  0xAE, 0x42, 0x60, 0x82, // CRC
];

/// Writes [bytes] to `picked.jpg` inside [directory] and makes the mocked
/// picker answer `pickImage` with its path.
///
/// Pass an empty list to reproduce the zero-byte pick iOS occasionally hands
/// back, or `deleteSync()` the returned file to reproduce a pick whose file is
/// already gone. The override auto-restores the canonical handler on teardown.
File stubPickedImageFile(Directory directory, List<int> bytes) {
  final file = File('${directory.path}/picked.jpg')..writeAsBytesSync(bytes);
  overrideSharedChannel(imagePickerChannel, (call) async {
    return call.method == 'pickImage' ? file.path : null;
  });
  return file;
}

/// Yields to the real Dart event loop until [isSettled] returns `true` so
/// native `dart:ui` image decoding completes outside FakeAsync.
Future<void> waitForDecodedImagePick(
  WidgetTester tester, {
  required bool Function() isSettled,
  Duration timeout = const Duration(seconds: 5),
}) async {
  final stopwatch = Stopwatch()..start();
  while (!isSettled()) {
    if (stopwatch.elapsed >= timeout) {
      fail(
        'Timed out after ${timeout.inMilliseconds}ms waiting for picked '
        'image validation to settle.',
      );
    }
    await tester.runAsync(() {
      final yielded = Completer<void>();
      Timer.run(yielded.complete);
      return yielded.future;
    });
    await tester.pumpAndSettle();
  }
}
