import 'package:quest_api_client/quest_api_client.dart';

/// Cache operations supplied by the host for account-scoped quest progress.
class QuestProgressCache {
  /// Connects the repository to a cache without requiring platform storage.
  const QuestProgressCache({
    required this.watch,
    required this.write,
    required this.invalidate,
  });

  /// Emits a cached snapshot if available, then the live result of `fetch`.
  /// An empty string from `toJson` means the response must not be stored.
  final Stream<({QuestProgressDocument data, bool isLive})> Function(
    String key,
    Duration ttl,
    Future<QuestProgressDocument> Function() fetch,
    String Function(QuestProgressDocument) toJson,
  )
  watch;

  /// Stores progress returned by a refresh or a successful report.
  final Future<void> Function({
    required String key,
    required QuestProgressDocument value,
    required String Function(QuestProgressDocument) toJson,
    required Duration ttl,
  })
  write;

  /// Drops the account's cached progress after a settings change.
  final Future<void> Function(String key) invalidate;
}
