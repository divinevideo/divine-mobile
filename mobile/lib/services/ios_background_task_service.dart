// ABOUTME: Requests short iOS background execution windows via platform channel.
// ABOUTME: Keeps lifecycle network work alive before iOS suspends the isolate.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:unified_logger/unified_logger.dart';

/// Active OS background execution window that must be released when work ends.
abstract interface class BackgroundTaskHandle {
  /// Ends this background task. Calling more than once is a no-op.
  Future<void> end();
}

/// Acquires short OS background execution windows for critical lifecycle work.
abstract interface class BackgroundTaskGuard {
  /// Begins a named background task, or returns `null` when unavailable or
  /// unnecessary on the current platform.
  Future<BackgroundTaskHandle?> begin(String name);
}

/// Method-channel-backed iOS background task service.
///
/// On non-iOS platforms (including Android, desktop, and web), [begin] is a
/// no-op returning `null` without invoking any platform channel.
class IosBackgroundTaskService implements BackgroundTaskGuard {
  const IosBackgroundTaskService({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(_channelName);

  static const _channelName = 'divine/background_task';

  final MethodChannel _channel;

  @override
  Future<BackgroundTaskHandle?> begin(String name) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) {
      return null;
    }

    try {
      final taskId = await _channel.invokeMethod<int>('begin', {'name': name});
      if (taskId == null) return null;
      return _IosBackgroundTaskHandle(channel: _channel, taskId: taskId);
    } on PlatformException catch (e) {
      Log.warning(
        'Background task begin failed ($name): $e',
        name: 'IosBackgroundTaskService',
        category: LogCategory.system,
      );
      return null;
    } on MissingPluginException catch (e) {
      Log.warning(
        'Background task channel missing ($name); skipping: $e',
        name: 'IosBackgroundTaskService',
        category: LogCategory.system,
      );
      return null;
    }
  }
}

class _IosBackgroundTaskHandle implements BackgroundTaskHandle {
  _IosBackgroundTaskHandle({
    required MethodChannel channel,
    required int taskId,
  }) : _channel = channel,
       _taskId = taskId;

  final MethodChannel _channel;
  final int _taskId;
  bool _ended = false;

  @override
  Future<void> end() async {
    if (_ended) return;
    _ended = true;

    try {
      await _channel.invokeMethod<void>('end', {'taskId': _taskId});
    } on PlatformException catch (e) {
      Log.warning(
        'Background task end failed ($_taskId): $e',
        name: 'IosBackgroundTaskService',
        category: LogCategory.system,
      );
    } on MissingPluginException catch (e) {
      Log.warning(
        'Background task channel missing on end ($_taskId): $e',
        name: 'IosBackgroundTaskService',
        category: LogCategory.system,
      );
    }
  }
}
