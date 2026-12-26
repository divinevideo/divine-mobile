// ABOUTME: Names the series a video goes out in and, once the video is
// ABOUTME: published, adds it to the end of that series (#8105). A scheduled
// ABOUTME: episode joins the series it was signed with once it goes live.

import 'package:models/models.dart' show videoSeriesTagMarker;
import 'package:nostr_sdk/event.dart';
import 'package:openvine/constants/nip71_migration.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:unified_logger/unified_logger.dart';

/// What became of adding a published video to its series.
enum SeriesEpisodeOutcome {
  /// The series holds the video, on a relay or saved on this device for its
  /// next sync, or the video belongs in no series.
  settled,

  /// The series does not hold the video, and trying again cannot put it there.
  unavailable,

  /// The video was not added, and a later try may add it.
  retryLater,
}

/// Appends the published video at [episodeCoordinate]
/// (`34236:<pubkey>:<d-tag>`) to the end of its creator's series [seriesId]
/// (`<pubkey>:<d-tag>`).
///
/// Appending an episode the series already holds publishes nothing and
/// completes with [SeriesEpisodeOutcome.settled].
typedef AppendSeriesEpisode = Future<SeriesEpisodeOutcome> Function(
  String seriesId,
  String episodeCoordinate,
);

/// The series part of a video publish: the series address signed into the
/// video, and the append that makes the published video its next episode.
///
/// Without [append] series are off: no series is signed into a new video, and
/// no video is added to one, not even a scheduled one signed into it earlier.
///
/// [currentPubkey] reads the signed-in account. Without it a series that is
/// gone for good holds up its next episodes like one that is only out of
/// reach; see [addAgain].
class PublishedSeriesEpisode {
  const PublishedSeriesEpisode({
    AppendSeriesEpisode? append,
    String? Function()? currentPubkey,
  }) : _append = append,
       _currentPubkey = currentPubkey;

  final AppendSeriesEpisode? _append;
  final String? Function()? _currentPubkey;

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
  /// does not hold it afterwards and may later, so it can be added again with
  /// [addAgain], or null when it does, when it is gone for good (see
  /// [addAgain]), or when [draft] goes out in no series.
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
  /// [draft]'s series, and returns whether nothing is left to add: the series
  /// holds it now, or the series is gone for good.
  ///
  /// A series is gone for good when it was deleted or made private, or is no
  /// longer by the account that is still signed in and published [episode].
  /// The episodes after it then go out without joining it, as a scheduled
  /// episode does, instead of waiting for a series that does not take them.
  /// One that is only out of reach (offline, signed out, the account switched)
  /// still returns false, so the next episode waits and the series stays in
  /// order.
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
    final outcome = await _appendSafely(append, series, episode);
    if (outcome == SeriesEpisodeOutcome.settled) return true;
    if (outcome == SeriesEpisodeOutcome.unavailable &&
        _isByCurrentAccount(episode)) {
      Log.warning(
        'Series ${selection.coordinate} is gone; $episode stays out of it',
        category: .video,
      );
      return true;
    }
    Log.warning(
      '$episode is not in series ${selection.coordinate} yet',
      category: .video,
    );
    return false;
  }

  /// Whether the signed-in account published [episode]
  /// (`<kind>:<pubkey>:<d-tag>`). The list service also answers unavailable
  /// for an episode by another account, which only means the account changed.
  bool _isByCurrentAccount(String episode) {
    final current = _currentPubkey?.call();
    final parts = episode.split(':');
    return current != null &&
        current.isNotEmpty &&
        parts.length >= 3 &&
        parts[1] == current;
  }

  /// Appends the scheduled [event], which went live, to the end of the
  /// series it was signed into: the `a` tag marked [videoSeriesTagMarker].
  ///
  /// A scheduled post is signed long before it goes out, so it joins its
  /// series only afterwards; the event is all that is left of its draft by then.
  /// Appending an episode the series already holds changes nothing, so a
  /// second call for the same event is harmless.
  ///
  /// Never throws: the video is out either way, and an append that threw is
  /// [SeriesEpisodeOutcome.retryLater]. An event in no series is settled, and
  /// so is every event while series are off.
  Future<SeriesEpisodeOutcome> appendScheduled(Event event) async {
    final append = _append;
    if (append == null) return SeriesEpisodeOutcome.settled;
    final dTag = event.dTagValue;
    if (dTag.isEmpty) return SeriesEpisodeOutcome.settled;
    final series = _seriesIn(event);
    if (series == null) return SeriesEpisodeOutcome.settled;
    final episode = '${event.kind}:${event.pubkey}:$dTag';
    return _appendSafely(append, series, episode);
  }

  /// The `30005:<pubkey>:<d-tag>` address of the series [event] was signed
  /// into, or null when it is in none.
  static String? seriesOf(Event event) => _seriesIn(event)?[0];

  static RegExpMatch? _seriesIn(Event event) {
    for (final tag in event.tags) {
      if (tag.length < 4 || tag[0] != 'a' || tag[3] != videoSeriesTagMarker) {
        continue;
      }
      final series = _seriesAddress.firstMatch(tag[1]);
      // Only a series by the video's own creator can hold it.
      if (series != null && series[1] == event.pubkey) return series;
    }
    return null;
  }

  static Future<SeriesEpisodeOutcome> _appendSafely(
    AppendSeriesEpisode append,
    RegExpMatch series,
    String episode,
  ) async {
    try {
      return await append('${series[1]}:${series[2]}', episode);
    } on Object catch (error, stackTrace) {
      Log.error(
        'Adding $episode to series ${series[0]} failed',
        category: .video,
        error: error,
        stackTrace: stackTrace,
      );
      return SeriesEpisodeOutcome.retryLater;
    }
  }
}
