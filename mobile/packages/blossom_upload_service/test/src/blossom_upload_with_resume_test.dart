// ABOUTME: Tests for uploadVideoWithResume, the OS-first-then-resumable
// ABOUTME: combined upload path that prevents re-sending the whole file.

import 'dart:async';
import 'dart:io';

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockAuthProvider extends Mock implements BlossomAuthProvider {}

class _MockDio extends Mock implements Dio {
  _MockDio() {
    // The server fails a POST unless a test stubs a response.
    when(
      () => post<dynamic>(
        any(),
        cancelToken: any(named: 'cancelToken'),
        data: any(named: 'data'),
        options: any(named: 'options'),
      ),
    ).thenThrow(
      DioException.badResponse(
        statusCode: 500,
        requestOptions: RequestOptions(),
        response: Response(requestOptions: RequestOptions(), statusCode: 500),
      ),
    );
  }
}

/// Holds the network request open while the test advances the fake clock.
class _StalledUpload extends BlossomUploadService {
  _StalledUpload({required super.authProvider, required super.dio});

  late CancelToken token;
  late void Function(double) report;

  @override
  Future<BlossomUploadResult> uploadVideo({
    required File videoFile,
    required String nostrPubkey,
    required String title,
    required String? proofManifestJson,
    required String? description,
    required List<String>? hashtags,
    BlossomResumableUploadSession? resumableSession,
    void Function(BlossomResumableUploadSession)? onResumableSessionUpdated,
    void Function(double)? onProgress,
    CancelToken? cancelToken,
    void Function()? onTransferStart,
  }) {
    token = cancelToken!;
    report = onProgress!;
    return Completer<BlossomUploadResult>().future;
  }
}

/// The terminal state a [_FakeTransport] drives its OS-backed PUT to.
enum _FakeOutcome { completed, failed, cancelled }

/// A controllable [BlossomBackgroundTransport] that records enqueue/cancel
/// calls and drives the OS-backed whole-file PUT to a chosen terminal state,
/// optionally after a delay so a test can model an OS transfer that outlasts a
/// short resumable timeout.
class _FakeTransport implements BlossomBackgroundTransport {
  _FakeTransport({
    bool completeSuccessfully = true,
    _FakeOutcome? outcome,
    this.completionDelay,
  }) : outcome =
           outcome ??
           (completeSuccessfully
               ? _FakeOutcome.completed
               : _FakeOutcome.failed);

  final _FakeOutcome outcome;
  final Duration? completionDelay;
  final List<String> enqueuedTaskIds = <String>[];
  final List<String> cancelledTaskIds = <String>[];
  final StreamController<BlossomBackgroundTransferEvent> _controller =
      StreamController<BlossomBackgroundTransferEvent>.broadcast();

  @override
  Stream<BlossomBackgroundTransferEvent> get events => _controller.stream;

  @override
  Future<void> enqueue({
    required String taskId,
    required String url,
    required String method,
    required Map<String, String> headers,
    required String filePath,
  }) async {
    if (throwOnEnqueue) throw StateError('transport rejected the hand-off');
    enqueuedTaskIds.add(taskId);
    void emit() {
      if (_controller.isClosed) return;
      _controller.add(_terminalEvent(taskId));
    }

    final delay = completionDelay;
    if (delay == null) {
      emit();
    } else {
      Timer(delay, emit);
    }
  }

  BlossomBackgroundTransferEvent _terminalEvent(String taskId) {
    switch (outcome) {
      case _FakeOutcome.completed:
        return BlossomBackgroundTransferEvent(
          taskId: taskId,
          status: BlossomBackgroundTransferStatus.completed,
          progress: 1,
          httpStatusCode: 200,
          responseBody:
              '{"url":"https://media.divine.video/bg-final",'
              '"fallbackUrl":"https://media.divine.video/bg-final"}',
        );
      case _FakeOutcome.failed:
        return BlossomBackgroundTransferEvent(
          taskId: taskId,
          status: BlossomBackgroundTransferStatus.failed,
          error: 'network drop',
        );
      case _FakeOutcome.cancelled:
        return BlossomBackgroundTransferEvent(
          taskId: taskId,
          status: BlossomBackgroundTransferStatus.cancelled,
        );
    }
  }

  @override
  Future<void> cancel(String taskId) async {
    cancelledTaskIds.add(taskId);
  }

  /// Terminal event the OS finished while the app was dead, handed back on
  /// the next launch instead of re-uploading. `null` means nothing buffered.
  BlossomBackgroundTransferEvent? bufferedTerminalEvent;

  /// Makes [enqueue] throw, modelling a transport that rejects the hand-off.
  bool throwOnEnqueue = false;

  /// Makes [takeBufferedTerminalEvent] throw, modelling a platform channel
  /// that fails during startup reconciliation — before the hand-off, so the
  /// throw escapes the whole method instead of becoming a result.
  bool throwOnTakeBuffered = false;

  @override
  Future<BlossomBackgroundTransferEvent?> takeBufferedTerminalEvent(
    String taskId,
  ) async {
    if (throwOnTakeBuffered) {
      throw StateError('transport channel failed');
    }
    return bufferedTerminalEvent;
  }
}

/// Records every trace handed out, so a test can assert which trace names were
/// used and how each one was tagged.
class _RecordingPerformanceMonitor implements BlossomPerformanceMonitor {
  final traces = <_RecordedTrace>[];

  _RecordedTrace? named(String traceName) =>
      traces.where((t) => t.name == traceName).firstOrNull;

  @override
  BlossomPerformanceTrace startOperationTrace(String traceName) {
    final trace = _RecordedTrace(traceName);
    traces.add(trace);
    return trace;
  }
}

class _RecordedTrace implements BlossomPerformanceTrace {
  _RecordedTrace(this.name);

  final String name;
  final attributes = <String, String>{};
  final metrics = <String, int>{};
  bool stopped = false;

  @override
  void putAttribute(String attribute, String value) =>
      attributes[attribute] = value;

  @override
  void setMetric(String metricName, int value) => metrics[metricName] = value;

  @override
  Future<void> stop() async => stopped = true;
}

/// A performance monitor whose [startOperationTrace] throws on the first call
/// and succeeds thereafter. The first call is from uploadVideoInBackground (the
/// OS-first attempt); the throw makes it propagate out of that method before
/// its internal try/catch, exercising the defensive catch in
/// uploadVideoWithResume. The subsequent resumable uploadVideo path then gets
/// a working trace so it can complete normally.
class _ThrowingPerformanceMonitor implements BlossomPerformanceMonitor {
  var _calls = 0;

  @override
  BlossomPerformanceTrace startOperationTrace(String traceName) {
    _calls++;
    if (_calls == 1) {
      throw Exception('perf monitor unavailable');
    }
    return const NoOpPerformanceTrace();
  }
}

