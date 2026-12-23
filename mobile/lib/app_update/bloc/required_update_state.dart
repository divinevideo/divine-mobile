part of 'required_update_bloc.dart';

/// Whether the installed version may still run.
enum RequiredUpdateStatus {
  /// It may.
  notRequired,

  /// It may not, but something is running that must not be interrupted.
  waitingForSafeMoment,

  /// It may not. Only the update screen is shown.
  blocking,
}

/// State of [RequiredUpdateBloc].
class RequiredUpdateState extends Equatable {
  /// Creates a [RequiredUpdateState].
  const RequiredUpdateState({
    this.status = RequiredUpdateStatus.notRequired,
    this.hasUpdate = true,
  });

  /// Whether the installed version may still run.
  final RequiredUpdateStatus status;

  /// Whether there is an update for this device. Only matters while the
  /// installed version may not run.
  final bool hasUpdate;

  @override
  List<Object?> get props => [status, hasUpdate];
}
