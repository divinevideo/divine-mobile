// ABOUTME: Logs every hang the user could feel: when, how long, where and why.
// ABOUTME: Covers a blocked main thread and frames stuck on the raster thread.

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show FramePhase, FrameTiming;

import 'package:clock/clock.dart';
import 'package:openvine/observability/main_thread_stacks.dart';
import 'package:openvine/observability/screen_frame_trace.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:unified_logger/unified_logger.dart';

/// Logs a warning for each hang while the app is in the foreground.
///
/// A periodic timer that fires late means the main thread was blocked: Dart
/// runs on it, and so do touches and plugins. Dart cannot see what blocked it,
/// so the log adds the stacks [MainThreadStacks] took meanwhile. A frame can
/// also get stuck on the raster thread while the main thread is free, which
/// only its frame timing shows.
///
/// Logs only. Nothing here is sent to analytics or crash reporting.
class AppHangMonitor {
  AppHangMonitor({
    required String? Function() currentScreen,
    MainThreadStacks stacks = const NativeMainThreadStacks(),
    FrameTimingsSource timings = const SchedulerFrameTimingsSource(),
    Stopwatch Function() stopwatch = Stopwatch.new,
  }) : _currentScreen = currentScreen,
       _stacks = stacks,
       _timings = timings,
       _stopwatch = stopwatch;

  /// The shortest hang logged, the same as a frozen frame's.
  static const threshold = Duration(
    microseconds: ScreenFrameTrace.frozenFrameMicros,
  );

  /// How often the main thread is checked. A hang can be this much longer than
  /// logged, and one this close to [threshold] can be missed.
  static const checkInterval = Duration(milliseconds: 250);

  /// Stacks are long, and a bug report has room for few. Within this time of
  /// a screen's last ones, only a longer hang there gets its own.
  static const stacksInterval = Duration(minutes: 5);

  static const _maximumSamples = 3;

  /// Leaves room for the rest of the line in a bug report's 500 characters.
  static const _maximumStackLength = 380;
  static const _separator = ' < ';
  static const _logName = 'AppHang';

  final String? Function() _currentScreen;
  final MainThreadStacks _stacks;
  final FrameTimingsSource _timings;

  /// Never the wall clock: setting it would look like a hang.
  final Stopwatch Function() _stopwatch;

  Timer? _timer;
  late Stopwatch _sinceCheck;
  final _lastStacks = <String, ({Stopwatch since, Duration blocked})>{};

  /// Watches only in the foreground: the system holds back a background app's
  /// timers, which would look like a hang.
  void setForeground(bool foreground) {
    if (foreground == (_timer != null)) return;
    if (foreground) {
      _sinceCheck = _stopwatch()..start();
      _timer = Timer.periodic(checkInterval, (_) => _check());
      _timings.addTimingsCallback(_onTimings);
      _detach(_stacks.start(), 'start main thread watchdog');
    } else {
      _timer?.cancel();
      _timer = null;
      _timings.removeTimingsCallback(_onTimings);
      _detach(_stacks.stop(), 'stop main thread watchdog');
    }
  }

  void dispose() => setForeground(false);

  void _check() {
    final gap = _sinceCheck.elapsed;
    _sinceCheck.reset();
    final blocked = gap - checkInterval;
    if (blocked < threshold) return;
    final screen = _screen();
    final startedAt = clock.now().toUtc().subtract(blocked);
    _log(
      'Main thread blocked for ${blocked.inMilliseconds} ms '
      'from ${startedAt.toIso8601String()} on $screen',
    );
    if (_lastStacks[screen] case final last?
        when last.since.elapsed < stacksInterval && blocked <= last.blocked) {
      return;
    }
    _detach(_logStacks(gap, blocked, screen), 'log main thread stacks');
  }