const _testServer = 'https://media.divine.video';
const _testPublicKey =
    '0223456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(Options());
    registerFallbackValue(CancelToken());
  });

  late _MockAuthProvider auth;
  late _MockDio dio;
  late Directory tempDir;
  late File videoFile;

  setUp(() async {
    SharedPreferences.setMockInitialValues(const <String, Object>{});

    auth = _MockAuthProvider();
    dio = _MockDio();

    when(() => auth.isAuthenticated).thenReturn(true);
    when(
      () => auth.createAndSignEvent(
        kind: any(named: 'kind'),
        content: any(named: 'content'),
        tags: any(named: 'tags'),
      ),
    ).thenAnswer(
      (_) async => const BlossomSignedEvent(
        json: {
          'id': 'test',
          'pubkey': _testPublicKey,
          'created_at': 0,
          'kind': 24242,
          'tags': <List<String>>[],
          'content': 'Upload video to Blossom server',
          'sig': 'test',
        },
      ),
    );

    tempDir = await Directory.systemTemp.createTemp('blossom_resume_test_');
    // 8-byte file → two 4-byte chunks in the resumable path.
    videoFile = File('${tempDir.path}/video.mp4')
      ..writeAsBytesSync(List<int>.generate(8, (i) => i));
  });

  tearDown(() async => tempDir.delete(recursive: true));

  /// Stubs the resumable capability HEAD + init POST + complete POST on [dio].
  /// The caller is responsible for stubbing `dio.put` for chunk PUTs.
  void stubResumableControlPlane({required String uploadId}) {
    // Capability HEAD — advertises resumable sessions.
    when(
      () => dio.head<dynamic>(
        any(),
        options: any(named: 'options'),
        cancelToken: any(named: 'cancelToken'),
      ),
    ).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(path: '/upload'),
        statusCode: 200,
        headers: Headers.fromMap({
          DivineUploadHeaders.extensions: [
            DivineUploadExtensions.resumableSessions,
          ],
          DivineUploadHeaders.controlHost: [_testServer],
          DivineUploadHeaders.dataHost: ['https://upload.divine.video'],
        }),
      ),
    );

    // init + complete POSTs.
    when(
      () => dio.post<dynamic>(
        any(),
        cancelToken: any(named: 'cancelToken'),
        data: any(named: 'data'),
        options: any(named: 'options'),
      ),
    ).thenAnswer((invocation) async {
      final url = invocation.positionalArguments.first as String;
      if (url.endsWith('/upload/init')) {
        return Response(
          requestOptions: RequestOptions(path: '/upload/init'),
          statusCode: 200,
          data: {
            'uploadId': uploadId,
            'uploadUrl': 'https://upload.divine.video/sessions/$uploadId',
            'chunkSize': 4,
            'nextOffset': 0,
            'requiredHeaders': {'Authorization': 'Bearer session-token'},
          },
        );
      }
      if (url.endsWith('/upload/$uploadId/complete')) {
        return Response(
          requestOptions: RequestOptions(path: '/upload/$uploadId/complete'),
          statusCode: 200,
          data: {
            'url': '$_testServer/final',
            'fallbackUrl': '$_testServer/final',
          },
        );
      }
      throw StateError('Unexpected POST url: $url');
    });
  }

  group('uploadVideoWithResume', () {
    test(
      'fresh upload succeeds via OS-first PUT and never touches resumable',
      () async {
        final transport = _FakeTransport();
        final service = BlossomUploadService(
          authProvider: auth,
          dio: dio,
          defaultServerUrl: _testServer,
          backgroundTransport: transport,
        );

        final result = await service.uploadVideoWithResume(
          videoFile: videoFile,
          nostrPubkey: _testPublicKey,
          taskId: 'task-1',
          title: 'OS-first success',
          description: null,
          hashtags: null,
          proofManifestJson: null,
        );

        expect(result.success, isTrue);
        expect(transport.enqueuedTaskIds, equals(['task-1']));

        // The resumable control plane was never reached: no HEAD /upload
        // capability probe, no POST /upload/init.
        verifyNever(
          () => dio.head<dynamic>(
            any(),
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
          ),
        );
        verifyNever(
          () => dio.post<dynamic>(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
          ),
        );
      },
    );

    test(
      'fresh upload whose OS PUT fails falls back to chunked resumable',
      () async {
        final transport = _FakeTransport(completeSuccessfully: false);
        final service = BlossomUploadService(
          authProvider: auth,
          dio: dio,
          defaultServerUrl: _testServer,
          backgroundTransport: transport,
        );

        stubResumableControlPlane(uploadId: 'up_fb');

        // Chunk PUTs — two 4-byte chunks, succeed immediately.
        when(
          () => dio.put<dynamic>(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
            onSendProgress: any(named: 'onSendProgress'),
            cancelToken: any(named: 'cancelToken'),
          ),
        ).thenAnswer((invocation) async {
          final options = invocation.namedArguments[#options] as Options;
          final contentRange = options.headers?['Content-Range'] as String;
          final nextOffset = switch (contentRange) {
            'bytes 0-3/8' => '4',
            'bytes 4-7/8' => '8',
            _ => throw StateError('Unexpected range: $contentRange'),
          };
          return Response(
            requestOptions: RequestOptions(path: '/sessions/up_fb'),
            statusCode: 204,
            headers: Headers.fromMap({
              DivineUploadHeaders.uploadOffset: [nextOffset],
            }),
          );
        });

        final result = await service.uploadVideoWithResume(
          videoFile: videoFile,
          nostrPubkey: _testPublicKey,
          taskId: 'task-2',
          title: 'OS-first fails, resumable fallback',
          description: null,
          hashtags: null,
          proofManifestJson: null,
        );

        expect(result.success, isTrue);
        // The OS attempt was enqueued...
        expect(transport.enqueuedTaskIds, equals(['task-2']));
        // ...and the resumable fallback was reached.
        verify(
          () => dio.head<dynamic>(
            any(),
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
          ),
        ).called(1);
        verify(
          () => dio.put<dynamic>(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
            onSendProgress: any(named: 'onSendProgress'),
            cancelToken: any(named: 'cancelToken'),
          ),
        ).called(2);
      },
    );

    test('OS-first success reports only the enqueue trace', () async {
      final monitor = _RecordingPerformanceMonitor();
      final transport = _FakeTransport();
      final service = BlossomUploadService(
        authProvider: auth,
        dio: dio,
        defaultServerUrl: _testServer,
        backgroundTransport: transport,
        performanceMonitor: monitor,
      );

      final result = await service.uploadVideoWithResume(
        videoFile: videoFile,
        nostrPubkey: _testPublicKey,
        taskId: 'task-trace-os',
        title: 'OS-first success',
        description: null,
        hashtags: null,
        proofManifestJson: null,
      );

      expect(result.success, isTrue);

      // The OS leg measures the handoff only, so it must not report under the
      // whole-transfer name — that blend is what made the old distribution
      // unreadable (#7119).
      expect(monitor.traces.map((t) => t.name), equals([enqueueTraceName]));

      final enqueue = monitor.named(enqueueTraceName)!;
      expect(enqueue.stopped, isTrue);
      expect(enqueue.attributes['outcome'], 'success');
      expect(enqueue.metrics['file_size_bytes'], 8);
    });

    test(
      'OS-first failure reports the enqueue trace and a separate upload trace',
      () async {
        final monitor = _RecordingPerformanceMonitor();
        final transport = _FakeTransport(completeSuccessfully: false);
        final service = BlossomUploadService(
          authProvider: auth,
          dio: dio,
          defaultServerUrl: _testServer,
          backgroundTransport: transport,
          performanceMonitor: monitor,
        );

        stubResumableControlPlane(uploadId: 'up_trace');
        when(
          () => dio.put<dynamic>(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
            onSendProgress: any(named: 'onSendProgress'),
            cancelToken: any(named: 'cancelToken'),
          ),
        ).thenAnswer((invocation) async {
          final options = invocation.namedArguments[#options] as Options;
          final contentRange = options.headers?['Content-Range'] as String;
          final nextOffset = switch (contentRange) {
            'bytes 0-3/8' => '4',
            'bytes 4-7/8' => '8',
            _ => throw StateError('Unexpected range: $contentRange'),
          };
          return Response(
            requestOptions: RequestOptions(path: '/sessions/up_trace'),
            statusCode: 204,
            headers: Headers.fromMap({
              DivineUploadHeaders.uploadOffset: [nextOffset],
            }),
          );
        });

        final result = await service.uploadVideoWithResume(
          videoFile: videoFile,
          nostrPubkey: _testPublicKey,
          taskId: 'task-trace-fallback',
          title: 'OS-first fails, resumable fallback',
          description: null,
          hashtags: null,
          proofManifestJson: null,
        );

        expect(result.success, isTrue);

        // Two legs ran, so two independently named traces are reported. Under
        // the name-keyed API these shared one name and one bucket.
        expect(
          monitor.traces.map((t) => t.name),
          equals([enqueueTraceName, uploadTraceName]),
        );

        // The enqueue itself succeeded — the OS transfer failed afterwards,
        // which this trace deliberately does not span.
        expect(
          monitor.named(enqueueTraceName)!.attributes['outcome'],
          'success',
        );

        final upload = monitor.named(uploadTraceName)!;
        expect(upload.stopped, isTrue);
        expect(upload.attributes['outcome'], 'success');
      },
    );

    test(
      'a failed in-process upload is tagged with its failure reason',
      () async {
        final monitor = _RecordingPerformanceMonitor();
        final service = BlossomUploadService(
          authProvider: auth,
          dio: dio,
          defaultServerUrl: _testServer,
          performanceMonitor: monitor,
        );

        when(
          () => dio.head<dynamic>(
            any(),
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
          ),
        ).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/'),
            type: DioExceptionType.connectionTimeout,
          ),
        );
        when(
          () => dio.put<dynamic>(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
            onSendProgress: any(named: 'onSendProgress'),
            cancelToken: any(named: 'cancelToken'),
          ),
        ).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/'),
            type: DioExceptionType.connectionTimeout,
          ),
        );

        final result = await service.uploadVideo(
          videoFile: videoFile,
          nostrPubkey: _testPublicKey,
          title: 'doomed',
          description: null,
          hashtags: null,
          proofManifestJson: null,
        );

        expect(result.success, isFalse);

        // Without this attribute a two-minute timeout and an eight-second
        // success sit in the same duration distribution (#7121).
        final upload = monitor.named(uploadTraceName)!;
        expect(upload.stopped, isTrue);
        expect(upload.attributes['outcome'], 'error:network');
      },
    );

    test('a cancelled OS transfer keeps its enqueue tagged success', () async {
      final monitor = _RecordingPerformanceMonitor();
      final transport = _FakeTransport(outcome: _FakeOutcome.cancelled);
      final service = BlossomUploadService(
        authProvider: auth,
        dio: dio,
        defaultServerUrl: _testServer,
        backgroundTransport: transport,
        performanceMonitor: monitor,
      );

      final result = await service.uploadVideoWithResume(
        videoFile: videoFile,
        nostrPubkey: _testPublicKey,
        taskId: 'task-cancel',
        title: 'cancelled',
        description: null,
        hashtags: null,
        proofManifestJson: null,
      );

      expect(result.success, isFalse);
      // The hand-off itself succeeded; the cancel lands on the OS leg, which
      // this trace deliberately does not span. A cancel therefore never
      // reaches the `outcome` attribute at all — it cannot inflate the error
      // rate, so it needs no value of its own.
      expect(monitor.named(enqueueTraceName)!.attributes['outcome'], 'success');
      // The cancel is terminal, so no fallback leg runs and no second trace
      // is opened.
      expect(monitor.traces.map((t) => t.name), equals([enqueueTraceName]));
    });

    test(
      'a claimed buffered transfer is tagged as reused, not enqueued',
      () async {
        final monitor = _RecordingPerformanceMonitor();
        final transport = _FakeTransport()
          ..bufferedTerminalEvent = const BlossomBackgroundTransferEvent(
            taskId: 'task-buffered',
            status: BlossomBackgroundTransferStatus.completed,
            progress: 1,
            httpStatusCode: 200,
            responseBody:
                '{"url":"https://media.divine.video/buffered",'
                '"fallbackUrl":"https://media.divine.video/buffered"}',
          );
        final service = BlossomUploadService(
          authProvider: auth,
          dio: dio,
          defaultServerUrl: _testServer,
          backgroundTransport: transport,
          performanceMonitor: monitor,
        );

        final result = await service.uploadVideoWithResume(
          videoFile: videoFile,
          nostrPubkey: _testPublicKey,
          taskId: 'task-buffered',
          title: 'reclaimed after relaunch',
          description: null,
          hashtags: null,
          proofManifestJson: null,
        );

        expect(result.success, isTrue);
        // No hand-off happened — the OS finished it while the app was dead.
        // Reporting it as a fast enqueue would understate the real
        // distribution.
        expect(
          monitor.named(enqueueTraceName)!.attributes['outcome'],
          'reused',
        );
        expect(transport.enqueuedTaskIds, isEmpty);
      },
    );

    test(
      'a transport that rejects the hand-off is tagged as a failure',
      () async {
        final monitor = _RecordingPerformanceMonitor();
        final transport = _FakeTransport()..throwOnEnqueue = true;
        final service = BlossomUploadService(
          authProvider: auth,
          dio: dio,
          defaultServerUrl: _testServer,
          backgroundTransport: transport,
          performanceMonitor: monitor,
        );

        stubResumableControlPlane(uploadId: 'up_throw');
        when(
          () => dio.put<dynamic>(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
            onSendProgress: any(named: 'onSendProgress'),
            cancelToken: any(named: 'cancelToken'),
          ),
        ).thenAnswer((invocation) async {
          final options = invocation.namedArguments[#options] as Options;
          final contentRange = options.headers?['Content-Range'] as String;
          final nextOffset = switch (contentRange) {
            'bytes 0-3/8' => '4',
            'bytes 4-7/8' => '8',
            _ => throw StateError('Unexpected range: $contentRange'),
          };
          return Response(
            requestOptions: RequestOptions(path: '/sessions/up_throw'),
            statusCode: 204,
            headers: Headers.fromMap({
              DivineUploadHeaders.uploadOffset: [nextOffset],
            }),
          );
        });

        final result = await service.uploadVideoWithResume(
          videoFile: videoFile,
          nostrPubkey: _testPublicKey,
          taskId: 'task-enqueue-throws',
          title: 'hand-off rejected',
          description: null,
          hashtags: null,
          proofManifestJson: null,
        );

        expect(result.success, isTrue, reason: 'the fallback leg carries it');

        // The throw is caught and converted to a result, so this is a
        // returned failure with an unclassifiable reason — not `error:threw`,
        // which is reserved for an operation that produced no result at all.
        expect(
          monitor.named(enqueueTraceName)!.attributes['outcome'],
          'error:unknown',
        );
        expect(monitor.named(enqueueTraceName)!.stopped, isTrue);
      },
    );

    test('a throw before the hand-off is tagged error:threw', () async {
      // The one outcome value no other test reaches. It is only produced by
      // the outer `finally`, which needs the body to escape with no result at
      // all — every deliberate exit assigns one and tags itself. A transport
      // that fails during startup reconciliation does exactly that.
      final monitor = _RecordingPerformanceMonitor();
      final transport = _FakeTransport()..throwOnTakeBuffered = true;
      final service = BlossomUploadService(
        authProvider: auth,
        dio: dio,
        defaultServerUrl: _testServer,
        backgroundTransport: transport,
        performanceMonitor: monitor,
      );

      await expectLater(
        service.uploadVideoInBackground(
          videoFile: videoFile,
          taskId: 'task-throws',
          proofManifestJson: null,
        ),
        throwsA(isA<StateError>()),
      );

      final enqueue = monitor.named(enqueueTraceName)!;
      expect(enqueue.stopped, isTrue);
      expect(enqueue.attributes['outcome'], 'error:threw');
      expect(transport.enqueuedTaskIds, isEmpty);
    });

    test('an unreachable signer is tagged on the enqueue trace', () async {
      // Signing fails, so no auth header can be built and the hand-off never
      // happens. Called directly rather than through uploadVideoWithResume so
      // the fallback leg does not open a second trace over the same failure.
      when(
        () => auth.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
        ),
      ).thenAnswer((_) async => null);

      final monitor = _RecordingPerformanceMonitor();
      final transport = _FakeTransport();
      final service = BlossomUploadService(
        authProvider: auth,
        dio: dio,
        defaultServerUrl: _testServer,
        backgroundTransport: transport,
        performanceMonitor: monitor,
      );

      final result = await service.uploadVideoInBackground(
        videoFile: videoFile,
        taskId: 'task-no-signer',
        proofManifestJson: null,
      );

      expect(result.failureReason, BlossomUploadFailureReason.authUnavailable);
      expect(
        monitor.named(enqueueTraceName)!.attributes['outcome'],
        'error:authUnavailable',
      );
      expect(transport.enqueuedTaskIds, isEmpty);
    });

    test('an unauthenticated in-process upload opens no trace', () async {
      when(() => auth.isAuthenticated).thenReturn(false);

      final monitor = _RecordingPerformanceMonitor();
      final service = BlossomUploadService(
        authProvider: auth,
        dio: dio,
        defaultServerUrl: _testServer,
        performanceMonitor: monitor,
      );

      final result = await service.uploadVideo(
        videoFile: videoFile,
        nostrPubkey: _testPublicKey,
        title: 'signed out',
        description: null,
        hashtags: null,
        proofManifestJson: null,
      );

      expect(result.failureReason, BlossomUploadFailureReason.auth);
      // An attempt that never reaches the network has no transfer duration to
      // report; timing it would only add near-zero samples to the
      // distribution for the work itself.
      expect(monitor.traces, isEmpty);
    });

    test(
      'when a resumable session already exists, skips the OS PUT and resumes',
      () async {
        final transport = _FakeTransport();
        final service = BlossomUploadService(
          authProvider: auth,
          dio: dio,
          defaultServerUrl: _testServer,
          backgroundTransport: transport,
        );

        // Simulate a session from a prior attempt that committed 4 bytes.
        // HEAD resume returns offset 4, so only the final chunk (4-7) is sent.
        const uploadId = 'up_resume';
        final existingSession = BlossomResumableUploadSession(
          uploadId: uploadId,
          uploadUrl: 'https://upload.divine.video/sessions/$uploadId',
          chunkSize: 4,
          nextOffset: 0,
          expiresAt: DateTime.utc(2099),
          requiredHeaders: {'Authorization': 'Bearer session-token'},
        );

        // Capability HEAD (called by uploadVideo).
        when(
          () => dio.head<dynamic>(
            any(),
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
          ),
        ).thenAnswer((invocation) async {
          final url = invocation.positionalArguments.first as String;
          if (url == '$_testServer/upload') {
            return Response(
              requestOptions: RequestOptions(path: '/upload'),
              statusCode: 200,
              headers: Headers.fromMap({
                DivineUploadHeaders.extensions: [
                  DivineUploadExtensions.resumableSessions,
                ],
              }),
            );
          }
          // HEAD on the session URL → resume offset query.
          if (url == existingSession.uploadUrl) {
            return Response(
              requestOptions: RequestOptions(path: url),
              statusCode: 204,
              headers: Headers.fromMap({
                DivineUploadHeaders.uploadOffset: ['4'],
              }),
            );
          }
          throw StateError('Unexpected HEAD url: $url');
        });

        // complete POST.
        when(
          () => dio.post<dynamic>(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
          ),
        ).thenAnswer((invocation) async {
          final url = invocation.positionalArguments.first as String;
          if (url.endsWith('/upload/$uploadId/complete')) {
            return Response(
              requestOptions: RequestOptions(path: '/complete'),
              statusCode: 200,
              data: {
                'url': '$_testServer/final',
                'fallbackUrl': '$_testServer/final',
              },
            );
          }
          throw StateError('Unexpected POST url: $url');
        });

        // Chunk PUT — only the final chunk should arrive.
        when(
          () => dio.put<dynamic>(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
            onSendProgress: any(named: 'onSendProgress'),
            cancelToken: any(named: 'cancelToken'),
          ),
        ).thenAnswer((invocation) async {
          final options = invocation.namedArguments[#options] as Options;
          final contentRange = options.headers?['Content-Range'] as String;
          expect(
            contentRange,
            equals('bytes 4-7/8'),
            reason: 'resume must upload only the uncommitted tail, not byte 0',
          );
          return Response(
            requestOptions: RequestOptions(path: '/sessions/$uploadId'),
            statusCode: 204,
            headers: Headers.fromMap({
              DivineUploadHeaders.uploadOffset: ['8'],
            }),
          );
        });

        final result = await service.uploadVideoWithResume(
          videoFile: videoFile,
          nostrPubkey: _testPublicKey,
          taskId: 'task-3',
          title: 'resume from existing session',
          description: null,
          hashtags: null,
          proofManifestJson: null,
          resumableSession: existingSession,
        );

        expect(result.success, isTrue);
        // The OS PUT must NOT have been enqueued — existing session means
        // resume-by-offset, never re-run the whole-file PUT.
        expect(transport.enqueuedTaskIds, isEmpty);
        // Only one chunk PUT (the tail), proving byte-level resume.
        verify(
          () => dio.put<dynamic>(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
            onSendProgress: any(named: 'onSendProgress'),
            cancelToken: any(named: 'cancelToken'),
          ),
        ).called(1);
      },
    );

    test(
      'useBackgroundFirst=false skips OS PUT and goes straight to resumable',
      () async {
        final transport = _FakeTransport();
        final service = BlossomUploadService(
          authProvider: auth,
          dio: dio,
          defaultServerUrl: _testServer,
          backgroundTransport: transport,
        );

        stubResumableControlPlane(uploadId: 'up_nobg');

        when(
          () => dio.put<dynamic>(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
            onSendProgress: any(named: 'onSendProgress'),
            cancelToken: any(named: 'cancelToken'),
          ),
        ).thenAnswer((invocation) async {
          final options = invocation.namedArguments[#options] as Options;
          final contentRange = options.headers?['Content-Range'] as String;
          final nextOffset = switch (contentRange) {
            'bytes 0-3/8' => '4',
            'bytes 4-7/8' => '8',
            _ => throw StateError('Unexpected range: $contentRange'),
          };
          return Response(
            requestOptions: RequestOptions(path: '/sessions/up_nobg'),
            statusCode: 204,
            headers: Headers.fromMap({
              DivineUploadHeaders.uploadOffset: [nextOffset],
            }),
          );
        });

        final result = await service.uploadVideoWithResume(
          videoFile: videoFile,
          nostrPubkey: _testPublicKey,
          taskId: 'task-4',
          title: 'no OS first',
          description: null,
          hashtags: null,
          proofManifestJson: null,
          useBackgroundFirst: false,
        );

        expect(result.success, isTrue);
        // OS PUT never enqueued.
        expect(transport.enqueuedTaskIds, isEmpty);
        verify(
          () => dio.put<dynamic>(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
            onSendProgress: any(named: 'onSendProgress'),
            cancelToken: any(named: 'cancelToken'),
          ),
        ).called(2);
      },
    );

    test(
      'session callback emits monotonically increasing offsets during resume',
      () async {
        final transport = _FakeTransport(completeSuccessfully: false);
        final service = BlossomUploadService(
          authProvider: auth,
          dio: dio,
          defaultServerUrl: _testServer,
          backgroundTransport: transport,
        );

        stubResumableControlPlane(uploadId: 'up_cb');

        when(
          () => dio.put<dynamic>(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
            onSendProgress: any(named: 'onSendProgress'),
            cancelToken: any(named: 'cancelToken'),
          ),
        ).thenAnswer((invocation) async {
          final options = invocation.namedArguments[#options] as Options;
          final contentRange = options.headers?['Content-Range'] as String;
          final nextOffset = switch (contentRange) {
            'bytes 0-3/8' => '4',
            'bytes 4-7/8' => '8',
            _ => throw StateError('Unexpected range: $contentRange'),
          };
          return Response(
            requestOptions: RequestOptions(path: '/sessions/up_cb'),
            statusCode: 204,
            headers: Headers.fromMap({
              DivineUploadHeaders.uploadOffset: [nextOffset],
            }),
          );
        });

        final sessionUpdates = <BlossomResumableUploadSession>[];
        final result = await service.uploadVideoWithResume(
          videoFile: videoFile,
          nostrPubkey: _testPublicKey,
          taskId: 'task-5',
          title: 'session callback',
          description: null,
          hashtags: null,
          proofManifestJson: null,
          onResumableSessionUpdated: sessionUpdates.add,
        );

        expect(result.success, isTrue);
        // init reports offset 0, then each chunk reports the next committed
        // offset. This is the persisted progress the next retry resumes from.
        expect(sessionUpdates.map((s) => s.nextOffset), [0, 4, 8]);
      },
    );

    test(
      'OS-first attempt that throws still falls back to chunked resumable',
      () async {
        // uploadVideoInBackground normally returns failures rather than
        // throwing, so to exercise the catch-guard we make
        // startOperationTrace throw (it runs before uploadVideoInBackground's
        // internal try/catch). The publish must still get a resumable retry
        // rather than dying.
        final transport = _FakeTransport();
        final service = BlossomUploadService(
          authProvider: auth,
          dio: dio,
          defaultServerUrl: _testServer,
          backgroundTransport: transport,
          performanceMonitor: _ThrowingPerformanceMonitor(),
        );

        stubResumableControlPlane(uploadId: 'up_throw');

        when(
          () => dio.put<dynamic>(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
            onSendProgress: any(named: 'onSendProgress'),
            cancelToken: any(named: 'cancelToken'),
          ),
        ).thenAnswer((invocation) async {
          final options = invocation.namedArguments[#options] as Options;
          final contentRange = options.headers?['Content-Range'] as String;
          final nextOffset = switch (contentRange) {
            'bytes 0-3/8' => '4',
            'bytes 4-7/8' => '8',
            _ => throw StateError('Unexpected range: $contentRange'),
          };
          return Response(
            requestOptions: RequestOptions(path: '/sessions/up_throw'),
            statusCode: 204,
            headers: Headers.fromMap({
              DivineUploadHeaders.uploadOffset: [nextOffset],
            }),
          );
        });

        final result = await service.uploadVideoWithResume(
          videoFile: videoFile,
          nostrPubkey: _testPublicKey,
          taskId: 'task-throw',
          title: 'OS-first throws',
          description: null,
          hashtags: null,
          proofManifestJson: null,
        );

        expect(result.success, isTrue);
        // The OS attempt never reached enqueue (startOperationTrace threw
        // first), but the resumable fallback still completed successfully.
        expect(transport.enqueuedTaskIds, isEmpty);
        verify(
          () => dio.put<dynamic>(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
            onSendProgress: any(named: 'onSendProgress'),
            cancelToken: any(named: 'cancelToken'),
          ),
        ).called(2);
      },
    );

    testWidgets('a stalled transfer is retryable and drops late progress', (
      tester,
    ) async {
      final service = _StalledUpload(authProvider: auth, dio: dio);
      final progress = <double>[];
      final upload = service.uploadVideoWithResume(
        videoFile: videoFile,
        nostrPubkey: _testPublicKey,
        taskId: 'stalled',
        title: 'Stalled transfer',
        description: null,
        hashtags: null,
        proofManifestJson: null,
        resumableTimeout: const Duration(minutes: 10),
        onProgress: progress.add,
      );
      await tester.pump(const Duration(seconds: 80));
      service.report(0.4);
      await tester.pump(const Duration(seconds: 89));
      expect(service.token.isCancelled, isFalse);
      await tester.pump(const Duration(seconds: 1));
      final result = await upload;
      expect(result.success, isFalse);
      expect(result.failureReason, BlossomUploadFailureReason.network);
      expect(result.isTransientNetworkFailure, isTrue);
      expect(service.token.isCancelled, isTrue);
      service.report(0.7);
      expect(progress, [0.4]);
    });

    test('resumableTimeout does NOT bound the OS-first leg', () async {
      // The OS PUT succeeds only after a delay that far exceeds the tiny
      // resumableTimeout. If a regression wrapped the OS leg in
      // `.timeout(resumableTimeout)`, that timeout would fire first and this
      // upload would fail / fall through to the resumable path. Because the
      // OS leg is deliberately unbounded by resumableTimeout, the delayed OS
      // success is returned and the resumable control plane is never touched.
      final transport = _FakeTransport(
        completionDelay: const Duration(milliseconds: 150),
      );
      final service = BlossomUploadService(
        authProvider: auth,
        dio: dio,
        defaultServerUrl: _testServer,
        backgroundTransport: transport,
      );

      final result = await service.uploadVideoWithResume(
        videoFile: videoFile,
        nostrPubkey: _testPublicKey,
        taskId: 'task-os-slow',
        title: 'slow OS success under short resumable timeout',
        description: null,
        hashtags: null,
        proofManifestJson: null,
        resumableTimeout: const Duration(milliseconds: 5),
      );

      expect(result.success, isTrue);
      expect(transport.enqueuedTaskIds, equals(['task-os-slow']));
      // Resumable leg never reached: the OS leg outlived resumableTimeout and
      // still won, proving resumableTimeout did not cut it.
      verifyNever(
        () => dio.head<dynamic>(
          any(),
          options: any(named: 'options'),
          cancelToken: any(named: 'cancelToken'),
        ),
      );
    });

    test(
      'resumableTimeout bounds the in-process resumable leg when reached',
      () async {
        // OS PUT fails, so the request falls through to the in-process
        // resumable leg. That leg hangs (the chunk PUT never completes), so the
        // only way this returns is via resumableTimeout firing. If a regression
        // dropped the `.timeout(resumableTimeout)`, the hung PUT would never
        // resolve and no TimeoutException would surface.
        final transport = _FakeTransport(completeSuccessfully: false);
        final service = BlossomUploadService(
          authProvider: auth,
          dio: dio,
          defaultServerUrl: _testServer,
          backgroundTransport: transport,
        );

        stubResumableControlPlane(uploadId: 'up_to');

        // Chunk PUT hangs forever — the resumable leg cannot finish on its own.
        CancelToken? token;
        when(
          () => dio.put<dynamic>(
            any(),
            cancelToken: any(named: 'cancelToken'),
            data: any(named: 'data'),
            options: any(named: 'options'),
            onSendProgress: any(named: 'onSendProgress'),
          ),
        ).thenAnswer((invocation) {
          token = invocation.namedArguments[#cancelToken] as CancelToken?;
          return Completer<Response<dynamic>>().future;
        });

        await expectLater(
          service.uploadVideoWithResume(
            videoFile: videoFile,
            nostrPubkey: _testPublicKey,
            taskId: 'task-to',
            title: 'resumable timeout',
            description: null,
            hashtags: null,
            proofManifestJson: null,
            resumableTimeout: const Duration(milliseconds: 50),
          ),
          throwsA(isA<TimeoutException>()),
        );
        expect(token?.isCancelled, isTrue);
      },
    );

    test(
      'OS-first cancellation is terminal and never falls back to resumable',
      () async {
        // Reproduces #6086: a user pause/cancel tears down the OS transfer,
        // which emits a `cancelled` terminal event. uploadVideoWithResume must
        // surface that cancellation terminally — NOT re-upload the whole file
        // via the resumable/chunked path, which would later overwrite the
        // paused/cancelled state with a spurious success.
        final transport = _FakeTransport(outcome: _FakeOutcome.cancelled);
        final service = BlossomUploadService(
          authProvider: auth,
          dio: dio,
          defaultServerUrl: _testServer,
          backgroundTransport: transport,
        );

        final result = await service.uploadVideoWithResume(
          videoFile: videoFile,
          nostrPubkey: _testPublicKey,
          taskId: 'task-cancel',
          title: 'user cancelled mid-upload',
          description: null,
          hashtags: null,
          proofManifestJson: null,
        );

        expect(result.success, isFalse);
        expect(
          result.failureReason,
          equals(BlossomUploadFailureReason.cancelled),
        );
        // The OS attempt was enqueued...
        expect(transport.enqueuedTaskIds, equals(['task-cancel']));
        // ...but the chunked resumable path was never touched: no capability
        // HEAD, no init/complete POST, no chunk PUT.
        verifyNever(
          () => dio.head<dynamic>(
            any(),
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
          ),
        );
        verifyNever(
          () => dio.post<dynamic>(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
          ),
        );
        verifyNever(
          () => dio.put<dynamic>(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
            onSendProgress: any(named: 'onSendProgress'),
            cancelToken: any(named: 'cancelToken'),
          ),
        );
      },
    );

    test(
      'fresh video larger than default 1 MiB threshold skips OS-first PUT '
      'and starts directly on chunked resumable',
      () async {
        const totalBytes =
            BlossomUploadService.defaultResumableThresholdBytes + 1;
        const chunkSize = 1024 * 1024;
        final largeFile = File('${tempDir.path}/large_video.mp4')
          ..writeAsBytesSync(List<int>.filled(totalBytes, 7));

        final transport = _FakeTransport();
        final service = BlossomUploadService(
          authProvider: auth,
          dio: dio,
          defaultServerUrl: _testServer,
          backgroundTransport: transport,
        );

        when(
          () => dio.head<dynamic>(
            any(),
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
          ),
        ).thenAnswer(
          (_) async => Response(
            requestOptions: RequestOptions(path: '/upload'),
            statusCode: 200,
            headers: Headers.fromMap({
              DivineUploadHeaders.extensions: [
                DivineUploadExtensions.resumableSessions,
              ],
              DivineUploadHeaders.controlHost: [_testServer],
              DivineUploadHeaders.dataHost: ['https://upload.divine.video'],
            }),
          ),
        );
        when(
          () => dio.post<dynamic>(
            any(),
            cancelToken: any(named: 'cancelToken'),
            data: any(named: 'data'),
            options: any(named: 'options'),
          ),
        ).thenAnswer((invocation) async {
          final url = invocation.positionalArguments.first as String;
          if (url.endsWith('/upload/init')) {
            return Response(
              requestOptions: RequestOptions(path: '/upload/init'),
              statusCode: 200,
              data: {
                'uploadId': 'up_large',
                'uploadUrl': 'https://upload.divine.video/sessions/up_large',
                'chunkSize': chunkSize,
                'nextOffset': 0,
                'requiredHeaders': {'Authorization': 'Bearer session-token'},
              },
            );
          }
          if (url.endsWith('/upload/up_large/complete')) {
            return Response(
              requestOptions: RequestOptions(path: '/upload/up_large/complete'),
              statusCode: 200,
              data: {
                'url': '$_testServer/large-final',
                'fallbackUrl': '$_testServer/large-final',
              },
            );
          }
          throw StateError('Unexpected POST url: $url');
        });
        when(
          () => dio.put<dynamic>(
            any(),
            cancelToken: any(named: 'cancelToken'),
            data: any(named: 'data'),
            options: any(named: 'options'),
            onSendProgress: any(named: 'onSendProgress'),
          ),
        ).thenAnswer((invocation) async {
          final options = invocation.namedArguments[#options] as Options;
          final contentRange = options.headers?['Content-Range'] as String;
          final nextOffset = switch (contentRange) {
            'bytes 0-${chunkSize - 1}/$totalBytes' => '$chunkSize',
            'bytes $chunkSize-${totalBytes - 1}/$totalBytes' => '$totalBytes',
            _ => throw StateError('Unexpected range: $contentRange'),
          };
          return Response(
            requestOptions: RequestOptions(path: '/sessions/up_large'),
            statusCode: 204,
            headers: Headers.fromMap({
              DivineUploadHeaders.uploadOffset: [nextOffset],
            }),
          );
        });

        final result = await service.uploadVideoWithResume(
          videoFile: largeFile,
          nostrPubkey: _testPublicKey,
          taskId: 'task-large',
          title: 'Large video',
          description: null,
          hashtags: null,
          proofManifestJson: null,
        );

        expect(result.success, isTrue);
        expect(transport.enqueuedTaskIds, isEmpty);
        verify(
          () => dio.post<dynamic>(
            '$_testServer/upload/init',
            cancelToken: any(named: 'cancelToken'),
            data: any(named: 'data'),
            options: any(named: 'options'),
          ),
        ).called(1);
        verify(
          () => dio.put<dynamic>(
            'https://upload.divine.video/sessions/up_large',
            cancelToken: any(named: 'cancelToken'),
            data: any(named: 'data'),
            options: any(named: 'options'),
            onSendProgress: any(named: 'onSendProgress'),
          ),
        ).called(2);
      },
    );

    test(
      'fresh video at exact 1 MiB threshold keeps OS-first direct PUT',
      () async {
        final boundaryFile = File('${tempDir.path}/exact_1mib.mp4')
          ..writeAsBytesSync(
            List<int>.filled(
              BlossomUploadService.defaultResumableThresholdBytes,
              3,
            ),
          );
        final transport = _FakeTransport();
        final service = BlossomUploadService(
          authProvider: auth,
          dio: dio,
          defaultServerUrl: _testServer,
          backgroundTransport: transport,
        );

        final result = await service.uploadVideoWithResume(
          videoFile: boundaryFile,
          nostrPubkey: _testPublicKey,
          taskId: 'task-exact-1mib',
          title: 'Boundary small video',
          description: null,
          hashtags: null,
          proofManifestJson: null,
        );

        expect(result.success, isTrue);
        expect(transport.enqueuedTaskIds, equals(['task-exact-1mib']));
        verifyNever(
          () => dio.head<dynamic>(
            any(),
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
          ),
        );
      },
    );

    test(
      'cached server-advertised resumable threshold routes smaller videos '
      'straight to resumable',
      () async {
        final transport = _FakeTransport();
        final service = BlossomUploadService(
          authProvider: auth,
          dio: dio,
          defaultServerUrl: _testServer,
          backgroundTransport: transport,
        );

        // Server advertises a 4-byte resumable threshold (smaller than our
        // 8-byte videoFile).
        when(
          () => dio.head<dynamic>(
            any(),
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
          ),
        ).thenAnswer(
          (_) async => Response(
            requestOptions: RequestOptions(path: '/upload'),
            statusCode: 200,
            headers: Headers.fromMap({
              DivineUploadHeaders.extensions: [
                DivineUploadExtensions.resumableSessions,
              ],
              DivineUploadHeaders.controlHost: [_testServer],
              DivineUploadHeaders.dataHost: ['https://upload.divine.video'],
              DivineUploadHeaders.resumableThreshold: ['4'],
            }),
          ),
        );
        when(
          () => dio.post<dynamic>(
            any(),
            cancelToken: any(named: 'cancelToken'),
            data: any(named: 'data'),
            options: any(named: 'options'),
          ),
        ).thenAnswer((invocation) async {
          final url = invocation.positionalArguments.first as String;
          if (url.endsWith('/upload/init')) {
            return Response(
              requestOptions: RequestOptions(path: '/upload/init'),
              statusCode: 200,
              data: {
                'uploadId': 'up_adv',
                'uploadUrl': 'https://upload.divine.video/sessions/up_adv',
                'chunkSize': 4,
                'nextOffset': 0,
                'requiredHeaders': {'Authorization': 'Bearer session-token'},
              },
            );
          }
          if (url.endsWith('/upload/up_adv/complete')) {
            return Response(
              requestOptions: RequestOptions(path: '/upload/up_adv/complete'),
              statusCode: 200,
              data: {
                'url': '$_testServer/adv-final',
                'fallbackUrl': '$_testServer/adv-final',
              },
            );
          }
          throw StateError('Unexpected POST url: $url');
        });
        when(
          () => dio.put<dynamic>(
            any(),
            cancelToken: any(named: 'cancelToken'),
            data: any(named: 'data'),
            options: any(named: 'options'),
            onSendProgress: any(named: 'onSendProgress'),
          ),
        ).thenAnswer((invocation) async {
          final options = invocation.namedArguments[#options] as Options;
          final contentRange = options.headers?['Content-Range'] as String;
          final nextOffset = switch (contentRange) {
            'bytes 0-3/8' => '4',
            'bytes 4-7/8' => '8',
            _ => throw StateError('Unexpected range: $contentRange'),
          };
          return Response(
            requestOptions: RequestOptions(path: '/sessions/up_adv'),
            statusCode: 204,
            headers: Headers.fromMap({
              DivineUploadHeaders.uploadOffset: [nextOffset],
            }),
          );
        });

        // Warm capability cache with one resumable upload.
        final warmup = await service.uploadVideo(
          videoFile: videoFile,
          nostrPubkey: _testPublicKey,
          title: 'Warmup',
          description: null,
          hashtags: null,
          proofManifestJson: null,
        );
        expect(warmup.success, isTrue);

        // Next fresh publish sees the cached 4-byte threshold, so our 8-byte
        // video skips OS-first direct PUT and goes straight to resumable.
        final result = await service.uploadVideoWithResume(
          videoFile: videoFile,
          nostrPubkey: _testPublicKey,
          taskId: 'task-advertised-threshold',
          title: 'Uses server threshold',
          description: null,
          hashtags: null,
          proofManifestJson: null,
        );

        expect(result.success, isTrue);
        expect(transport.enqueuedTaskIds, isEmpty);
      },
    );

    test(
      'resumable failure skips legacy direct PUT fallback when file exceeds '
      'advertised direct upload limit',
      () async {
        final service = BlossomUploadService(
          authProvider: auth,
          dio: dio,
          defaultServerUrl: _testServer,
        );

        when(
          () => dio.head<dynamic>(
            any(),
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
          ),
        ).thenAnswer(
          (_) async => Response(
            requestOptions: RequestOptions(path: '/upload'),
            statusCode: 200,
            headers: Headers.fromMap({
              DivineUploadHeaders.extensions: [
                DivineUploadExtensions.resumableSessions,
              ],
              DivineUploadHeaders.directUploadMaxBytes: ['4'],
            }),
          ),
        );

        // Default _MockDio returns 500 on POST /upload/init. Because our
        // 8-byte file exceeds the advertised 4-byte direct cap, legacy PUT
        // fallback must NOT run.
        final result = await service.uploadVideo(
          videoFile: videoFile,
          nostrPubkey: _testPublicKey,
          title: 'Over direct cap',
          description: null,
          hashtags: null,
          proofManifestJson: null,
        );

        expect(result.success, isFalse);
        verifyNever(
          () => dio.put<dynamic>(
            any(),
            cancelToken: any(named: 'cancelToken'),
            data: any(named: 'data'),
            options: any(named: 'options'),
            onSendProgress: any(named: 'onSendProgress'),
          ),
        );
      },
    );

    test(
      'resumable failure still falls back to legacy direct PUT when file is '
      'within advertised direct upload limit',
      () async {
        final service = BlossomUploadService(
          authProvider: auth,
          dio: dio,
          defaultServerUrl: _testServer,
        );

        when(
          () => dio.head<dynamic>(
            any(),
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
          ),
        ).thenAnswer(
          (_) async => Response(
            requestOptions: RequestOptions(path: '/upload'),
            statusCode: 200,
            headers: Headers.fromMap({
              DivineUploadHeaders.extensions: [
                DivineUploadExtensions.resumableSessions,
              ],
              DivineUploadHeaders.directUploadMaxBytes: ['8'],
            }),
          ),
        );
        when(
          () => dio.put<dynamic>(
            '$_testServer/upload',
            cancelToken: any(named: 'cancelToken'),
            data: any(named: 'data'),
            options: any(named: 'options'),
            onSendProgress: any(named: 'onSendProgress'),
          ),
        ).thenAnswer(
          (_) async => Response(
            requestOptions: RequestOptions(path: '/upload'),
            statusCode: 200,
            data: {
              'url': '$_testServer/direct-fallback',
              'fallbackUrl': '$_testServer/direct-fallback',
            },
          ),
        );

        final result = await service.uploadVideo(
          videoFile: videoFile,
          nostrPubkey: _testPublicKey,
          title: 'Within direct cap',
          description: null,
          hashtags: null,
          proofManifestJson: null,
        );

        expect(result.success, isTrue);
        verify(
          () => dio.put<dynamic>(
            '$_testServer/upload',
            cancelToken: any(named: 'cancelToken'),
            data: any(named: 'data'),
            options: any(named: 'options'),
            onSendProgress: any(named: 'onSendProgress'),
          ),
        ).called(1);
      },
    );

    test(
      'keeps OS-first direct PUT for cold-cache and non-resumable custom '
      'servers',
      () async {
        final transport = _FakeTransport();
        final service = BlossomUploadService(
          authProvider: auth,
          dio: dio,
          defaultServerUrl: 'https://custom.blossom.example',
          backgroundTransport: transport,
        );

        // Cold cache on a non-Divine custom server keeps OS-first even when
        // the file exceeds the direct threshold.
        final coldResult = await service.uploadVideoWithResume(
          videoFile: videoFile,
          nostrPubkey: _testPublicKey,
          taskId: 'task-custom-cold',
          title: 'Cold custom server',
          description: null,
          hashtags: null,
          proofManifestJson: null,
          directUploadThresholdBytes: 1,
        );
        expect(coldResult.success, isTrue);
        expect(transport.enqueuedTaskIds, equals(['task-custom-cold']));

        // Server does not advertise resumable-sessions.
        when(
          () => dio.head<dynamic>(
            any(),
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
          ),
        ).thenAnswer(
          (_) async => Response(
            requestOptions: RequestOptions(path: '/upload'),
            statusCode: 200,
          ),
        );
        when(
          () => dio.put<dynamic>(
            'https://custom.blossom.example/upload',
            cancelToken: any(named: 'cancelToken'),
            data: any(named: 'data'),
            options: any(named: 'options'),
            onSendProgress: any(named: 'onSendProgress'),
          ),
        ).thenAnswer(
          (_) async => Response(
            requestOptions: RequestOptions(path: '/upload'),
            statusCode: 200,
            data: {
              'url': 'https://custom.blossom.example/ok',
              'fallbackUrl': 'https://custom.blossom.example/ok',
            },
          ),
        );

        // Warm capability cache as non-resumable.
        final warmup = await service.uploadVideo(
          videoFile: videoFile,
          nostrPubkey: _testPublicKey,
          title: 'Warmup custom server',
          description: null,
          hashtags: null,
          proofManifestJson: null,
        );
        expect(warmup.success, isTrue);

        // Cached non-resumable custom server also keeps OS-first direct PUT.
        final cachedResult = await service.uploadVideoWithResume(
          videoFile: videoFile,
          nostrPubkey: _testPublicKey,
          taskId: 'task-custom-non-resumable',
          title: 'Custom server',
          description: null,
          hashtags: null,
          proofManifestJson: null,
          directUploadThresholdBytes: 1,
        );
        expect(cachedResult.success, isTrue);
        expect(
          transport.enqueuedTaskIds,
          equals(['task-custom-cold', 'task-custom-non-resumable']),
        );
      },
    );

    test(
      'missing file does not throw from size check on a Divine host and '
      'returns a failure result',
      () async {
        final transport = _FakeTransport();
        final service = BlossomUploadService(
          authProvider: auth,
          dio: dio,
          defaultServerUrl: _testServer,
          backgroundTransport: transport,
        );

        // Cold-cache Divine host runs videoFile.length(), catches
        // FileSystemException, and lets the upload path surface a failure
        // result cleanly.
        final missingFile = File('${tempDir.path}/does_not_exist.mp4');
        final result = await service.uploadVideoWithResume(
          videoFile: missingFile,
          nostrPubkey: _testPublicKey,
          taskId: 'task-missing',
          title: 'Missing file',
          description: null,
          hashtags: null,
          proofManifestJson: null,
        );

        expect(result.success, isFalse);
        expect(transport.enqueuedTaskIds, isEmpty);
      },
    );

    test(
      'honors zero resumable threshold and ignores malformed threshold headers',
      () async {
        final transport = _FakeTransport();
        final zeroService = BlossomUploadService(
          authProvider: auth,
          dio: dio,
          defaultServerUrl: _testServer,
          backgroundTransport: transport,
        );

        when(
          () => dio.head<dynamic>(
            any(),
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
          ),
        ).thenAnswer(
          (_) async => Response(
            requestOptions: RequestOptions(path: '/upload'),
            statusCode: 200,
            headers: Headers.fromMap({
              DivineUploadHeaders.extensions: [
                DivineUploadExtensions.resumableSessions,
              ],
              DivineUploadHeaders.resumableThreshold: ['0'],
              DivineUploadHeaders.directUploadMaxBytes: ['0'],
            }),
          ),
        );
        when(
          () => dio.post<dynamic>(
            any(),
            cancelToken: any(named: 'cancelToken'),
            data: any(named: 'data'),
            options: any(named: 'options'),
          ),
        ).thenAnswer((invocation) async {
          final url = invocation.positionalArguments.first as String;
          if (url.endsWith('/upload/init')) {
            return Response(
              requestOptions: RequestOptions(path: '/upload/init'),
              statusCode: 200,
              data: {
                'uploadId': 'up_zero',
                'uploadUrl': 'https://upload.divine.video/sessions/up_zero',
                'chunkSize': 4,
                'nextOffset': 0,
                'requiredHeaders': {'Authorization': 'Bearer session-token'},
              },
            );
          }
          if (url.endsWith('/upload/up_zero/complete')) {
            return Response(
              requestOptions: RequestOptions(path: '/upload/up_zero/complete'),
              statusCode: 200,
              data: {
                'url': '$_testServer/zero-final',
                'fallbackUrl': '$_testServer/zero-final',
              },
            );
          }
          throw StateError('Unexpected POST url: $url');
        });
        when(
          () => dio.put<dynamic>(
            any(),
            cancelToken: any(named: 'cancelToken'),
            data: any(named: 'data'),
            options: any(named: 'options'),
            onSendProgress: any(named: 'onSendProgress'),
          ),
        ).thenAnswer((invocation) async {
          final options = invocation.namedArguments[#options] as Options;
          final contentRange = options.headers?['Content-Range'] as String;
          final nextOffset = switch (contentRange) {
            'bytes 0-3/8' => '4',
            'bytes 4-7/8' => '8',
            _ => throw StateError('Unexpected range: $contentRange'),
          };
          return Response(
            requestOptions: RequestOptions(path: '/sessions/up_zero'),
            statusCode: 204,
            headers: Headers.fromMap({
              DivineUploadHeaders.uploadOffset: [nextOffset],
            }),
          );
        });

        // Warm cache with threshold=0 (forces all videos straight to resumable)
        // and invalid directUploadMaxBytes=0 (ignored cleanly).
        final warmup = await zeroService.uploadVideo(
          videoFile: videoFile,
          nostrPubkey: _testPublicKey,
          title: 'Warmup zero threshold',
          description: null,
          hashtags: null,
          proofManifestJson: null,
        );
        expect(warmup.success, isTrue);

        final zeroResult = await zeroService.uploadVideoWithResume(
          videoFile: videoFile,
          nostrPubkey: _testPublicKey,
          taskId: 'task-zero-threshold',
          title: 'Zero threshold forces resumable',
          description: null,
          hashtags: null,
          proofManifestJson: null,
        );
        expect(zeroResult.success, isTrue);
        expect(transport.enqueuedTaskIds, isEmpty);

        // A server sending a non-numeric threshold falls back to the 1 MiB
        // default so an 8-byte video stays OS-first.
        final malformedService = BlossomUploadService(
          authProvider: auth,
          dio: dio,
          defaultServerUrl: _testServer,
          backgroundTransport: transport,
        );
        when(
          () => dio.head<dynamic>(
            any(),
            options: any(named: 'options'),
            cancelToken: any(named: 'cancelToken'),
          ),
        ).thenAnswer(
          (_) async => Response(
            requestOptions: RequestOptions(path: '/upload'),
            statusCode: 200,
            headers: Headers.fromMap({
              DivineUploadHeaders.extensions: [
                DivineUploadExtensions.resumableSessions,
              ],
              DivineUploadHeaders.resumableThreshold: ['not-a-number'],
            }),
          ),
        );
        await malformedService.uploadVideo(
          videoFile: videoFile,
          nostrPubkey: _testPublicKey,
          title: 'Warmup malformed threshold',
          description: null,
          hashtags: null,
          proofManifestJson: null,
        );
        final fallbackResult = await malformedService.uploadVideoWithResume(
          videoFile: videoFile,
          nostrPubkey: _testPublicKey,
          taskId: 'task-malformed-threshold',
          title: 'Malformed threshold uses 1 MiB default',
          description: null,
          hashtags: null,
          proofManifestJson: null,
        );
        expect(fallbackResult.success, isTrue);
        expect(transport.enqueuedTaskIds, equals(['task-malformed-threshold']));
      },
    );
  });
}
