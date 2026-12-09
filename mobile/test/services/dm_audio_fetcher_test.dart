// ABOUTME: Tests for dmAudioFetcherFor: a voice message fetched as audio named
// ABOUTME: for the container its bytes are in, not for what its sender said.

import 'dart:io';

import 'package:flutter/foundation.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/services/dm_audio_container.dart';
import 'package:openvine/services/dm_audio_fetcher.dart';
import 'package:openvine/services/dm_video_decryptor.dart';
import 'package:openvine/services/dm_video_store.dart';

class _MockDecryptor extends Mock implements DmVideoDecryptor {}

Uint8List _fixture(String name) =>
    File('test/fixtures/dm_audio/$name').readAsBytesSync();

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

    group('on Apple devices, which read Opus only from a Core Audio file', () {
      tearDown(() => debugDefaultTargetPlatformOverride = null);

      DmAudioFetcher fetcherOf(String fixture, DmAudioContainer container) {
        final decryptor = _MockDecryptor();
        when(() => decryptor.decryptAudio(message)).thenAnswer(
          (_) async => (bytes: _fixture(fixture), container: container),
        );
        return dmAudioFetcherFor(decryptor);
      }

      for (final platform in [TargetPlatform.iOS, TargetPlatform.macOS]) {
        for (final (fixture, container) in [
          ('voice.ogg', DmAudioContainer.oggOpus),
          ('voice.webm', DmAudioContainer.webmOpus),
        ]) {
          test('repacks ${container.name} audio as a .caf file on '
              '${platform.name}', () async {
            debugDefaultTargetPlatformOverride = platform;

            final audio = await fetcherOf(fixture, container)(message);

            expect(audio.fileExtension, equals('caf'));
            expect(String.fromCharCodes(audio.bytes.take(4)), equals('caff'));
          });
        }
      }

      test('leaves AAC as it arrived', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        final aac = _fixture('voice.m4a');

        final audio = await fetcherOf(
          'voice.m4a',
          DmAudioContainer.mp4Aac,
        )(message);

        expect(audio.fileExtension, equals('m4a'));
        expect(audio.bytes, equals(aac));
      });

      test('refuses Opus it cannot repack, for good', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        final decryptor = _MockDecryptor();
        when(() => decryptor.decryptAudio(message)).thenAnswer(
          (_) async => (bytes: bytes, container: DmAudioContainer.oggOpus),
        );

        await expectLater(
          dmAudioFetcherFor(decryptor)(message),
          throwsA(
            isA<DmVideoUnavailableException>().having(
              (error) => error.mayPass,
              'mayPass',
              isFalse,
            ),
          ),
        );
      });
    });

    test('leaves Opus in its own container on Android, which plays '
        'it', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final ogg = _fixture('voice.ogg');
      final decryptor = _MockDecryptor();
      when(() => decryptor.decryptAudio(message)).thenAnswer(
        (_) async => (bytes: ogg, container: DmAudioContainer.oggOpus),
      );

      final audio = await dmAudioFetcherFor(decryptor)(message);

      expect(audio.fileExtension, equals('ogg'));
      expect(audio.bytes, equals(ogg));
    });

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
