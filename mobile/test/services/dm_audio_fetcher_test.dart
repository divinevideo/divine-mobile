// ABOUTME: Tests for dmAudioFetcherFor: a voice message fetched as audio named
// ABOUTME: for the container its bytes are in, not for what its sender said.

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/services/dm_audio_container.dart';
import 'package:openvine/services/dm_audio_fetcher.dart';
import 'package:openvine/services/dm_video_decryptor.dart';

class _MockDecryptor extends Mock implements DmVideoDecryptor {}

void main() {
  group('dmAudioFetcherFor', () {
    final message = DmMessage(
      id: 'a' * 64,
      conversationId: 'conversation',
      senderPubkey: 'd' * 64,
      content: 'https://media.divine.video/${'d' * 64}',
      createdAt: 1757385263,
      giftWrapId: 'c' * 64,
      messageKind: 15,
      fileMetadata: DmFileMetadata(
        fileType: 'audio/mp3',
        encryptionAlgorithm: 'aes-gcm',
        decryptionKey: '00' * 32,
        decryptionNonce: '00' * 12,
        fileHash: null,
      ),
    );
    final bytes = Uint8List.fromList(const [1, 2, 3]);

    for (final container in DmAudioContainer.values) {
      test('names ${container.name} audio .${container.fileExtension}, '
          'whatever type its sender gave', () async {
        final decryptor = _MockDecryptor();
        when(
          () => decryptor.decryptAudio(message),
        ).thenAnswer((_) async => (bytes: bytes, container: container));

        final audio = await dmAudioFetcherFor(decryptor)(message);

        expect(audio.fileExtension, equals(container.fileExtension));
        expect(audio.bytes, equals(bytes));
      });
    }

    test('passes on what the decryptor refuses', () async {
      final decryptor = _MockDecryptor();
      when(() => decryptor.decryptAudio(message)).thenThrow(
        const DmVideoUnavailableException('the audio is in no container'),
      );

      await expectLater(
        dmAudioFetcherFor(decryptor)(message),
        throwsA(isA<DmVideoUnavailableException>()),
      );
    });
  });
}
