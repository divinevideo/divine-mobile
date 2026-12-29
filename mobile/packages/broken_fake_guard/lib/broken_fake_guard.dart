// ABOUTME: Fails a test when the tested code swallows a broken fake's error.
// ABOUTME: Packages register it as a tearDown in test/flutter_test_config.dart.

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

/// Fails the running test if the tested code caught and logged an error from a
/// broken fake.
///
/// Such a test stays green on the code's error path. Register this as a
/// `tearDown` in the package's `test/flutter_test_config.dart`. It empties the
/// captured log. A test that feeds in broken data on purpose ends with
/// `await LogCaptureService().clearAllLogs()`; clearing the log in a teardown
/// would hide every error from this check, which runs last.
///
/// It can't see an error the code catches without logging it, nor one it logs
/// by type alone, except `_TypeError` and `UnimplementedError`.
Future<void> expectNoSwallowedFakeErrors() async {
  // Queued work logs here instead of under the next test. A real timer that
  // fires later still logs there.
  await pumpEventQueue();
  final logs = LogCaptureService();
  final swallowed = logs
      .getRecentLogs()
      .map((entry) => '${entry.message} ${entry.error ?? ''}'.trim())
      .where(_brokenFake.hasMatch)
      .toList();
  await logs.clearAllLogs();

  expect(
    swallowed,
    isEmpty,
    reason:
        'The code under test caught and logged an error from a broken fake. '
        'Stub the missing call, use a broadcast stream controller, or '
        'complete a completer only once.',
  );
}
