// ABOUTME: Remembers the hashtag or profile relay requests open screens want.
// ABOUTME: Retries and the video filter are built from this record.

/// A relay request for a feed: its subscription id and its parameters.
typedef FeedRequest = ({String id, Map<String, dynamic> params});

/// The hashtag or the profile requests that open screens still want, newest
/// last.
///
/// Several of them can be open at once, one screen on top of another, while
/// every other feed type has a single request.
class OpenFeedRequests {
  final Map<String, Map<String, dynamic>> _paramsById = {};
  final Set<String> _unanswered = {};

  /// Every hashtag that is still wanted; none for profiles.
  List<String> get hashtags => [
    for (final params in _paramsById.values)
      ...?params['hashtags'] as List<String>?,
  ];

  /// The parameters of every wanted request.
  List<Map<String, dynamic>> get wanted => [..._paramsById.values];

  /// The parameters of every wanted request that still needs an answer. A retry
  /// asks for all of them, or only for those that failed.
  List<Map<String, dynamic>> get unanswered => [
    for (final MapEntry(key: id, value: params) in _paramsById.entries)
      if (_unanswered.contains(id)) params,
  ];

  /// The latest request that is still wanted, if any.
  FeedRequest? get newest {
    final entry = _paramsById.entries.lastOrNull;
    return entry == null ? null : (id: entry.key, params: entry.value);
  }

  /// Records request [id] as the newest one, without an answer unless it is
  /// known to have one.
  void add(String id, Map<String, dynamic> params) {
    if (!_paramsById.containsKey(id)) _unanswered.add(id);
    _paramsById
      ..remove(id)
      ..[id] = params;
  }

  /// Leaves request [id] out of retries, because a relay answered it.
  void markAnswered(String id) => _unanswered.remove(id);

  /// Puts request [id] back into retries, because it broke off or is sent
  /// again.
  void markUnanswered(String id) {
    if (_paramsById.containsKey(id)) _unanswered.add(id);
  }

  /// Forgets every request for [subject], a hashtag or a profile's author, and
  /// returns their ids.
  List<String> remove(String subject) {
    final ids = [
      for (final MapEntry(key: id, value: params) in _paramsById.entries)
        if (_subjectsOf(params).contains(subject)) id,
    ];
    ids.forEach(_paramsById.remove);
    _unanswered.removeAll(ids);
    return ids;
  }

  List<String> _subjectsOf(Map<String, dynamic> params) =>
      (params['hashtags'] ?? params['authors']) as List<String>? ?? const [];
}
