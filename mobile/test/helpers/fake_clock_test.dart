// ABOUTME: Tests the fake clock behind the `test` and `blocTest` drop-ins:
// ABOUTME: timer order, event-loop hops, the time limit, errors and tear-downs.

import 'dart:async';
import 'dart:io';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_clock.dart' as fake_clock;
import 'fake_clock.dart' show FakeClockSettle, runOnFakeClock;

Future<void> _wait(Duration duration) {
  final completer = Completer<void>();
  Timer(duration, completer.complete);
  return completer.future;
}

/// Doubles an event a second after it was added.
class _SlowDoubler extends Bloc<int, int> {
  _SlowDoubler() : super(0) {
    on<int>((event, emit) async {
      await _wait(const Duration(seconds: 1));
      emit(event * 2);
    });
  }
}

void main() {
  group('runOnFakeClock', () {
    test('takes no real time for a long wait', () async {
      final watch = Stopwatch()..start();

      await runOnFakeClock(() => _wait(const Duration(seconds: 20)));

      expect(watch.elapsed, lessThan(const Duration(seconds: 10)));
    });

    test('finishes the work a timer starts before the next timer fires, '
        'also when it leaves the fake zone', () async {
      final log = <String>[];

      await runOnFakeClock(() async {
        final subscription = const Stream<void>.empty().listen(null);
        unawaited(
          _wait(const Duration(milliseconds: 10)).then((_) async {
            // Dart completes this from the root zone, past the fake one.
            await subscription.cancel();
            log.add('first');
          }),
        );
        await _wait(const Duration(milliseconds: 11));
        log.add('second');
      });

      expect(log, ['first', 'second']);
    });

    test('fails a body that waits past the limit', () async {
      var finished = false;

      await expectLater(
        runOnFakeClock(() async {
          await _wait(const Duration(seconds: 31));
          finished = true;
        }),
        throwsA(isA<TimeoutException>()),
      );

      expect(finished, isFalse);
    });

    test('fails with the error of the body', () async {
      await expectLater(
        runOnFakeClock(() async {
          await _wait(const Duration(seconds: 1));
          throw StateError('from the body');
        }),
        throwsStateError,
      );
    });
  });

  group('settle', () {
    test('lets files through and holds timers', () async {
      final clock = FakeAsync();
      var fired = false;
      clock.run((_) => Timer(Duration.zero, () => fired = true));

      final directory = await clock.settle(
        clock.run((_) => Directory.systemTemp.createTemp('fake_clock_')),
      );
      addTearDown(directory.deleteSync);

      expect(directory.existsSync(), isTrue);
      expect(fired, isFalse);
      clock.elapse(Duration.zero);
      expect(fired, isTrue);
    });

    test('passes on an error', () async {
      final clock = FakeAsync();

      await expectLater(
        clock.settle(clock.run((_) => Future<void>.error(StateError('no')))),
        throwsStateError,
      );
    });
  });

  group('test', () {
    fake_clock.test('closes a bloc in a tear-down while a handler waits', () {
      final bloc = _SlowDoubler();
      addTearDown(() async {
        await bloc.close();
        expect(bloc.isClosed, isTrue);
      });

      bloc.add(1);
      expect(bloc.state, 0);
    });
  });

  group('blocTest', () {
    fake_clock.blocTest<_SlowDoubler, int>(
      'emits what lands within wait',
      build: _SlowDoubler.new,
      act: (bloc) => bloc.add(2),
      wait: const Duration(seconds: 1),
      expect: () => [4],
    );

    fake_clock.blocTest<_SlowDoubler, int>(
      'emits nothing that lands after wait',
      build: _SlowDoubler.new,
      act: (bloc) => bloc.add(2),
      wait: const Duration(milliseconds: 999),
      expect: () => isEmpty,
    );
  });
}
