// ABOUTME: Remembers the hashtag relay requests that open screens still want.
// ABOUTME: Retries and the video filter are built from this record.

/// A relay request for a hashtag: its subscription id and its parameters.
typedef HashtagRequest = ({String id, Map<String, dynamic> params});

/// The hashtag requests that open screens still want, newest last.
///
/// Several hashtags can be open at once, one screen on top of another, while
/// every other feed type has a single request.
class HashtagRequests {
  final Map<String, Map<String, dynamic>> _paramsById = {};
  final Set<String> _unanswered = {};

  /// Every hashtag that is still wanted.
  List<String> get hashtags => [
    for (final params in _paramsById.values) ..._hashtagsOf(params),
  ];

  /// The parameters of every wanted request that still needs an answer, which
  /// is what a retry asks for.
  List<Map<String, dynamic>> get unanswered => [
    for (final MapEntry(key: id, value: params) in _paramsById.entries)
      if (_unanswered.contains(id)) params,
  ];

  /// The latest request that is still wanted, if any.
  HashtagRequest? get newest {
    final entry = _paramsById.entries.lastOrNull;
    return entry == null ? null : (id: entry.key, params: entry.value);
  }

  /// Records request [id] as the newest one, still without an answer.
  void add(String id, Map<String, dynamic> params) {
    _paramsById
      ..remove(id)
      ..[id] = params;
    _unanswered.add(id);
  }

  /// Leaves request [id] out of retries, because a relay answered it.
  void markAnswered(String id) => _unanswered.remove(id);

  /// Puts request [id] back into retries, because it broke off.
  void markUnanswered(String id) {
    if (_paramsById.containsKey(id)) _unanswered.add(id);
  }

  /// Forgets every request for [hashtag] and returns their ids.
  List<String> removeHashtag(String hashtag) {
    final ids = [
      for (final MapEntry(key: id, value: params) in _paramsById.entries)
        if (_hashtagsOf(params).contains(hashtag)) id,
    ];
    ids.forEach(_paramsById.remove);
    _unanswered.removeAll(ids);
    return ids;
  }

  List<String> _hashtagsOf(Map<String, dynamic> params) =>
      params['hashtags'] as List<String>? ?? const [];
}
