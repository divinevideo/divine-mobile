// ABOUTME: Tests that collected moderation labels announce each change.
// ABOUTME: Covers duplicates, a removed labeler and use after close.

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/moderation_label.dart';
import 'package:openvine/services/moderation_label_index.dart';

import '../helpers/test_pubkeys.dart';

void main() {
  group(ModerationLabelIndex, () {
    final labeler = testPubkeyFromSeed(1);
    final otherLabeler = testPubkeyFromSeed(2);
    late ModerationLabelIndex index;
    late int changes;

    ModerationLabel label(String by) => ModerationLabel(
      labelValue: 'nudity',
      labelerPubkey: by,
      targetEventId: 'video',
    );

    setUp(() {
      index = ModerationLabelIndex();
      changes = 0;
      final subscription = index.changes.listen((_) => changes++);
      addTearDown(subscription.cancel);
    });

    test('announces a new label, and a repeated one only when kept', () async {
      index
        ..add(index.byEventId, 'video', label(labeler), deduplicate: true)
        ..add(index.byEventId, 'video', label(labeler), deduplicate: true);
      await pumpEventQueue();

      expect(index.byEventId['video'], hasLength(1));
      expect(changes, 1);

      index.add(index.byEventId, 'video', label(labeler), deduplicate: false);
      await pumpEventQueue();

      expect(index.byEventId['video'], hasLength(2));
      expect(changes, 2);
    });

    test("removes one labeler's labels from every kind of target", () async {
      final all = [
        index.byEventId,
        index.byAddressableId,
        index.byPubkey,
        index.byHash,
      ];
      for (final labels in all) {
        index
          ..add(labels, 'target', label(labeler), deduplicate: false)
          ..add(labels, 'target', label(otherLabeler), deduplicate: false);
      }
      await pumpEventQueue();
      changes = 0;

      index.removeLabeler(labeler);
      await pumpEventQueue();

      for (final labels in all) {
        expect(labels['target']!.map((label) => label.labelerPubkey), [
          otherLabeler,
        ]);
      }
      expect(changes, 1);
    });

    test('still takes labels after it closes', () async {
      index
        ..close()
        ..add(index.byHash, 'video', label(labeler), deduplicate: false);
      await pumpEventQueue();

      expect(index.byHash['video'], hasLength(1));
      expect(changes, 0);
    });
  });
}
