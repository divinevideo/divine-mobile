// ABOUTME: Tests that the guard finds a broken fake: its error in the log, or
// ABOUTME: the call it didn't answer. The errors and calls are real ones.

import 'dart:async';

import 'package:broken_fake_guard/broken_fake_guard.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';
import 'package:unified_logger/unified_logger.dart';

class _Source {
  Future<String> read() async => 'answer';
  Future<String> readPage(int page) async => 'page $page';
  void close() {}
}

class _MockSource extends Mock implements _Source {}

class _FakeSource extends Fake implements _Source {}

/// Runs [action] the way the guarded code does: catch, log, carry on.
Future<void> _swallow(
  FutureOr<void> Function() action, {
  void Function(Object error)? log,
}) async {
  try {
    await action();
  } on Object catch (error) {
    (log ?? (error) => Log.error('Read failed: $error'))(error);
  }
}

Matcher _failsNaming(Pattern text) => throwsA(
  isA<TestFailure>().having(
    (failure) => failure.message,
    'message',
    contains(text),
  ),
);

/// Runs [action] the way code does that hides an error: catch, no log line.
Future<void> _hide(FutureOr<void> Function() action) async {
  try {
    await action();
  } on Object {
    // Hidden on purpose.
  }
}

void main() {
  // The hook that writes calls down is global and outlives a test.
  setUp(resetMocktailState);

  group('expectNoSwallowedFakeErrors', () {
    setUp(() => LogCaptureService().clearAllLogs());

    group('fails when the code logged', () {
      test('the error of a mock with no answer for a call', () async {
        await _swallow(_MockSource().read);

        await expectLater(
          expectNoSwallowedFakeErrors(),
          _failsNaming('Read failed: type'),
        );
      });

      test('that error only as the detail of the entry', () async {
        await _swallow(
          _MockSource().read,
          log: (error) => Log.error('Read failed', error: error),
        );

        await expectLater(
          expectNoSwallowedFakeErrors(),
          _failsNaming('is not a subtype of type'),
        );
      });

      test('only the type of that error', () async {
        await _swallow(
          _MockSource().read,
          log: (error) => Log.error('Read failed: ${error.runtimeType}'),
        );

        await expectLater(
          expectNoSwallowedFakeErrors(),
          _failsNaming('_TypeError'),
        );
      });

      test('the error of a fake that lacks the member', () async {
        await _swallow(_FakeSource().read);

        await expectLater(
          expectNoSwallowedFakeErrors(),
          _failsNaming('UnimplementedError'),
        );
      });

      test('a second listen to a single-subscription stream', () async {
        final stream = Stream.value(1)..listen((_) {});
        await _swallow(() => stream.listen((_) {}));

        await expectLater(
          expectNoSwallowedFakeErrors(),
          _failsNaming('Stream has already been listened to'),
        );
      });

      test('a second completion of a completer', () async {
        final completer = Completer<void>()..complete();
        await _swallow(completer.complete);

        await expectLater(
          expectNoSwallowedFakeErrors(),
          _failsNaming('Future already completed'),
        );
      });

      test('the error from work that is still queued', () async {
        unawaited(
          Future(() => Future(() => _swallow(_MockSource().read))),
        );

        await expectLater(
          expectNoSwallowedFakeErrors(),
          _failsNaming('is not a subtype of type'),
        );
      });
    });

    group('passes when the code logged', () {
      test('an error the test scenario asked for', () async {
        await _swallow(() => throw TimeoutException('relay did not answer'));

        await expectLater(expectNoSwallowedFakeErrors(), completes);
      });

      test('a failed cast, which is how malformed JSON fails', () async {
        final json = <String, dynamic>{};
        await _swallow(() => json['name'] as String);

        await expectLater(expectNoSwallowedFakeErrors(), completes);
      });
    });

    test('reports an error once, not again under the next test', () async {
      await _swallow(_MockSource().read);
      await expectLater(
        expectNoSwallowedFakeErrors(),
        throwsA(isA<TestFailure>()),
      );

      await expectLater(expectNoSwallowedFakeErrors(), completes);
    });

    group('after recordUnansweredCalls', () {
      setUp(recordUnansweredCalls);

      test('fails for an unanswered call whose error nobody logged', () async {
        await _hide(_MockSource().read);

        await expectLater(
          expectNoSwallowedFakeErrors(),
          _failsNaming("MissingStubError: 'read'"),
        );
      });

      test('fails for a call from work that is still queued', () async {
        unawaited(Future(() => Future(() => _hide(_MockSource().read))));

        await expectLater(
          expectNoSwallowedFakeErrors(),
          _failsNaming("MissingStubError: 'read'"),
        );
      });

      test('names the mock and the line that called it', () async {
        await _hide(_MockSource().read);

        await expectLater(
          expectNoSwallowedFakeErrors(),
          _failsNaming(RegExp(r'_MockSource\.read .*\n.*_hide ')),
        );
      });

      test('fails when the only answer is for another argument', () async {
        final source = _MockSource();
        when(() => source.readPage(1)).thenAnswer((_) async => 'page 1');
        await _hide(() => source.readPage(2));

        await expectLater(
          expectNoSwallowedFakeErrors(),
          _failsNaming('readPage(2)'),
        );
      });

      test('fails for an unanswered void method', () async {
        _MockSource().close();

        await expectLater(
          expectNoSwallowedFakeErrors(),
          _failsNaming("MissingStubError: 'close'"),
        );
      });

      test('passes when the mock answers every call', () async {
        final source = _MockSource();
        when(source.read).thenAnswer((_) async => 'answer');
        when(source.close).thenReturn(null);

        expect(await source.read(), equals('answer'));
        source.close();
        verify(source.read).called(1);

        await expectLater(expectNoSwallowedFakeErrors(), completes);
      });

      test('still answers null, so the code runs as it did', () async {
        await expectLater(
          () => _MockSource().read(),
          throwsA(isA<TypeError>()),
        );
        await expectLater(
          expectNoSwallowedFakeErrors(),
          throwsA(isA<TestFailure>()),
        );
      });

      test('reports a call once, not again under the next test', () async {
        await _hide(_MockSource().read);
        await expectLater(
          expectNoSwallowedFakeErrors(),
          throwsA(isA<TestFailure>()),
        );

        await expectLater(expectNoSwallowedFakeErrors(), completes);
      });
    });
  });

  group('guardAgainstBrokenFakes', () {
    guardAgainstBrokenFakes();

    // In its own group: the tests below empty the log themselves, which would
    // hide a missing teardown.
    group('checks', () {
      tearDownAll(() => expect(LogCaptureService().getRecentLogs(), isEmpty));

      test('after a test', () {
        Log.info('A harmless line');

        expect(LogCaptureService().getRecentLogs(), isNotEmpty);
      });
    });

    test('writes down the calls of each test', () async {
      await _hide(_MockSource().read);

      await expectLater(
        expectNoSwallowedFakeErrors(),
        _failsNaming("MissingStubError: 'read'"),
      );
    });
  });

  group('guardAgainstBrokenFakes with a setUpAll after it', () {
    setUpAll(resetMocktailState);
    guardAgainstBrokenFakes();
    setUpAll(() => _hide(_MockSource().read));

    test('reports a call made there under the first test', () async {
      await expectLater(
        expectNoSwallowedFakeErrors(),
        _failsNaming("MissingStubError: 'read'"),
      );
    });
  });
}
