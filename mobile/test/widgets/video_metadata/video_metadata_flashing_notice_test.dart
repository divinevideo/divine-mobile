// ABOUTME: Widget tests for VideoMetadataFlashingNotice: Post details says
// ABOUTME: when the flash check added a flashing lights warning.

import 'dart:io';

import 'package:divine_ui/divine_ui.dart';
import 'package:flash_detector/flash_detector.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' as model;
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/clip_flash_check.dart';
import 'package:openvine/models/video_editor/video_editor_provider_state.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_flashing_notice.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show EditorVideo;

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(VideoMetadataFlashingNotice, () {
    DivineVideoClip render(ClipFlashCheck? check) => DivineVideoClip(
      id: 'render',
      video: EditorVideo.file(File('/tmp/render.mp4')),
      duration: const Duration(seconds: 6),
      recordedAt: DateTime(2026),
      targetAspectRatio: model.AspectRatio.vertical,
      originalAspectRatio: 9 / 16,
      flashCheck: check,
    );

    Widget buildWidget(DivineVideoClip? finalRenderedClip) {
      return ProviderScope(
        overrides: [
          videoEditorProvider.overrideWith(
            () => _MockVideoEditorNotifier(
              VideoEditorProviderState(finalRenderedClip: finalRenderedClip),
            ),
          ),
        ],
        child: const MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: VideoMetadataFlashingNotice()),
        ),
      );
    }

    group('renders', () {
      testWidgets('the notice when the check found the render flashing', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(render(const ClipFlashCheck(kind: FlashKind.red))),
        );

        expect(
          find.text(l10n.videoMetadataFlashingNoticeTitle),
          findsOneWidget,
        );
        expect(
          find.text(l10n.videoMetadataFlashingNoticeMessage),
          findsOneWidget,
        );
        final card = tester.widget<DivineInfoCard>(find.byType(DivineInfoCard));
        expect(card.tone, DivineInfoCardTone.warning);
      });

      testWidgets('nothing for a render within the limits', (tester) async {
        await tester.pumpWidget(buildWidget(render(const ClipFlashCheck())));

        expect(find.byType(DivineInfoCard), findsNothing);
        expect(
          tester.getSize(find.byType(VideoMetadataFlashingNotice)),
          Size.zero,
          reason: 'a hidden notice must not push the form down',
        );
      });

      testWidgets('nothing while the render is not measured yet', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget(render(null)));

        expect(find.byType(DivineInfoCard), findsNothing);
      });
    });

    group('accessibility', () {
      testWidgets('announces itself when it appears', (tester) async {
        final announcements = <String>[];
        tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<Object?>(
              SystemChannels.accessibility,
              (Object? message) async {
                if (message is Map && message['type'] == 'announce') {
                  final data = message['data'] as Map?;
                  announcements.add(data?['message'] as String);
                }
                return null;
              },
            );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger
              .setMockDecodedMessageHandler<Object?>(
                SystemChannels.accessibility,
                null,
              ),
        );

        await tester.pumpWidget(
          buildWidget(render(const ClipFlashCheck(kind: FlashKind.general))),
        );
        await tester.pump();

        final title = l10n.videoMetadataFlashingNoticeTitle;
        final message = l10n.videoMetadataFlashingNoticeMessage;
        expect(announcements, ['$title. $message']);
      });
    });
  });
}

class _MockVideoEditorNotifier extends VideoEditorNotifier {
  _MockVideoEditorNotifier(this._state);

  final VideoEditorProviderState _state;

  @override
  VideoEditorProviderState build() => _state;
}
