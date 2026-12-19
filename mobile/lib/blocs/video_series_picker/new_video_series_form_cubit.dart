// ABOUTME: Holds what the creator sets in the New series form: a required
// ABOUTME: name, a description, the tags episodes start with, and whether it
// ABOUTME: plays as one video (#8105).

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/models/video_series_selection.dart';

/// What the creator has set in the New series form.
typedef NewVideoSeriesFormState = ({
  String name,
  String description,
  List<String> tags,
  bool continuous,
});

/// The New series form: the name, description and episode tags so far, and
/// whether the series plays as one video.
class NewVideoSeriesFormCubit extends Cubit<NewVideoSeriesFormState> {
  /// Creates the form with nothing typed, playing one episode at a time, and
  /// the episode tags starting at [tags], the tags of the post the series is
  /// named for.
  NewVideoSeriesFormCubit({List<String> tags = const []})
    : super((name: '', description: '', tags: tags, continuous: false));

  void nameChanged(String name) => emit((
    name: name,
    description: state.description,
    tags: state.tags,
    continuous: state.continuous,
  ));

  void descriptionChanged(String description) => emit((
    name: state.name,
    description: description,
    tags: state.tags,
    continuous: state.continuous,
  ));

  /// Sets the tags every new episode of the series starts with.
  void tagsChanged(List<String> tags) => emit((
    name: state.name,
    description: state.description,
    tags: tags,
    continuous: state.continuous,
  ));

  /// Sets whether the series plays as one video.
  void continuousChanged({required bool continuous}) => emit((
    name: state.name,
    description: state.description,
    tags: state.tags,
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
      tags: state.tags,
      continuous: state.continuous,
    );
  }
}
