// ABOUTME: Tests uploads that skip the OS-backed PUT and go straight to
// ABOUTME: chunked resumable sessions, against a fake Blossom server.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

const int _mebibyte = 1024 * 1024;
const _divineServer = 'https://media.divine.video';
const _pubkey =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

class _FakeAuthProvider implements BlossomAuthProvider {
  /// Runs before an event is signed, like a remote signer that takes a while.
  Future<void> Function()? onSign;

  @override
  bool get isAuthenticated => true;

  @override
  Future<BlossomSignedEvent?> createAndSignEvent({
    required int kind,
    required String content,
    required List<List<String>> tags,
  }) async {
    await onSign?.call();
    return BlossomSignedEvent(
      json: {
        'id': 'event-id',
        'pubkey': _pubkey,
        'created_at': 0,
        'kind': kind,
        'tags': tags,
        'content': content,
        'sig': 'signature',
      },
    );
  }
}

/// A Blossom server that supports resumable sessions and records each request
/// as `<host> <operation>`.
class _FakeBlossomServer implements HttpClientAdapter {
  final List<String> requests = [];

  /// Runs before a chunk is answered, with the one-based chunk number.
  Future<void> Function(int chunk)? onChunk;

  /// The status `/upload/init` answers with.
  int initStatus = 200;

  /// Sends every response header twice, as a misconfigured proxy does.
  bool repeatsHeaders = false;

  /// The status a chunk is answered with.
  int chunkStatus = 204;

  /// The status a direct PUT is answered with.
  int putStatus = 200;

  /// Extra headers of the capability response.
  Map<String, List<String>> capabilityHeaders = const {};

  int _chunks = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final response = await _answer(options, requestStream);
    if (repeatsHeaders) {
      response.headers.updateAll((_, values) => [...values, ...values]);
    }
    return response;
  }

  Future<ResponseBody> _answer(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
  ) async {
    await requestStream?.drain<void>();
    final host = options.uri.host;
    final path = options.uri.path;

    if (options.method == 'HEAD') {
      return ResponseBody.fromString(
        '',
        200,
        headers: {
          DivineUploadHeaders.extensions: [
            DivineUploadExtensions.resumableSessions,
          ],
          ...capabilityHeaders,
        },
      );
    }
    if (path.endsWith('/upload/init')) {
      requests.add('$host init');
      return _json({
        'uploadId': 'upload-1',
        'uploadUrl': 'https://$host/sessions/upload-1',
        'chunkSize': _mebibyte,
        'nextOffset': 0,
      }, status: initStatus);
    }
    if (path.startsWith('/sessions/')) {
      final chunk = ++_chunks;
      requests.add('$host chunk $chunk');
      await onChunk?.call(chunk);
      final range = options.headers['Content-Range'] as String;
      final end = int.parse(range.split('-').last.split('/').first);
      return ResponseBody.fromString(
        '',
        chunkStatus,
        headers: {
          DivineUploadHeaders.uploadOffset: ['${end + 1}'],
          DivineUploadHeaders.uploadExpiresAt: ['9999-12-31T00:00:00Z'],
          if (chunkStatus >= 400) 'X-Reason': ['rate limited'],
        },
      );
    }
    final completes = path.endsWith('/complete');
    requests.add('$host ${completes ? 'complete' : 'PUT'}');
    return _json({
      'url': 'https://$host/blob',
      'sha256': 'hash',
    }, status: completes ? 200 : putStatus);
  }

  ResponseBody _json(Map<String, Object?> body, {int status = 200}) =>
      ResponseBody.fromString(
        jsonEncode(body),
        status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
          if (status >= 400) 'X-Reason': ['rejected'],
        },
      );

  @override
  void close({bool force = false}) {}
}

class _FakeTransport implements BlossomBackgroundTransport {
  final StreamController<BlossomBackgroundTransferEvent> _events =
      StreamController.broadcast();

  final List<String> enqueuedTaskIds = [];
  final List<String> cancelledTaskIds = [];

  /// Runs before the OS has the transfer, so a cancel finds nothing yet.
  Future<void> Function()? onEnqueue;

  /// The last terminal event, kept until it is read, as the plugin does.
  BlossomBackgroundTransferEvent? bufferedEvent;

