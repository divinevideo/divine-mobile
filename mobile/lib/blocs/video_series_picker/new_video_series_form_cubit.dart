// ABOUTME: Holds what the creator types into the New series form: a name,
// ABOUTME: which is required, and a description, which is not (#8105).

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/models/video_series_selection.dart';

/// The New series form: the name and description typed so far.
class NewVideoSeriesFormCubit
    extends Cubit<({String name, String description})> {
  /// Creates the form with [name] and [description] filled in, empty by
  /// default.
  NewVideoSeriesFormCubit({String name = '', String description = ''})
    : super((name: name, description: description));

  void nameChanged(String name) =>
      emit((name: name, description: state.description));

  void descriptionChanged(String description) =>
      emit((name: state.name, description: description));

  /// The series to create, or null while it has no name.
  NewVideoSeries? get series {
    final name = state.name.trim();
    if (name.isEmpty) return null;
    final description = state.description.trim();
    return NewVideoSeries(
      name: name,
      description: description.isEmpty ? null : description,
    );
  }
}
