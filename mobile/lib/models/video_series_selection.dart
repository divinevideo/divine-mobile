// ABOUTME: The series a video is published into: one of its creator's series,
// ABOUTME: or a new one that is created just before the video goes out.

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:meta/meta.dart';
import 'package:uuid/uuid.dart';

/// Where a new series is sent: the `d` tag and `created_at` its event carries.
typedef SeriesCreationAddress = ({String listId, int createdAt});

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
      address: switch ((json[_listIdKey], json[_createdAtKey])) {
        (final String listId, final int createdAt) when listId.isNotEmpty => (
          listId: listId,
          createdAt: createdAt,
        ),
        _ => null,
      },
    );
  }

  static const _coordinateKey = 'coordinate';
  static const _seriesNameKey = 'name';
  static const _nameKey = 'newName';
  static const _descriptionKey = 'newDescription';
  static const _tagsKey = 'newTags';
  static const _listIdKey = 'newListId';
  static const _createdAtKey = 'newCreatedAt';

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
    this.address,
    this.freshAddress = false,
  });

  /// The new series a 60s recording goes out in until the creator names it:
  /// named after its first part's [title], or [untitled] when it has none.
  factory NewVideoSeries.forRecording(
    String title, {
    required String untitled,
  }) {
    final name = title.trim();
    return NewVideoSeries(name: name.isNotEmpty ? name : untitled);
  }

  final String name;

  /// What the series is about, or null when the creator wrote nothing.
  final String? description;

  /// The tags every new episode of the series starts with.
  final List<String> tags;

  /// Where this request is sent, or null until a post first sends it.
  final SeriesCreationAddress? address;

  /// Only the attempt that just generated the random address can skip a
  /// relay read. This hint is never serialized or part of the series identity.
  final bool freshAddress;

  /// This request with the address to send it to, for the post to save first.
  ///
  /// A relay can take a series this device then fails to keep, so a retry has
  /// to find that series rather than create a second one. Repeating
  /// [previous] unchanged sends the relays the same event again, which never
  /// replaces a newer version of the series. A changed request keeps the `d`
  /// tag and gets a newer time.
  NewVideoSeries addressedAfter(NewVideoSeries? previous) {
    final now = clock.now().millisecondsSinceEpoch ~/ 1000;
    final sent = previous?.address;
    // A device clock that was ahead must not hold the retry back.
    if (sent != null && sent.createdAt <= now && previous == _addressed(sent)) {
      return _addressed(sent);
    }
    return _addressed((
      listId: sent?.listId ?? const Uuid().v4(),
      createdAt: now,
    ), freshAddress: sent == null);
  }

  NewVideoSeries _addressed(
    SeriesCreationAddress address, {
    bool freshAddress = false,
  }) => NewVideoSeries(
    name: name,
    description: description,
    tags: tags,
    address: address,
    freshAddress: freshAddress,
  );

  @override
  Map<String, dynamic> toJson() => {
    VideoSeriesSelection._nameKey: name,
    if (description != null) VideoSeriesSelection._descriptionKey: description,
    if (tags.isNotEmpty) VideoSeriesSelection._tagsKey: tags,
    if (address case (:final listId, :final createdAt)) ...{
      VideoSeriesSelection._listIdKey: listId,
      VideoSeriesSelection._createdAtKey: createdAt,
    },
  };

  @override
  bool operator ==(Object other) =>
      other is NewVideoSeries &&
      other.name == name &&
      other.description == description &&
      other.address == address &&
      const ListEquality<String>().equals(other.tags, tags);

  @override
  int get hashCode => Object.hash(
    name,
    description,
    address,
    const ListEquality<String>().hash(tags),
  );

  @override
  String toString() => 'NewVideoSeries($name)';
}
