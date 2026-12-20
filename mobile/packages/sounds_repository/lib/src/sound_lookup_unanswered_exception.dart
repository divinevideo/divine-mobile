import 'package:meta/meta.dart';

/// The relays did not say whether a sound exists, so it may still exist.
@immutable
class SoundLookupUnansweredException implements Exception {
  /// Creates a [SoundLookupUnansweredException].
  const SoundLookupUnansweredException();

  @override
  String toString() => 'SoundLookupUnansweredException';
}
