// ABOUTME: Fails a test that passes although one of its fakes is broken.
// ABOUTME: Prints each log line at once, so it shows under the test it is from.

import 'dart:async';

import 'package:broken_fake_guard/broken_fake_guard.dart';
import 'package:flutter/foundation.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // The default holds back output past 12 KB and prints it a second later,
  // under whichever test is running by then.
  debugPrint = debugPrintSynchronously;

  guardAgainstBrokenFakes();

  await testMain();
}
