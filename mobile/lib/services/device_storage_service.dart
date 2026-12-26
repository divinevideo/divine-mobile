// ABOUTME: Reads the device's disk capacity and free space through a native
// ABOUTME: method channel. Returns null where the platform does not report it.

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:unified_logger/unified_logger.dart';

/// Capacity and free space of the volume that holds the app's data.
class DeviceStorageSpace extends Equatable {
  /// Creates a storage reading.
  ///
  /// [unusedBytes] defaults to [freeBytes], for a platform that does not tell
  /// the two apart.
  const DeviceStorageSpace({
    required this.totalBytes,
    required this.freeBytes,
    int? unusedBytes,
  }) : unusedBytes = unusedBytes ?? freeBytes;

  /// Total capacity of the volume in bytes.
  final int totalBytes;

  /// Bytes the app could still write, counting what the OS would free up to
  /// make room.
  final int freeBytes;

  /// Bytes nothing occupies right now, which on iOS can be many gigabytes
  /// less than [freeBytes]. The figure to size caches by.
  final int unusedBytes;

  @override
  List<Object?> get props => [totalBytes, freeBytes, unusedBytes];
}

/// Method-channel-backed reader for the device's disk space.
///
/// iOS reports `volumeAvailableCapacityForImportantUsage`, which includes
/// space the OS would purge on demand, as [DeviceStorageSpace.freeBytes] and
/// `volumeAvailableCapacity` as [DeviceStorageSpace.unusedBytes]. Android
/// reports `StatFs` over the app's files directory for both. Web and desktop
/// builds have no channel and report null.
class DeviceStorageService {
  /// Creates a reader that talks to [channel], or the app's own channel.
  const DeviceStorageService({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(_channelName);

  static const _channelName = 'divine/device_storage';

  final MethodChannel _channel;

  /// The current disk capacity and free space, or null when unknown.
  Future<DeviceStorageSpace?> storageSpace() async {
    if (kIsWeb ||
        !(defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      return null;
    }

    try {
      final reading = await _channel.invokeMapMethod<String, Object?>(
        'getStorageSpace',
      );
      final total = reading?['totalBytes'];
      final free = reading?['freeBytes'];
      final unused = reading?['unusedBytes'] ?? free;
      // The warnings carry no figures: on iOS, E174.1 keeps disk space on
      // the device, and logs travel with bug reports.
      if (reading == null) {
        Log.warning(
          'Device storage unavailable from the platform',
          name: 'DeviceStorageService',
          category: LogCategory.system,
        );
        return null;
      }
      if (total is! int ||
          free is! int ||
          total <= 0 ||
          free < 0 ||
          free > total ||
          unused is! int ||
          unused < 0 ||
          unused > total) {
        Log.warning(
          'Device storage reading rejected as inconsistent',
          name: 'DeviceStorageService',
          category: LogCategory.system,
        );
        return null;
      }
      return DeviceStorageSpace(
        totalBytes: total,
        freeBytes: free,
        unusedBytes: unused,
      );
    } on PlatformException catch (e) {
      Log.warning(
        'Device storage lookup failed: ${e.code}',
        name: 'DeviceStorageService',
        category: LogCategory.system,
      );
      return null;
    } on MissingPluginException {
      Log.warning(
        'Device storage channel missing',
        name: 'DeviceStorageService',
        category: LogCategory.system,
      );
      return null;
    }
  }
}
