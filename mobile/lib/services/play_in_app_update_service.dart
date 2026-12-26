// ABOUTME: Google Play in-app updates through the native `divine/play_app_update`
// ABOUTME: channel. Only Android installs from Play can use it.

import 'package:app_update_repository/app_update_repository.dart';
import 'package:flutter/services.dart';
import 'package:unified_logger/unified_logger.dart';

/// Asks Google Play about updates and runs Play's full-screen update.
///
/// Play answers only for an install it made; on any other install, and on a
/// device without the Play Store, the check throws and the update reports
/// [InAppUpdateOutcome.unavailable].
class PlayInAppUpdateService implements InAppUpdater {
  /// Creates a [PlayInAppUpdateService].
  const PlayInAppUpdateService({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(_channelName);

  static const _channelName = 'divine/play_app_update';
  static const _logName = 'PlayInAppUpdateService';

  final MethodChannel _channel;

  @override
  Future<bool> isUpdateAvailable() async {
    final bool? available;
    try {
      available = await _channel.invokeMethod<bool>('isUpdateAvailable');
    } on PlatformException catch (e) {
      throw _checkFailed('${e.code}: ${e.message}');
    } on MissingPluginException {
      throw _checkFailed('channel is missing');
    }
    if (available == null) throw _checkFailed('returned nothing');
    return available;
  }

  @override
  Future<int?> availableVersionCode() async {
    try {
      return await _channel.invokeMethod<int>('availableVersionCode');
    } on PlatformException catch (e) {
      throw _checkFailed('${e.code}: ${e.message}');
    } on MissingPluginException {
      throw _checkFailed('channel is missing');
    }
  }

  // Without Play's answer the GitHub release decides about the update nudge,
  // and no update is newly required, so this log is the only record of why a
  // Play install did or did not see one.
  InAppUpdaterException _checkFailed(String reason) {
    Log.warning(
      'Play update check failed: $reason',
      name: _logName,
      category: LogCategory.system,
    );
    return InAppUpdaterException('Play update check failed: $reason');
  }

  @override
  Future<InAppUpdateOutcome> startImmediateUpdate() async {
    final String? outcome;
    try {
      outcome = await _channel.invokeMethod<String>('startImmediateUpdate');
    } on PlatformException catch (e) {
      Log.warning(
        'Play update could not start: ${e.code}',
        name: _logName,
        category: LogCategory.system,
      );
      return InAppUpdateOutcome.unavailable;
    } on MissingPluginException {
      return InAppUpdateOutcome.unavailable;
    }

    final result = switch (outcome) {
      'accepted' => InAppUpdateOutcome.accepted,
      'canceled' => InAppUpdateOutcome.canceled,
      'failed' => InAppUpdateOutcome.failed,
      _ => InAppUpdateOutcome.unavailable,
    };
    Log.info(
      'Play update ended: ${result.name}',
      name: _logName,
      category: LogCategory.system,
    );
    return result;
  }
}
