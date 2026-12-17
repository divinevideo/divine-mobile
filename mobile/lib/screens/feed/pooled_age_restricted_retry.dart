import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:infinite_video_feed/infinite_video_feed.dart'
    show VideoErrorType, VideoRetryResult;
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_playback_status/video_playback_status_cubit.dart';
import 'package:openvine/blocs/video_playback_status/video_playback_status_state.dart';
import 'package:openvine/extensions/modal_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/viewer_auth_result.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/router/navigator_keys.dart';
import 'package:openvine/screens/content_filters_screen.dart';
import 'package:openvine/utils/blossom_blob_hash.dart';
import 'package:openvine/utils/nsfw_storefront_policy.dart';
import 'package:openvine/utils/pause_aware_modals.dart';
import 'package:unified_logger/unified_logger.dart';

const _logName = 'PooledAgeRestrictedRetry';

typedef PooledAgeRestrictedSha256Resolver = String? Function({
  String? explicitSha256,
  String? videoUrl,
});

/// Outcome of a viewer-auth playback retry.
///
/// [status] distinguishes completed playback from an initialization that was
/// skipped. [errorType] carries the player's classification after a completed
/// failure. A 401 or 404 after a signed retry makes the video unavailable for
/// this feed session; every other result stays retryable.
typedef PooledRetryOutcome = ({
  VideoRetryResult status,
  VideoErrorType? errorType,
});

/// Reloads playback for the retried item with signed viewer-auth headers.
typedef PooledRetryPlayback = FutureOr<PooledRetryOutcome> Function(
  Map<String, String> httpHeaders,
);

/// Verifies access to an age-restricted pooled video, then retries playback
/// with viewer auth headers on the active pooled controller item.
Future<void> retryAgeRestrictedPooledVideo({
  required BuildContext context,
  required WidgetRef ref,
  required VideoEvent video,
  required int index,
  required PooledAgeRestrictedSha256Resolver resolveSha256,
  required PooledRetryPlayback retryPlayback,
}) async {
  Log.info(
    '🔐 [AGE-GATE] Starting age-restricted pooled retry for video ${video.id}',
    name: _logName,
    category: LogCategory.video,
  );

  // Drive the "Verify age" button's loading state for the whole operation so
  // the tap is never a silent wait. Captured up front (sync, pre-await) and
  // cleared in `finally` regardless of which branch exits.
  final playbackStatusCubit = context.read<VideoPlaybackStatusCubit>();
  if (playbackStatusCubit.state.isVerifying(video.id)) {
    return;
  }
  // A signed retry already got a 401 or 404; verifying again cannot clear it.
  if (playbackStatusCubit.state.hasAuthRetryExhausted(video.id)) {
    _showVideoUnavailable(context);
    return;
  }
  playbackStatusCubit.markVerifying(video.id);
  try {
    final retryInput = _resolveRetryInput(video, resolveSha256);
    if (retryInput == null) {
      Log.warning(
        'Skipping age-restricted retry: missing videoUrl for event '
        '${video.id}',
        name: _logName,
        category: LogCategory.video,
      );
      _showPlaybackStartFailed(context);
      return;
    }

    // BUD-01 (kind 24242) viewer auth is hash-bound: the origin authorizes any
    // variant URL of the blob, which is what lets the feed apply one header set
    // to every resolved source. Without a sha256 the auth path falls back to
    // URL-bound NIP-98, which would only authenticate the bare event URL and
    // re-401 on the optimized/HLS variants — refuse the retry instead.
    if (retryInput.sha256 == null) {
      Log.warning(
        'Skipping age-restricted retry: cannot resolve sha256 for event '
        '${video.id}',
        name: _logName,
        category: LogCategory.video,
      );
      _showPlaybackStartFailed(context);
      return;
    }

    final authResult = await ref
        .read(mediaAuthInterceptorProvider)
        .handleUnauthorizedMedia(
          context: context,
          sha256Hash: retryInput.sha256,
          url: retryInput.videoUrl,
          serverUrl: retryInput.serverUrl,
          category: 'video',
        );
    if (!context.mounted) return;

    switch (authResult) {
      case ViewerAuthAuthorized(:final headers):
        // The hash-bound token authorizes any variant of the blob, so the feed
        // applies these headers to every resolved playback source
        // (optimized/HLS/raw) for the retried item.
        final outcome = await retryPlayback(headers);
        // Reload can unmount the overlay that started the retry; the feed's
        // cubit still owns the outcome after it does.
        if (playbackStatusCubit.isClosed ||
            !playbackStatusCubit.state.isVerifying(video.id)) {
          return;
        }
        if (outcome.status != VideoRetryResult.played) {
          Log.warning(
            'Age-gated playback retry ${outcome.status.name} for event '
            '${video.id}; errorType=${outcome.errorType}',
            name: _logName,
            category: LogCategory.video,
          );
          if (!_isUnavailableAfterViewerAuth(outcome)) {
            if (context.mounted) _showPlaybackStartFailed(context);
            return;
          }
          playbackStatusCubit.markAuthRetryExhausted(video.id);
          playbackStatusCubit.report(video.id, PlaybackStatus.unavailable);
          if (context.mounted) _showVideoUnavailable(context);
          return;
        }
        playbackStatusCubit
          ..markViewerAuthAuthorized(video.id)
          ..report(video.id, PlaybackStatus.ready);
      case ViewerAuthSignerUnreachable():
        // A remote signer timed out — distinct from a verify failure, since the
        // remedy is checking the connection rather than re-verifying.
        Log.warning(
          'Age-gated playback signer unreachable for event ${video.id}',
          name: _logName,
          category: LogCategory.video,
        );
        _showSignerUnreachable(context);
      case ViewerAuthBlockedByPreference():
        if (usesWebOnlyNsfwControls) return;
        // The viewer is verified but adult content is switched off in their
        // Content Filters (the default). Offer the jump to that screen instead
        // of implying verification failed. Unawaited so the "Verify age"
        // spinner clears as the sheet opens rather than when it closes.
        unawaited(_promptAdultContentHidden(context));
      case ViewerAuthAccountStatusUnknown():
        Log.warning(
          'Age-gated playback still waiting on the account status for event '
          '${video.id}',
          name: _logName,
          category: LogCategory.video,
        );
        _showVerifyAgeFailed(context);
      case ViewerAuthUnavailable():
        // Unavailable covers a deliberate decline and a protected minor (both
        // stay silent) and an accept-then-no-header case. It can also arrive
        // while the account's status is unknown, if checking it failed or the
        // account changed meanwhile. Surface feedback for all but the decline
        // and the minor, so none of the others is a silent no-op.
        final ageVerification = ref.read(ageVerificationServiceProvider);
        if (ageVerification.isAdultContentVerified ||
            ageVerification.isAwaitingAccountStatus) {
          Log.warning(
            'Age-gated playback auth unavailable for '
            'event ${video.id}',
            name: _logName,
            category: LogCategory.video,
          );
          _showVerifyAgeFailed(context);
        }
    }
  } finally {
    if (!playbackStatusCubit.isClosed) {
      playbackStatusCubit.clearVerifying(video.id);
    }
  }
}

