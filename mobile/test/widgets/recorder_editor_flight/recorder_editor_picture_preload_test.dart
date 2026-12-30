import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/clip_manager_state.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/recorder_start_frame_provider.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_editor_opening.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_editor_picture_preload.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

final Uint8List _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
  '60e6kgAAAABJRU5ErkJggg==',
);

class _Clips extends ClipManagerNotifier {
  @override
  ClipManagerState build() => ClipManagerState(
    clips: [
      DivineVideoClip(
        id: 'first',
        video: EditorVideo.file('/first.mp4'),
        duration: const Duration(seconds: 2),
        recordedAt: DateTime(2026),
        targetAspectRatio: .vertical,
        originalAspectRatio: 9 / 16,
      ),
    ],
  );
}

void main() {
  group(RecorderEditorPicturePreload, () {
    testWidgets('keeps the picture decoded through a cleared cache, until '
        'another screen covers the recorder', (tester) async {
      addTearDown(() {
        imageCache
          ..clear()
          ..clearLiveImages();
      });
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clipManagerProvider.overrideWith(_Clips.new),
            recorderStartFrameProvider.overrideWithValue(
              RecorderStartFrame(extract: (_) async => _png),
            ),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: RecorderEditorPicturePreload(),
          ),
        ),
      );
      await tester.pump();
      final recorder = tester.element(
        find.byType(RecorderEditorPicturePreload),
      );
      late Object key;
      unawaited(
        RecorderEditorOpening.sized(
          MemoryImage(_png),
          recorder,
        ).obtainKey(ImageConfiguration.empty).then((value) => key = value),
      );
      await tester.runAsync(
        () => precacheImage(
          RecorderEditorOpening.sized(MemoryImage(_png), recorder),
          recorder,
        ),
      );
      await tester.pump();

      // As the editor does when it closes.
      imageCache.clear();
      expect(imageCache.statusForKey(key).live, isTrue);

      Navigator.of(recorder).push(
        MaterialPageRoute<void>(builder: (_) => const SizedBox.shrink()),
      );
      await tester.pumpAndSettle();
      expect(imageCache.statusForKey(key).live, isFalse);
    });
  });
}
