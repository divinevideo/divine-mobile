// ABOUTME: Call stacks the native watchdog took while the main thread was stuck.
// ABOUTME: Backed by MainThreadWatchdog on iOS and Android, by nothing elsewhere.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// What the main thread was running at one moment of a hang.
class MainThreadSample {
  const MainThreadSample({required this.age, required this.frames});

  /// The most frames the native watchdogs keep. A stack this long has lost its
  /// outermost ones.
  static const maximumFrames = 1024;

  /// How long ago the sample was taken.
  final Duration age;

  /// The functions on the stack, innermost first.
  final List<String> frames;
}

/// Watches the main thread from outside Dart, which cannot run while it hangs.
abstract interface class MainThreadStacks {
  Future<void> start();

  Future<void> stop();

  /// The samples of the latest hang, oldest first. Each is returned once.
  Future<List<MainThreadSample>> take();
}

/// The [MainThreadStacks] of the app's native `MainThreadWatchdog`.
class NativeMainThreadStacks implements MainThreadStacks {
  const NativeMainThreadStacks();

  @visibleForTesting
  static const channel = MethodChannel('org.openvine/main_thread_stacks');

  static bool get _isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  @override
  Future<void> start() => _invoke<void>('start');

  @override
  Future<void> stop() => _invoke<void>('stop');

  @override
  Future<List<MainThreadSample>> take() async {
    final samples = await _invoke<List<Object?>>('take') ?? const [];
    return [
      for (final sample in samples.whereType<Map<Object?, Object?>>())
        if ((sample['age_ms'], sample['frames']) case (
          final int ageMs,
          final List<Object?> frames,
        ))
          MainThreadSample(
            age: Duration(milliseconds: ageMs),
            frames: frames.whereType<String>().toList(),
          ),
    ];
  }

  static Future<T?> _invoke<T>(String method) async {
    if (!_isSupported) return null;
    try {
      return await channel.invokeMethod<T>(method);
    } on MissingPluginException {
      // An engine without the app's own channels, as in widget tests.
      return null;
    }
  }
}