/// Silently retries pooled age-restricted playback when the viewer's existing
/// preferences already allow adult media to play without prompting.
Future<void> autoRetryAgeRestrictedPooledVideo({
  required BuildContext context,
  required WidgetRef ref,
  required VideoEvent video,
  required int index,
  required PooledAgeRestrictedSha256Resolver resolveSha256,
  required PooledRetryPlayback retryPlayback,
}) async {
  final mediaAuthInterceptor = ref.read(mediaAuthInterceptorProvider);
  if (!await mediaAuthInterceptor.canAutoAuthorizeAdultMedia()) return;
  if (!context.mounted) return;

  final retryInput = _resolveRetryInput(video, resolveSha256);
  if (retryInput == null || retryInput.sha256 == null) return;

  final playbackStatusCubit = context.read<VideoPlaybackStatusCubit>();
  if (playbackStatusCubit.state.isVerifying(video.id) ||
      playbackStatusCubit.state.hasAuthRetryExhausted(video.id)) {
    return;
  }

  playbackStatusCubit.markVerifying(video.id);
  try {
    final authResult = await mediaAuthInterceptor
        .createAutoAuthHeadersForAdultMedia(
          sha256Hash: retryInput.sha256,
          url: retryInput.videoUrl,
          serverUrl: retryInput.serverUrl,
        );
    if (!context.mounted) return;

    switch (authResult) {
      case ViewerAuthAuthorized(:final headers):
        final outcome = await retryPlayback(headers);
        if (playbackStatusCubit.isClosed ||
            !playbackStatusCubit.state.isVerifying(video.id)) {
          return;
        }
        if (outcome.status != VideoRetryResult.played) {
          Log.warning(
            'Automatic age-gated playback retry ${outcome.status.name} for '
            'event ${video.id}; errorType=${outcome.errorType}',
            name: _logName,
            category: LogCategory.video,
          );
          if (!_isUnavailableAfterViewerAuth(outcome)) return;
          playbackStatusCubit.markAuthRetryExhausted(video.id);
          playbackStatusCubit.report(video.id, PlaybackStatus.unavailable);
          return;
        }
        playbackStatusCubit
          ..markViewerAuthAuthorized(video.id)
          ..report(video.id, PlaybackStatus.ready);
      case ViewerAuthSignerUnreachable():
      case ViewerAuthBlockedByPreference():
      case ViewerAuthAccountStatusUnknown():
      case ViewerAuthUnavailable():
        break;
    }
  } finally {
    if (!playbackStatusCubit.isClosed) {
      playbackStatusCubit.clearVerifying(video.id);
    }
  }
}

