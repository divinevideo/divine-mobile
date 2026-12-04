// ABOUTME: Holds what the creator sets in the New series form: a required
// ABOUTME: name, a description, and whether it plays as one video (#8105).

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/models/video_series_selection.dart';

/// What the creator has set in the New series form.
typedef NewVideoSeriesFormState = ({
  String name,
  String description,
  bool continuous,
});

/// The New series form: the name and description typed so far, and whether
/// the series plays as one video.
class NewVideoSeriesFormCubit extends Cubit<NewVideoSeriesFormState> {
  /// Creates the form with [name], [description] and [continuous] filled in:
  /// empty and playing one episode at a time by default.
  NewVideoSeriesFormCubit({
    String name = '',
    String description = '',
    bool continuous = false,
  }) : super((name: name, description: description, continuous: continuous));

  void nameChanged(String name) => emit((
    name: name,
    description: state.description,
    continuous: state.continuous,
  ));

  void descriptionChanged(String description) => emit((
    name: state.name,
    description: description,
    continuous: state.continuous,
  ));

  /// Sets whether the series plays as one video.
  void continuousChanged({required bool continuous}) => emit((
    name: state.name,
    description: state.description,
    continuous: continuous,
  ));

  /// The series to create, or null while it has no name.
  NewVideoSeries? get series {
    final name = state.name.trim();
    if (name.isEmpty) return null;
    final description = state.description.trim();
    return NewVideoSeries(
      name: name,
      description: description.isEmpty ? null : description,
      continuous: state.continuous,
    );
  }
}
