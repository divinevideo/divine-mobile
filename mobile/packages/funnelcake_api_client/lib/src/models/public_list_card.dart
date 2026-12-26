import 'package:meta/meta.dart';

/// The NIP-51 list kinds FunnelCake indexes for list search.
enum PublicListKind {
  /// People lists (kind 30000).
  people(30000),

  /// Curated video lists (kind 30005).
  videos(30005);

  const PublicListKind(this.value);

  /// The Nostr event kind.
  final int value;
}

/// Which video lists list discovery returns, by whether they are a series:
/// a kind-30005 list marked `["series", "true"]`.
enum PublicListSeriesFilter {
  /// Only series.
  only('only'),

  /// Only video lists that are not series.
  exclude('exclude');

  const PublicListSeriesFilter(this.value);

  /// The `series` query value.
  final String value;
}

/// Which app's lists list discovery returns, by the name in the `client`
/// tag (NIP-89) of each list's latest revision.
enum PublicListClientFilter {
  /// Only lists whose latest revision names Divine: the app or its website.
  divine('divine');

  const PublicListClientFilter(this.value);

  /// The `client` query value.
  final String value;
}

/// The order list discovery returns its lists in.
enum PublicListSort {
  /// The most recently updated list first, the server's default.
  recent('recent'),

  /// The list watched the most this week first. A series counts only its
  /// owner's episodes.
  popular('popular');

  const PublicListSort(this.value);

  /// The `sort` query value.
  final String value;
}

/// One video previewed on a video-list card.
///
/// An ordinary video list previews its first videos that have a thumbnail,
/// whoever made them. A series previews its first episodes by the list's
/// owner, in series order, thumbnail or not.
@immutable
class PublicListPreview {
  /// Creates a [PublicListPreview].
  const PublicListPreview({
    required this.id,
    required this.pubkey,
    this.title = '',
    this.thumbnail = '',
  });

  /// Parses one entry of a card's `previews`, or returns `null` when it
  /// names no video or no author. A title or thumbnail that is not text
  /// reads as none, so one bad entry does not cost the page.
  static PublicListPreview? tryParse(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final id = json['id'];
    final pubkey = json['pubkey'];
    if (id is! String || id.isEmpty || pubkey is! String || pubkey.isEmpty) {
      return null;
    }
    return PublicListPreview(
      id: id,
      pubkey: pubkey,
      title: switch (json['title']) {
        final String title => title,
        _ => '',
      },
      thumbnail: switch (json['thumbnail']) {
        final String thumbnail => thumbnail,
        _ => '',
      },
    );
  }

  /// The video's event id.
  final String id;

  /// The video author's hex pubkey, which need not be the list owner's.
  final String pubkey;

  /// The video's title, empty when it has none or the server sends none.
  final String title;

  /// The video's thumbnail URL, empty when it has none.
  final String thumbnail;
}

/// One public NIP-51 list as FunnelCake's list index summarizes it, the shape
/// `GET /api/v2/search/lists` returns.
///
/// A card is a summary, not the list: it carries the counts and a few
/// previews, never the list's full video references or member set.
@immutable
class PublicListCard {
  /// Creates a [PublicListCard].
  const PublicListCard({
    required this.kind,
    required this.pubkey,
    required this.dTag,
    required this.title,
    required this.updatedAt,
    this.description = '',
    this.itemCount = 0,
    this.memberCount = 0,
    this.videoCount = 0,
    this.loopSum = 0,
    this.members = const [],
    this.thumbnails = const [],
    this.previews = const [],
    this.isSeries,
  });

  /// Parses one card of a list search answer.
  ///
  /// Throws a [FormatException] when the card lacks its kind, owner or `d`
  /// tag, which together address the list.
  factory PublicListCard.fromJson(Map<String, dynamic> json) {
    final kind = json['kind'];
    final pubkey = json['pubkey'];
    final dTag = json['d_tag'];
    if (kind is! int || pubkey is! String || dTag is! String) {
      throw const FormatException('List card has no kind, pubkey or d_tag');
    }
    return PublicListCard(
      kind: kind,
      pubkey: pubkey,
      dTag: dTag,
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      itemCount: _count(json['item_count']),
      memberCount: _count(json['member_count']),
      videoCount: _count(json['video_count']),
      loopSum: _count(json['loop_sum']),
      members: _strings(json['members']),
      thumbnails: _strings(json['thumbnails']),
      previews: _previews(json['previews']),
      isSeries: switch (json['is_series']) {
        final bool isSeries => isSeries,
        _ => null,
      },
      updatedAt: _timestamp(json['updated_at']),
    );
  }

