// ABOUTME: Holds collected moderation labels by the target they name.
// ABOUTME: Announces each change, without starting any relay check.
import 'dart:async';

import 'package:nostr_sdk/event.dart';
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
  int _batchDepth = 0;
  bool _dirtyInBatch = false;

  Stream<void> get changes => _changes.stream;

  /// Coalesces multiple mutations in [work] into a single [changes] emission
  /// when at least one mutation occurred.
  void batch(void Function() work) {
    _batchDepth++;
    try {
      work();
    } finally {
      _batchDepth--;
      if (_batchDepth == 0 && _dirtyInBatch) {
        _dirtyInBatch = false;
        if (!_changes.isClosed) _changes.add(null);
      }
    }
  }

  /// Parses a NIP-32 kind-1985 [event] and inserts its content-warning labels
  /// into this index across `e`, `a`, `p`, and `x` targets.
  ///
  /// A category a moderator rejected is no warning and is left out.
  void applyEvent(Event event, {required bool deduplicateValues}) {
    final labelerPubkey = event.pubkey;
    final namespaces = <String>{};
    final labels = <PendingModerationLabel>[];
    final eventIds = <String>[];
    final addressableIds = <String>[];
    final pubkeys = <String>[];
    final hashes = <String>[];

    for (final tag in event.tags) {
      if (tag.length < 2) continue;
      final tagName = tag[0];
      final tagValue = tag[1];

      switch (tagName) {
        case 'L':
          final namespace = PendingModerationLabel.normalizeNamespace(tagValue);
          if (namespace != null) {
            namespaces.add(namespace);
          }
        case 'l':
          final metadata = tag.length > 3
              ? ModerationLabelMetadata.tryParse(tag[3])
              : null;
          labels.add(
            PendingModerationLabel(
              value: tagValue,
              namespace: tag.length > 2
                  ? PendingModerationLabel.normalizeNamespace(tag[2])
                  : null,
              metadata: metadata,
            ),
          );
        case 'e':
          eventIds.add(tagValue);
        case 'a':
          addressableIds.add(tagValue);
        case 'p':
          pubkeys.add(tagValue);
        case 'x':
          hashes.add(tagValue);
      }
    }

    for (final pending in labels) {
      if (!pending.isContentWarning(namespaces) || pending.isRejection) {
        continue;
      }

      for (final targetEventId in eventIds) {
        add(
          byEventId,
          targetEventId,
          pending.toModerationLabel(
            labelerPubkey: labelerPubkey,
            targetEventId: targetEventId,
          ),
          deduplicate: deduplicateValues,
        );
      }
      for (final targetAddressableId in addressableIds) {
        add(
          byAddressableId,
          targetAddressableId,
          pending.toModerationLabel(
            labelerPubkey: labelerPubkey,
            targetAddressableId: targetAddressableId,
          ),
          deduplicate: deduplicateValues,
        );
      }
      for (final targetPubkey in pubkeys) {
        add(
          byPubkey,
          targetPubkey,
          pending.toModerationLabel(
            labelerPubkey: labelerPubkey,
            targetPubkey: targetPubkey,
          ),
          deduplicate: deduplicateValues,
        );
      }
      for (final hash in hashes) {
        add(
          byHash,
          hash,
          pending.toModerationLabel(labelerPubkey: labelerPubkey),
          deduplicate: deduplicateValues,
        );
      }
    }
  }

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
    if (_batchDepth > 0) {
      _dirtyInBatch = true;
      return;
    }
    if (!_changes.isClosed) _changes.add(null);
  }

  void close() => unawaited(_changes.close());
}
