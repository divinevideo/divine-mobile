// ABOUTME: State for the profile bell that subscribes to a creator's posts.
// ABOUTME: Status enum only — error text is composed in the UI layer.

part of 'notify_bell_cubit.dart';

enum NotifyBellStatus {
  /// Not loaded yet; the bell renders in its off state but is not tappable.
  initial,

  /// The list could not be read, so it is unknown whether the viewer is
  /// subscribed. A tap reads it again.
  unavailable,

  /// A tap is reading the list again after it was [unavailable].
  checking,

  /// Subscription state is known and the bell is interactive.
  ready,

  /// The viewer's change shows but is not published yet.
  saving,

  /// The viewer's own tap subscribed them and the publish went through; the UI
  /// confirms it with a transient message. Only the series bell reports this.
  subscribed,

  /// A publish failed. The optimistic flip has already been reverted, so
  /// [NotifyBellState.isSubscribed] again reflects the last known truth; the
  /// UI shows a transient message off this status.
  failure,
}

class NotifyBellState extends Equatable {
  const NotifyBellState({
    this.status = NotifyBellStatus.initial,
    this.isSubscribed = false,
    this.relayGap,
    this.saves,
  });

  final NotifyBellStatus status;

  /// Whether the viewer receives new-post notifications for this creator.
  final bool isSubscribed;

  /// Which relays did not answer, when they are why [status] is
  /// [NotifyBellStatus.unavailable] or [NotifyBellStatus.failure].
  final RelayGap? relayGap;

  /// The viewer's taps that are still being saved: how many, and whether the
  /// list holds this bell right now, which is what a refusal goes back to.
  final ({int running, bool listed})? saves;

  /// Whether the bell may be tapped.
  bool get isInteractive => status != NotifyBellStatus.initial && !isChecking;

  /// Whether a tap is reading the list again.
  bool get isChecking => status == NotifyBellStatus.checking;

  /// Whether this state turns down the tap that [previous] was working on: the
  /// change was not saved, or the list could still not be read. A second
  /// refusal in a row counts only when it names other relays.
  bool isRefusalAfter(NotifyBellState previous) => switch (status) {
    NotifyBellStatus.failure =>
      previous.status != NotifyBellStatus.failure ||
          (relayGap != null && relayGap != previous.relayGap),
    NotifyBellStatus.unavailable => previous.isChecking,
    _ => false,
  };

  /// Whether [previous] named the relays that did not answer and this state no
  /// longer does, so that message no longer holds.
  bool isRetryAfter(NotifyBellState previous) =>
      previous.relayGap != null && relayGap == null;

  /// This state after a tap: flipped, with one more save running.
  NotifyBellState afterTap() {
    final (:running, :listed) = saves ?? (running: 0, listed: isSubscribed);
    return copyWith(
      status: NotifyBellStatus.saving,
      isSubscribed: !isSubscribed,
      saves: (running: running + 1, listed: listed),
    );
  }

  /// This state after the oldest running save, the one that asked for
  /// [subscribe], came back with [result].
  ///
  /// A refusal shows at once, even while later taps are still being saved: with
  /// a silent relay each of them takes as long again to be refused.
  NotifyBellState afterSave(
    PeopleListPublishResult result, {
    required bool subscribe,
  }) {
    final before = saves ?? (running: 1, listed: !subscribe);
    final running = before.running - 1;
    final refused = result.status == PeopleListPublishStatus.failed;
    // submitted and noop both leave the list as the viewer wants it.
    final listed = refused ? before.listed : subscribe;
    return copyWith(
      status: refused
          ? NotifyBellStatus.failure
          : running > 0
          ? NotifyBellStatus.saving
          : NotifyBellStatus.ready,
      isSubscribed: refused || running == 0 ? listed : null,
      relayGap: result.relayGap,
      saves: running > 0 ? (running: running, listed: listed) : null,
    );
  }

  /// This state after the list was read or changed, and [listed] says whether
  /// it holds this bell.
  ///
  /// While a save runs the bell keeps showing the tap: the save reads the list
  /// first, and that read still shows the bell as it was before the tap.
  NotifyBellState afterListUpdate({required bool listed}) {
    if (saves case (:final running, listed: _)) {
      return copyWith(
        status: status,
        relayGap: relayGap,
        saves: (running: running, listed: listed),
      );
    }
    return copyWith(status: NotifyBellStatus.ready, isSubscribed: listed);
  }

  /// Copy of this state at [status], with [relayGap] and [saves] only when
  /// they are given.
  NotifyBellState copyWith({
    required NotifyBellStatus status,
    bool? isSubscribed,
    RelayGap? relayGap,
    ({int running, bool listed})? saves,
  }) {
    return NotifyBellState(
      status: status,
      isSubscribed: isSubscribed ?? this.isSubscribed,
      relayGap: relayGap,
      saves: saves,
    );
  }

  @override
  List<Object?> get props => [status, isSubscribed, relayGap, saves];
}
