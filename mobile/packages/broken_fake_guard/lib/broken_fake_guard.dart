// ABOUTME: Fails a test that passes although one of its fakes is broken.
// ABOUTME: Packages switch it on in test/flutter_test_config.dart.

import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';
import 'package:unified_logger/unified_logger.dart';

/// Errors that come from a broken fake, not from the tested scenario (#11370).
///
/// A mock returns null for a call nothing stubs, a `Fake` throws for one it
/// doesn't implement, and a plain stream or a completer works only once. A
/// failed `as` cast is left out, because malformed JSON fails that way. Some
/// code logs only an error's type, hence `_TypeError`.
///
/// CI runs only this package's tests for a change here, so run the tests of the
/// packages that use the check too.
final _brokenFake = RegExp(
  "type 'Null' is not a subtype of type '[^']*'(?! in type cast)|_TypeError|"
  'UnimplementedError|Stream has already been listened to|'
  'Future already completed',
);

/// The calls since the last check that a mock had no answer for.
final _unanswered = <({Invocation call, StackTrace trace})>[];

/// Checks every test for a broken fake.
///
/// Call it once, in the package's `test/flutter_test_config.dart`.
void guardAgainstBrokenFakes() {
  // Before the first `setUpAll` of a test file, and again for a test after one
  // that called `resetMocktailState`.
  setUpAll(recordUnansweredCalls);
  setUp(recordUnansweredCalls);
  tearDown(expectNoSwallowedFakeErrors);
}

/// Starts to write down each call that a mock has no answer for.
///
/// The mock still returns null, so the code runs as it would without this.
void recordUnansweredCalls() {
  Mock.throwOnMissingStub(
    exceptionBuilder: (call) =>
        _unanswered.add((call: call, trace: StackTrace.current)),
  );
}

/// Fails the running test if a mock had no answer for a call, or if the tested
/// code caught and logged an error from a broken fake.
///
/// The first check needs [recordUnansweredCalls]. It counts every call, because
/// mocktail doesn't say where null is a valid answer: stub a `void` method or a
/// nullable getter with `thenReturn(null)`.
///
/// The second check reads the captured log and empties it. A test that feeds in
/// broken data on purpose ends with `await LogCaptureService().clearAllLogs()`;
/// clearing the log in a teardown would hide every error from this check, which
/// runs last. It can't see an error the code catches without logging it, nor
/// one it logs by type alone, except `_TypeError` and `UnimplementedError`.
Future<void> expectNoSwallowedFakeErrors() async {
  // Queued work calls and logs here instead of under the next test. A real
  // timer that fires later can still do so there.
  await pumpEventQueue();
  final unanswered = _unanswered.map(_describe).toSet();
  _unanswered.clear();

  final logs = LogCaptureService();
  final swallowed = logs
      .getRecentLogs()
      .map((entry) => '${entry.message} ${entry.error ?? ''}'.trim())
      .where(_brokenFake.hasMatch)
      .toList();
  await logs.clearAllLogs();

  if (unanswered.isNotEmpty) {
    fail(
      'A mock had no answer for a call and returned null.\n\n'
      '${unanswered.join('\n\n')}',
    );
  }
  expect(
    swallowed,
    isEmpty,
    reason:
        'The code under test caught and logged an error from a broken fake. '
        'Stub the missing call, use a broadcast stream controller, or '
        'complete a completer only once.',
  );
}

/// The call with its arguments, the mock, and the line that called it.
String _describe(({Invocation call, StackTrace trace}) unanswered) {
  final frames = '${unanswered.trace}'
      .split('\n')
      .skipWhile((frame) => !frame.contains('Mock.noSuchMethod'))
      .skip(1)
      .take(2)
      .join('\n');
  return '${MissingStubError(unanswered.call)}\n$frames';
}
