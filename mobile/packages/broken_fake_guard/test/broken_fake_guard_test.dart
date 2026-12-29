// ABOUTME: Tests that the guard finds a broken fake's error in the log.
// ABOUTME: The errors are real ones, so a changed SDK message fails here.

import 'dart:async';

import 'package:broken_fake_guard/broken_fake_guard.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';
import 'package:unified_logger/unified_logger.dart';

class _Source {
  Future<String> read() async => 'answer';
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

Matcher _failsNaming(String text) => throwsA(
  isA<TestFailure>().having(
    (failure) => failure.message,
    'message',
    contains(text),
  ),
);

void main() {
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
  });
}
