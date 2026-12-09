// ABOUTME: Tests for what a message bubble shows for an encrypted file
// ABOUTME: message (kind 15): a card for its type, never the ciphertext URL.

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/dm/conversation/conversation_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/inbox/conversation/widgets/encrypted_video_card.dart';
import 'package:openvine/screens/inbox/conversation/widgets/message_bubble.dart';
import 'package:openvine/screens/inbox/conversation/widgets/voice_message_card.dart';

import '../../../../helpers/test_provider_overrides.dart';

/// Nothing answers on a reserved `.invalid` host, so no test can fetch it.
const _fileHost = 'blossom.invalid';
const _fileUrl =
    'https://$_fileHost/'
    '9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08.m4a';

DmFileMetadata _metadata(String fileType) => DmFileMetadata(
  fileType: fileType,
  encryptionAlgorithm: 'aes-gcm',
  decryptionKey: 'ab' * 32,
  decryptionNonce: 'cd' * 16,
  fileHash: 'ef' * 32,
);

void main() {
  group(MessageBubble, () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    late int toggles;
    late int likes;

    setUp(() {
      toggles = 0;
      likes = 0;
    });

    /// A kind-15 bubble: its body on the wire is the ciphertext URL.
    Widget bubble(
      String fileType, {
      bool isSent = false,
      DmDeliveryStatus deliveryStatus = DmDeliveryStatus.delivered,
    }) => testMaterialApp(
      mockVideoEventService: VisibleTestVideoEventService(),
      home: Scaffold(
        body: MessageBubble(
          message: _fileUrl,
          timestamp: '2:30 PM',
          isSent: isSent,
          deliveryStatus: deliveryStatus,
          fileMetadata: _metadata(fileType),
          onDoubleTap: () => likes++,
          onToggleVoiceMessage: () => toggles++,
        ),
      ),
    );

    final url = find.textContaining(_fileHost, findRichText: true);

    group('renders', () {
      // The label a sender gives its audio varies: 0xchat calls AAC audio/mp3.
      for (final fileType in ['audio/mpeg', 'audio/mp3', 'audio/webm']) {
        testWidgets('a voice message card, and no ciphertext URL, for an '
            '$fileType file', (tester) async {
          await tester.pumpWidget(bubble(fileType));
          await tester.pump();

          expect(find.byType(VoiceMessageCard), findsOne);
          expect(url, findsNothing);
        });
      }

      testWidgets('a video card, not a voice message card, for a video '
          'file', (tester) async {
        await tester.pumpWidget(bubble('video/mp4'));
        await tester.pump();

        expect(find.byType(EncryptedVideoCard), findsOne);
        expect(find.byType(VoiceMessageCard), findsNothing);
        expect(url, findsNothing);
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
    });
  });
}
