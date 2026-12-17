import 'package:equatable/equatable.dart';

/// The version the App Store offers, from Apple's lookup API.
class AppStoreVersion extends Equatable {
  /// Creates an [AppStoreVersion].
  const AppStoreVersion({required this.version, required this.releasedAt});

  /// The version string (e.g. "1.0.8").
  final String version;

  /// When this version became available in the store.
  final DateTime releasedAt;

  @override
  List<Object?> get props => [version, releasedAt];
}
