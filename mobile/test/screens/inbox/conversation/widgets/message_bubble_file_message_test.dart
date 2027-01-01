// ABOUTME: Tests for what a message bubble shows for an encrypted file
// ABOUTME: message (kind 15): a card for its type and the sender's caption.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/dm/conversation/conversation_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/screens/inbox/conversation/widgets/encrypted_video_card.dart';
import 'package:openvine/screens/inbox/conversation/widgets/file_message_card.dart';
import 'package:openvine/screens/inbox/conversation/widgets/message_bubble.dart';
import 'package:openvine/screens/inbox/conversation/widgets/voice_message_card.dart';
import 'package:openvine/screens/inbox/dm_display_text.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../../../helpers/stub_video_visibility.dart';
import '../../../../helpers/test_provider_overrides.dart';
import '../../../../helpers/test_pubkeys.dart';

class _MockVideosRepository extends Mock implements VideosRepository {}

const _caption = 'Sunset from the pier';
const _videoLink = 'https://divine.video/video/abc123';

DmFileMetadata _metadata(String fileType) => DmFileMetadata(
  fileType: fileType,
  encryptionAlgorithm: 'aes-gcm',
  decryptionKey: 'ab' * 32,
  decryptionNonce: 'cd' * 16,
  fileHash: 'ef' * 32,
);

/// The fill painted behind the bubble's own time label.
Color? _bubbleFill(WidgetTester tester) {
  Color? fill;
  tester.element(find.text('2:30 PM')).visitAncestorElements((ancestor) {
    final widget = ancestor.widget;
    if (widget is DecoratedBox && widget.decoration is BoxDecoration) {
      fill = (widget.decoration as BoxDecoration).color;
    }
    return fill == null;
  });
  return fill;
}

