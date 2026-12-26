import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/video_playback_status/video_playback_status_cubit.dart';
import 'package:openvine/blocs/video_playback_status/video_playback_status_state.dart';

/// Fires [onSkipBrokenVideo] when the active feed item's video enters a
/// non-ready [PlaybackStatus] (error / forbidden / not-found / age-restricted).
///
/// Needed because loop-completion detection only fires when the player crosses
/// a loop boundary — a broken video never emits positions, so without this,
/// Auto gets stuck on the error overlay.
///
/// Behavior by mode (see #5953):
/// * **Auto mode** ([isAutoAdvanceActive] true) — skips immediately on any
///   non-ready status (unchanged), and additionally, when
///   [confirmAndMarkMissing] is supplied, marks a moderation-confirmed
///   unavailable item broken (fire-and-forget) so it is pruned from every
///   surface on refetch.
/// * **Manual scroll** — skips *only* when [confirmAndMarkMissing] resolves
///   `true` (which also marks it broken). Transient or recoverable failures
///   keep the error tile, so a network flake or age-gate can't evict a valid
///   video. Without a [confirmAndMarkMissing] callback, manual scroll never
///   auto-skips (prior behavior).
///
/// Gated on [isActive] so background / preloaded pages can't yank the feed
/// forward if they fail while the user is still on an earlier page, and on
/// [holdsViewer], in either mode.
class FeedAutoAdvancePastErrorListener extends StatefulWidget {
  const FeedAutoAdvancePastErrorListener({
    required this.videoId,
    required this.isActive,
    required this.isAutoAdvanceActive,
    required this.onSkipBrokenVideo,
    required this.child,
    this.confirmAndMarkMissing,
    this.holdsViewer = false,
    super.key,
  });

  final String videoId;
  final bool isActive;
  final bool isAutoAdvanceActive;
  final VoidCallback onSkipBrokenVideo;
  final Widget child;

  /// Confirms whether the active item's media is permanently unavailable — a
  /// HEAD-confirmed 404 *plus* a terminal moderation verdict — and, if so,
  /// marks it broken. Injected by the feed item from
  /// `deadMediaFeedGuardProvider`.
  final Future<bool> Function()? confirmAndMarkMissing;

  /// Whether something holds the viewer on this video, such as its comments
  /// open beside the desktop stage, where moving on would drop a comment
  /// being written. No skip runs while it is true, including one already
  /// decided; a skip that is still due is decided again once it turns false.
  final bool holdsViewer;

  @override
  State<FeedAutoAdvancePastErrorListener> createState() =>
      _FeedAutoAdvancePastErrorListenerState();
}

