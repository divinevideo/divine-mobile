import 'package:meta/meta.dart';

/// Creator entry returned by `GET /api/users/top`.
@immutable
class TopCreator {
  /// Creates a [TopCreator] entry.
  const TopCreator({
    required this.pubkey,
    required this.totalLoops,
    required this.videoCount,
    this.name,
    this.picture,
    this.platform,
  });

  /// Parses a [TopCreator] from a JSON map returned by `/api/users/top`.
  factory TopCreator.fromJson(Map<String, dynamic> json) {
    final rawName = json['name']?.toString();
    final rawPicture = json['picture']?.toString();
    final rawPlatform = json['platform']?.toString();
    return TopCreator(
      pubkey: json['pubkey']?.toString() ?? '',
      name: (rawName != null && rawName.isNotEmpty) ? rawName : null,
      picture: (rawPicture != null && rawPicture.isNotEmpty)
          ? rawPicture
          : null,
      totalLoops: _parseInt(json['total_loops']),
      videoCount: _parseInt(json['video_count']),
      platform: (rawPlatform != null && rawPlatform.isNotEmpty)
          ? rawPlatform
          : null,
    );
  }

  /// Creator's 64-character hex public key.
  final String pubkey;

  /// Optional display name.
  final String? name;

  /// Optional avatar URL.
  final String? picture;

  /// Pre-aggregated total loop count.
  final int totalLoops;

  /// Pre-aggregated video count.
  final int videoCount;

  /// Optional source platform (e.g. `'vine'`).
  final String? platform;

  static int _parseInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}
