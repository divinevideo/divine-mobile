// ABOUTME: Result model for a single author's video feed page.
// ABOUTME: Paged by signed time; carries the Funnelcake total and where the
// ABOUTME: next page starts.

import 'package:equatable/equatable.dart';
import 'package:models/models.dart';

const Object _unset = Object();

/// {@template author_feed_result}
/// Result of an author/profile video-feed fetch.
///
/// Profile feeds are paged by the time a video was **signed** and carry the
/// [totalCount]/[nextBefore]/[hasMore] that the count UI and infinite scroll
/// depend on. `HomeFeedResult`, which has no total, is separate.
///
/// [videos] are returned **unfiltered** (only NIP-40 expired entries are
/// dropped at the REST ingress). Blocklist / content-preference /
/// Divine-host filtering is applied by the consuming cubit on every emit so
/// block/unblock reflects without a re-fetch (#4782).
/// {@endtemplate}
class AuthorFeedResult extends Equatable {
  /// {@macro author_feed_result}
  const AuthorFeedResult({
    required this.authorPubkey,
    this.videos = const [],
    this.nextBefore,
    this.newestListed,
    this.totalCount,
    this.hasMore,
    this.isFromCache = false,
  });

  /// The author whose feed this page belongs to (full hex pubkey).
  final String authorPubkey;

  /// The videos for this page, merged across REST + relay seed and sorted
  /// newest-first. Unfiltered (see class doc).
  final List<VideoEvent> videos;

  /// The next page holds the videos signed before this time, in Unix seconds.
  /// `null` when there is none, or the API did not say where it starts.
  ///
  /// On a first page it is one second after the oldest row the API sent, so the
  /// next page repeats that second: this one can stop partway through it.
  final int? nextBefore;

  /// When the newest of the [videos] the API itself sent was signed, in Unix
  /// seconds. `null` when it sent none.
  ///
  /// The relays can add newer ones to [videos], and miss some in between.
  final int? newestListed;

  /// Total number of videos by this author (from the `X-Total-Count` header).
  /// `null` when the server does not report it.
  final int? totalCount;

  /// Whether more pages are available. `null` when the API did not answer and
  /// [videos] are the relay seed alone.
  final bool? hasMore;

  /// Whether this result was served from the repository's in-memory author
  /// cache. Consumers can use this to render immediately, then refresh in the
  /// background without guessing from timestamps.
  final bool isFromCache;

  /// Returns a copy with the given fields replaced.
  AuthorFeedResult copyWith({
    String? authorPubkey,
    List<VideoEvent>? videos,
    Object? nextBefore = _unset,
    Object? newestListed = _unset,
    Object? totalCount = _unset,
    Object? hasMore = _unset,
    bool? isFromCache,
  }) {
    return AuthorFeedResult(
      authorPubkey: authorPubkey ?? this.authorPubkey,
      videos: videos ?? this.videos,
      nextBefore: identical(nextBefore, _unset)
          ? this.nextBefore
          : nextBefore as int?,
      newestListed: identical(newestListed, _unset)
          ? this.newestListed
          : newestListed as int?,
      totalCount: identical(totalCount, _unset)
          ? this.totalCount
          : totalCount as int?,
      hasMore: identical(hasMore, _unset) ? this.hasMore : hasMore as bool?,
      isFromCache: isFromCache ?? this.isFromCache,
    );
  }

  @override
  List<Object?> get props => [
    authorPubkey,
    videos,
    nextBefore,
    newestListed,
    totalCount,
    hasMore,
    isFromCache,
  ];
}
