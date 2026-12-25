import 'package:app_update_repository/app_update_repository.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unified_logger/unified_logger.dart';

part 'required_update_event.dart';
part 'required_update_state.dart';

/// Decides when a required update replaces the app with the update screen.
///
/// [RequiredUpdateRepository] decides whether one is required. An update that
/// is already known when the app starts blocks from the first frame, because
/// nothing is running yet. One that turns up later waits for a
/// [RequiredUpdateSafeMomentReached].
class RequiredUpdateBloc
    extends Bloc<RequiredUpdateEvent, RequiredUpdateState> {
  /// Creates a [RequiredUpdateBloc].
  RequiredUpdateBloc({required RequiredUpdateRepository repository})
    : _repository = repository,
      super(
        repository.isUpdateRequired
            ? RequiredUpdateState(
                status: RequiredUpdateStatus.blocking,
                hasUpdate: repository.hasUpdate,
              )
            : const RequiredUpdateState(),
      ) {
    on<RequiredUpdateCheckRequested>(
      _onCheckRequested,
      transformer: droppable(),
    );
    on<RequiredUpdateSafeMomentReached>(_onSafeMomentReached);
  }

  final RequiredUpdateRepository _repository;

  Future<void> _onCheckRequested(
    RequiredUpdateCheckRequested event,
    Emitter<RequiredUpdateState> emit,
  ) async {
    final check = await _repository.check();
    if (check != RequiredUpdateCheck.skipped) {
      Log.info(
        'Required version check: ${check.name}, '
        'update required: ${_repository.isUpdateRequired}',
        name: 'RequiredUpdateBloc',
        category: LogCategory.system,
      );
    }

    if (!_repository.isUpdateRequired) {
      emit(const RequiredUpdateState());
      return;
    }
    final required = RequiredUpdateState(
      status: state.status == RequiredUpdateStatus.notRequired
          ? RequiredUpdateStatus.waitingForSafeMoment
          : state.status,
      hasUpdate: _repository.hasUpdate,
    );
    // A bloc passes on its first emit even when nothing changed.
    if (required != state) emit(required);
  }

  void _onSafeMomentReached(
    RequiredUpdateSafeMomentReached event,
    Emitter<RequiredUpdateState> emit,
  ) {
    if (state.status != RequiredUpdateStatus.waitingForSafeMoment) return;
    emit(
      RequiredUpdateState(
        status: RequiredUpdateStatus.blocking,
        hasUpdate: state.hasUpdate,
      ),
    );
  }
}
