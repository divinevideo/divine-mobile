// ABOUTME: Providers for sharing a video to Instagram Stories.
// ABOUTME: The service, and whether the share can be offered on this device.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/services/instagram_story_share_service.dart';

/// Hands a video to Instagram's story composer.
final instagramStoryShareServiceProvider = Provider<InstagramStoryShareService>(
  (_) => const InstagramStoryShareService(),
);

/// Whether sharing to Instagram Stories can be offered right now.
///
/// Auto-disposed, so each opening of the share sheet asks again and picks up
/// Instagram being installed or removed since the last one.
final FutureProvider<bool> instagramStoryShareAvailableProvider =
    FutureProvider.autoDispose<bool>(
      (ref) => ref.watch(instagramStoryShareServiceProvider).isAvailable(),
    );
