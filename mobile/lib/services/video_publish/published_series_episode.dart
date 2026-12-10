// ABOUTME: Names the series a video goes out in and, once the video is
// ABOUTME: published, adds it to the end of that series (#8105).

import 'package:nostr_sdk/event.dart';
import 'package:openvine/constants/nip71_migration.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:unified_logger/unified_logger.dart';

/// Appends the published video at [episodeCoordinate]
/// (`34236:<pubkey>:<d-tag>`) to the end of its creator's series [seriesId]
/// (`<pubkey>:<d-tag>`).
///
/// Completes with whether the series holds the episode now: accepted by a
/// relay, or saved on this device for its next sync. Appending an episode the
/// series already holds publishes nothing and completes with true.
typedef AppendSeriesEpisode = Future<bool> Function(
  String seriesId,
  String episodeCoordinate,
);

/// The series part of a video publish: the series address signed into the
/// video, and the append that makes the published video its next episode.
///
/// Without [append] series are off: every video goes out in no series, so
/// none is signed into it and it is added to none.
class PublishedSeriesEpisode {
  const PublishedSeriesEpisode({AppendSeriesEpisode? append})
    : _append = append;

  final AppendSeriesEpisode? _append;

  static final _seriesAddress = RegExp(
    r'^30005:([0-9a-f]{64}):(.+)$',
    dotAll: true,
  );

  /// Whether [draft] goes out as an episode of a series.
  bool includes(DivineVideoDraft draft) =>
      _append != null && draft.seriesSelection != null;

  /// The address of the series [draft] goes out in, to sign into the video
  /// [pubkey] publishes, or null when it goes out in none.
  ///
  /// Throws a [StateError] for a new series that was not created yet, or a
  /// series [pubkey] does not own: a signed video cannot be moved into the
  /// series its creator chose afterwards.
  String? coordinateFor(DivineVideoDraft draft, String pubkey) {
    if (!includes(draft)) return null;
    switch (draft.seriesSelection) {
      case null:
        return null;
      case NewVideoSeries():
        throw StateError('A new series was not created before its episode');
      case ExistingVideoSeries(:final coordinate):
        if (_seriesAddress.firstMatch(coordinate)?[1] != pubkey) {
          // The address stays out of the error: the publish error classifier
          // reads digits in a message as HTTP statuses.
          Log.warning(
            'Series $coordinate is not by the publisher',
            category: LogCategory.video,
          );
          throw StateError('The series is not by the publisher');
        }
        return coordinate;
    }
  }

  /// Appends [event], the video [draft] published, to the end of [draft]'s
  /// series. [pubkey] and [videoId] stand in for an event the publisher did
  /// not hand back.
  ///
  /// Returns the episode's address (`34236:<pubkey>:<d-tag>`) when the series
  /// does not hold it afterwards, so it can be added again with [addAgain],
  /// or null when it does, or when [draft] goes out in no series.
  ///
  /// Never throws: the video is out either way, so a failed append does not
  /// fail the publish.
  Future<String?> append(
    DivineVideoDraft draft,
    Event? event,
    String pubkey,
    String? videoId,
  ) async {
    final selection = draft.seriesSelection;
    if (_append == null || selection is! ExistingVideoSeries) return null;
    final dTag = event != null ? event.dTagValue : videoId;
    if (dTag == null || dTag.isEmpty) {
      Log.warning(
        'Published video has no address to add to ${selection.coordinate}',
        category: .video,
      );
      return null;
    }
    final kind = event?.kind ?? NIP71VideoKinds.getPreferredAddressableKind();
    final episode = '$kind:${event?.pubkey ?? pubkey}:$dTag';
    return await addAgain(draft, episode) ? null : episode;
  }

  /// Appends [episode], a video [draft] published before, to the end of
  /// [draft]'s series, and returns whether the series holds it now.
  ///
  /// Safe to repeat: an episode the series already holds is not added twice.
  /// Never throws.
  Future<bool> addAgain(DivineVideoDraft draft, String episode) async {
    final append = _append;
    final selection = draft.seriesSelection;
    if (append == null || selection is! ExistingVideoSeries) return false;
    final series = _seriesAddress.firstMatch(selection.coordinate);
    if (series == null) {
      Log.warning(
        'Cannot add $episode to ${selection.coordinate}: not a series address',
        category: .video,
      );
      return false;
    }
    try {
      final added = await append('${series[1]}:${series[2]}', episode);
      if (!added) {
        Log.warning(
          '$episode is not in series ${selection.coordinate} yet',
          category: .video,
        );
      }
      return added;
    } on Object catch (error, stackTrace) {
      Log.error(
        'Adding $episode to series ${selection.coordinate} failed',
        category: .video,
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }
}
