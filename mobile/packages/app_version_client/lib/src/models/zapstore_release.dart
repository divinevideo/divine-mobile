import 'package:equatable/equatable.dart';

/// A version of the app that Zapstore lists.
class ZapstoreRelease extends Equatable {
  /// Creates a [ZapstoreRelease].
  const ZapstoreRelease({required this.version, required this.platforms});

  /// The version string (e.g. "1.0.45").
  final String version;

  /// The platforms it has a build for, in Zapstore's own names
  /// (e.g. "android-arm64-v8a").
  final List<String> platforms;

  @override
  List<Object?> get props => [version, platforms];
}
