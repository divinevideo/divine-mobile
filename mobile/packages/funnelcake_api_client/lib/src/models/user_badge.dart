/// A badge a user shows on their profile, as Funnelcake indexes it.
class UserBadge {
  /// Creates an indexed profile badge.
  const UserBadge({
    required this.coordinate,
    required this.creatorPubkey,
    required this.awardEventId,
    required this.awardedBy,
    this.name,
    this.description,
    this.image,
    this.thumb,
  });

  /// Parses one entry, throwing when an identifying field is malformed.
  factory UserBadge.fromJson(Map<String, dynamic> json) {
    final definition = json['definition'];
    if (definition is! Map<String, dynamic>) {
      throw const FormatException('Malformed user badge definition');
    }
    return UserBadge(
      coordinate: _required(definition, 'coordinate'),
      creatorPubkey: _required(definition, 'creator_pubkey'),
      awardEventId: _required(json, 'award_event_id'),
      awardedBy: _required(json, 'awarded_by'),
      name: _text(definition, 'name'),
      description: _text(definition, 'description'),
      image: _text(definition, 'image'),
      thumb: _text(definition, 'thumb'),
    );
  }

  /// The definition's `30009:<creator>:<d tag>` coordinate.
  final String coordinate;

  /// Who defined the badge.
  final String creatorPubkey;

  /// The kind 8 event that awarded it.
  final String awardEventId;

  /// Who signed the award. Anyone can, so it may not be [creatorPubkey].
  final String awardedBy;

  /// The badge's name, or null when it has none.
  final String? name;

  /// The badge's description, or null when it has none.
  final String? description;

  /// The badge's picture, or null when it has none.
  final String? image;

  /// A smaller version of [image], or null when it has none.
  final String? thumb;

  static String _required(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is! String || value.isEmpty) {
      throw FormatException('Malformed user badge: $key');
    }
    return value;
  }

  // The server sends an empty string for a tag the definition lacks.
  static String? _text(Map<String, dynamic> json, String key) {
    final value = json[key];
    return value is String && value.isNotEmpty ? value : null;
  }
}
