// ABOUTME: Marks an editor session or draft that holds a creator's own series
// ABOUTME: as one video, to be saved or shared rather than posted.

import 'package:equatable/equatable.dart';

/// A creator's published series, opened in the editor as one video.
///
/// The episodes are already out, so the video made from them is only saved to
/// the phone or shared; it is never posted. It may run longer than one post.
class SeriesVideoEdit extends Equatable {
  /// Creates a [SeriesVideoEdit].
  const SeriesVideoEdit({required this.watermarkText});

  /// Reads what [toJson] wrote, or `null` when [json] is not that.
  static SeriesVideoEdit? fromJson(Object? json) => switch (json) {
    {'watermarkText': final String text} => SeriesVideoEdit(
      watermarkText: text,
    ),
    _ => null,
  };

  /// The text under the Divine wordmark of the watermark the editor starts
  /// with, naming the creator.
  final String watermarkText;

  /// This edit as the draft stores it.
  Map<String, dynamic> toJson() => {'watermarkText': watermarkText};

  @override
  List<Object?> get props => [watermarkText];
}
