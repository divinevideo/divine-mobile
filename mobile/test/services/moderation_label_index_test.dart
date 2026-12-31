// ABOUTME: Tests that collected moderation labels announce each change.
// ABOUTME: Covers duplicates, a removed labeler, rejections and use after close.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/event.dart';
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

    group('applyEvent', () {
      Event labelEvent(String value, {Map<String, Object?>? metadata}) => Event(
        labeler,
        1985,
        [
          ['L', 'content-warning'],
          [
            'l',
            value,
            'content-warning',
            if (metadata != null) jsonEncode(metadata),
          ],
          ['x', 'video'],
        ],
        '',
      );

      List<String> warningsFrom(List<Event> events) {
        for (final event in events) {
          index.applyEvent(event, deduplicateValues: true);
        }
        final labels = index.byHash['video'] ?? const <ModerationLabel>[];
        return [for (final label in labels) label.labelValue];
      }

      test('leaves out a category a moderator rejected', () {
        expect(
          warningsFrom([
            labelEvent('not-nudity', metadata: {'rejected': true}),
          ]),
          isEmpty,
        );
      });

      test('keeps a warning beside a rejection of the same category', () {
        expect(
          warningsFrom([
            labelEvent('nudity', metadata: {'verified': true}),
            labelEvent('not-nudity', metadata: {'rejected': true}),
          ]),
          ['nudity'],
        );
      });

      test('keeps a warning that only looks like a rejection', () {
        expect(
          warningsFrom([
            labelEvent('not-safe-for-work'),
            labelEvent('nudity', metadata: {'rejected': true}),
          ]),
          ['not-safe-for-work', 'nudity'],
        );
      });

      test('keeps a not- warning whose metadata does not reject it', () {
        expect(
          warningsFrom([
            labelEvent('not-safe-for-work', metadata: {'verified': true}),
          ]),
          ['not-safe-for-work'],
        );
      });
    });
  });
}
