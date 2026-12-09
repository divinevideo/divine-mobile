// ABOUTME: Reproduction for #11816 at the widget layer: what a message bubble
// ABOUTME: shows for an encrypted file message (kind 15) that is not a video.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/screens/inbox/conversation/widgets/encrypted_video_card.dart';
import 'package:openvine/screens/inbox/conversation/widgets/message_bubble.dart';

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

/// A received kind-15 bubble: its body on the wire is the ciphertext URL.
Widget _bubble({DmFileMetadata? fileMetadata}) => testMaterialApp(
  mockVideoEventService: VisibleTestVideoEventService(),
  home: Scaffold(
    body: MessageBubble(
      message: _fileUrl,
      timestamp: '2:30 PM',
      isSent: false,
      fileMetadata: fileMetadata,
    ),
  ),
);

void main() {
  group(MessageBubble, () {
    group('renders', () {
      testWidgets('no ciphertext URL for a voice message', (tester) async {
        await tester.pumpWidget(
          _bubble(fileMetadata: _metadata('audio/mpeg')),
        );
        await tester.pump();

        expect(
          find.textContaining(_fileHost, findRichText: true),
          findsNothing,
        );
      });

      testWidgets('no ciphertext URL for an encrypted image', (tester) async {
        await tester.pumpWidget(
          _bubble(fileMetadata: _metadata('image/jpeg')),
        );
        await tester.pump();

        expect(
          find.textContaining(_fileHost, findRichText: true),
          findsNothing,
        );
      });
    });

    // What main does today, and the one field that decides it. This describes
    // the fault, so it goes when the fix lands.
    group('today, on main', () {
      testWidgets('shows the ciphertext URL unless the file type is a video', (
        tester,
      ) async {
        final url = find.textContaining(_fileHost, findRichText: true);

        await tester.pumpWidget(
          _bubble(fileMetadata: _metadata('audio/mpeg')),
        );
        await tester.pump();
        expect(url, findsOneWidget);
        expect(find.byType(EncryptedVideoCard), findsNothing);

        await tester.pumpWidget(
          _bubble(fileMetadata: _metadata('video/mp4')),
        );
        await tester.pump();
        expect(url, findsNothing);
        expect(find.byType(EncryptedVideoCard), findsOneWidget);

        await tester.pumpWidget(
          _bubble(fileMetadata: _metadata('audio/mpeg')),
        );
        await tester.pump();
        expect(url, findsOneWidget);
        expect(find.byType(EncryptedVideoCard), findsNothing);
      });

      testWidgets('shows the ciphertext URL when the file details were '
          'dropped', (tester) async {
        await tester.pumpWidget(_bubble());
        await tester.pump();

        expect(
          find.textContaining(_fileHost, findRichText: true),
          findsOneWidget,
        );
      });
    });
  });
}
