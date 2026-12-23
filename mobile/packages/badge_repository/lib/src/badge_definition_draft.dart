import 'package:badge_repository/src/nip58_badge_models.dart';

/// The fields of a badge definition (`kind:30009`) the badge form edits.
class BadgeDefinitionDraft {
  /// Creates a draft definition.
  const BadgeDefinitionDraft({
    required this.name,
    required this.imageUrl,
    this.description = '',
  });

  /// Display name shown on the badge.
  final String name;

  /// Free-text description of what the badge means.
  final String description;

  /// Badge artwork URL, typically a Blossom blob. Required.
  final String imageUrl;

  /// The tags of [current] with the fields this draft changed replaced.
  ///
  /// A field counts as changed when it differs from [opened], the version the
  /// form was filled from; for a new badge there is none and every field is.
  /// A field left alone keeps what [current] says, even when another app
  /// wrote it in the meantime, and so does every tag the form does not show.
  List<List<String>> applyTo(
    List<List<String>> current, {
    Nip58BadgeDefinition? opened,
  }) {
    var tags = current;
    if (_differs(name, opened?.name)) tags = _withField(tags, 'name', name);
    if (_differs(description, opened?.description)) {
      tags = _withField(tags, 'description', description);
    }
    if (_differs(imageUrl, opened?.imageUrl)) {
      // Thumbnails show the old artwork, and lists would keep showing them.
      tags = _withField(_without(tags, 'thumb'), 'image', imageUrl);
    }
    return tags;
  }

  static bool _differs(String value, String? was) =>
      value.trim() != (was ?? '').trim();

  static List<List<String>> _without(List<List<String>> tags, String field) => [
    for (final tag in tags)
      if (tag.firstOrNull != field) tag,
  ];

  /// [tags] with [field] rewritten in place, or added at the end.
  ///
  /// The whole tag is rewritten: anything after the value, such as an image
  /// size, describes the old one. An empty value removes the tag, because an
  /// empty one parses back as '' rather than null and reads as filled in.
  static List<List<String>> _withField(
    List<List<String>> tags,
    String field,
    String value,
  ) {
    final others = _without(tags, field);
    final next = value.trim();
    if (next.isEmpty) return others;
    final place = tags.indexWhere((tag) => tag.firstOrNull == field);
    return others..insert(place == -1 ? others.length : place, [field, next]);
  }
}
