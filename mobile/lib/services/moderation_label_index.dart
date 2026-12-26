// ABOUTME: Holds collected moderation labels by the target they name.
// ABOUTME: Announces each change, without starting any relay check.
import 'dart:async';

import 'package:openvine/models/moderation_label.dart';

class ModerationLabelIndex {
  final Map<String, List<ModerationLabel>> byEventId = {};

  /// Keyed by addressable id (`a` tag).
  final Map<String, List<ModerationLabel>> byAddressableId = {};

  /// Account-level labels.
  final Map<String, List<ModerationLabel>> byPubkey = {};

  /// Keyed by content hash (`x` tag).
  final Map<String, List<ModerationLabel>> byHash = {};

  final _changes = StreamController<void>.broadcast();

  Stream<void> get changes => _changes.stream;

  /// Adds [label] for [target] to [labels], one of this index's maps. With
  /// [deduplicate], a label that warns of the same thing is not repeated.
  void add(
    Map<String, List<ModerationLabel>> labels,
    String target,
    ModerationLabel label, {
    required bool deduplicate,
  }) {
    final existing = labels.putIfAbsent(target, () => []);
    if (deduplicate && existing.any(label.hasSameWarningAs)) return;
    existing.add(label);
    _announce();
  }

  void removeLabeler(String pubkey) {
    for (final labels in [byEventId, byPubkey, byHash, byAddressableId]) {
      for (final existing in labels.values) {
        existing.removeWhere((label) => label.labelerPubkey == pubkey);
      }
    }
    _announce();
  }

  void _announce() {
    if (!_changes.isClosed) _changes.add(null);
  }

  void close() => unawaited(_changes.close());
}