class _FeedAutoAdvancePastErrorListenerState
    extends State<FeedAutoAdvancePastErrorListener> {
  /// True once we've fired for this videoId's current broken streak. Reset
  /// when the id or status change.
  bool _firedForCurrentBreak = false;

  /// In-flight or completed background confirmation for a preloaded
  /// (`!isActive`) item that failed before reaching the viewport, reused if
  /// the user swipes onto it so we never issue duplicate HEAD probes.
  Future<bool>? _backgroundConfirm;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The cubit may already be reporting a non-ready status by the time we
    // mount (e.g. user swiped onto a page whose player has already failed,
    // or the item rebuilt with a different videoId). Evaluate once on each
    // dependency change so that case still fires.
    _evaluateCurrentStatus();
  }

  @override
  void didUpdateWidget(covariant FeedAutoAdvancePastErrorListener oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoId != widget.videoId) {
      _firedForCurrentBreak = false;
      _backgroundConfirm = null;
    }

    // A skip held back is decided again once the hold lifts.
    if (oldWidget.holdsViewer && !widget.holdsViewer) {
      _firedForCurrentBreak = false;
    }

    // Re-evaluate when any gate flips — e.g. user swiped onto an already-
    // errored video (isActive false → true), Auto was just enabled, or the
    // home-feed guard ([confirmAndMarkMissing]) just resolved for an item
    // that already failed while it was still null. Without this branch, an
    // item that failed before the guard loaded latches `_firedForCurrentBreak`
    // and never gets a confirm attempt (see #5953 review).
    if (oldWidget.videoId != widget.videoId ||
        oldWidget.isActive != widget.isActive ||
        oldWidget.isAutoAdvanceActive != widget.isAutoAdvanceActive ||
        oldWidget.holdsViewer != widget.holdsViewer ||
        (oldWidget.confirmAndMarkMissing == null &&
            widget.confirmAndMarkMissing != null)) {
      _evaluateCurrentStatus();
    }
  }

  void _evaluateCurrentStatus() {
    final cubit = context.read<VideoPlaybackStatusCubit>();
    _maybeFire(cubit.state.statusFor(widget.videoId));
  }

  void _maybeFire(PlaybackStatus status) {
    if (_firedForCurrentBreak) return;
    if (status == PlaybackStatus.ready) return;

    final confirm = widget.confirmAndMarkMissing;
    if (!widget.isActive) {
      // Preloaded off-screen item failed: confirm availability in the
      // background so permanently unavailable items are marked and dropped
      // from the upcoming feed before the viewer swipes to them, without
      // ever yanking the active page forward.
      final isProbeCandidate =
          status == PlaybackStatus.notFound || status == PlaybackStatus.generic;
      if (isProbeCandidate && confirm != null && _backgroundConfirm == null) {
        final future = confirm();
        _backgroundConfirm = future;
        unawaited(future);
      }
      return;
    }

    if (widget.isAutoAdvanceActive) {
      // Auto already skips any non-ready item — preserve that immediately, and
      // mark a confirmed unavailable item broken (fire-and-forget) so it's
      // pruned on refetch.
      _firedForCurrentBreak = true;
      _deferSkip();
      if (confirm != null && _backgroundConfirm == null) {
        final future = confirm();
        _backgroundConfirm = future;
        unawaited(future);
      }
      return;
    }

    // Manual scroll: only skip past a moderation-confirmed unavailable item
    // (which also marks it broken). Transient / recoverable failures keep the
    // error tile.
    //
    // Don't latch `_firedForCurrentBreak` when the guard isn't loaded yet —
    // no confirmation attempt happened, so `didUpdateWidget` must be able to
    // retry once [confirmAndMarkMissing] becomes available for this same
    // failed item.
    final pendingConfirm = _backgroundConfirm ?? confirm?.call();
    if (pendingConfirm == null) return;
    _backgroundConfirm ??= pendingConfirm;
    _firedForCurrentBreak = true;
    final videoId = widget.videoId;
    unawaited(
      pendingConfirm.then((isMissing) {
        if (!mounted) return;
        if (!isMissing) return;
        // The result raced a page change, a deactivation, or a recovery —
        // none of which should move a different/now-ready item.
        if (!widget.isActive) return;
        if (widget.videoId != videoId) return;
        final cubit = context.read<VideoPlaybackStatusCubit>();
        if (cubit.state.statusFor(videoId) == PlaybackStatus.ready) return;
        _deferSkip();
      }),
    );
  }

  void _deferSkip() {
    // Defer so we don't advance mid-build while the cubit is emitting.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Checked here, where the skip runs, so a hold that began after the
      // skip was decided still stops it.
      if (widget.holdsViewer) return;
      widget.onSkipBrokenVideo();
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<VideoPlaybackStatusCubit, VideoPlaybackStatusState>(
      listenWhen: (prev, curr) =>
          prev.statusFor(widget.videoId) != curr.statusFor(widget.videoId),
      listener: (context, state) {
        final status = state.statusFor(widget.videoId);
        if (status == PlaybackStatus.ready) {
          // Reset the guard so a later, distinct failure can still fire.
          _firedForCurrentBreak = false;
          _backgroundConfirm = null;
          return;
        }
        _maybeFire(status);
      },
      child: widget.child,
    );
  }
}
