part of 'required_update_bloc.dart';

/// Events for [RequiredUpdateBloc].
sealed class RequiredUpdateEvent {
  const RequiredUpdateEvent();
}

/// Asks whether the installed version may still run.
///
/// Cheap to add often: the repository decides when an answer is old enough to
/// ask again.
final class RequiredUpdateCheckRequested extends RequiredUpdateEvent {
  const RequiredUpdateCheckRequested();
}

/// Nothing is running that closing the app's screens would interrupt.
final class RequiredUpdateSafeMomentReached extends RequiredUpdateEvent {
  const RequiredUpdateSafeMomentReached();
}
