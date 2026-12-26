// ABOUTME: Mocks the event channels the real pro_video_editor plugin listens on
// ABOUTME: as soon as a test's first ProVideoEditor.instance read builds it.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _streams = [
  EventChannel('pro_video_editor_progress'),
  EventChannel('pro_video_editor_logs'),
];

/// Answers the streams the real `pro_video_editor` plugin listens on when the
/// first read of `ProVideoEditor.instance` constructs it.
///
/// Call it in `setUp`, before that read. Unmocked, each listen fails with a
/// [MissingPluginException] that is charged to whichever test is running when
/// the reply arrives, so a test that uses `tester.runAsync` fails when it is
/// the first to build the plugin. Mobile CI never shows this: on Linux and
/// Windows the plugin does not listen.
///
/// Both handlers are cleared automatically when the current test ends.
void installMockProVideoEditorStreams() {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  for (final stream in _streams) {
    messenger.setMockStreamHandler(
      stream,
      MockStreamHandler.inline(onListen: (_, _) {}),
    );
  }

  addTearDown(() {
    for (final stream in _streams) {
      messenger.setMockStreamHandler(stream, null);
    }
  });
}