  bool throwOnCancel = false;

  /// The terminal status each enqueued transfer reports.
  BlossomBackgroundTransferStatus outcome =
      BlossomBackgroundTransferStatus.completed;

  @override
  Stream<BlossomBackgroundTransferEvent> get events => _events.stream;

  @override
  Future<void> enqueue({
    required String taskId,
    required String url,
    required String method,
    required Map<String, String> headers,
    required String filePath,
  }) async {
    await onEnqueue?.call();
    enqueuedTaskIds.add(taskId);
    // Not a microtask: a cancel right after the handoff has to come first.
    Timer.run(() {
      final event = BlossomBackgroundTransferEvent(
        taskId: taskId,
        status: outcome,
      );
      bufferedEvent = event;
      _events.add(event);
    });
  }

  @override
  Future<void> cancel(String taskId) async {
    if (throwOnCancel) throw MissingPluginException();
    cancelledTaskIds.add(taskId);
    if (enqueuedTaskIds.contains(taskId)) {
      outcome = BlossomBackgroundTransferStatus.cancelled;
    }
  }

  @override
  Future<BlossomBackgroundTransferEvent?> takeBufferedTerminalEvent(
    String taskId,
  ) async {
    final event = bufferedEvent;
    if (event?.taskId != taskId) return null;
    bufferedEvent = null;
    return event;
  }
}

class _RecordingPerformanceMonitor implements BlossomPerformanceMonitor {
  final Map<String, String> outcomes = {};

  @override
  BlossomPerformanceTrace startOperationTrace(String name) =>
      _RecordingTrace((outcome) => outcomes[name] = outcome);
}

class _RecordingTrace implements BlossomPerformanceTrace {
  _RecordingTrace(this._onOutcome);

  final void Function(String outcome) _onOutcome;

  @override
  void putAttribute(String attribute, String value) {
    if (attribute == 'outcome') _onOutcome(value);
  }

  @override
  void setMetric(String metricName, int value) {}

