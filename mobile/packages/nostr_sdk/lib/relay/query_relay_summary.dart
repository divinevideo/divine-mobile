// ABOUTME: Per-relay evidence for paging a one-shot relay read.

/// What one relay sent for a one-shot query, as the relay pool counted it.
class QueryRelaySummary {
  /// Creates the summary of one relay's part in a query.
  const QueryRelaySummary({
    required this.url,
    required this.oldestCreatedAt,
    required this.capped,
    this.boundaryComplete = false,
  });

  /// The relay's url.
  final String url;

  /// The oldest `created_at` among the relay's `EVENT` frames that matched
  /// the query's filters, block-listed ones included.
  final int oldestCreatedAt;

  /// Whether the relay may have stopped at its result-size limit rather than
  /// run out of matching events; see `QueryResult.possiblyCapped`.
  final bool capped;

  /// Whether a same-second boundary has positive completion evidence.
  /// Only an explicit valid NIP-67 finish qualifies. Neither requested limits
  /// nor advertised upper limits establish that a short answer was exhaustive.
  final bool boundaryComplete;
}
