// ABOUTME: `test` and `blocTest` whose timers run on a fake clock, so a debounce
// ABOUTME: or retry backoff takes no real time. Import them over the originals.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart' as bloc_test;
import 'package:fake_async/fake_async.dart';
import 'package:flutter_bloc/flutter_bloc.dart'
    show EmittableStateStreamableSource;
import 'package:flutter_test/flutter_test.dart' as flutter_test;
import 'package:meta/meta.dart';

/// `test` from `flutter_test`, with the timers [body] starts on a fake clock.
///
/// Whenever [body] has nothing left to do but wait, the clock jumps to the next
/// timer, so production durations keep their order and cost nothing. Hide the
/// original to use it for a whole file:
///
/// ```dart
/// import 'package:flutter_test/flutter_test.dart' hide test;
///
/// import '../../helpers/fake_clock.dart';
/// ```
///
/// `setUp` and a declared `tearDown` run on the real clock, so create what
/// starts timers in [body] and close it there with `addTearDown`. A body that
/// reads files or waits on an isolate needs [FakeClockSettle.settle] instead:
/// this clock does not know about that work and may jump past it.
///
/// A `pumpEventQueue()` runs all its turns at once here, with no real
/// event-loop turn between them. Work that needs one can arrive after it
/// returns, and a loop that polls with it can hang. Wait for a state instead,
/// or give [blocTest] a `wait`.
@isTest
void test(Object description, dynamic Function() body) =>
    flutter_test.test(description, () => runOnFakeClock(body));

/// `blocTest` from `bloc_test` on the fake clock of [test]: [wait] passes in
/// fake time.
@isTest
void blocTest<B extends EmittableStateStreamableSource<State>, State>(
  String description, {
  required B Function() build,
  FutureOr<void> Function()? setUp,
  State Function()? seed,
  dynamic Function(B bloc)? act,
  Duration? wait,
  int skip = 0,
  dynamic Function()? expect,
  dynamic Function(B bloc)? verify,
  dynamic Function()? errors,
  FutureOr<void> Function()? tearDown,
}) => flutter_test.test(
  description,
  () => runOnFakeClock(
    () => bloc_test.testBloc<B, State>(
      build: build,
      setUp: setUp,
      seed: seed,
      act: act,
      wait: wait,
      skip: skip,
      expect: expect,
      verify: verify,
      errors: errors,
      tearDown: tearDown,
    ),
  ),
);

/// The longest a body may wait, in fake time: without a limit, a wait that
/// should time the test out passes at once.
const _fakeTimeLimit = Duration(seconds: 30);

/// Runs [body] on the fake clock of [test].
///
/// Fails with a [TimeoutException] when [body] waits for more than 30 seconds
/// of fake time.
Future<void> runOnFakeClock(dynamic Function() body) {
  final clock = FakeAsync(includeTimerStackTrace: false);
  final timedOut = Completer<void>();
  // Registered before the body's own tear-downs, so it runs after them: they
  // may close a bloc whose handlers still wait on this clock.
  var isRunning = true;
  flutter_test.addTearDown(() => isRunning = false);

  final done = clock.run(
    (_) => Future<void>.sync(() async => await body()),
  );

  Future<void> drive() async {
    while (isRunning) {
      clock.flushMicrotasks();
      await flutter_test.pumpEventQueue(times: 1);
      if (clock.microtaskCount > 0 || timedOut.isCompleted) continue;
      clock._advanceToNextTimer();
      if (clock.elapsed > _fakeTimeLimit) {
        timedOut.completeError(
          TimeoutException('Still waiting on the fake clock', _fakeTimeLimit),
        );
      }
    }
  }

  unawaited(drive());
  return Future.any([done, timedOut.future]);
}

/// Lets a test that moves a [FakeAsync] clock by hand wait for real work.
extension FakeClockSettle on FakeAsync {
  /// Completes with [future] while the clock stands still: files, isolates and
  /// platform replies get through, but no timer fires.
  Future<T> settle<T>(Future<T> future) {
    final result = Completer<T>();
    var isRunning = true;
    flutter_test.addTearDown(() => isRunning = false);
    unawaited(
      future
          .then(result.complete, onError: result.completeError)
          .whenComplete(() => isRunning = false),
    );

    Future<void> drive() async {
      while (isRunning) {
        flushMicrotasks();
        await flutter_test.pumpEventQueue(times: 1);
      }
    }

    unawaited(drive());
    return result.future;
  }

  /// Fires the next timer, and any due in the same millisecond, unless it is
  /// due after [_fakeTimeLimit].
  ///
  /// [FakeAsync] does not tell when a timer is due, so the clock walks there.
  void _advanceToNextTimer() {
    final pending = pendingTimers;
    if (pending.isEmpty) return;
    int ticks() => pending.fold(0, (sum, timer) => sum + timer.tick);
    final before = ticks();
    var step = Duration.zero;
    while (ticks() == before && elapsed <= _fakeTimeLimit) {
      elapse(step);
      step = const Duration(milliseconds: 1);
    }
  }
}
