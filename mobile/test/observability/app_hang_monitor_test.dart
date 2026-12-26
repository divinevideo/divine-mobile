// ABOUTME: Verifies which hangs are logged, with their screen and stacks.
// ABOUTME: Blocks the fake main thread by moving the clock without its timers.

import 'dart:async';
import 'dart:ui' show FrameTiming, TimingsCallback;

import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/observability/app_hang_monitor.dart';
import 'package:openvine/observability/main_thread_stacks.dart';
import 'package:openvine/observability/screen_frame_trace.dart';
import 'package:unified_logger/unified_logger.dart';

class _FakeTimings implements FrameTimingsSource {
  final callbacks = <TimingsCallback>[];

  @override
  int? get frameNumber => null;

  @override
  bool get drawingFrame => false;

  @override
  void addTimingsCallback(TimingsCallback callback) => callbacks.add(callback);

  @override
  void removeTimingsCallback(TimingsCallback callback) =>
      callbacks.remove(callback);

  void report(Duration raster) {
    for (final callback in [...callbacks]) {
      callback([
        FrameTiming(
          vsyncStart: 0,
          buildStart: 0,
          buildFinish: 1000,
          rasterStart: 1000,
          rasterFinish: 1000 + raster.inMicroseconds,
          rasterFinishWallTime: 1000 + raster.inMicroseconds,
        ),
      ]);
    }
  }
}

class _FakeStacks implements MainThreadStacks {
  List<MainThreadSample> samples = [];
  bool watching = false;
  Duration delay = Duration.zero;

  @override
  Future<void> start() async => watching = true;

  @override
  Future<void> stop() async => watching = false;

  @override
  Future<List<MainThreadSample>> take() async {
    if (delay > Duration.zero) {
      final answered = Completer<void>();
      final timer = Timer(delay, answered.complete);
      await answered.future;
      timer.cancel();
    }
    return samples;
  }
}

MainThreadSample _sample(int ageMs, List<String> frames) => MainThreadSample(
  age: Duration(milliseconds: ageMs),
  frames: frames,
);

