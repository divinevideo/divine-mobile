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
  const RequiredUpdateState({this.status = RequiredUpdateStatus.notRequired});

  /// Whether the installed version may still run.
  final RequiredUpdateStatus status;

  @override
  List<Object?> get props => [status];
}
