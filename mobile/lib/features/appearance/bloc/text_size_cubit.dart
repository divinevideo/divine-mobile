import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/features/appearance/models/text_size.dart';
import 'package:openvine/features/appearance/repositories/text_size_repository.dart';

/// Owns the user's text size choice.
///
/// Starts from the stored choice, so the first frame already has the right
/// size instead of jumping to it.
class TextSizeCubit extends Cubit<TextSize> {
  TextSizeCubit(this._repository) : super(_repository.load());

  final TextSizeRepository _repository;

  /// Applies [size] right away and stores it for the next start.
  Future<void> setSize(TextSize size) async {
    if (size == state) return;
    emit(size);
    try {
      await _repository.save(size);
    } catch (error, stackTrace) {
      addError(error, stackTrace);
    }
  }
}
