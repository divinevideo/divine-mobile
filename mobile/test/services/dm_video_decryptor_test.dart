// ABOUTME: Tests DmVideoDecryptor: fetch the ciphertext, verify, decrypt it.
// ABOUTME: Uses a mocked Dio returning real AES-GCM ciphertext so decrypt is real.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:dio/dio.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/nip17/file_encryption.dart';
import 'package:openvine/services/dm_audio_container.dart';
import 'package:openvine/services/dm_video_decryptor.dart';
import 'package:openvine/services/dm_video_encryption.dart';

class _MockDio extends Mock implements Dio {}

/// Decrypts to the name of the isolate it ran in.
class _IsolateNamingEncryption extends FileEncryption {
  @override
  Future<Uint8List> decrypt({
    required Uint8List ciphertext,
    required String hexKey,
    required String hexNonce,
  }) async => Uint8List.fromList(utf8.encode(Isolate.current.debugName ?? ''));
}

/// Decrypts anything to [plaintext], so a test of what is checked before
/// the cipher needs no file encrypted for it.
class _FixedPlaintextEncryption extends FileEncryption {
  _FixedPlaintextEncryption(this.plaintext);

  final Uint8List plaintext;

  @override
  Future<Uint8List> decrypt({
    required Uint8List ciphertext,
    required String hexKey,
    required String hexNonce,
  }) async => plaintext;
}

const _videoUrl = 'https://media.divine.video/testciphertexthash';
final String _messageId = 'a' * 64;

/// A file OpenSSL encrypted under a 16-byte nonce, the `nonce16` vector of
/// `packages/nostr_sdk/test/nip17/fixtures/aes_gcm.vectors.json`.
const _openSslKey =
    'f47afbce6eaca65cc6b19723cc6a8234ef22773dc7ffee2ba230615c900919d2';
const _openSslNonce = 'bd05b47a84b9a158d7b0a13b7d272b0b';
const _openSslPlaintext =
    'a8534301dfb1c33af3bb22d7af705e7aeba3205207b53c23c7d146fd2e905ee9'
    'a4589d9bb0c881445b79f363d8b652ac82e6b8be46767163894b56fc1590acd2'
    'f2e3cf04cdf7';
const _openSslCiphertext =
    '81bf1acc5a56664fd6c12ea5fc7d74d0e72bf44cb3815a0f7ae796f8960f344b'
    '837620518014d55564648f932c7f14260f93717460c8e446555d132b914fb75f'
    'b1b7241fc6f2e7801f8e4b6323b641b13734e2476aea';

Uint8List _bytes(String hex) => Uint8List.fromList([
  for (var i = 0; i < hex.length; i += 2)
    int.parse(hex.substring(i, i + 2), radix: 16),
]);

DmMessage _videoMessage({
  required String? fileHash,
  String? key,
  String? nonce,
  String url = _videoUrl,
  String fileType = 'video/mp4',
  String? originalFileHash,
  int? fileSize,
}) => DmMessage(
  id: _messageId,
  conversationId: 'conversation',
  senderPubkey: 'b' * 64,
  content: url,
  createdAt: 1757385263,
  giftWrapId: 'c' * 64,
  messageKind: 15,
  fileMetadata: DmFileMetadata(
    fileType: fileType,
    encryptionAlgorithm: 'aes-gcm',
    decryptionKey: key ?? '00' * 32,
    decryptionNonce: nonce ?? '00' * 12,
    fileHash: fileHash,
    originalFileHash: originalFileHash,
    fileSize: fileSize,
  ),
);

