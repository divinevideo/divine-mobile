// ABOUTME: The public lists that hold a video, as one relay read found them,
// ABOUTME: and whether that read can have missed any.

import 'package:models/models.dart';

/// The public lists that hold a video, as
/// `CuratedListRepository.fetchPublicListsHolding` read them.
class ListsHoldingVideo {
  /// Creates the result of one read.
  const ListsHoldingVideo({required this.lists, required this.isComplete});

  /// The lists, the most recently updated first.
  final List<CuratedList> lists;

  /// Whether [lists] holds every public list the relays have for the video.
  ///
  /// False when the read failed, or when a relay may have held back lists
  /// because the read asked for no more than it returned. A count of [lists]
  /// is then a lower bound, not a total.
  final bool isComplete;
}
