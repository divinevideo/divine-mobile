// ABOUTME: The series a video is published into: one of its creator's series,
// ABOUTME: or a new one that is created just before the video goes out.

import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

/// The series a video in the editor is published into (#8105).
///
/// Saved with the draft, so a restored draft or a retried publish keeps the
/// choice.
@immutable
sealed class VideoSeriesSelection {
  const VideoSeriesSelection();

  /// Reads what [toJson] wrote. Returns null for anything else, so a damaged
  /// draft publishes without a series rather than into a wrong one.
  static VideoSeriesSelection? fromJson(Object? json) {
    if (json is! Map) return null;
    final coordinate = json[_coordinateKey];
    if (coordinate != null) {
      if (coordinate is! String || !_seriesAddress.hasMatch(coordinate)) {
        return null;
      }
      final name = json[_seriesNameKey];
      return ExistingVideoSeries(
        coordinate,
        name: name is String && name.trim().isNotEmpty ? name : null,
      );
    }
    final name = json[_nameKey];
    if (name is! String || name.trim().isEmpty) return null;
    final description = json[_descriptionKey];
    final tags = json[_tagsKey];
    return NewVideoSeries(
      name: name,
      description: description is String && description.trim().isNotEmpty
          ? description
          : null,
      tags: tags is List ? [...tags.whereType<String>()] : const [],
      continuous: json[_continuousKey] == true,
    );
  }

  static const _coordinateKey = 'coordinate';
  static const _seriesNameKey = 'name';
  static const _nameKey = 'newName';
  static const _descriptionKey = 'newDescription';
  static const _tagsKey = 'newTags';
  static const _continuousKey = 'newContinuous';

  /// A series address, `30005:<64 hex pubkey>:<d-tag>`, as a video's series
  /// tag carries it.
  static final _seriesAddress = RegExp(
    r'^30005:[0-9a-f]{64}:.+$',
    dotAll: true,
  );

  Map<String, dynamic> toJson();
}

/// One of the creator's own series, by its full `30005:<pubkey>:<d-tag>`
/// address.
final class ExistingVideoSeries extends VideoSeriesSelection {
  const ExistingVideoSeries(this.coordinate, {this.name});

  /// The series' address, never shortened.
  final String coordinate;

  /// The series' name when it was chosen, shown until its list is read.
  final String? name;

  /// The series owner's hex pubkey, from [coordinate].
  String get pubkey => coordinate.split(':')[1];

  /// The series' `d` tag, from [coordinate]; it may hold colons itself.
  String get listId => coordinate.split(':').skip(2).join(':');

  @override
  Map<String, dynamic> toJson() => {
    VideoSeriesSelection._coordinateKey: coordinate,
    if (name != null) VideoSeriesSelection._seriesNameKey: name,
  };

  @override
  bool operator ==(Object other) =>
      other is ExistingVideoSeries &&
      other.coordinate == coordinate &&
      other.name == name;

  @override
  int get hashCode => Object.hash(coordinate, name);

  @override
  String toString() => 'ExistingVideoSeries($coordinate)';
}

/// A series the publish creates before the video goes out, named [name].
///
/// Once a relay accepts it, the selection is replaced by an
/// [ExistingVideoSeries] for its address, so a retry adds the video to that
/// series rather than creating another one.
final class NewVideoSeries extends VideoSeriesSelection {
  const NewVideoSeries({
    required this.name,
    this.description,
    this.tags = const [],
    this.continuous = false,
  });

  final String name;

  /// What the series is about, or null when the creator wrote nothing.
  final String? description;

  /// The tags every new episode of the series starts with.
  final List<String> tags;

  /// Whether the series plays as one video, its episodes running on into
  /// each other, rather than one episode at a time.
  final bool continuous;

  @override
  Map<String, dynamic> toJson() => {
    VideoSeriesSelection._nameKey: name,
    if (description != null) VideoSeriesSelection._descriptionKey: description,
    if (tags.isNotEmpty) VideoSeriesSelection._tagsKey: tags,
    if (continuous) VideoSeriesSelection._continuousKey: true,
  };

  @override
  bool operator ==(Object other) =>
      other is NewVideoSeries &&
      other.name == name &&
      other.description == description &&
      const ListEquality<String>().equals(other.tags, tags) &&
      other.continuous == continuous;

  @override
  int get hashCode => Object.hash(
    name,
    description,
    const ListEquality<String>().hash(tags),
    continuous,
  );

  @override
  String toString() => 'NewVideoSeries($name)';
}
