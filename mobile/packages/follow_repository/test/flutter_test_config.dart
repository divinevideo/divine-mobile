// ABOUTME: Fails a test when the tested code swallows a broken fake's error.
// ABOUTME: Prints each log line at once, so it shows under the test it is from.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unified_logger/unified_logger.dart';

/// Errors that come from a broken fake, not from the tested scenario (#11370).
///
/// A mock returns null for a call nothing stubs, a [Fake] throws for one it
/// doesn't implement, and a plain stream or a completer works only once. A
/// failed `as` cast is left out, because malformed JSON fails that way. Some
/// code logs only an error's type, hence `_TypeError`.
final _brokenFake = RegExp(
  "type 'Null' is not a subtype of type '[^']*'(?! in type cast)|_TypeError|"
  'UnimplementedError|Stream has already been listened to|'
  'Future already completed',
);

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // The default holds back output past 12 KB and prints it a second later,
  // under whichever test is running by then.
  debugPrint = debugPrintSynchronously;

  tearDown(() async {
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
  });

  await testMain();
}
