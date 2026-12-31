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

  /// The viewer's change shows but is not published yet. Only the series bell
  /// reports this.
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
  });

  final NotifyBellStatus status;

  /// Whether the viewer receives new-post notifications for this creator.
  final bool isSubscribed;

  /// Which relays did not answer, when they are why [status] is
  /// [NotifyBellStatus.unavailable] or [NotifyBellStatus.failure].
  final RelayGap? relayGap;

  /// Whether the bell may be tapped.
  bool get isInteractive => status != NotifyBellStatus.initial && !isChecking;

  /// Whether a tap is reading the list again.
  bool get isChecking => status == NotifyBellStatus.checking;

  /// Whether this state turns down the tap that [previous] was working on: the
  /// change was not saved, or the list could still not be read.
  bool isRefusalAfter(NotifyBellState previous) => switch (status) {
    NotifyBellStatus.failure => previous.status != NotifyBellStatus.failure,
    NotifyBellStatus.unavailable => previous.isChecking,
    _ => false,
  };

  /// Whether this state starts a new try after [previous] named the relays that
  /// did not answer, so that message no longer holds.
  bool isRetryAfter(NotifyBellState previous) =>
      previous.relayGap != null && relayGap == null;

  /// Copy of this state at [status], with [relayGap] only when it is given.
  NotifyBellState copyWith({
    required NotifyBellStatus status,
    bool? isSubscribed,
    RelayGap? relayGap,
  }) {
    return NotifyBellState(
      status: status,
      isSubscribed: isSubscribed ?? this.isSubscribed,
      relayGap: relayGap,
    );
  }

  @override
  List<Object?> get props => [status, isSubscribed, relayGap];
}