void main() {
  group(MessageBubble, () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    late int toggles;
    late int likes;

    setUp(() {
      toggles = 0;
      likes = 0;
    });

    /// The bubble of a file of [fileType], or of one with incomplete tags.
    Widget bubble(
      String? fileType, {
      String caption = '',
      bool isSent = false,
      DmDeliveryStatus deliveryStatus = DmDeliveryStatus.delivered,
      DmSharedVideoRef? quotedVideoRef,
      VideosRepository? videosRepository,
    }) => testMaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: MessageBubble(
            message: caption,
            timestamp: '2:30 PM',
            isSent: isSent,
            deliveryStatus: deliveryStatus,
            fileMetadata: fileType == null ? null : _metadata(fileType),
            isFileMessage: true,
            quotedVideoRef: quotedVideoRef,
            onDoubleTap: () => likes++,
            onToggleVoiceMessage: () => toggles++,
          ),
        ),
      ),
      additionalOverrides: [
        if (videosRepository != null)
          videosRepositoryProvider.overrideWithValue(videosRepository),
      ],
    );

    final captionText = find.textContaining(_caption, findRichText: true);

    group('renders', () {
      // The label a sender gives its audio varies: 0xchat calls AAC audio/mp3.
      for (final fileType in ['audio/mpeg', 'audio/mp3', 'audio/webm']) {
        testWidgets('a voice message card alone for an $fileType file', (
          tester,
        ) async {
          await tester.pumpWidget(bubble(fileType, caption: _caption));
          await tester.pump();

          expect(find.byType(VoiceMessageCard), findsOne);
          expect(find.byType(FileMessageCard), findsNothing);
          expect(captionText, findsNothing);
        });
      }

      testWidgets('a video card alone for a video file', (tester) async {
        await tester.pumpWidget(bubble('video/mp4', caption: _caption));
        await tester.pump();

        expect(find.byType(EncryptedVideoCard), findsOne);
        expect(find.byType(VoiceMessageCard), findsNothing);
        expect(find.byType(FileMessageCard), findsNothing);
        expect(captionText, findsNothing);
      });

      for (final fileType in ['audio/mpeg', 'video/mp4']) {
        testWidgets('no Show more for the long caption of an $fileType file, '
            'which its card leaves out', (tester) async {
          await tester.pumpWidget(
            bubble(fileType, caption: 'a' * (dmInitialDisplayCodeUnits + 1)),
          );
          await tester.pump();

          expect(find.text(l10n.profileShowMore), findsNothing);
        });
      }

      // A video card would swap the bubble's frame for the media one.
      testWidgets('a voice message whose caption links a Divine video as a '
          'voice message', (tester) async {
        await tester.pumpWidget(bubble('audio/mpeg', caption: _videoLink));
        await tester.pump();

        expect(find.byType(VoiceMessageCard), findsOne);
        expect(
          _bubbleFill(tester),
          equals(VineTheme.darkColors.surfaceContainer),
        );
      });

      for (final (name, fileType, title) in [
        ('an image', 'image/jpeg', l10n.inboxFileMessagePhoto),
        ('a document', 'application/pdf', l10n.inboxFileMessageFile),
        ('a file with incomplete tags', null, l10n.inboxFileMessageFile),
      ]) {
        testWidgets('what $name is, and that it cannot be opened yet', (
          tester,
        ) async {
          await tester.pumpWidget(bubble(fileType));
          await tester.pump();

          expect(find.text(title), findsOne);
          expect(find.text(l10n.inboxFileMessageUnopenable), findsOne);
        });

        testWidgets('the caption of $name below its card', (tester) async {
          await tester.pumpWidget(bubble(fileType, caption: _caption));
          await tester.pump();

          expect(captionText, findsOne);
          expect(
            tester.getTopLeft(captionText).dy,
            greaterThanOrEqualTo(
              tester.getBottomLeft(find.byType(FileMessageCard)).dy,
            ),
          );
        });
      }

      testWidgets('a caption that links a Divine video as text, not as a '
          'shared video', (tester) async {
        await tester.pumpWidget(bubble('image/jpeg', caption: _videoLink));
        await tester.pump();

        expect(find.byType(FileMessageCard), findsOne);
        expect(
          find.textContaining(_videoLink, findRichText: true),
          findsOne,
        );
      });

      testWidgets('the video a file replies to above its card', (
        tester,
      ) async {
        final videosRepository = _MockVideosRepository();
        stubVideoVisibility(videosRepository);
        when(
          () => videosRepository.fetchVideoWithStatsForRouteId(
            any(),
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
          ),
        ).thenAnswer((_) async => null);
        final author = testPubkeyFromSeed(1);

        await tester.pumpWidget(
          bubble(
            'image/jpeg',
            quotedVideoRef: DmSharedVideoRef(
              coordinateOrId: '34236:$author:vid',
              videoKind: DmSharedVideoKind.addressableShortVideo,
              authorPubkey: author,
            ),
            videosRepository: videosRepository,
          ),
        );
        await tester.pumpAndSettle();

        final quote = find.text(l10n.notificationsVideoUnavailable);
        expect(quote, findsOne);
        expect(find.byType(FileMessageCard), findsOne);
        expect(
          tester.getBottomLeft(quote).dy,
          lessThan(tester.getTopLeft(find.byType(FileMessageCard)).dy),
        );
      });
    });

    group('semantics', () {
      testWidgets('reads a photo and its caption out, and offers no link or '
          'button', (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(bubble('image/jpeg', caption: _caption));
        await tester.pump();

        final node = tester.getSemantics(
          find.bySemanticsLabel(RegExp(l10n.inboxFileMessagePhoto)),
        );
        expect(node.label, contains(l10n.inboxFileMessageUnopenable));
        expect(node.label, contains(_caption));
        expect(node, isSemantics(isLink: false, isButton: false));
        handle.dispose();
      });
    });

    group('interactions', () {
      testWidgets('tapping play on a voice message plays it at once, with '
          'no wait for a second tap', (tester) async {
        await tester.pumpWidget(bubble('audio/mpeg'));
        await tester.pump();

        await tester.tap(find.bySemanticsLabel(l10n.inboxVoiceMessagePlay));

        expect(toggles, equals(1));
        expect(likes, equals(0));
      });

      testWidgets('a voice message whose own send failed is not played from '
          'its card', (tester) async {
        await tester.pumpWidget(
          bubble(
            'audio/mpeg',
            isSent: true,
            deliveryStatus: DmDeliveryStatus.failed,
          ),
        );
        await tester.pump();

        await tester.tap(
          find.bySemanticsLabel(l10n.inboxVoiceMessagePlay),
          warnIfMissed: false,
        );
        await tester.pump(kDoubleTapTimeout);

        expect(toggles, equals(0));
      });

      testWidgets('double-tapping a photo likes it', (tester) async {
        await tester.pumpWidget(bubble('image/jpeg'));
        await tester.pump();

        final photo = find.text(l10n.inboxFileMessagePhoto);
        await tester.tap(photo);
        await tester.pump(kDoubleTapMinTime);
        await tester.tap(photo);
        await tester.pump(kDoubleTapTimeout);

        expect(likes, equals(1));
      });

      testWidgets('Show more reveals the rest of a long caption', (
        tester,
      ) async {
        await tester.pumpWidget(
          bubble(
            'image/jpeg',
            caption: '${'a ' * (dmInitialDisplayCodeUnits ~/ 2)}the end',
          ),
        );
        await tester.pump();
        final end = find.textContaining('the end', findRichText: true);
        expect(end, findsNothing);

        final showMore = find.text(l10n.profileShowMore);
        await tester.ensureVisible(showMore);
        await tester.pump();
        await tester.tap(showMore);
        await tester.pump();

        expect(end, findsOne);
      });
    });
  });
}