void main() {
  group(DmVideoDecryptor, () {
    late _MockDio dio;

    setUpAll(() {
      registerFallbackValue(Options());
      registerFallbackValue(CancelToken());
      registerFallbackValue((int received, int total) {});
      registerFallbackValue('');
    });

    setUp(() {
      dio = _MockDio();
      when(() => dio.options).thenReturn(BaseOptions());
    });

    void stubDownload(Uint8List ciphertext) {
      when(
        () => dio.get<List<int>>(
          _videoUrl,
          options: any(named: 'options'),
          cancelToken: any(named: 'cancelToken'),
          onReceiveProgress: any(named: 'onReceiveProgress'),
        ),
      ).thenAnswer(
        (_) async => Response<List<int>>(
          requestOptions: RequestOptions(path: _videoUrl),
          statusCode: 200,
          data: ciphertext.toList(),
        ),
      );
    }

    test(
      'downloads ciphertext, verifies it, and returns the decrypted bytes',
      () async {
        final plaintext = Uint8List.fromList(
          List<int>.generate(256, (index) => index % 251),
        );
        final encrypted = await FileEncryption().encrypt(plaintext);
        stubDownload(encrypted.ciphertext);
        final message = _videoMessage(
          fileHash: HashUtil.sha256Hash(encrypted.ciphertext),
          key: encrypted.key,
          nonce: encrypted.nonce,
        );

        final decrypted = await DmVideoDecryptor(dio: dio).decrypt(message);

        expect(decrypted, equals(plaintext));

        final options =
            verify(
                  () => dio.get<List<int>>(
                    _videoUrl,
                    options: captureAny(named: 'options'),
                    cancelToken: any(named: 'cancelToken'),
                    onReceiveProgress: any(named: 'onReceiveProgress'),
                  ),
                ).captured.single
                as Options;
        expect(options.responseType, ResponseType.bytes);
      },
    );

    test(
      'decrypts a file OpenSSL encrypted under a 16-byte nonce',
      () async {
        final ciphertext = _bytes(_openSslCiphertext);
        stubDownload(ciphertext);
        final message = _videoMessage(
          fileHash: HashUtil.sha256Hash(ciphertext),
          key: _openSslKey,
          nonce: _openSslNonce,
        );

        final decrypted = await DmVideoDecryptor(dio: dio).decrypt(message);

        expect(decrypted, equals(_bytes(_openSslPlaintext)));
      },
    );

    test(
      'checks and decrypts off the calling isolate, so a long video cannot '
      'freeze the UI',
      () async {
        stubDownload(Uint8List.fromList(const [1, 2, 3]));

        final decrypted = await DmVideoDecryptor(
          dio: dio,
          encryption: _IsolateNamingEncryption(),
        ).decrypt(_videoMessage(fileHash: ''));

        expect(utf8.decode(decrypted), isNot(Isolate.current.debugName));
      },
    );

    test('configures finite connect and receive timeouts on the client', () {
      DmVideoDecryptor(dio: dio);

      expect(dio.options.connectTimeout, isNotNull);
      expect(dio.options.receiveTimeout, isNotNull);
    });

    test(
      'rejects a non-HTTPS url before any request, without naming it',
      () async {
        final message = _videoMessage(
          fileHash: 'ab' * 32,
          url: 'http://127.0.0.1/secret',
        );

        await expectLater(
          DmVideoDecryptor(dio: dio).decrypt(message),
          throwsA(
            isA<DmVideoUnavailableException>().having(
              (error) => error.toString(),
              'description',
              isNot(contains('127.0.0.1')),
            ),
          ),
        );

        verifyNever(
          () => dio.get<List<int>>(
            any(),
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
            onReceiveProgress: any(named: 'onReceiveProgress'),
          ),
        );
      },
    );

    test(
      'refuses a key of the wrong size before any request, without naming it',
      () async {
        final shortKey = '0f' * 16;
        final message = _videoMessage(fileHash: 'ab' * 32, key: shortKey);

        await expectLater(
          DmVideoDecryptor(dio: dio).decrypt(message),
          throwsA(
            isA<DmVideoUnavailableException>().having(
              (error) => error.toString(),
              'description',
              isNot(contains(shortKey)),
            ),
          ),
        );
        verifyNever(
          () => dio.get<List<int>>(
            any(),
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
            onReceiveProgress: any(named: 'onReceiveProgress'),
          ),
        );
      },
    );

    for (final length in [8, 11, 13, 15, 17, 24, 32]) {
      test(
        'refuses a $length-byte nonce before any request, without naming it',
        () async {
          final nonce = '0e' * length;
          final message = _videoMessage(fileHash: 'ab' * 32, nonce: nonce);

          await expectLater(
            DmVideoDecryptor(dio: dio).decrypt(message),
            throwsA(
              isA<DmVideoUnavailableException>().having(
                (error) => error.toString(),
                'description',
                isNot(contains(nonce)),
              ),
            ),
          );
          verifyNever(
            () => dio.get<List<int>>(
              any(),
              options: any(named: 'options'),
              cancelToken: any(named: 'cancelToken'),
              onReceiveProgress: any(named: 'onReceiveProgress'),
            ),
          );
        },
      );
    }

    test('rejects a non-video message before making any request', () async {
      final message = _videoMessage(
        fileHash: 'ab' * 32,
        fileType: 'image/jpeg',
      );

      await expectLater(
        DmVideoDecryptor(dio: dio).decrypt(message),
        throwsA(isA<DmVideoUnavailableException>()),
      );

      verifyNever(
        () => dio.get<List<int>>(
          any(),
          options: any(named: 'options'),
          cancelToken: any(named: 'cancelToken'),
          onReceiveProgress: any(named: 'onReceiveProgress'),
        ),
      );
    });

    test(
      'reports a dropped download by its kind, never by its address',
      () async {
        when(
          () => dio.get<List<int>>(
            _videoUrl,
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
            onReceiveProgress: any(named: 'onReceiveProgress'),
          ),
        ).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: _videoUrl),
            error: HttpException(
              'Connection closed while receiving data',
              uri: Uri.parse(_videoUrl),
            ),
          ),
        );

        final message = _videoMessage(fileHash: 'ab' * 32);
        await expectLater(
          DmVideoDecryptor(dio: dio).decrypt(message),
          throwsA(
            isA<DmVideoUnavailableException>()
                .having(
                  (error) => error.toString(),
                  'description',
                  allOf(
                    contains(DioExceptionType.unknown.name),
                    isNot(contains('media.divine.video')),
                  ),
                )
                .having((error) => error.mayPass, 'mayPass', isTrue),
          ),
        );
      },
    );

    test(
      "refuses a download past a smaller size limit, as the caller's limit",
      () async {
        final produced = await FileEncryption().encrypt(
          Uint8List.fromList(List<int>.filled(64, 7)),
        );
        stubDownload(produced.ciphertext);
        final message = _videoMessage(
          fileHash: HashUtil.sha256Hash(produced.ciphertext),
          key: produced.key,
          nonce: produced.nonce,
        );

        await expectLater(
          DmVideoDecryptor(dio: dio).decrypt(message, maxBytes: 16),
          throwsA(isA<DmVideoLimitException>()),
        );
      },
    );

    test(
      'reports a download past the largest a video can be as such, even under '
      "a smaller limit of the caller's",
      () async {
        when(
          () => dio.get<List<int>>(
            _videoUrl,
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
            onReceiveProgress: any(named: 'onReceiveProgress'),
          ),
        ).thenAnswer((invocation) async {
          final token = invocation.namedArguments[#cancelToken] as CancelToken;
          final progress =
              invocation.namedArguments[#onReceiveProgress] as ProgressCallback;
          progress(16, dmVideoMaxCiphertextBytes + 1);
          throw await token.whenCancel;
        });

        await expectLater(
          DmVideoDecryptor(
            dio: dio,
          ).decrypt(_videoMessage(fileHash: 'ab' * 32), maxBytes: 16),
          throwsA(
            isA<DmVideoUnavailableException>()
                .having((e) => e.message, 'message', contains('size limit'))
                .having(
                  (e) => e is DmVideoLimitException,
                  "only the caller's limit",
                  isFalse,
                ),
          ),
        );
      },
    );

    test('gives up on a download past its time limit', () async {
      when(
        () => dio.get<List<int>>(
          _videoUrl,
          options: any(named: 'options'),
          cancelToken: any(named: 'cancelToken'),
          onReceiveProgress: any(named: 'onReceiveProgress'),
        ),
      ).thenAnswer((invocation) async {
        final token = invocation.namedArguments[#cancelToken] as CancelToken;
        throw await token.whenCancel;
      });

      await expectLater(
        DmVideoDecryptor(dio: dio).decrypt(
          _videoMessage(fileHash: 'ab' * 32),
          timeLimit: const Duration(milliseconds: 20),
        ),
        throwsA(
          isA<DmVideoLimitException>()
              .having((e) => e.message, 'message', contains('time'))
              .having((e) => e.mayPass, 'mayPass', isTrue),
        ),
      );
    });

    test(
      'lets a download past a smaller size limit through once its limits are '
      'lifted',
      () async {
        final produced = await FileEncryption().encrypt(
          Uint8List.fromList(List<int>.filled(64, 7)),
        );
        final length = produced.ciphertext.length;
        when(
          () => dio.get<List<int>>(
            _videoUrl,
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
            onReceiveProgress: any(named: 'onReceiveProgress'),
          ),
        ).thenAnswer((invocation) async {
          final token = invocation.namedArguments[#cancelToken] as CancelToken;
          final progress =
              invocation.namedArguments[#onReceiveProgress] as ProgressCallback;
          progress(length, length);
          if (token.isCancelled) throw await token.whenCancel;
          return Response<List<int>>(
            requestOptions: RequestOptions(path: _videoUrl),
            statusCode: 200,
            data: produced.ciphertext.toList(),
          );
        });
        final message = _videoMessage(
          fileHash: HashUtil.sha256Hash(produced.ciphertext),
          key: produced.key,
          nonce: produced.nonce,
        );

        final decrypted = await DmVideoDecryptor(
          dio: dio,
        ).decrypt(message, maxBytes: 16, limitsApply: () => false);

        expect(decrypted, equals(List<int>.filled(64, 7)));
      },
    );

    test(
      'still refuses a download past the largest a video can be once its '
      'limits are lifted',
      () async {
        when(
          () => dio.get<List<int>>(
            _videoUrl,
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
            onReceiveProgress: any(named: 'onReceiveProgress'),
          ),
        ).thenAnswer((invocation) async {
          final token = invocation.namedArguments[#cancelToken] as CancelToken;
          final progress =
              invocation.namedArguments[#onReceiveProgress] as ProgressCallback;
          progress(16, dmVideoMaxCiphertextBytes + 1);
          throw await token.whenCancel;
        });

        await expectLater(
          DmVideoDecryptor(dio: dio).decrypt(
            _videoMessage(fileHash: 'ab' * 32),
            maxBytes: 16,
            limitsApply: () => false,
          ),
          throwsA(
            isA<DmVideoUnavailableException>()
                .having((e) => e.message, 'message', contains('size limit'))
                .having(
                  (e) => e is DmVideoLimitException,
                  "only the caller's limit",
                  isFalse,
                ),
          ),
        );
      },
    );

    test(
      'keeps a download going past its time limit once its limits are lifted',
      () async {
        // Asked when the time limit runs out; the download lands after that.
        final asked = Completer<void>();
        when(
          () => dio.get<List<int>>(
            _videoUrl,
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
            onReceiveProgress: any(named: 'onReceiveProgress'),
          ),
        ).thenAnswer((invocation) async {
          final token = invocation.namedArguments[#cancelToken] as CancelToken;
          await Future.any([asked.future, token.whenCancel]);
          if (token.isCancelled) throw await token.whenCancel;
          return Response<List<int>>(
            requestOptions: RequestOptions(path: _videoUrl),
            statusCode: 200,
            data: const [1, 2, 3],
          );
        });

        final decrypted =
            await DmVideoDecryptor(
              dio: dio,
              encryption: _IsolateNamingEncryption(),
            ).decrypt(
              _videoMessage(fileHash: ''),
              timeLimit: const Duration(milliseconds: 20),
              limitsApply: () {
                if (!asked.isCompleted) asked.complete();
                return false;
              },
            );

        expect(decrypted, isNotEmpty);
      },
    );

    test('stops a download its caller no longer wants', () async {
      var wanted = true;
      when(
        () => dio.get<List<int>>(
          _videoUrl,
          options: any(named: 'options'),
          cancelToken: any(named: 'cancelToken'),
          onReceiveProgress: any(named: 'onReceiveProgress'),
        ),
      ).thenAnswer((invocation) async {
        final token = invocation.namedArguments[#cancelToken] as CancelToken;
        final progress =
            invocation.namedArguments[#onReceiveProgress] as ProgressCallback;
        wanted = false;
        progress(16, 1024);
        throw await token.whenCancel;
      });

      await expectLater(
        DmVideoDecryptor(dio: dio).decrypt(
          _videoMessage(fileHash: 'ab' * 32),
          stillWanted: () => wanted,
        ),
        throwsA(isA<DmVideoWithdrawnException>()),
      );
    });

    test(
      'decrypts nothing of a download nobody wants by the time it lands',
      () async {
        var wanted = true;
        when(
          () => dio.get<List<int>>(
            _videoUrl,
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
            onReceiveProgress: any(named: 'onReceiveProgress'),
          ),
        ).thenAnswer((_) async {
          wanted = false;
          return Response<List<int>>(
            requestOptions: RequestOptions(path: _videoUrl),
            statusCode: 200,
            data: const [1, 2, 3],
          );
        });

        await expectLater(
          DmVideoDecryptor(
            dio: dio,
            encryption: _IsolateNamingEncryption(),
          ).decrypt(_videoMessage(fileHash: ''), stillWanted: () => wanted),
          throwsA(isA<DmVideoWithdrawnException>()),
        );
      },
    );

    test('stops a stalled download its caller no longer wants', () async {
      var wanted = true;
      when(
        () => dio.get<List<int>>(
          _videoUrl,
          options: any(named: 'options'),
          cancelToken: any(named: 'cancelToken'),
          onReceiveProgress: any(named: 'onReceiveProgress'),
        ),
      ).thenAnswer((invocation) async {
        final token = invocation.namedArguments[#cancelToken] as CancelToken;
        wanted = false;
        throw await token.whenCancel;
      });

      await expectLater(
        DmVideoDecryptor(
          dio: dio,
          wantedCheckInterval: const Duration(milliseconds: 10),
        ).decrypt(
          _videoMessage(fileHash: 'ab' * 32),
          stillWanted: () => wanted,
        ),
        throwsA(isA<DmVideoWithdrawnException>()),
      );
    });

    test('rejects ciphertext whose hash does not match the x tag', () async {
      final produced = await FileEncryption().encrypt(
        Uint8List.fromList([1, 2, 3, 4, 5]),
      );
      stubDownload(produced.ciphertext);
      final message = _videoMessage(
        fileHash: 'ab' * 32,
        key: produced.key,
        nonce: produced.nonce,
      );

      await expectLater(
        DmVideoDecryptor(dio: dio).decrypt(message),
        throwsA(
          isA<DmVideoUnavailableException>().having(
            (e) => e.mayPass,
            'mayPass',
            isFalse,
          ),
        ),
      );
    });

    test('decrypts a video whose message carries no x tag', () async {
      final plaintext = Uint8List.fromList([1, 2, 3, 4, 5]);
      final produced = await FileEncryption().encrypt(plaintext);
      stubDownload(produced.ciphertext);
      final message = _videoMessage(
        fileHash: null,
        key: produced.key,
        nonce: produced.nonce,
      );

      final decrypted = await DmVideoDecryptor(dio: dio).decrypt(message);

      expect(decrypted, equals(plaintext));
    });

    test('refuses a tampered video whose message carries no x tag', () async {
      final produced = await FileEncryption().encrypt(
        Uint8List.fromList([1, 2, 3, 4, 5]),
      );
      final tampered = Uint8List.fromList(produced.ciphertext);
      tampered[0] ^= 0xff;
      stubDownload(tampered);
      final message = _videoMessage(
        fileHash: null,
        key: produced.key,
        nonce: produced.nonce,
      );

      // The decrypt itself refuses it: there is no hash to mismatch.
      await expectLater(
        DmVideoDecryptor(dio: dio).decrypt(message),
        throwsA(
          isA<Exception>().having(
            (e) => e is DmVideoUnavailableException,
            'is a refusal by the hash check',
            isFalse,
          ),
        ),
      );
    });

    test(
      'propagates a decryption failure',
      () async {
        final produced = await FileEncryption().encrypt(
          Uint8List.fromList([1, 2, 3, 4, 5]),
        );
        stubDownload(produced.ciphertext);
        final message = _videoMessage(
          fileHash: HashUtil.sha256Hash(produced.ciphertext),
          key: produced.key,
          nonce: '00' * 12,
        );

        await expectLater(
          DmVideoDecryptor(dio: dio).decrypt(message),
          throwsA(isA<Exception>()),
        );
      },
    );

    group('decryptAudio', () {
      Uint8List fixture(String name) =>
          File('test/fixtures/dm_audio/$name').readAsBytesSync();

      /// Encrypts [plaintext], serves it, and returns its voice message.
      Future<DmMessage> voiceMessage(
        Uint8List plaintext, {
        String fileType = 'audio/mp3',
        bool withHash = true,
        String? Function(Uint8List ciphertext)? originalFileHash,
        int? fileSize,
      }) async {
        final encrypted = await FileEncryption().encrypt(plaintext);
        stubDownload(encrypted.ciphertext);
        return _videoMessage(
          fileHash: withHash ? HashUtil.sha256Hash(encrypted.ciphertext) : null,
          key: encrypted.key,
          nonce: encrypted.nonce,
          fileType: fileType,
          originalFileHash: originalFileHash?.call(encrypted.ciphertext),
          fileSize: fileSize,
        );
      }

      test('returns the audio and the container its bytes are in', () async {
        final plaintext = fixture('voice.m4a');
        final message = await voiceMessage(plaintext);

        final audio = await DmVideoDecryptor(dio: dio).decryptAudio(message);

        expect(audio.bytes, equals(plaintext));
        expect(audio.container, equals(DmAudioContainer.mp4Aac));
      });

      test('reads the container from the bytes, not from the label', () async {
        final message = await voiceMessage(
          fixture('voice.webm'),
          fileType: 'audio/mpeg',
        );

        final audio = await DmVideoDecryptor(dio: dio).decryptAudio(message);

        expect(audio.container, equals(DmAudioContainer.webmOpus));
      });

      test('decrypts audio whose message carries no x tag', () async {
        final plaintext = fixture('voice.wav');
        final message = await voiceMessage(plaintext, withHash: false);

        final audio = await DmVideoDecryptor(dio: dio).decryptAudio(message);

        expect(audio.bytes, equals(plaintext));
        expect(audio.container, equals(DmAudioContainer.wav));
      });

      test('refuses a message that is not audio before any request', () async {
        final message = _videoMessage(fileHash: 'ab' * 32);

        await expectLater(
          DmVideoDecryptor(dio: dio).decryptAudio(message),
          throwsA(isA<DmVideoUnavailableException>()),
        );
        verifyNever(
          () => dio.get<List<int>>(
            any(),
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
            onReceiveProgress: any(named: 'onReceiveProgress'),
          ),
        );
      });

      test('refuses audio in a container it does not play', () async {
        final message = await voiceMessage(fixture('voice.mp3'));

        await expectLater(
          DmVideoDecryptor(dio: dio).decryptAudio(message),
          throwsA(
            isA<DmVideoUnavailableException>().having(
              (e) => e.mayPass,
              'mayPass',
              isFalse,
            ),
          ),
        );
      });

      test('refuses audio that does not match its ox tag', () async {
        final message = await voiceMessage(
          fixture('voice.m4a'),
          originalFileHash: (_) => 'cd' * 32,
        );

        await expectLater(
          DmVideoDecryptor(dio: dio).decryptAudio(message),
          throwsA(
            isA<DmVideoUnavailableException>().having(
              (e) => e.mayPass,
              'mayPass',
              isFalse,
            ),
          ),
        );
      });

      test('accepts audio that matches its ox tag', () async {
        final plaintext = fixture('voice.m4a');
        final message = await voiceMessage(
          plaintext,
          originalFileHash: (_) => HashUtil.sha256Hash(plaintext),
        );

        final audio = await DmVideoDecryptor(dio: dio).decryptAudio(message);

        expect(audio.bytes, equals(plaintext));
      });

      test('accepts an ox tag that only repeats the x tag', () async {
        final plaintext = fixture('voice.ogg');
        final message = await voiceMessage(
          plaintext,
          originalFileHash: HashUtil.sha256Hash,
        );

        final audio = await DmVideoDecryptor(dio: dio).decryptAudio(message);

        expect(audio.bytes, equals(plaintext));
        expect(audio.container, equals(DmAudioContainer.oggOpus));
      });

      test('refuses audio past the limit whatever its size tag says', () async {
        final plaintext = fixture('voice.m4a');
        final message = await voiceMessage(plaintext, fileSize: 1);

        await expectLater(
          DmVideoDecryptor(
            dio: dio,
          ).decryptAudio(message, maxBytes: plaintext.length - 1),
          throwsA(isA<DmVideoUnavailableException>()),
        );
      });

      test('stops audio announced as larger than its own limit when no '
          'limit is given', () async {
        when(
          () => dio.get<List<int>>(
            _videoUrl,
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
            onReceiveProgress: any(named: 'onReceiveProgress'),
          ),
        ).thenAnswer((invocation) async {
          final progress =
              invocation.namedArguments[#onReceiveProgress]
                  as void Function(int, int);
          final token = invocation.namedArguments[#cancelToken] as CancelToken;
          progress(0, DmVideoDecryptor.maxAudioCiphertextBytes + 1);
          throw await token.whenCancel.timeout(
            const Duration(seconds: 2),
            onTimeout: () => fail('a video-sized download was let through'),
          );
        });
        expect(
          DmVideoDecryptor.maxAudioCiphertextBytes,
          lessThan(dmVideoMaxCiphertextBytes),
        );

        await expectLater(
          DmVideoDecryptor(dio: dio).decryptAudio(
            _videoMessage(fileHash: null, fileType: 'audio/mp3'),
          ),
          throwsA(isA<DmVideoLimitException>()),
        );
      });

      test(
        'gives up on a download past its time limit, to try again',
        () async {
          when(
            () => dio.get<List<int>>(
              _videoUrl,
              options: any(named: 'options'),
              cancelToken: any(named: 'cancelToken'),
              onReceiveProgress: any(named: 'onReceiveProgress'),
            ),
          ).thenAnswer((invocation) async {
            final token =
                invocation.namedArguments[#cancelToken] as CancelToken;
            throw await token.whenCancel.timeout(
              const Duration(seconds: 2),
              onTimeout: () => fail('the download was left to run'),
            );
          });

          await expectLater(
            DmVideoDecryptor(dio: dio).decryptAudio(
              _videoMessage(fileHash: null, fileType: 'audio/mp3'),
              timeLimit: const Duration(milliseconds: 20),
            ),
            throwsA(
              isA<DmVideoLimitException>().having(
                (e) => e.mayPass,
                'mayPass',
                isTrue,
              ),
            ),
          );
        },
      );

      test('gives a download two minutes when no limit is given', () {
        fakeAsync((async) {
          when(
            () => dio.get<List<int>>(
              _videoUrl,
              options: any(named: 'options'),
              cancelToken: any(named: 'cancelToken'),
              onReceiveProgress: any(named: 'onReceiveProgress'),
            ),
          ).thenAnswer((invocation) async {
            final token =
                invocation.namedArguments[#cancelToken] as CancelToken;
            throw await token.whenCancel;
          });
          Object? error;
          unawaited(
            DmVideoDecryptor(dio: dio)
                .decryptAudio(
                  _videoMessage(fileHash: null, fileType: 'audio/mp3'),
                )
                .then<void>((_) {}, onError: (Object thrown) => error = thrown),
          );

          async.elapse(const Duration(minutes: 1, seconds: 59));
          expect(error, isNull);
          async.elapse(const Duration(seconds: 2));

          expect(DmVideoDecryptor.audioDownloadTimeLimit.inMinutes, equals(2));
          expect(error, isA<DmVideoLimitException>());
        });
      });

      test('decrypts a voice message sent with a 16-byte nonce', () async {
        final plaintext = fixture('voice.m4a');
        stubDownload(Uint8List(64));
        final message = _videoMessage(
          fileHash: null,
          fileType: 'audio/mp3',
          nonce: 'cd' * 16,
        );

        final audio = await DmVideoDecryptor(
          dio: dio,
          encryption: _FixedPlaintextEncryption(plaintext),
        ).decryptAudio(message);

        expect(audio.container, equals(DmAudioContainer.mp4Aac));
      });

      test(
        'refuses a nonce of no length it takes before any request',
        () async {
          final message = _videoMessage(
            fileHash: null,
            fileType: 'audio/mp3',
            nonce: 'cd' * 15,
          );

          await expectLater(
            DmVideoDecryptor(
              dio: dio,
              encryption: _FixedPlaintextEncryption(fixture('voice.m4a')),
            ).decryptAudio(message),
            throwsA(isA<DmVideoUnavailableException>()),
          );

          verifyNever(
            () => dio.get<List<int>>(
              any(),
              options: any(named: 'options'),
              cancelToken: any(named: 'cancelToken'),
              onReceiveProgress: any(named: 'onReceiveProgress'),
            ),
          );
        },
      );

      test('refuses for good audio that does not decrypt with its key', () async {
        final encrypted = await FileEncryption().encrypt(fixture('voice.m4a'));
        final tampered = Uint8List.fromList(encrypted.ciphertext);
        tampered[0] ^= 0xff;
        stubDownload(tampered);
        // No x tag, as some apps send: the cipher's own check is the only one.
        final message = _videoMessage(
          fileHash: null,
          fileType: 'audio/mp3',
          key: encrypted.key,
          nonce: encrypted.nonce,
        );

        await expectLater(
          DmVideoDecryptor(dio: dio).decryptAudio(message),
          throwsA(
            isA<DmVideoUnavailableException>().having(
              (e) => e.mayPass,
              'mayPass',
              isFalse,
            ),
          ),
        );
      });

      test('refuses for good a file too short to be encrypted audio', () async {
        stubDownload(Uint8List(5));

        await expectLater(
          DmVideoDecryptor(dio: dio).decryptAudio(
            _videoMessage(fileHash: null, fileType: 'audio/mp3'),
          ),
          throwsA(
            isA<DmVideoUnavailableException>().having(
              (e) => e.mayPass,
              'mayPass',
              isFalse,
            ),
          ),
        );
      });
    });

    group('redirects', () {
      const cdnUrl = 'https://cdn.example/blob';

      void stubRedirect(String from, String location) {
        when(
          () => dio.get<List<int>>(
            from,
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
            onReceiveProgress: any(named: 'onReceiveProgress'),
          ),
        ).thenAnswer(
          (_) async => Response<List<int>>(
            requestOptions: RequestOptions(path: from),
            statusCode: 302,
            headers: Headers.fromMap({
              'location': [location],
            }),
          ),
        );
      }

      test('follows a redirect to another HTTPS server', () async {
        final plaintext = Uint8List.fromList(const [9, 8, 7, 6]);
        final encrypted = await FileEncryption().encrypt(plaintext);
        stubRedirect(_videoUrl, cdnUrl);
        when(
          () => dio.get<List<int>>(
            cdnUrl,
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
            onReceiveProgress: any(named: 'onReceiveProgress'),
          ),
        ).thenAnswer(
          (_) async => Response<List<int>>(
            requestOptions: RequestOptions(path: cdnUrl),
            statusCode: 200,
            data: encrypted.ciphertext.toList(),
          ),
        );
        final message = _videoMessage(
          fileHash: HashUtil.sha256Hash(encrypted.ciphertext),
          key: encrypted.key,
          nonce: encrypted.nonce,
        );

        expect(
          await DmVideoDecryptor(dio: dio).decrypt(message),
          equals(plaintext),
        );
      });

      test('refuses a redirect to plain HTTP before following it', () async {
        const insecureUrl = 'http://insecure.example/blob';
        stubRedirect(_videoUrl, insecureUrl);

        await expectLater(
          DmVideoDecryptor(dio: dio)
              .decrypt(_videoMessage(fileHash: 'ab' * 32)),
          throwsA(
            isA<DmVideoUnavailableException>().having(
              (error) => error.message,
              'message',
              contains('away from HTTPS'),
            ),
          ),
        );
        verifyNever(
          () => dio.get<List<int>>(
            insecureUrl,
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
            onReceiveProgress: any(named: 'onReceiveProgress'),
          ),
        );
      });

      test("counts every hop's body against one size limit", () async {
        when(
          () => dio.get<List<int>>(
            _videoUrl,
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
            onReceiveProgress: any(named: 'onReceiveProgress'),
          ),
        ).thenAnswer(
          (_) async => Response<List<int>>(
            requestOptions: RequestOptions(path: _videoUrl),
            statusCode: 302,
            headers: Headers.fromMap({
              'location': [cdnUrl],
            }),
            data: List<int>.filled(10, 0),
          ),
        );
        when(
          () => dio.get<List<int>>(
            cdnUrl,
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
            onReceiveProgress: any(named: 'onReceiveProgress'),
          ),
        ).thenAnswer(
          (_) async => Response<List<int>>(
            requestOptions: RequestOptions(path: cdnUrl),
            statusCode: 200,
            data: List<int>.filled(10, 1),
          ),
        );

        await expectLater(
          DmVideoDecryptor(
            dio: dio,
            encryption: _IsolateNamingEncryption(),
          ).decrypt(_videoMessage(fileHash: ''), maxBytes: 15),
          throwsA(
            isA<DmVideoUnavailableException>().having(
              (error) => error.message,
              'message',
              contains('size limit'),
            ),
          ),
        );
      });

      test('gives up on a redirect loop', () async {
        stubRedirect(_videoUrl, _videoUrl);

        await expectLater(
          DmVideoDecryptor(dio: dio)
              .decrypt(_videoMessage(fileHash: 'ab' * 32)),
          throwsA(
            isA<DmVideoUnavailableException>().having(
              (error) => error.message,
              'message',
              contains('too many'),
            ),
          ),
        );
        verify(
          () => dio.get<List<int>>(
            _videoUrl,
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
            onReceiveProgress: any(named: 'onReceiveProgress'),
          ),
        ).called(DmVideoDecryptor.maxRedirects + 1);
      });

      test(
        'leaves no redirect to the client, which would follow one to plain '
        'HTTP',
        () async {
          stubDownload(Uint8List.fromList(const [1, 2, 3]));

          final decrypted = await DmVideoDecryptor(
            dio: dio,
            encryption: _IsolateNamingEncryption(),
          ).decrypt(_videoMessage(fileHash: ''));
          expect(decrypted, isNotEmpty);

          final options =
              verify(
                    () => dio.get<List<int>>(
                      _videoUrl,
                      options: captureAny(named: 'options'),
                      cancelToken: any(named: 'cancelToken'),
                      onReceiveProgress: any(named: 'onReceiveProgress'),
                    ),
                  ).captured.single
                  as Options;
          expect(options.followRedirects, isFalse);
        },
      );
    });

    test('reports an HTTP failure by its status only', () async {
      when(
        () => dio.get<List<int>>(
          _videoUrl,
          options: any(named: 'options'),
          cancelToken: any(named: 'cancelToken'),
          onReceiveProgress: any(named: 'onReceiveProgress'),
        ),
      ).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: _videoUrl),
          type: DioExceptionType.badResponse,
          response: Response<void>(
            requestOptions: RequestOptions(path: _videoUrl),
            statusCode: 404,
          ),
        ),
      );

      final message = _videoMessage(fileHash: 'ab' * 32);
      await expectLater(
        DmVideoDecryptor(dio: dio).decrypt(message),
        throwsA(
          isA<DmVideoUnavailableException>()
              .having(
                (error) => error.toString(),
                'description',
                allOf(contains('404'), isNot(contains('media.divine.video'))),
              )
              .having((error) => error.mayPass, 'mayPass', isFalse),
        ),
      );
    });

    for (final status in [408, 429]) {
      test('reports an HTTP $status as a failure that may pass', () async {
        when(
          () => dio.get<List<int>>(
            _videoUrl,
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
            onReceiveProgress: any(named: 'onReceiveProgress'),
          ),
        ).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: _videoUrl),
            type: DioExceptionType.badResponse,
            response: Response<void>(
              requestOptions: RequestOptions(path: _videoUrl),
              statusCode: status,
            ),
          ),
        );

        await expectLater(
          DmVideoDecryptor(
            dio: dio,
          ).decrypt(_videoMessage(fileHash: 'ab' * 32)),
          throwsA(
            isA<DmVideoUnavailableException>().having(
              (error) => error.mayPass,
              'mayPass',
              isTrue,
            ),
          ),
        );
      });
    }

    test('reports a server error as one that may pass', () async {
      when(
        () => dio.get<List<int>>(
          _videoUrl,
          options: any(named: 'options'),
          cancelToken: any(named: 'cancelToken'),
          onReceiveProgress: any(named: 'onReceiveProgress'),
        ),
      ).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: _videoUrl),
          type: DioExceptionType.badResponse,
          response: Response<void>(
            requestOptions: RequestOptions(path: _videoUrl),
            statusCode: 503,
          ),
        ),
      );

      await expectLater(
        DmVideoDecryptor(dio: dio).decrypt(_videoMessage(fileHash: 'ab' * 32)),
        throwsA(
          isA<DmVideoUnavailableException>().having(
            (error) => error.mayPass,
            'mayPass',
            isTrue,
          ),
        ),
      );
    });
  });
}
