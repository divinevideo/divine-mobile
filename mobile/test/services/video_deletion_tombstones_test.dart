// ABOUTME: Tests for VideoDeletionTombstones: coordinate tombstones bounded by
// ABOUTME: the deletion's time, and id tombstones that apply to their author only.

import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/event.dart';
import 'package:openvine/services/video_deletion_tombstones.dart';

import '../helpers/test_pubkeys.dart';

final String _author = testPubkeyFromSeed(1);
final String _otherAuthor = testPubkeyFromSeed(2);
const _videoId =
    'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc0001';

Event _deletion({
  required String pubkey,
  List<List<String>> extraTags = const [],
}) => Event(pubkey, 5, [
  ['e', _videoId],
  ...extraTags,
], '');

void main() {
  group(VideoDeletionTombstones, () {
    late VideoDeletionTombstones tombstones;

    setUp(() {
      tombstones = VideoDeletionTombstones();
    });

    group('rememberCoordinate', () {
      test('keeps the newest deletion of a coordinate', () {
        final key = '$_author:clip';

        expect(tombstones.rememberCoordinate(key, 1000), isTrue);
        expect(tombstones.rememberCoordinate(key, 900), isFalse);
        expect(tombstones.isCoordinateDeleted(key, 1000), isTrue);

        expect(tombstones.rememberCoordinate(key, 1100), isTrue);
        expect(tombstones.isCoordinateDeleted(key, 1100), isTrue);
      });
    });

    group('isCoordinateDeleted', () {
      test('covers versions up to the deletion, not a later republish', () {
        final key = '$_author:clip';
        tombstones.rememberCoordinate(key, 1000);

        expect(tombstones.isCoordinateDeleted(key, 1000), isTrue);
        expect(tombstones.isCoordinateDeleted(key, 1001), isFalse);
      });

      test('is false for a coordinate never deleted', () {
        expect(tombstones.isCoordinateDeleted('$_author:clip', 1), isFalse);
      });
    });

    group('rememberAwaitingVideo', () {
      test('hides the video only when its own author signed the deletion', () {
        tombstones.rememberAwaitingVideo(
          deletion: _deletion(pubkey: _author),
          eventIds: const [_videoId],
        );

        expect(
          tombstones.isDeletedByAuthor(id: _videoId, pubkey: _author),
          isTrue,
        );
        expect(
          tombstones.isDeletedByAuthor(id: _videoId, pubkey: _otherAuthor),
          isFalse,
        );
      });

      test('matches ids and pubkeys regardless of case', () {
        tombstones.rememberAwaitingVideo(
          deletion: _deletion(pubkey: _author),
          eventIds: [_videoId.toUpperCase()],
        );

        expect(
          tombstones.isDeletedByAuthor(
            id: _videoId,
            pubkey: _author.toUpperCase(),
          ),
          isTrue,
        );
      });

      test('reports a change only the first time it records an id', () {
        final deletion = _deletion(pubkey: _author);

        expect(
          tombstones.rememberAwaitingVideo(
            deletion: deletion,
            eventIds: const [_videoId],
          ),
          isTrue,
        );
        expect(
          tombstones.rememberAwaitingVideo(
            deletion: deletion,
            eventIds: const [_videoId],
          ),
          isFalse,
        );
      });

      test('skips a deletion whose k tags name only non-video kinds', () {
        final recorded = tombstones.rememberAwaitingVideo(
          deletion: _deletion(
            pubkey: _author,
            extraTags: [
              ['k', '1111'],
            ],
          ),
          eventIds: const [_videoId],
        );

        expect(recorded, isFalse);
        expect(
          tombstones.isDeletedByAuthor(id: _videoId, pubkey: _author),
          isFalse,
        );
      });

      test("keeps the author's deletion when another account names the id", () {
        tombstones
          ..rememberAwaitingVideo(
            deletion: _deletion(pubkey: _author),
            eventIds: const [_videoId],
          )
          ..rememberAwaitingVideo(
            deletion: _deletion(pubkey: _otherAuthor),
            eventIds: const [_videoId],
          );

        expect(
          tombstones.isDeletedByAuthor(id: _videoId, pubkey: _author),
          isTrue,
        );
      });

      for (final kind in const [21, 22, 34235]) {
        test('records a deletion whose k tag names video kind $kind', () {
          tombstones.rememberAwaitingVideo(
            deletion: _deletion(
              pubkey: _author,
              extraTags: [
                ['k', '$kind'],
              ],
            ),
            eventIds: const [_videoId],
          );

          expect(
            tombstones.isDeletedByAuthor(id: _videoId, pubkey: _author),
            isTrue,
          );
        });
      }

      test('records a deletion whose k tags include a video kind', () {
        tombstones.rememberAwaitingVideo(
          deletion: _deletion(
            pubkey: _author,
            extraTags: [
              ['k', '1111'],
              ['k', '34236'],
            ],
          ),
          eventIds: const [_videoId],
        );

        expect(
          tombstones.isDeletedByAuthor(id: _videoId, pubkey: _author),
          isTrue,
        );
      });
    });
  });
}