  /// The list's Nostr kind, 30000 or 30005; see [PublicListKind].
  final int kind;

  /// The list owner's hex pubkey.
  final String pubkey;

  /// The list's `d` tag.
  final String dTag;

  /// The list's title, empty when its event has none.
  final String title;

  /// The list's description, empty when its event has none.
  final String description;

  /// The items the list holds: video references for a video list, members
  /// for a people list.
  final int itemCount;

  /// A people list's public members; 0 for a video list.
  final int memberCount;

  /// Videos a people list's members posted; 0 for a video list.
  final int videoCount;

  /// The loops of the list's videos, or of its members' videos.
  final int loopSum;

  /// Up to five member pubkeys of a people list, in tag order.
  ///
  /// A preview: it can hold fewer than [memberCount] even when that is five
  /// or more, since hidden accounts are left out.
  final List<String> members;

  /// Up to five thumbnail URLs of a video list's leading videos, in tag order.
  ///
  /// Bare URLs: the videos behind them are not named, so a viewer's filters
  /// cannot be applied to them.
  final List<String> thumbnails;

  /// The leading videos of a video list, in tag order; see
  /// [PublicListPreview]. Empty for a people list.
  final List<PublicListPreview> previews;

  /// Whether the list is a video series, or `null` when the server does not
  /// say, as servers from before series discovery do not.
  final bool? isSeries;

  /// When the list revision this card was built from was published.
  final DateTime updatedAt;

  static int _count(Object? value) => value is num ? value.toInt() : 0;

  static List<String> _strings(Object? value) => value is List
      ? List.unmodifiable(value.whereType<String>())
      : const <String>[];

  static List<PublicListPreview> _previews(Object? value) => value is List
      ? List.unmodifiable(value.map(PublicListPreview.tryParse).nonNulls)
      : const <PublicListPreview>[];

  // Production sends Unix seconds; the API schema documents an ISO date.
  static DateTime _timestamp(Object? value) {
    if (value is num) {
      return DateTime.fromMillisecondsSinceEpoch(
        value.toInt() * 1000,
        isUtc: true,
      );
    }
    if (value is String) {
      final parsed = DateTime.tryParse(value);
      if (parsed != null) return parsed.toUtc();
    }
    return DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  }
}

/// One page of a FunnelCake list search, as returned by
/// `GET /api/v2/search/lists`.
@immutable
class ListSearchResponse {
  /// Creates a [ListSearchResponse].
  const ListSearchResponse({required this.cards, this.nextCursor});

  /// Parses the `{data, pagination}` envelope of a v2 list search.
  ///
  /// A malformed card is skipped. Throws a [FormatException] when [json]
  /// holds no `data` list.
  factory ListSearchResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    if (data is! List) {
      throw const FormatException('List search response has no data list');
    }
    final pagination = json['pagination'];
    final hasMore =
        pagination is Map<String, dynamic> && pagination['has_more'] == true;
    final cursor = pagination is Map<String, dynamic>
        ? pagination['next_cursor']?.toString()
        : null;
    final cards = <PublicListCard>[];
    for (final item in data) {
      if (item is! Map<String, dynamic>) continue;
      try {
        cards.add(PublicListCard.fromJson(item));
      } on FormatException {
        // One unaddressable card must not cost the rest of the page.
        continue;
      }
    }
    return ListSearchResponse(
      cards: List.unmodifiable(cards),
      nextCursor: hasMore && cursor != null && cursor.isNotEmpty
          ? cursor
          : null,
    );
  }

  /// The lists on this page, best match first.
  final List<PublicListCard> cards;

  /// The cursor of the next page, or `null` when this page is the last.
  final String? nextCursor;

  /// Whether a page follows this one.
  bool get hasMore => nextCursor != null;
}
