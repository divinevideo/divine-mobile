// ABOUTME: Provides the presenter for warnings a finished publish carries
// ABOUTME: Shared by the publish screen and retries of a background upload

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/models/video_publish/publish_result.dart';
import 'package:openvine/providers/social_providers.dart';
import 'package:openvine/utils/publish_warnings.dart';

/// Shows the warnings of a finished publish.
///
/// Usable after an account switch disposed the container: the publish can
/// outlive it. The repository holding the invites went with it, so a retry
/// then says it is unavailable.
final publishWarningsProvider = Provider<void Function(PublishResult result)>(
  (ref) =>
      (result) => showPublishWarnings(
        result,
        inviteRepository: () => ref.mounted
            ? ref.read(collaboratorInviteRecoveryRepositoryProvider)
            : null,
      ),
);
