// ABOUTME: Hands a local video to Instagram's story composer.
// ABOUTME: Wraps the native channel; Instagram, not Divine, publishes the story.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:openvine/config/app_config.dart';

/// Why [InstagramStoryShareService.shareVideo] could not hand a video over.
enum InstagramStoryShareFailure {
  /// Instagram is not installed, or this build or platform cannot reach it.
  unavailable,

  /// The video file could not be read.
  fileUnreadable,

  /// Instagram is installed but did not open.
  launchFailed,
}

/// Thrown when a video could not be handed to Instagram.
class InstagramStoryShareException implements Exception {
  const InstagramStoryShareException(this.failure);

  final InstagramStoryShareFailure failure;

  @override
  String toString() => 'InstagramStoryShareException(${failure.name})';
}

/// Opens Instagram's story composer with a video as the story background.
///
/// Instagram's "Sharing to Stories" contract only opens the composer: the
/// user still posts the story there, and nothing tells the sharing app
/// whether they did. It also requires a Meta app id, so the share is offered
/// only in builds that carry one ([AppConfig.metaAppId]).
class InstagramStoryShareService {
  const InstagramStoryShareService({
    MethodChannel? channel,
    String appId = AppConfig.metaAppId,
  }) : _channel = channel ?? const MethodChannel(_channelName),
       _appId = appId;

  static const _channelName = 'divine/instagram_story_share';

  final MethodChannel _channel;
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
  /// Never throws; a failed lookup counts as unavailable.
  Future<bool> isAvailable() async {
    if (!_isSupportedHere) return false;
    try {
      return await _channel.invokeMethod<bool>('isAvailable') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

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
      throw InstagramStoryShareException(switch (e.code) {
        'UNAVAILABLE' => InstagramStoryShareFailure.unavailable,
        'FILE_UNREADABLE' => InstagramStoryShareFailure.fileUnreadable,
        _ => InstagramStoryShareFailure.launchFailed,
      });
    } on MissingPluginException {
      throw const InstagramStoryShareException(
        InstagramStoryShareFailure.unavailable,
      );
    }
  }
}
