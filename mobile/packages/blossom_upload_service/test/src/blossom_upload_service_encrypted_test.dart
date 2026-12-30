// ABOUTME: Tests for BlossomUploadService.uploadEncryptedFile: octet-stream
// ABOUTME: ciphertext, direct PUT or resumable chunks, fallback, cancellation.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockAuthProvider extends Mock implements BlossomAuthProvider {}

class _MockDio extends Mock implements Dio {}

class _MockResponse extends Mock implements Response<dynamic> {}

/// Keeps an actual Dio PUT pending until its transport cancellation fires.
/// The capability probe is answered without resumable sessions.
class _PendingAdapter implements HttpClientAdapter {
  final started = Completer<void>();
  final cancelled = Completer<void>();
  final response = Completer<ResponseBody>();

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancelFuture,
  ) async {
    if (options.method == 'HEAD') return ResponseBody.fromString('', 200);
    started.complete();
    unawaited(cancelFuture!.then((_) => cancelled.complete()));
    return response.future;
  }

  @override
  void close({bool force = false}) {}
}

/// Exercises the actual Dio request path across custom-to-default fallback.
/// Neither server advertises resumable sessions.
class _FallbackAdapter implements HttpClientAdapter {
  _FallbackAdapter({required this.events, required this.hash});

