import 'package:clock/clock.dart';
import 'package:curated_list_repository/src/discovered_series.dart';
import 'package:equatable/equatable.dart';
import 'package:models/models.dart';

/// Reads the videos with [videoIds], leaving out those the viewer's
/// preferences hide.
///
/// Reports the id of each video it read and hid to [onContentFiltered]. A
/// video that nothing answered for is neither returned nor reported.
typedef CuratedListVideosReader =
    Future<List<VideoEvent>> Function(
      List<String> videoIds, {
      required void Function(String videoId) onContentFiltered,
    });

/// How long one cover lookup is served again without another read.
///
/// Long enough for scrolling back to a series or refreshing the tab, yet a
/// moderation label added meanwhile still applies within minutes.
const kSeriesEpisodeCoversTtl = Duration(minutes: 5);

/// The most cover lookups kept at once; the least recently used goes first.
const kMaxCachedSeriesEpisodeCovers = 100;

/// What a cover lookup found for a series' episodes, by video id.
class SeriesEpisodeCovers extends Equatable {
  /// Creates a [SeriesEpisodeCovers].
  const SeriesEpisodeCovers({
    this.thumbnailUrls = const {},
    this.hiddenVideoIds = const {},
  });

  /// The covers the viewer may see.
  final Map<String, String> thumbnailUrls;

  /// The episodes the lookup read and left out: posted by someone other than
  /// the series' creator, or hidden by the viewer's preview policy.
  ///
  /// An episode that could not be read is not among them.
  final Set<String> hiddenVideoIds;

  @override
  List<Object?> get props => [thumbnailUrls, hiddenVideoIds];
}

typedef _CachedCovers = ({
  SeriesEpisodeCovers covers,
  Object? policy,
  DateTime readAt,
});

/// Reads the covers of series episodes, and keeps what it read for
/// [kSeriesEpisodeCoversTtl].
///
/// The list index's cover URLs lack the metadata the viewer's preview policy
/// needs, so the videos themselves are read. A lookup is kept only while the
/// same policy applies, and only when every episode was answered for.
class SeriesEpisodeCoverReader {
  /// Creates a reader that hides every video [hidesPreview] rejects.
  ///
  /// [currentPolicy] identifies the policy that applies now: a lookup kept
  /// under one is not served under another.
  SeriesEpisodeCoverReader({
    required bool Function(VideoEvent video) hidesPreview,
    CuratedListVideosReader? readVideos,
    Object? Function()? currentPolicy,
  }) : _hidesPreview = hidesPreview,
       _readVideos = readVideos,
       _currentPolicy = currentPolicy;

  final bool Function(VideoEvent video) _hidesPreview;
  final CuratedListVideosReader? _readVideos;
  final Object? Function()? _currentPolicy;
  final Map<String, _CachedCovers> _cache = {};

  /// The covers of [episodes] without a read, or null when one is needed.
  SeriesEpisodeCovers? cached({
    required String? author,
    required List<DiscoveredSeriesEpisode> episodes,
  }) {
    final ids = _idsWithCover(episodes);
    if (ids.isEmpty) return const SeriesEpisodeCovers();
    final key = _keyFor(author, ids);
    final entry = _cache.remove(key);
    if (entry == null ||
        !identical(entry.policy, _currentPolicy?.call()) ||
        clock.now().difference(entry.readAt) >= kSeriesEpisodeCoversTtl) {
      return null;
    }
    // Put back last, which marks it as the most recently used.
    _cache[key] = entry;
    return entry.covers;
  }

  /// Reads the covers of [episodes], posted by [author].
  Future<SeriesEpisodeCovers> read({
    required String? author,
    required List<DiscoveredSeriesEpisode> episodes,
  }) async {
    final kept = cached(author: author, episodes: episodes);
    if (kept != null) return kept;
    final readVideos = _readVideos;
    if (readVideos == null) return const SeriesEpisodeCovers();

    final ids = _idsWithCover(episodes);
    final policy = _currentPolicy?.call();
    final hidden = <String>{};
    final videos = await readVideos(ids, onContentFiltered: hidden.add);
    final creator = author?.toLowerCase();
    final urls = <String, String>{};
    for (final video in videos) {
      if (video.pubkey.toLowerCase() != creator || _hidesPreview(video)) {
        hidden.add(video.id);
      } else if (video.effectiveThumbnailUrl case final url?) {
        urls[video.id] = url;
      }
    }
    final covers = SeriesEpisodeCovers(
      thumbnailUrls: Map.unmodifiable(urls),
      hiddenVideoIds: Set.unmodifiable(hidden),
    );

    final answered = {...hidden, for (final video in videos) video.id};
    // A read that the policy changed under mixes two policies.
    if (answered.containsAll(ids) &&
        identical(policy, _currentPolicy?.call())) {
      _keep(_keyFor(author, ids), covers, policy);
    }
    return covers;
  }

  void _keep(String key, SeriesEpisodeCovers covers, Object? policy) {
    _cache
      ..remove(key)
      ..[key] = (covers: covers, policy: policy, readAt: clock.now());
    if (_cache.length > kMaxCachedSeriesEpisodeCovers) {
      _cache.remove(_cache.keys.first);
    }
  }

  static List<String> _idsWithCover(List<DiscoveredSeriesEpisode> episodes) => [
    for (final episode in episodes)
      if (episode.thumbnailUrl != null) episode.videoId,
  ];

  static String _keyFor(String? author, List<String> ids) =>
      [author, ...ids].join(',');
}
