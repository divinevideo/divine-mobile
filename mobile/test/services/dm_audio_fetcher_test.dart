// ABOUTME: Tests for dmAudioFetcherFor: a voice message fetched as audio named
// ABOUTME: for the container its bytes are in, not for what its sender said.

import 'dart:io';

import 'package:flutter/foundation.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/services/dm_audio_container.dart';
import 'package:openvine/services/dm_audio_fetcher.dart';
import 'package:openvine/services/dm_opus_repack.dart';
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

    test('names WAV audio .wav, whatever type its sender gave, and leaves '
        'it as it arrived', () async {
      final decryptor = _MockDecryptor();
      when(() => decryptor.decryptAudio(message)).thenAnswer(
        (_) async => (bytes: bytes, container: DmAudioContainer.wav),
      );

      final audio = await dmAudioFetcherFor(decryptor)(message);

      expect(audio.fileExtension, equals('wav'));
      expect(audio.bytes, equals(bytes));
    });

    DmAudioFetcher fetcherOf(String fixture, DmAudioContainer container) {
      final decryptor = _MockDecryptor();
      when(() => decryptor.decryptAudio(message)).thenAnswer(
        (_) async => (bytes: _fixture(fixture), container: container),
      );
      return dmAudioFetcherFor(decryptor);
    }

    const opusFixtures = [
      ('voice.ogg', DmAudioContainer.oggOpus),
      ('voice.webm', DmAudioContainer.webmOpus),
    ];

    group('on Apple devices, which read Opus only from a Core Audio file', () {
      tearDown(() => debugDefaultTargetPlatformOverride = null);

      for (final platform in [TargetPlatform.iOS, TargetPlatform.macOS]) {
        for (final (fixture, container) in opusFixtures) {
          test('repacks ${container.name} audio as a .caf file on '
              '${platform.name}', () async {
            debugDefaultTargetPlatformOverride = platform;

            final audio = await fetcherOf(fixture, container)(message);

            expect(audio.fileExtension, equals('caf'));
            expect(String.fromCharCodes(audio.bytes.take(4)), equals('caff'));
          });
        }
      }

      test('refuses Opus it cannot repack, for good', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        final decryptor = _MockDecryptor();
        when(() => decryptor.decryptAudio(message)).thenAnswer(
          (_) async => (bytes: bytes, container: DmAudioContainer.oggOpus),
        );

        await expectLater(
          dmAudioFetcherFor(decryptor)(message),
          throwsA(
            isA<DmVideoUnavailableException>()
                .having((error) => error.mayPass, 'mayPass', isFalse)
                // Says what was wrong with the file, for whoever reads a log.
                .having(
                  (error) => error.message,
                  'message',
                  contains('cut off'),
                ),
          ),
        );
      });
    });

    group('everywhere else', () {
      tearDown(() => debugDefaultTargetPlatformOverride = null);

      for (final platform in [TargetPlatform.android, TargetPlatform.linux]) {
        for (final (fixture, container) in opusFixtures) {
          test('repacks ${container.name} audio as an Ogg file written '
              'here on ${platform.name}', () async {
            debugDefaultTargetPlatformOverride = platform;
            final source = _fixture(fixture);

            final audio = await fetcherOf(fixture, container)(message);

            expect(audio.fileExtension, equals('ogg'));
            expect(audio.bytes, equals(dmOpusToOgg(source, container)));
          });
        }
      }

      test('refuses Opus it cannot repack, for good', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        final decryptor = _MockDecryptor();
        when(() => decryptor.decryptAudio(message)).thenAnswer(
          (_) async => (bytes: bytes, container: DmAudioContainer.webmOpus),
        );

        await expectLater(
          dmAudioFetcherFor(decryptor)(message),
          throwsA(
            isA<DmVideoUnavailableException>()
                .having((error) => error.mayPass, 'mayPass', isFalse)
                .having(
                  (error) => error.message,
                  'message',
                  contains('not a WebM element'),
                ),
          ),
        );
      });
    });

    for (final platform in TargetPlatform.values) {
      test('hands on AAC without the metadata its sender wrote beside it '
          'on ${platform.name}', () async {
        debugDefaultTargetPlatformOverride = platform;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        final aac = _fixture('voice.m4a');

        final audio = await fetcherOf(
          'voice.m4a',
          DmAudioContainer.mp4Aac,
        )(message);

        expect(audio.fileExtension, equals('m4a'));
        expect(audio.bytes, isNot(equals(aac)));
        expect(audio.bytes, equals(dmMp4WithoutMetadata(aac)));
      });

      for (final (fixture, container) in opusFixtures) {
        test('never hands a player the ${container.name} file a sender '
            'made on ${platform.name}', () async {
          debugDefaultTargetPlatformOverride = platform;
          addTearDown(() => debugDefaultTargetPlatformOverride = null);
          final source = _fixture(fixture);

          final audio = await fetcherOf(fixture, container)(message);

          final isApple =
              platform == TargetPlatform.iOS ||
              platform == TargetPlatform.macOS;
          expect(audio.bytes, isNot(equals(source)));
          expect(audio.fileExtension, equals(isApple ? 'caf' : 'ogg'));
          // The whole of it is a file written here: nothing of the
          // sender's container is before, after or in place of it.
          expect(
            audio.bytes,
            equals(
              isApple
                  ? dmOpusToCaf(source, container)
                  : dmOpusToOgg(source, container),
            ),
          );
        });

        test('hands on nothing of a ${container.name} file it cannot '
            'repack on ${platform.name}', () async {
          debugDefaultTargetPlatformOverride = platform;
          addTearDown(() => debugDefaultTargetPlatformOverride = null);
          final decryptor = _MockDecryptor();
          when(() => decryptor.decryptAudio(message)).thenAnswer(
            (_) async => (bytes: bytes, container: container),
          );

          await expectLater(
            dmAudioFetcherFor(decryptor)(message),
            throwsA(isA<DmVideoUnavailableException>()),
          );
        });
      }
    }

    test('refuses, for good, AAC that is not the file it was taken '
        'for', () async {
      final decryptor = _MockDecryptor();
      when(() => decryptor.decryptAudio(message)).thenAnswer(
        (_) async => (bytes: bytes, container: DmAudioContainer.mp4Aac),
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