  final List<Object> events;
  final String hash;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancelFuture,
  ) async {
    if (options.method == 'HEAD') return ResponseBody.fromString('', 200);
    events.add(('put', options.uri.host));
    options.onSendProgress?.call(16, 32);
    return ResponseBody.fromString(
      jsonEncode({'sha256': hash, 'url': 'https://fallback.example/$hash'}),
      options.uri.host == 'custom.example' ? 500 : 201,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// A Divine upload origin over a real Dio transport.
///
/// Hosts in [resumableHosts] advertise resumable sessions with [chunkSize]
/// chunks. A direct PUT gets [directPutStatus], by default the 413 production
/// returns for a body over 16 MiB. [hold] keeps the request of that step
/// (`init`, `chunk` or `complete`) pending until it is cancelled.
/// [abortRange] drops the first PUT of that chunk the way a network switch
/// does on Android, before the server stores it; [lostReplyRange] drops it
/// after. A chunk that does not start at the stored offset gets
/// [wrongOffsetStatus]. Completion answers [completeStatus].
class _UploadOriginAdapter implements HttpClientAdapter {
  _UploadOriginAdapter({
    required this.hash,
    this.resumableHosts = const {'media.divine.video'},
    this.initStatus = 200,
    this.directPutStatus = 413,
    this.completeStatus = 200,
    this.hold,
    this.abortRange,
    this.lostReplyRange,
    this.wrongOffsetStatus = 416,
  });

  static const chunkSize = 16;

  final String hash;
  final Set<String> resumableHosts;
  final int initStatus;
  final int directPutStatus;
  final int completeStatus;
  final String? hold;
  final String? abortRange;
  final String? lostReplyRange;
  final int wrongOffsetStatus;
  var _aborted = false;
  var _replyLost = false;
  var _storedOffset = 0;

  /// Every request but the capability probe, as `<step> <host> <detail>`.
  final requests = <String>[];
  final initBodies = <Object?>[];
  final held = Completer<void>();
  final cancelled = Completer<void>();
  final _heldResponse = Completer<ResponseBody>();

  /// Settles the held request the cancellation left pending.
  void release() {
    if (!_heldResponse.isCompleted) {
      _heldResponse.complete(ResponseBody.fromString('{}', 200));
    }
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancelFuture,
  ) async {
    final host = options.uri.host;
    final step = switch ((options.method, options.uri.path)) {
      ('HEAD', '/upload') => 'head',
      ('POST', '/upload/init') => 'init',
      ('HEAD', '/sessions/s1') => 'status',
      ('PUT', '/sessions/s1') => 'chunk',
      ('POST', '/upload/s1/complete') => 'complete',
      ('PUT', '/upload') => 'direct',
      _ => throw StateError('unexpected ${options.method} ${options.uri}'),
    };
    if (step == 'head') {
      return ResponseBody.fromString(
        '',
        200,
        headers: {
          if (resumableHosts.contains(host))
            DivineUploadHeaders.extensions: [
              DivineUploadExtensions.resumableSessions,
            ],
        },
      );
    }

    final detail = switch (step) {
      'chunk' => ' ${options.headers['Content-Range']}',
      'direct' => ' ${options.headers['Content-Type']}',
      _ => '',
    };
    requests.add('$step $host$detail');
    if (step == 'init') initBodies.add(options.data);
    if (step == 'status') {
      return ResponseBody.fromString(
        '',
        200,
        headers: {
          DivineUploadHeaders.uploadOffset: ['$_storedOffset'],
        },
      );
    }
    if (step == 'chunk') {
      final range = options.headers['Content-Range'] as String;
      if (range == abortRange && !_aborted) {
        _aborted = true;
        throw HttpException(
          'Software caused connection abort',
          uri: options.uri,
        );
      }
      final bounds = RegExp(r'bytes (\d+)-(\d+)/').firstMatch(range)!;
      if (int.parse(bounds[1]!) != _storedOffset) {
        return _json({
          'error': 'Expected next offset $_storedOffset',
        }, wrongOffsetStatus);
      }
      _storedOffset = int.parse(bounds[2]!) + 1;
      if (range == lostReplyRange && !_replyLost) {
        _replyLost = true;
        throw HttpException(
          'Software caused connection abort',
          uri: options.uri,
        );
      }
    }

    if (step == hold) {
      held.complete();
      unawaited(cancelFuture!.then((_) => cancelled.complete()));
      return _heldResponse.future;
    }

    return switch (step) {
      'init' => _json({
        'uploadId': 's1',
        'uploadUrl': 'https://upload.divine.video/sessions/s1',
        'chunkSize': chunkSize,
      }, initStatus),
      'chunk' => ResponseBody.fromString('', 204),
      'direct' => _json(
        directPutStatus < 300
            ? {'url': 'https://$host/$hash', 'sha256': hash}
            : {'message': 'Payload Too Large'},
        directPutStatus,
      ),
      _ => _json(
        completeStatus < 300
            ? {'url': 'https://$host/$hash', 'sha256': hash}
            : {'error': 'Upload incomplete'},
        completeStatus,
      ),
    };
  }

  ResponseBody _json(Map<String, Object> body, int status) {
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

const _testPublicKey =
    '0223456789abcdef0123456789abcdef0123456789abcdef'
    '0123456789abcdef';

BlossomSignedEvent _signedEvent(
  String pubkey,
  int kind,
  List<List<String>> tags,
  String content,
) {
  return BlossomSignedEvent(
    json: {
      'id': 'test_id',
      'pubkey': pubkey,
      'created_at': 0,
      'kind': kind,
      'tags': tags,
      'content': content,
      'sig': 'test_sig',
    },
  );
}

/// Answers the capability probe without resumable sessions.
void _stubNoResumableSessions(_MockDio dio) {
  final response = _MockResponse();
  when(() => response.headers).thenReturn(Headers());
  when(
    () => dio.head<dynamic>(any(), options: any(named: 'options')),
  ).thenAnswer((_) async => response);
}

/// Writes [bytes] to a temporary ciphertext file removed after the test.
File _ciphertextFile(List<int> bytes) {
  final directory = Directory.systemTemp.createTempSync('encrypted-upload');
  addTearDown(() => directory.delete(recursive: true));
  return File('${directory.path}/ciphertext')..writeAsBytesSync(bytes);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(Options());
  });

  group(BlossomUploadService, () {
    late _MockAuthProvider mockAuthProvider;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      mockAuthProvider = _MockAuthProvider();
    });

    group('uploadEncryptedFile', () {
      test(
        'sends one direct octet-stream PUT with t=upload / x auth tags '
        'when the server has no resumable sessions',
        () async {
          final mockDio = _MockDio();
          _stubNoResumableSessions(mockDio);
          final file = File('${Directory.systemTemp.path}/ct.bin');
          final bytes = List<int>.filled(32, 7);
          await file.writeAsBytes(bytes);
          addTearDown(() async {
            if (file.existsSync()) await file.delete();
          });
          final ctHash = HashUtil.sha256Hash(bytes);

          when(() => mockAuthProvider.isAuthenticated).thenReturn(true);
          when(
            () => mockAuthProvider.createAndSignEvent(
              kind: any(named: 'kind'),
              content: any(named: 'content'),
              tags: any(named: 'tags'),
            ),
          ).thenAnswer((invocation) async {
            return _signedEvent(
              _testPublicKey,
              invocation.namedArguments[#kind] as int,
              invocation.namedArguments[#tags] as List<List<String>>,
              invocation.namedArguments[#content] as String,
            );
          });

          final mockResponse = _MockResponse();
          when(() => mockResponse.statusCode).thenReturn(201);
          when(() => mockResponse.data).thenReturn(<String, dynamic>{
            'url': 'https://media.divine.video/$ctHash',
            'sha256': ctHash,
          });
          when(
            () => mockDio.put<dynamic>(
              'https://media.divine.video/upload',
              data: any(named: 'data'),
              options: any(named: 'options'),
              onSendProgress: any(named: 'onSendProgress'),
            ),
          ).thenAnswer((_) async => mockResponse);

          final service = BlossomUploadService(
            authProvider: mockAuthProvider,
            dio: mockDio,
          );
          final progress = <double>[];

          final result = await service.uploadEncryptedFile(
            ciphertextFile: file,
            onProgress: progress.add,
          );

          expect(result.success, isTrue);
          expect(result.videoId, equals(ctHash));
          expect(result.url, equals('https://media.divine.video/$ctHash'));
          expect(progress, contains(0.1));

          final options =
              verify(
                    () => mockDio.put<dynamic>(
                      'https://media.divine.video/upload',
                      data: any(named: 'data'),
                      options: captureAny(named: 'options'),
                      onSendProgress: any(named: 'onSendProgress'),
                    ),
                  ).captured.single
                  as Options;
          expect(
            options.headers!['Content-Type'],
            equals('application/octet-stream'),
          );

          final authHeader = options.headers!['Authorization'] as String;
          final event =
              jsonDecode(
                    utf8.decode(
                      base64.decode(authHeader.substring('Nostr '.length)),
                    ),
                  )
                  as Map<String, dynamic>;
          expect(event['kind'], equals(24242));
          final tags = (event['tags'] as List).cast<List<dynamic>>();
          expect(tags, contains(equals(['t', 'upload'])));
          expect(tags, contains(equals(['x', ctHash])));
        },
      );

      for (final cancelFallback in [false, true]) {
        test(
          cancelFallback
              ? 'attempt callback can cancel before the fallback signs or PUTs'
              : 'announces each server attempt before signing and PUT progress',
          () async {
            SharedPreferences.setMockInitialValues({
              'blossom_server_url': 'https://custom.example',
              'use_blossom_upload': true,
            });
            final directory = Directory.systemTemp.createTempSync(
              'encrypted-fallback',
            );
            addTearDown(() => directory.delete(recursive: true));
            final file = File('${directory.path}/ciphertext');
            final bytes = List<int>.filled(32, 7);
            await file.writeAsBytes(bytes);
            final hash = HashUtil.sha256Hash(bytes);
            final events = <Object>[];
            var attempt = 0;
            when(() => mockAuthProvider.isAuthenticated).thenReturn(true);
            when(
              () => mockAuthProvider.createAndSignEvent(
                kind: any(named: 'kind'),
                content: any(named: 'content'),
                tags: any(named: 'tags'),
              ),
            ).thenAnswer((invocation) async {
              events.add(('sign', attempt));
              return _signedEvent(
                _testPublicKey,
                invocation.namedArguments[#kind] as int,
                invocation.namedArguments[#tags] as List<List<String>>,
                invocation.namedArguments[#content] as String,
              );
            });
            final dio = Dio()
              ..httpClientAdapter = _FallbackAdapter(
                events: events,
                hash: hash,
              );
            addTearDown(dio.close);
            final cancellation = CancelToken();
            final result =
                await BlossomUploadService(
                  authProvider: mockAuthProvider,
                  dio: dio,
                  defaultServerUrl: 'https://fallback.example',
                ).uploadEncryptedFile(
                  ciphertextFile: file,
                  cancelToken: cancellation,
                  onUploadAttempt: () {
                    attempt++;
                    events.add(('attempt', attempt));
                    if (cancelFallback && attempt == 2) {
                      cancellation.cancel('stop before fallback');
                    }
                  },
                  onProgress: (fraction) {
                    events.add(('progress', attempt, fraction));
                  },
                );

            expect(events, [
              ('progress', 0, 0.1),
              ('attempt', 1),
              ('sign', 1),
              ('put', 'custom.example'),
              ('progress', 1, 0.55),
              ('attempt', 2),
              if (!cancelFallback) ...[
                ('sign', 2),
                ('put', 'fallback.example'),
                ('progress', 2, 0.55),
                ('progress', 2, 1.0),
              ],
            ]);
            expect(result.success, !cancelFallback);
            if (!cancelFallback) {
              expect(result.videoId, hash);
              expect(result.url, 'https://fallback.example/$hash');
            }
          },
        );
      }

      test('cancellation reaches the pending Dio transport', () async {
        final adapter = _PendingAdapter();
        final dio = Dio()..httpClientAdapter = adapter;
        addTearDown(dio.close);
        final directory = Directory.systemTemp.createTempSync(
          'encrypted-cancel',
        );
        final file = File('${directory.path}/ciphertext');
        await file.writeAsBytes([1, 2, 3]);
        addTearDown(() => file.parent.delete(recursive: true));
        when(() => mockAuthProvider.isAuthenticated).thenReturn(true);
        when(
          () => mockAuthProvider.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
          ),
        ).thenAnswer(
          (_) async => _signedEvent(_testPublicKey, 24242, const [], ''),
        );
        final service = BlossomUploadService(
          authProvider: mockAuthProvider,
          dio: dio,
        );
        final cancellation = CancelToken();
        final result = service.uploadEncryptedFile(
          ciphertextFile: file,
          cancelToken: cancellation,
        );
        await adapter.started.future;
        cancellation.cancel('upload stalled');
        expect((await result).success, isFalse);
        await adapter.cancelled.future;
        // Settles the request the cancellation left pending.
        adapter.response.complete(ResponseBody.fromString('{}', 201));
      });

      test('returns a permanent auth failure when not authenticated', () async {
        when(() => mockAuthProvider.isAuthenticated).thenReturn(false);
        final service = BlossomUploadService(authProvider: mockAuthProvider);

        final result = await service.uploadEncryptedFile(
          ciphertextFile: File('${Directory.systemTemp.path}/unused.bin'),
        );

        expect(result.success, isFalse);
        expect(result.failureReason, equals(BlossomUploadFailureReason.auth));
      });

      test(
        'returns the server failure when the ciphertext PUT is rejected',
        () async {
          final mockDio = _MockDio();
          _stubNoResumableSessions(mockDio);
          final file = File('${Directory.systemTemp.path}/ct-rejected.bin');
          await file.writeAsBytes(List<int>.filled(16, 3));
          addTearDown(() async {
            if (file.existsSync()) await file.delete();
          });

          when(() => mockAuthProvider.isAuthenticated).thenReturn(true);
          when(
            () => mockAuthProvider.createAndSignEvent(
              kind: any(named: 'kind'),
              content: any(named: 'content'),
              tags: any(named: 'tags'),
            ),
          ).thenAnswer(
            (_) async => _signedEvent(_testPublicKey, 24242, const [], ''),
          );

          final mockResponse = _MockResponse();
          when(() => mockResponse.statusCode).thenReturn(400);
          when(() => mockResponse.headers).thenReturn(Headers());
          when(
            () => mockResponse.data,
          ).thenReturn(<String, dynamic>{'message': 'bad ciphertext'});
          when(
            () => mockDio.put<dynamic>(
              any(),
              data: any(named: 'data'),
              options: any(named: 'options'),
              onSendProgress: any(named: 'onSendProgress'),
            ),
          ).thenAnswer((_) async => mockResponse);

          final service = BlossomUploadService(
            authProvider: mockAuthProvider,
            dio: mockDio,
          );

          final result = await service.uploadEncryptedFile(
            ciphertextFile: file,
          );

          expect(result.success, isFalse);
          expect(result.statusCode, equals(400));
          expect(
            result.failureReason,
            equals(BlossomUploadFailureReason.unknown),
          );
        },
      );

      test('returns an unknown failure when setup throws', () async {
        when(
          () => mockAuthProvider.isAuthenticated,
        ).thenThrow(StateError('auth state unavailable'));
        final service = BlossomUploadService(authProvider: mockAuthProvider);

        final result = await service.uploadEncryptedFile(
          ciphertextFile: File('${Directory.systemTemp.path}/unused.bin'),
        );

        expect(result.success, isFalse);
        expect(
          result.errorMessage,
          contains('Encrypted file upload failed'),
        );
        expect(
          result.failureReason,
          equals(BlossomUploadFailureReason.unknown),
        );
      });

      group('when the server advertises resumable sessions', () {
        // Spans three 16-byte chunks, the last one short.
        final bytes = List<int>.generate(40, (index) => index);
        final hash = HashUtil.sha256Hash(bytes);
        late List<String> signedContents;
        late int attempts;

        setUp(() {
          signedContents = [];
          attempts = 0;
          when(() => mockAuthProvider.isAuthenticated).thenReturn(true);
          when(
            () => mockAuthProvider.createAndSignEvent(
              kind: any(named: 'kind'),
              content: any(named: 'content'),
              tags: any(named: 'tags'),
            ),
          ).thenAnswer((invocation) async {
            final tags = invocation.namedArguments[#tags] as List<List<String>>;
            expect(
              tags,
              containsAll([
                ['t', 'upload'],
                ['x', hash],
              ]),
            );
            final content = invocation.namedArguments[#content] as String;
            signedContents.add(content);
            return _signedEvent(_testPublicKey, 24242, tags, content);
          });
        });

        BlossomUploadService serviceFor(
          _UploadOriginAdapter adapter, {
          Future<void> Function()? betweenChunks,
        }) {
          final dio = Dio()..httpClientAdapter = adapter;
          addTearDown(dio.close);
          return BlossomUploadService(
            authProvider: mockAuthProvider,
            dio: dio,
            defaultServerUrl: 'https://media.divine.video',
            betweenChunks: betweenChunks,
          );
        }

        test(
          'sends a ciphertext the direct PUT would reject in chunks',
          () async {
            final adapter = _UploadOriginAdapter(hash: hash);
            final progress = <double>[];

            final result = await serviceFor(adapter).uploadEncryptedFile(
              ciphertextFile: _ciphertextFile(bytes),
              onProgress: progress.add,
              onUploadAttempt: () => attempts++,
            );

            expect(adapter.requests, [
              'init media.divine.video',
              'chunk upload.divine.video bytes 0-15/40',
              'chunk upload.divine.video bytes 16-31/40',
              'chunk upload.divine.video bytes 32-39/40',
              'complete media.divine.video',
            ]);
            expect(adapter.initBodies.single, {
              'sha256': hash,
              'size': 40,
              'contentType': 'application/octet-stream',
              'fileName': 'ciphertext',
            });
            expect(signedContents, [
              'Initialize resumable Blossom upload',
              'Complete resumable Blossom upload',
            ]);
            expect(result.success, isTrue);
            expect(result.videoId, hash);
            expect(result.url, 'https://media.divine.video/$hash');
            expect(result.fallbackUrl, 'https://media.divine.video/$hash');
            expect(progress, [0.1, 1.0]);
            expect(attempts, 1);
          },
        );

        test(
          'resends a chunk the network dropped instead of falling back',
          () async {
            final adapter = _UploadOriginAdapter(
              hash: hash,
              abortRange: 'bytes 16-31/40',
            );

            final result = await serviceFor(adapter).uploadEncryptedFile(
              ciphertextFile: _ciphertextFile(bytes),
              onUploadAttempt: () => attempts++,
            );

            expect(adapter.requests, [
              'init media.divine.video',
              'chunk upload.divine.video bytes 0-15/40',
              'chunk upload.divine.video bytes 16-31/40',
              'chunk upload.divine.video bytes 16-31/40',
              'chunk upload.divine.video bytes 32-39/40',
              'complete media.divine.video',
            ]);
            expect(result.success, isTrue);
            expect(attempts, 1);
          },
        );

        test(
          'goes on after a chunk the server stored but whose reply was lost',
          () async {
            final adapter = _UploadOriginAdapter(
              hash: hash,
              lostReplyRange: 'bytes 16-31/40',
            );
            var yields = 0;

            final result =
                await serviceFor(
                  adapter,
                  betweenChunks: () async => yields++,
                ).uploadEncryptedFile(
                  ciphertextFile: _ciphertextFile(bytes),
                  onUploadAttempt: () => attempts++,
                );

            expect(adapter.requests, [
              'init media.divine.video',
              'chunk upload.divine.video bytes 0-15/40',
              'chunk upload.divine.video bytes 16-31/40',
              'chunk upload.divine.video bytes 16-31/40',
              'status upload.divine.video',
              'chunk upload.divine.video bytes 32-39/40',
              'complete media.divine.video',
            ]);
            // The recovered chunk counts like any stored one: after it too.
            expect(yields, 2);
            expect(result.success, isTrue);
            expect(attempts, 1);
          },
        );

        test('completes when the server answers a chunk with a conflict '
            'because it has the whole file', () async {
          final adapter = _UploadOriginAdapter(
            hash: hash,
            lostReplyRange: 'bytes 32-39/40',
            wrongOffsetStatus: 409,
          );

          final result = await serviceFor(adapter).uploadEncryptedFile(
            ciphertextFile: _ciphertextFile(bytes),
          );

          expect(result.success, isTrue);
          expect(adapter.requests.sublist(3), [
            'chunk upload.divine.video bytes 32-39/40',
            'chunk upload.divine.video bytes 32-39/40',
            'status upload.divine.video',
            'complete media.divine.video',
          ]);
        });

        test('fails when completion reports missing bytes', () async {
          final adapter = _UploadOriginAdapter(hash: hash, completeStatus: 409);

          final result = await serviceFor(adapter).uploadEncryptedFile(
            ciphertextFile: _ciphertextFile(bytes),
          );

          expect(adapter.requests.sublist(4), [
            'complete media.divine.video',
            'direct media.divine.video application/octet-stream',
          ]);
          expect(result.success, isFalse);
          expect(result.url, isNull);
        });

        test(
          'falls back to one direct PUT, announced as a new attempt, '
          'when the resumable upload fails',
          () async {
            final adapter = _UploadOriginAdapter(
              hash: hash,
              initStatus: 500,
              directPutStatus: 201,
            );

            final result = await serviceFor(adapter).uploadEncryptedFile(
              ciphertextFile: _ciphertextFile(bytes),
              onUploadAttempt: () => attempts++,
            );

            expect(adapter.requests, [
              'init media.divine.video',
              'direct media.divine.video application/octet-stream',
            ]);
            expect(
              signedContents.last,
              'Upload encrypted file to Blossom server',
            );
            expect(result.success, isTrue);
            expect(result.url, 'https://media.divine.video/$hash');
            expect(attempts, 2);
          },
        );

        test(
          'tries the next server when a non-Divine resumable host fails',
          () async {
            SharedPreferences.setMockInitialValues({
              'blossom_server_url': 'https://custom.example',
              'use_blossom_upload': true,
            });
            final adapter = _UploadOriginAdapter(
              hash: hash,
              resumableHosts: const {'custom.example'},
              initStatus: 500,
              directPutStatus: 201,
            );
            final dio = Dio()..httpClientAdapter = adapter;
            addTearDown(dio.close);

            final result =
                await BlossomUploadService(
                  authProvider: mockAuthProvider,
                  dio: dio,
                  defaultServerUrl: 'https://fallback.example',
                ).uploadEncryptedFile(
                  ciphertextFile: _ciphertextFile(bytes),
                  onUploadAttempt: () => attempts++,
                );

            expect(adapter.requests, [
              'init custom.example',
              'direct fallback.example application/octet-stream',
            ]);
            expect(result.success, isTrue);
            expect(result.url, 'https://fallback.example/$hash');
            expect(attempts, 2);
          },
        );

        for (final step in ['init', 'chunk', 'complete']) {
          test(
            'cancelling during $step stops that request and never falls back',
            () async {
              final adapter = _UploadOriginAdapter(
                hash: hash,
                directPutStatus: 201,
                hold: step,
              );
              addTearDown(adapter.release);
              final cancellation = CancelToken();

              final upload = serviceFor(adapter).uploadEncryptedFile(
                ciphertextFile: _ciphertextFile(bytes),
                cancelToken: cancellation,
                onUploadAttempt: () => attempts++,
              );
              await adapter.held.future;
              cancellation.cancel('upload stalled');
              final result = await upload;
              await adapter.cancelled.future;

              expect(result.success, isFalse);
              expect(adapter.requests.last, startsWith('$step '));
              expect(
                adapter.requests,
                isNot(contains(startsWith('direct '))),
              );
              expect(attempts, 1);
            },
          );
        }

        test('cancelling between chunks sends no further chunk', () async {
          final adapter = _UploadOriginAdapter(
            hash: hash,
            directPutStatus: 201,
          );
          final cancellation = CancelToken();

          final result =
              await serviceFor(
                adapter,
                betweenChunks: () async => cancellation.cancel('stalled'),
              ).uploadEncryptedFile(
                ciphertextFile: _ciphertextFile(bytes),
                cancelToken: cancellation,
              );

          expect(adapter.requests, [
            'init media.divine.video',
            'chunk upload.divine.video bytes 0-15/40',
          ]);
          expect(result.success, isFalse);
        });
      });
    });
  });
}
