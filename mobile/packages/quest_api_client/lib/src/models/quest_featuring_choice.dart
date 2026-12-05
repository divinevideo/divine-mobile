import 'package:meta/meta.dart';

/// The body that opts a finisher in to, or out of, the New Diviners spot.
@immutable
class QuestFeaturingChoice {
  /// Creates a choice.
  const QuestFeaturingChoice({required this.optIn});

  /// Whether the finisher wants to be featured.
  final bool optIn;

  /// The request body.
  Map<String, Object> toJson() => {'optIn': optIn};
}