  @override
  Future<void> stop() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('resumable-first uploads', () {
    late Directory tempDir;
    late _FakeBlossomServer server;
    late _FakeTransport transport;
    late _FakeAuthProvider auth;
    late _RecordingPerformanceMonitor monitor;
    late BlossomUploadService service;

    setUp(() async {
      SharedPreferences.setMockInitialValues(const {});
      tempDir = await Directory.systemTemp.createTemp('resumable_first');
      server = _FakeBlossomServer();
      transport = _FakeTransport();
      auth = _FakeAuthProvider();
      monitor = _RecordingPerformanceMonitor();
      service = BlossomUploadService(
        authProvider: auth,
        dio: Dio()..httpClientAdapter = server,
        defaultServerUrl: _divineServer,
        backgroundTransport: transport,
        performanceMonitor: monitor,
        sleep: (_) async {},
      );
    });

    tearDown(() => tempDir.delete(recursive: true));

    /// Puts a custom server ahead of the Divine one.
    void useCustomServer() => SharedPreferences.setMockInitialValues(const {
      'blossom_server_url': 'https://blossom.example',
      'use_blossom_upload': true,
    });

    File videoOf(int bytes) {
      final file = File('${tempDir.path}/video.mp4');
      file.openSync(mode: FileMode.write)
        ..truncateSync(bytes)
        ..closeSync();
      return file;
    }

    Future<BlossomUploadResult> upload(
      File video, {
      Duration? resumableTimeout = const Duration(minutes: 10),
      bool useBackgroundFirst = true,
      int? directUploadThresholdBytes,
      String taskId = 'task-1',
    }) => service.uploadVideoWithResume(
      videoFile: video,
      nostrPubkey: _pubkey,
      taskId: taskId,
      title: 'Video',
      description: null,
      hashtags: null,
      proofManifestJson: null,
      resumableTimeout: resumableTimeout,
      useBackgroundFirst: useBackgroundFirst,
      directUploadThresholdBytes: directUploadThresholdBytes,
    );

    /// Uploads once in chunks, so that the first server's answer is cached.
    Future<void> warmUp() async {
      final result = await upload(
        videoOf(1),
        useBackgroundFirst: false,
        taskId: 'warm-up',
      );
      expect(result.success, isTrue);
      server
        ..requests.clear()
        .._chunks = 0;
    }

    List<String> warnings() => [
      for (final log in LogCaptureService().getRecentLogs(
        minLevel: LogLevel.warning,
      ))
        log.message,
    ];

    group('advertised limits', () {
      test('of zero send the smallest video in chunks', () async {
        server.capabilityHeaders = {
          DivineUploadHeaders.resumableThreshold: ['0'],
        };
        await warmUp();

        await upload(videoOf(1));

        expect(transport.enqueuedTaskIds, isEmpty);
        expect(server.requests.first, equals('media.divine.video init'));
      });

      for (final value in ['not-a-number', '-1']) {
        test('ignore a threshold of $value', () async {
          server.capabilityHeaders = {
            DivineUploadHeaders.resumableThreshold: [value],
          };
          await warmUp();

          await upload(videoOf(1));

          expect(transport.enqueuedTaskIds, equals(['task-1']));
          expect(server.requests, isEmpty);
        });
      }

      for (final value in ['not-a-number', '0']) {
        test('ignore a direct upload maximum of $value', () async {
          server
            ..initStatus = 400
            ..capabilityHeaders = {
              DivineUploadHeaders.directUploadMaxBytes: [value],
            };

          final result = await upload(videoOf(1), useBackgroundFirst: false);

          expect(result.success, isTrue);
          expect(server.requests.last, equals('media.divine.video PUT'));
        });
      }

      test('that cannot be read are logged', () async {
        await LogCaptureService().clearAllLogs();
        server.capabilityHeaders = {
          DivineUploadHeaders.resumableThreshold: ['not-a-number'],
        };

        await warmUp();

        expect(
          warnings(),
          contains(
            'Ignoring invalid ${DivineUploadHeaders.resumableThreshold} '
            'header: not-a-number',
          ),
        );
      });

      test('sent twice do not fail the upload', () async {
        server
          ..repeatsHeaders = true
          ..capabilityHeaders = {
            DivineUploadHeaders.extensions: [
              'another-extension',
              DivineUploadExtensions.resumableSessions,
            ],
            DivineUploadHeaders.resumableThreshold: ['1048576'],
            DivineUploadHeaders.directUploadMaxBytes: ['1'],
            DivineUploadHeaders.controlHost: ['media.divine.video'],
            DivineUploadHeaders.dataHost: ['upload.divine.video'],
          };

        final result = await upload(videoOf(2 * _mebibyte));

        expect(result.success, isTrue);
        expect(server.requests.last, equals('media.divine.video complete'));
      });

      test('use the first of two different values', () async {
        server
          ..initStatus = 400
          ..capabilityHeaders = {
            DivineUploadHeaders.directUploadMaxBytes: ['1', '99999999'],
          };

        final result = await upload(videoOf(2), useBackgroundFirst: false);

        expect(result.success, isFalse);
        expect(server.requests, equals(['media.divine.video init']));
      });
    });

    group('a reason sent twice', () {
      setUp(() => server.repeatsHeaders = true);

      test('keeps a rate-limited chunk from falling back to a direct '
          'PUT', () async {
        server.chunkStatus = 429;

        final result = await upload(videoOf(1), useBackgroundFirst: false);

        expect(result.success, isFalse);
        expect(server.requests.last, equals('media.divine.video chunk 1'));
      });

      test('keeps the status of a rejected direct PUT', () async {
        server
          ..initStatus = 400
          ..putStatus = 413;

        final result = await upload(videoOf(1), useBackgroundFirst: false);

        expect(server.requests.last, equals('media.divine.video PUT'));
        expect(result.statusCode, equals(413));
      });
    });

    group('a large video for a custom server', () {
      setUp(useCustomServer);

      test('goes through the OS while its support is unknown', () async {
        await upload(videoOf(2 * _mebibyte));

        expect(transport.enqueuedTaskIds, equals(['task-1']));
        expect(server.requests, isEmpty);
      });

      test('goes out in chunks once the server is known to support '
          'them', () async {
        await warmUp();

        await upload(videoOf(2 * _mebibyte));

        expect(transport.enqueuedTaskIds, isEmpty);
        expect(server.requests.first, equals('blossom.example init'));
      });
    });

    group('a direct upload threshold of zero', () {
      test('sends the smallest video to Divine in chunks', () async {
        await upload(videoOf(1), directUploadThresholdBytes: 0);

        expect(transport.enqueuedTaskIds, isEmpty);
        expect(server.requests.first, equals('media.divine.video init'));
      });

      test('keeps the OS transfer for a server whose support is '
          'unknown', () async {
        useCustomServer();

        await upload(videoOf(1), directUploadThresholdBytes: 0);

        expect(transport.enqueuedTaskIds, equals(['task-1']));
        expect(server.requests, isEmpty);
      });
    });

    group('the direct upload limit', () {
      void advertise(int bytes) => server.capabilityHeaders = {
        DivineUploadHeaders.directUploadMaxBytes: ['$bytes'],
      };

      setUp(() => server.initStatus = 400);

      test('is 16 MiB unless the server says otherwise', () async {
        await upload(videoOf(16 * _mebibyte));
        await upload(videoOf(16 * _mebibyte + 1));

        expect(
          server.requests,
          equals([
            'media.divine.video init',
            'media.divine.video PUT',
            'media.divine.video init',
          ]),
        );
      });

      test('keeps a larger image from falling back to a direct PUT', () async {
        advertise(1);

        final result = await service.uploadImageBytes(
          bytes: img.encodePng(img.Image(width: 2, height: 3)),
          nostrPubkey: _pubkey,
        );

        expect(result.success, isFalse);
        expect(server.requests, equals(['media.divine.video init']));
      });

      test('retries a larger image after a rate-limited chunk', () async {
        advertise(1);
        server
          ..initStatus = 200
          ..chunkStatus = 429
          ..onChunk = (chunk) async {
            if (chunk == 2) server.chunkStatus = 204;
          };

        final result = await service.uploadImageBytes(
          bytes: img.encodePng(img.Image(width: 2, height: 3)),
          nostrPubkey: _pubkey,
        );

        expect(result.success, isTrue);
        expect(server.requests, [
          'media.divine.video init',
          'media.divine.video chunk 1',
          'media.divine.video init',
          'media.divine.video chunk 2',
          'media.divine.video complete',
        ]);
      });

      test('keeps a larger encrypted file from falling back to a direct '
          'PUT', () async {
        advertise(1);

        final result = await service.uploadEncryptedFile(
          ciphertextFile: videoOf(2),
        );

        expect(result.success, isFalse);
        expect(server.requests, equals(['media.divine.video init']));
      });
    });

    group('a rejected session', () {
      for (final status in [400, 409, 500]) {
        test('keeps the $status when the file is too large for a direct '
            'PUT', () async {
          server
            ..initStatus = status
            ..capabilityHeaders = {
              DivineUploadHeaders.directUploadMaxBytes: ['1'],
            };

          final result = await upload(videoOf(2 * _mebibyte));

          expect(result.success, isFalse);
          expect(result.statusCode, equals(status));
          expect(server.requests, equals(['media.divine.video init']));
        });
      }
    });

    group('a default server that is not a Divine one', () {
      setUp(
        () => service = BlossomUploadService(
          authProvider: auth,
          dio: Dio()..httpClientAdapter = server,
          defaultServerUrl: 'https://blossom.example',
          sleep: (_) async {},
        ),
      );

      test('keeps the status of a rejected session', () async {
        server.initStatus = 400;

        final result = await upload(videoOf(1), useBackgroundFirst: false);

        expect(result.success, isFalse);
        expect(result.statusCode, equals(400));
        expect(server.requests, equals(['blossom.example init']));
      });

      test('leaves the retry policy no status to give up on when a chunk '
          'keeps failing', () async {
        server.chunkStatus = 520;

        final result = await upload(videoOf(1), useBackgroundFirst: false);

        expect(result.success, isFalse);
        expect(result.statusCode, isNull);
        expect(server.requests.last, startsWith('blossom.example chunk'));
      });
    });

    test('a chunk the server keeps failing leaves the retry policy no status '
        'to give up on', () async {
      server
        ..chunkStatus = 520
        ..capabilityHeaders = {
          DivineUploadHeaders.directUploadMaxBytes: ['1'],
        };

      final result = await upload(videoOf(2), useBackgroundFirst: false);

      expect(result.success, isFalse);
      expect(result.statusCode, isNull);
    });

    group('an OS transfer left by an earlier attempt', () {
      test('reuses a transfer that finishes while signing the retry', () async {
        useCustomServer();
        auth.onSign = () async {
          transport.bufferedEvent = const BlossomBackgroundTransferEvent(
            taskId: 'task-1',
            status: BlossomBackgroundTransferStatus.completed,
            httpStatusCode: 200,
            responseBody: '{"url": "https://blossom.example/finished"}',
          );
        };

        final result = await upload(videoOf(1), directUploadThresholdBytes: 0);

        expect(result.url, 'https://blossom.example/finished');
        expect(transport.enqueuedTaskIds, isEmpty);
        expect(server.requests, isEmpty);
        expect(monitor.outcomes[enqueueTraceName], 'reused');
      });

      for (final useBackgroundFirst in [true, false]) {
        test('reuses a stored blob after a buffered 409 '
            '(useBackgroundFirst: $useBackgroundFirst)', () async {
          transport.bufferedEvent = const BlossomBackgroundTransferEvent(
            taskId: 'task-1',
            status: BlossomBackgroundTransferStatus.failed,
            httpStatusCode: 409,
          );

          final result = await upload(
            videoOf(1),
            useBackgroundFirst: useBackgroundFirst,
          );

          expect(result.success, isTrue);
          expect(result.url, equals('$_divineServer/${result.videoId}'));
          expect(transport.enqueuedTaskIds, isEmpty);
          expect(server.requests, isEmpty);
        });
      }

      test('is reused by a retry when it finished', () async {
        transport.bufferedEvent = const BlossomBackgroundTransferEvent(
          taskId: 'task-1',
          status: BlossomBackgroundTransferStatus.completed,
          httpStatusCode: 200,
          responseBody: '{"url": "https://media.divine.video/finished"}',
        );

        final result = await upload(videoOf(1), useBackgroundFirst: false);

        expect(result.success, isTrue);
        expect(result.url, equals('https://media.divine.video/finished'));
        expect(server.requests, isEmpty);
      });

      test('is logged when it failed, and the video is sent again', () async {
        await LogCaptureService().clearAllLogs();
        transport.bufferedEvent = const BlossomBackgroundTransferEvent(
          taskId: 'task-1',
          status: BlossomBackgroundTransferStatus.failed,
          httpStatusCode: 413,
          responseBody: 'too large',
        );

        final result = await upload(videoOf(1), useBackgroundFirst: false);

        expect(result.success, isTrue);
        expect(server.requests.last, equals('media.divine.video complete'));
        expect(
          warnings(),
          contains(
            allOf(
              startsWith('Background upload failed: task task-1'),
              contains('HTTP 413'),
              endsWith('response: too large'),
            ),
          ),
        );
      });

      test('is not confused with one that failed in this attempt', () async {
        await LogCaptureService().clearAllLogs();
        transport.outcome = BlossomBackgroundTransferStatus.failed;

        final result = await upload(videoOf(1));

        expect(result.success, isTrue);
        expect(transport.enqueuedTaskIds, equals(['task-1']));
        expect(
          warnings().where((log) => log.startsWith('Background upload failed')),
          hasLength(1),
        );
      });

      test('is cancelled before the first chunk when it did not', () async {
        late List<String> cancelledByFirstChunk;
        server.onChunk = (_) async {
          cancelledByFirstChunk = [...transport.cancelledTaskIds];
        };

        final result = await upload(videoOf(1), useBackgroundFirst: false);

        expect(result.success, isTrue);
        expect(cancelledByFirstChunk, equals(['task-1']));
      });

      test('does not block the upload when it cannot be cancelled', () async {
        transport.throwOnCancel = true;

        final result = await upload(videoOf(1), useBackgroundFirst: false);

        expect(result.success, isTrue);
        expect(server.requests.last, equals('media.divine.video complete'));
      });
    });

    group('cancelBackgroundUpload', () {
      Future<void> stopDuringFirstChunk(int chunk) async {
        if (chunk == 1) await service.cancelBackgroundUpload('task-1');
      }

      for (final timeout in [const Duration(minutes: 10), null]) {
        test('stops a chunked transfer without trying anything else '
            '(resumableTimeout: $timeout)', () async {
          useCustomServer();
          await warmUp();
          server.onChunk = stopDuringFirstChunk;

          final result = await upload(
            videoOf(3 * _mebibyte),
            resumableTimeout: timeout,
          );

          expect(result.success, isFalse);
          expect(
            result.failureReason,
            equals(BlossomUploadFailureReason.cancelled),
          );
          expect(
            server.requests,
            equals(['blossom.example init', 'blossom.example chunk 1']),
          );
          expect(
            monitor.outcomes[uploadTraceName],
            equals('error:cancelled'),
          );
        });
      }

      test(
        'keeps a video that is still being signed from reaching the OS',
        () async {
          auth.onSign = () => service.cancelBackgroundUpload('task-1');

          final result = await upload(videoOf(1));

          expect(
            result.failureReason,
            equals(BlossomUploadFailureReason.cancelled),
          );
          expect(transport.enqueuedTaskIds, isEmpty);
          expect(server.requests, isEmpty);
          expect(monitor.outcomes[enqueueTraceName], equals('error:cancelled'));
        },
      );

      test('stops a transfer that the OS is still taking over', () async {
        transport.onEnqueue = () => service.cancelBackgroundUpload('task-1');

        final result = await upload(videoOf(1));

        expect(transport.enqueuedTaskIds, equals(['task-1']));
        expect(
          result.failureReason,
          equals(BlossomUploadFailureReason.cancelled),
        );
        expect(server.requests, isEmpty);
      });

      test('stops the chunked transfer that follows a failed OS one', () async {
        transport.outcome = BlossomBackgroundTransferStatus.failed;
        server.onChunk = stopDuringFirstChunk;

        final result = await upload(videoOf(_mebibyte));

        expect(transport.enqueuedTaskIds, equals(['task-1']));
        expect(
          result.failureReason,
          equals(BlossomUploadFailureReason.cancelled),
        );
        expect(server.requests.last, equals('media.divine.video chunk 1'));
      });

      test('stops an immediate retry even while the stopped attempt is still '
          'unwinding', () async {
        final video = videoOf(3 * _mebibyte);
        final chunkStarted = [Completer<void>(), Completer<void>()];
        final answers = Completer<void>();
        server.onChunk = (chunk) {
          chunkStarted[chunk - 1].complete();
          return answers.future;
        };

        final stopped = upload(video);
        await chunkStarted[0].future;
        final stop = service.cancelBackgroundUpload('task-1');
        final retried = upload(video);
        await stop;
        expect(
          (await stopped).failureReason,
          equals(BlossomUploadFailureReason.cancelled),
        );

        await chunkStarted[1].future;
        await service.cancelBackgroundUpload('task-1');
        expect(
          (await retried).failureReason,
          equals(BlossomUploadFailureReason.cancelled),
        );
        answers.complete();
      });

      test('stops both transfers when two callers share a task id', () async {
        final video = videoOf(2 * _mebibyte);
        final firstChunk = Completer<void>();
        final secondChunk = Completer<void>();
        final release = Completer<void>();
        server.onChunk = (chunk) {
          if (chunk == 1) firstChunk.complete();
          if (chunk == 2) secondChunk.complete();
          return release.future;
        };

        final first = upload(video);
        await firstChunk.future;
        final second = upload(video);
        await secondChunk.future;
        await service.cancelBackgroundUpload('task-1');
        release.complete();

        for (final result in await Future.wait([first, second])) {
          expect(result.failureReason, BlossomUploadFailureReason.cancelled);
        }
        expect(server.requests, hasLength(4));
      });

      test('leaves other uploads running', () async {
        server.onChunk = (_) => service.cancelBackgroundUpload('task-2');

        final result = await upload(videoOf(2 * _mebibyte));

        expect(result.success, isTrue);
        expect(server.requests.last, equals('media.divine.video complete'));
      });
    });
  });
}