/// Surfaces a localized failure so a tapped "Verify age" button is never a
/// silent no-op when verification can't complete.
void _showVerifyAgeFailed(BuildContext context) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    DivineSnackbarContainer.snackBar(context.l10n.videoErrorVerifyAgeFailed),
  );
}

/// Surfaces a neutral unavailable message once a signed retry cannot
/// recover the video.
///
/// Uses the body copy rather than the title so the snackbar reads as a
/// sentence instead of repeating the overlay heading verbatim.
void _showVideoUnavailable(BuildContext context) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    DivineSnackbarContainer.snackBar(context.l10n.videoErrorUnavailableBody),
  );
}

/// Whether a signed retry ended in a 401 or 404, which verifying again
/// cannot clear. Every other failure stays eligible for another attempt.
bool _isUnavailableAfterViewerAuth(PooledRetryOutcome outcome) =>
    outcome.status == VideoRetryResult.failed &&
    (outcome.errorType == VideoErrorType.ageRestricted ||
        outcome.errorType == VideoErrorType.notFound);

/// Tells a viewer that the player did not start after successful viewer auth.
void _showPlaybackStartFailed(BuildContext context) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    DivineSnackbarContainer.snackBar(
      context.l10n.videoErrorPlaybackStartFailed,
    ),
  );
}

/// Tells an age-verified viewer that adult content is switched off in their
/// Content Filters and offers to open that screen.
///
/// A snackbar was a dead end here: the remedy lives two taps deep in settings,
/// and the message disappeared before the viewer could act on it.
Future<void> _promptAdultContentHidden(BuildContext context) async {
  if (!context.mounted) return;
  final openFilters = await context.showVideoPausingVineBottomSheet<bool>(
    scrollable: false,
    showHeaderDivider: false,
    // The sheet outlives the error overlay that opened it: the overlay is a
    // conditional child of the feed item, and any non-append-only feed emit
    // clears the error state behind the open sheet, unmounting it. Resolving
    // anything through the caller's context on tap then hit a defunct element
    // and both buttons went inert (#7291). Everything inside the sheet reads
    // from the sheet's own subtree, which stays mounted while the sheet is up.
    body: Builder(
      builder: (sheetContext) => VineBottomSheetPrompt(
        sticker: DivineStickerName.underConstructionSign,
        title: sheetContext.l10n.videoErrorAdultContentHiddenTitle,
        subtitle: sheetContext.l10n.videoErrorAdultContentHiddenBody,
        primaryButtonText: sheetContext.l10n.videoErrorAdultContentHiddenAction,
        onPrimaryPressed: () => sheetContext.popModalIfMounted(true),
        secondaryButtonText: sheetContext.l10n.commonNotNow,
        onSecondaryPressed: () => sheetContext.popModalIfMounted(false),
      ),
    ),
  );
  if (openFilters != true) return;

  // Popping the sheet is not enough on its own: the same unmount that made the
  // buttons inert also leaves the caller's context defunct, so pushing from it
  // is skipped and the CTA closes the sheet without opening what it names
  // (#7350). The root navigator outlives every feed item, and go_router wraps
  // it in an InheritedGoRouter, so a push resolves from there — the same
  // durable-context route upload_failure_sheet already takes.
  final target = context.mounted ? context : NavigatorKeys.root.currentContext;
  if (target == null || !target.mounted) return;
  await target.pushWithVideoPause<void>(ContentFiltersScreen.path);
}

/// Surfaces the connectivity-specific message when a remote signer didn't
/// respond in time, so the viewer knows to check their connection rather than
/// re-verify their age.
void _showSignerUnreachable(BuildContext context) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    DivineSnackbarContainer.snackBar(
      context.l10n.videoErrorVerifyAgeSignerUnreachable,
    ),
  );
}

_PooledRetryInput? _resolveRetryInput(
  VideoEvent video,
  PooledAgeRestrictedSha256Resolver resolveSha256,
) {
  final videoUrl = video.videoUrl;
  if (videoUrl == null || videoUrl.isEmpty) {
    return null;
  }

  return _PooledRetryInput(
    videoUrl: videoUrl,
    sha256: resolveSha256(explicitSha256: video.sha256, videoUrl: videoUrl),
    serverUrl: extractMediaServerUrl(videoUrl),
  );
}

class _PooledRetryInput {
  const _PooledRetryInput({
    required this.videoUrl,
    required this.sha256,
    required this.serverUrl,
  });

  final String videoUrl;
  final String? sha256;
  final String? serverUrl;
}
