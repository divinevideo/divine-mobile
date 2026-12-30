// ABOUTME: Tells the creator what a finished publish left out: collaborator
// ABOUTME: invites that did not go out, with a retry, and a dropped sound.

import 'package:dm_repository/dm_repository.dart'
    show CollaboratorInviteRetrySummary, DmRepository;
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_publish/publish_result.dart';
import 'package:openvine/router/navigator_keys.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:unified_logger/unified_logger.dart';

/// Shows the warnings [result] carries, over whichever screen is open.
///
/// A [PublishError] can carry some too: those of the series episodes that went
/// out before the one that failed. A retry posts only the rest, so they show
/// now or never.
///
/// [inviteRepository] is asked only once the creator retries an invite. It
/// returns null when the account the invites belong to is gone.
void showPublishWarnings(
  PublishResult result, {
  required DmRepository? Function() inviteRepository,
}) {
  final (inviteWarnings, audioReuseDegraded) = switch (result) {
    PublishSuccess(:final inviteWarnings, :final audioReuseDegraded) ||
    PublishError(
      :final inviteWarnings,
      :final audioReuseDegraded,
    ) => (inviteWarnings, audioReuseDegraded),
    PublishedPrivately() => (const <CollaboratorInviteWarning>[], false),
    PublishScheduled(:final audioReuseDegraded) => (
      const <CollaboratorInviteWarning>[],
      audioReuseDegraded,
    ),
  };
  if (inviteWarnings.isEmpty && !audioReuseDegraded) return;

  final target = _snackBarTarget();
  if (target == null) return;
  final (l10n, messenger) = target;

  if (inviteWarnings.isNotEmpty) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          l10n.videoPublishCollaboratorInviteWarning(inviteWarnings.length),
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 8),
        action: SnackBarAction(
          label: l10n.profileCollaboratorInviteRetryAction,
          onPressed: () => runDetached(
            _retryCollaboratorInvites(
              messenger: messenger,
              warnings: inviteWarnings,
              repository: inviteRepository(),
            ),
            'retry collaborator invites',
            logName: 'PublishWarnings',
            category: LogCategory.video,
          ),
        ),
      ),
    );
  }

  // The publish succeeded but the reusable sound the creator opted into did
  // not. Saying so beats a plain success snackbar that hides a dropped
  // sharing choice — the sound can still be attached by editing the video.
  if (audioReuseDegraded) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.publishAudioReuseDegradedWarning),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 8),
      ),
    );
  }
}

/// Picks the snackbar line for a finished collaborator-invite retry.
///
/// Transient failures (still queued) take priority; a blocked invite (a
/// confirmed #176 policy block, or one addressed to its own creator, #8363)
/// is terminal and reported apart from "still needs to send"; otherwise
/// every invite was delivered.
@visibleForTesting
String collaboratorInviteRetryResultMessage(
  AppLocalizations l10n,
  CollaboratorInviteRetrySummary summary,
) {
  if (summary.failureCount > 0) {
    return l10n.videoPublishCollaboratorInviteWarning(summary.failureCount);
  }
  if (summary.blockedCount > 0) {
    return l10n.profileCollaboratorInviteBlockedResult(summary.blockedCount);
  }
  return l10n.profileCollaboratorInviteRetryResult(0);
}

/// Resolves l10n nullably for the same reason as the publish-success snackbar
/// in `main.dart`: a deactivated root element still reports `mounted` while
/// every ancestor lookup returns null (#7289).
(AppLocalizations, ScaffoldMessengerState)? _snackBarTarget() {
  final context = NavigatorKeys.root.currentContext;
  if (context == null || !context.mounted) return null;
  final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
  final messenger = ScaffoldMessenger.maybeOf(context);
  return l10n == null || messenger == null ? null : (l10n, messenger);
}

Future<void> _retryCollaboratorInvites({
  required ScaffoldMessengerState messenger,
  required List<CollaboratorInviteWarning> warnings,
  required DmRepository? repository,
}) async {
  final l10n = _snackBarTarget()?.$1;
  if (l10n == null) return;
  if (repository == null) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.profileCollaboratorInviteRetryUnavailable),
        behavior: SnackBarBehavior.floating,
      ),
    );
    return;
  }

  // Every episode of a series is a video of its own, with its own invites.
  final pubkeysByVideo = <String, List<String>>{};
  for (final warning in warnings) {
    pubkeysByVideo
        .putIfAbsent(warning.videoAddress, () => [])
        .add(warning.collaboratorPubkey);
  }
  var total = const CollaboratorInviteRetrySummary(
    attemptedCount: 0,
    successCount: 0,
    failureCount: 0,
  );
  for (final MapEntry(key: address, value: pubkeys) in pubkeysByVideo.entries) {
    final summary = await repository.retryPendingCollaboratorInvitesForVideo(
      videoAddress: address,
      collaboratorPubkeys: pubkeys,
    );
    total = CollaboratorInviteRetrySummary(
      attemptedCount: total.attemptedCount + summary.attemptedCount,
      successCount: total.successCount + summary.successCount,
      failureCount: total.failureCount + summary.failureCount,
      blockedCount: total.blockedCount + summary.blockedCount,
    );
  }
  if (!messenger.mounted) return;
  messenger.showSnackBar(
    SnackBar(
      content: Text(collaboratorInviteRetryResultMessage(l10n, total)),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
