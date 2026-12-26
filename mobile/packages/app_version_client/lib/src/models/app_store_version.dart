import 'package:equatable/equatable.dart';

/// The version the App Store offers, from Apple's lookup API.
class AppStoreVersion extends Equatable {
  /// Creates an [AppStoreVersion].
  const AppStoreVersion({
    required this.version,
    required this.releasedAt,
    this.minimumOsVersion,
  });

  /// The version string (e.g. "1.0.8").
  final String version;

  /// When this version became available in the store.
  final DateTime releasedAt;

  /// The oldest iOS version it installs on (e.g. "16.0"), when Apple says.
  final String? minimumOsVersion;

  @override
  List<Object?> get props => [version, releasedAt, minimumOsVersion];
}
