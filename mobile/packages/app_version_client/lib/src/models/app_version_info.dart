import 'package:equatable/equatable.dart';

/// Version information for an available app update.
class AppVersionInfo extends Equatable {
  /// Creates an [AppVersionInfo].
  const AppVersionInfo({
    required this.latestVersion,
    required this.publishedAt,
    required this.releaseNotesUrl,
    required this.releaseHighlights,
    this.minimumVersion,
    this.assetNames = const [],
  });

  /// The latest available version (e.g. "1.0.8").
  final String latestVersion;

  /// When the latest release was published.
  final DateTime publishedAt;

  /// URL to the matching release notes on GitHub, when available.
  final String? releaseNotesUrl;

  /// Short feature names extracted from the release body.
  final List<String> releaseHighlights;

  /// Optional minimum supported version, parsed from
  /// `<!-- minimum_version: X.Y.Z -->` in the release body.
  final String? minimumVersion;

  /// File names of the downloads attached to the release.
  final List<String> assetNames;

  @override
  List<Object?> get props => [
    latestVersion,
    publishedAt,
    releaseNotesUrl,
    releaseHighlights,
    minimumVersion,
    assetNames,
  ];
}