  Future<void> _logStacks(
    Duration gap,
    Duration blocked,
    String screen,
  ) async {
    final sinceEnd = _stopwatch()..start();
    final samples = await _stacks.take();
    // An older sample belongs to a stall too short to be logged, a newer one
    // to work that held up the answer.
    final stacks = [
      for (final sample in samples)
        if (gap + sinceEnd.elapsed - sample.age case final offset
            when !offset.isNegative &&
                offset <= gap &&
                sample.frames.isNotEmpty)
          (offset: offset, frames: sample.frames),
    ];
    if (stacks.isEmpty) return;
    _lastStacks[screen] = (since: _stopwatch()..start(), blocked: blocked);
    final shared = _sharedCallers([for (final stack in stacks) stack.frames]);
    final first = stacks.first.frames;
    if (shared > 0) {
      _log(
        'Blocked in, all ${stacks.length} samples: '
        '${_shorten(first.sublist(first.length - shared), keepOutermost: false)}',
      );
    }
    for (final stack in _spread(stacks)) {
      final inner = stack.frames.sublist(0, stack.frames.length - shared);
      if (inner.isEmpty) continue;
      _log(
        'Blocked in, at ${stack.offset.inMilliseconds} ms: '
        '${_shorten(inner, keepOutermost: true)}',
      );
    }
  }

  /// How many of the outermost frames every stack has in common.
  ///
  /// A caller that is still waiting keeps its return address, so the innermost
  /// shared frame is the call that lasted. The frames inside it differ from
  /// sample to sample even when it is one long call. One sample cannot tell
  /// what lasted, and neither can stacks that lost their outermost frames.
  static int _sharedCallers(List<List<String>> stacks) {
    if (stacks.length < 2 ||
        stacks.any((s) => s.length >= MainThreadSample.maximumFrames)) {
      return 0;
    }
    final first = stacks.first;
    var shared = 0;
    while (stacks.every(
      (stack) =>
          shared < stack.length &&
          shared < first.length &&
          stack[stack.length - 1 - shared] == first[first.length - 1 - shared],
    )) {
      shared++;
    }
    return shared;
  }

  /// At most [_maximumSamples] of [stacks], from its start to its end.
  static Iterable<T> _spread<T>(List<T> stacks) {
    if (stacks.length <= _maximumSamples) return stacks;
    const last = _maximumSamples - 1;
    return [
      for (var i = 0; i <= last; i++) stacks[i * (stacks.length - 1) ~/ last],
    ];
  }

  /// Joins [frames], innermost first, leaving some out if they are too long
  /// for one line: the outermost, or with [keepOutermost] the middle ones.
  static String _shorten(List<String> frames, {required bool keepOutermost}) {
    final inner = <String>[];
    final outer = <String>[];
    var length = 0;
    for (var i = 0; i < frames.length; i++) {
      final fromOutside = keepOutermost && i.isOdd;
      final frame = fromOutside
          ? frames[frames.length - 1 - outer.length]
          : frames[inner.length];
      length += frame.length + _separator.length;
      if (length > _maximumStackLength && i > 0) {
        return [...inner, '…', ...outer.reversed].join(_separator);
      }
      (fromOutside ? outer : inner).add(frame);
    }
    return [...inner, ...outer.reversed].join(_separator);
  }

  void _onTimings(List<FrameTiming> timings) {
    var raster = 0;
    for (var i = 0; i < timings.length; i++) {
      final timing = timings[i];
      raster = math.max(
        raster,
        timing.timestampInMicroseconds(FramePhase.rasterFinish) -
            timing.timestampInMicroseconds(FramePhase.rasterStart),
      );
    }
    if (raster < threshold.inMicroseconds) return;
    _log(
      'Drawing blocked: one frame took '
      '${raster ~/ Duration.microsecondsPerMillisecond} ms on the raster '
      'thread, on ${_screen()}',
    );
  }

  String _screen() => _currentScreen() ?? 'unknown screen';

  /// A warning, because a bug report keeps those longer than info lines.
  void _log(String message) =>
      Log.warning(message, name: _logName, category: LogCategory.system);

  void _detach(Future<void> work, String description) => runDetached(
    work,
    description,
    logName: _logName,
    category: LogCategory.system,
  );
}
