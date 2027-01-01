part of 'loop_availability_cubit.dart';

final class LoopAvailabilityState extends Equatable {
  const LoopAvailabilityState({
    this.footage,
    this.taskId,
    this.outlook,
  });

  /// The clip windows [outlook] is about, or the ones being checked.
  final String? footage;

  /// The running check, `null` once it is settled.
  final String? taskId;

  /// What the last check found, `null` while nothing is known.
  final LoopRepairOutlook? outlook;

  bool get isChecking => taskId != null;

  /// Why aligning the loop is known to lead nowhere, or `null`.
  LoopUnavailableReason? get unavailableReason => switch (outlook) {
    null || .possible => null,
    .alreadySmooth => .alreadySmooth,
    .noMatch => .noMatch,
    .unsupported => .unsupported,
  };

  @override
  List<Object?> get props => [footage, taskId, outlook];
}