void main() {
  group(AppHangMonitor, () {
    late _FakeTimings timings;
    late _FakeStacks stacks;
    late AppHangMonitor monitor;
    late Clock stopwatchClock;
    late String screen;

    setUp(() async {
      await LogCaptureService().clearAllLogs();
      timings = _FakeTimings();
      stacks = _FakeStacks();
      screen = 'conversation';
      monitor = AppHangMonitor(
        currentScreen: () => screen,
        stacks: stacks,
        timings: timings,
        stopwatch: () => stopwatchClock.stopwatch(),
      );
    });

    List<String> logged() => [
      for (final entry in LogCaptureService().getRecentLogs())
        if (entry.name == 'AppHang') entry.message,
    ];

    /// Runs [body] with the monitor watching, then stops it.
    void watch(void Function(FakeAsync async) body) => fakeAsync((async) {
      stopwatchClock = async.getClock(DateTime.utc(2026));
      monitor.setForeground(true);
      async.elapse(const Duration(seconds: 1));
      body(async);
      async.flushMicrotasks();
      monitor.dispose();
    }, initialTime: DateTime.utc(2026, 12, 25, 6, 21, 46));

    group('main thread', () {
      test('logs how long it was blocked, since when and on which screen', () {
        watch((async) {
          async.elapseBlocking(const Duration(milliseconds: 4750));
          async.elapse(Duration.zero);
        });

        expect(logged(), [
          startsWith(
            'Main thread blocked for 4500 ms from 2026-12-25T06:21:47',
          ),
        ]);
      });

      test('logs nothing while timers fire on time', () {
        watch((async) => async.elapse(const Duration(minutes: 1)));

        expect(logged(), isEmpty);
      });

      test('logs nothing for a stall below the threshold', () {
        watch((async) {
          async.elapseBlocking(const Duration(milliseconds: 900));
          async.elapse(Duration.zero);
        });

        expect(logged(), isEmpty);
      });

      test('logs nothing when the wall clock jumps', () {
        fakeAsync((async) {
          stopwatchClock = async.getClock(DateTime.utc(2026));
          var jump = Duration.zero;
          withClock(
            Clock(() => DateTime.utc(2026).add(async.elapsed + jump)),
            () {
              monitor.setForeground(true);
              async.elapse(const Duration(seconds: 1));
              jump = const Duration(hours: 1);
              async.elapse(const Duration(seconds: 1));
              monitor.dispose();
            },
          );
        });

        expect(logged(), isEmpty);
      });
    });

    group('stacks', () {
      void hang(FakeAsync async, [int ms = 4750]) {
        async.elapseBlocking(Duration(milliseconds: ms));
        async.elapse(Duration.zero);
      }

      List<String> stackLines() => [
        for (final line in logged())
          if (line.startsWith('Blocked in')) line,
      ];

      test('show one long call as the frames all samples share', () {
        stacks.samples = [
          _sample(4200, ['App+0x11', 'App+0x20', 'jsonDecode', 'openChat']),
          _sample(3700, ['App+0x12', 'App+0x20', 'jsonDecode', 'openChat']),
          _sample(700, ['App+0x35', 'jsonDecode', 'openChat']),
        ];
        watch(hang);

        expect(stackLines(), [
          'Blocked in, all 3 samples: jsonDecode < openChat',
          'Blocked in, at 550 ms: App+0x11 < App+0x20',
          'Blocked in, at 1050 ms: App+0x12 < App+0x20',
          'Blocked in, at 4050 ms: App+0x35',
        ]);
      });

      test('cover a long hang from its start to its end', () {
        stacks.samples = [
          for (var i = 0; i < 8; i++) _sample(4200 - i * 500, ['f$i', 'main']),
        ];
        watch(hang);

        expect(stackLines(), [
          'Blocked in, all 8 samples: main',
          'Blocked in, at 550 ms: f0',
          'Blocked in, at 2050 ms: f3',
          'Blocked in, at 4050 ms: f7',
        ]);
      });

      test('fit a bug report, keeping the ends of what differs', () {
        final deep = [for (var i = 0; i < 300; i++) 'App+0x${1000 + i}'];
        stacks.samples = [
          _sample(4200, ['a', ...deep, 'outermost a', 'main']),
          _sample(3700, ['b', ...deep, 'outermost b', 'main']),
        ];
        watch(hang);

        expect(stackLines(), hasLength(3));
        expect(stackLines()[1], contains(': a < '));
        expect(stackLines()[1], endsWith(' < outermost a'));
        expect(
          stackLines().map((line) => line.length),
          everyElement(lessThan(430)),
        );
      });

      test('show one sample as a moment, not as what lasted', () {
        stacks.samples = [
          _sample(200, ['sort', 'main']),
        ];
        watch((async) => hang(async, 1500));

        expect(stackLines(), ['Blocked in, at 1300 ms: sort < main']);
      });

      test('are not compared once they lost their outermost frames', () {
        final cut = [
          for (var i = 0; i < MainThreadSample.maximumFrames; i++) 'build',
        ];
        stacks.samples = [_sample(4200, cut), _sample(3700, cut)];
        watch(hang);

        expect(stackLines(), hasLength(2));
        expect(stackLines(), everyElement(startsWith('Blocked in, at ')));
      });

      test('are left out soon after others, except for a longer hang', () {
        stacks.samples = [
          _sample(200, ['main']),
        ];
        watch((async) {
          hang(async, 2000);
          hang(async, 1500);
          expect(stackLines(), hasLength(1));
          hang(async, 3000);
          expect(stackLines(), hasLength(2));
          async.elapse(AppHangMonitor.stacksInterval);
          hang(async, 1500);
        });

        expect(stackLines(), hasLength(3));
        expect(logged(), hasLength(7));
      });

      test('are logged for a shorter hang on another screen', () {
        stacks.samples = [
          _sample(200, ['main']),
        ];
        watch((async) {
          screen = 'home';
          hang(async, 6000);
          screen = 'conversation';
          hang(async, 4500);
        });

        expect(stackLines(), hasLength(2));
      });

      test('are logged after a hang that had none', () {
        watch((async) {
          hang(async, 2000);
          stacks.samples = [
            _sample(200, ['main']),
          ];
          hang(async, 1500);
        });

        expect(stackLines(), hasLength(1));
      });

      test('leaves out samples from after the hang', () {
        stacks
          ..samples = [
            _sample(1000, ['later']),
          ]
          ..delay = const Duration(seconds: 2);
        watch((async) {
          hang(async, 2000);
          async.elapse(const Duration(seconds: 2));
        });

        expect(logged(), hasLength(1));
      });

      test('leaves out samples from before the hang', () {
        stacks.samples = [
          _sample(9000, ['earlier']),
        ];
        watch((async) {
          async.elapseBlocking(const Duration(seconds: 2));
          async.elapse(Duration.zero);
        });

        expect(logged(), hasLength(1));
      });
    });

    group('drawing', () {
      test('logs a frame stuck on the raster thread', () {
        watch((_) => timings.report(const Duration(seconds: 2)));

        expect(logged(), [
          'Drawing blocked: one frame took 2000 ms on the raster thread, on conversation',
        ]);
      });

      test('logs nothing for an ordinary frame', () {
        watch((_) => timings.report(const Duration(milliseconds: 40)));

        expect(logged(), isEmpty);
      });
    });

    group('setForeground', () {
      test('does not take time in the background for a hang', () {
        watch((async) {
          expect(stacks.watching, isTrue);
          monitor.setForeground(false);
          async.elapse(const Duration(minutes: 5));
          expect(stacks.watching, isFalse);
          expect(timings.callbacks, isEmpty);

          monitor.setForeground(true);
          async.elapse(const Duration(seconds: 1));
        });

        expect(logged(), isEmpty);
      });
    });
  });
}
