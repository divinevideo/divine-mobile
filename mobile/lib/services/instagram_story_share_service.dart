// ABOUTME: Hands a local video to Instagram's story composer.
// ABOUTME: Wraps the native channel; Instagram, not Divine, publishes the story.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:openvine/config/app_config.dart';
import 'package:unified_logger/unified_logger.dart';

/// Why [InstagramStoryShareService.shareVideo] could not hand a video over.
enum InstagramStoryShareFailure {
  /// Instagram is not installed, or this build or platform cannot reach it.
  unavailable,

  /// The video file could not be read, or could not be copied for Instagram.
  fileUnreadable,

  /// Instagram did not open, or the native side refused the request.
  launchFailed,
}

/// Thrown when a video could not be handed to Instagram.
class InstagramStoryShareException implements Exception {
  const InstagramStoryShareException(this.failure, {this.code, this.message});

  final InstagramStoryShareFailure failure;

  /// The error code the native side answered with. Null when the failure was
  /// decided here, before or without a native answer.
  final String? code;

  /// What the failing side said went wrong, such as why a file could not be
  /// read. Several native causes share one [failure], so this and [code] are
  /// what tells them apart in a log.
  final String? message;

  @override
  String toString() =>
      'InstagramStoryShareException(${failure.name}, code: $code, '
      'message: $message)';
}

/// Opens Instagram's story composer with a video as the story background.
///
/// Instagram's "Sharing to Stories" contract only opens the composer: the
/// user still posts the story there, and nothing tells the sharing app
/// whether they did. It also requires a Meta app id, so the share is offered
/// only in builds that carry one ([AppConfig.metaAppId]).
class InstagramStoryShareService {
  const InstagramStoryShareService({String appId = AppConfig.metaAppId})
    : _appId = appId;

  static const _channel = MethodChannel('divine/instagram_story_share');

  final String _appId;

  bool get _isSupportedHere =>
      _appId.isNotEmpty &&
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  /// Whether a video can be shared to Instagram Stories right now: this build
  /// has a Meta app id, the platform is iOS or Android, and Instagram is
  /// installed.
  ///
  /// Never throws; a failed lookup is logged and counts as unavailable.
  Future<bool> isAvailable() async {
    if (!_isSupportedHere) return false;
    try {
      return await _channel.invokeMethod<bool>('isAvailable') ?? false;
    } on PlatformException catch (e, stackTrace) {
      _logFailedLookup(e, stackTrace);
      return false;
    } on MissingPluginException catch (e, stackTrace) {
      _logFailedLookup(e, stackTrace);
      return false;
    }
  }

  // A build with an app id on iOS or Android should always get an answer, so
  // a failure here means the native side is broken, not that Instagram is
  // missing: without this line the action would just disappear.
  void _logFailedLookup(Object error, StackTrace stackTrace) => Log.warning(
    'Could not ask whether Instagram can take a story',
    name: 'InstagramStoryShareService',
    category: LogCategory.video,
    error: error,
    stackTrace: stackTrace,
  );

  /// Opens Instagram's story composer on the video at [filePath].
  ///
  /// Completes once Instagram has been asked to open.
  ///
  /// Throws:
  ///
  /// * [InstagramStoryShareException] when the video could not be handed
  ///   over; its [InstagramStoryShareException.failure] says why.
  Future<void> shareVideo(String filePath) async {
    if (!_isSupportedHere) {
      throw const InstagramStoryShareException(
        InstagramStoryShareFailure.unavailable,
      );
    }
    try {
      await _channel.invokeMethod<void>('shareVideo', {
        'path': filePath,
        'appId': _appId,
      });
    } on PlatformException catch (e) {
      throw InstagramStoryShareException(
        switch (e.code) {
          'UNAVAILABLE' => InstagramStoryShareFailure.unavailable,
          'FILE_UNREADABLE' => InstagramStoryShareFailure.fileUnreadable,
          // LAUNCH_FAILED, INVALID_ARGUMENT, and any code a newer native
          // side answers with.
          _ => InstagramStoryShareFailure.launchFailed,
        },
        code: e.code,
        message: e.message,
      );
    } on MissingPluginException catch (e) {
      throw InstagramStoryShareException(
        InstagramStoryShareFailure.unavailable,
        message: e.message,
      );
    }
  }
}
