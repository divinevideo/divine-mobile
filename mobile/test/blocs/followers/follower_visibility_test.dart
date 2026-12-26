// ABOUTME: Pins follower visibility: an unblocked follower shows again, and the
// ABOUTME: count is the REST value minus hidden rows, with no list floor (#8197).

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/blocs/followers/follower_visibility.dart';

import '../../helpers/test_pubkeys.dart';

void main() {
  group('filterMyFollowerPubkeys', () {
    test('shows a follower again once they are unblocked', () async {
      final follower = testPubkeyFromSeed(1);
      final other = testPubkeyFromSeed(2);
      final blocklist = ContentBlocklistRepository();

      await blocklist.blockUser(follower);
      expect(
        filterMyFollowerPubkeys(
          pubkeys: [follower, other],
          blocklistRepository: blocklist,
        ),
        equals([other]),
      );

      await blocklist.unblockUser(follower);
      expect(
        filterMyFollowerPubkeys(
          pubkeys: [follower, other],
          blocklistRepository: blocklist,
        ),
        equals([follower, other]),
      );
    });
  });

  group('visibleFollowerCount', () {
    test('shows the authoritative count when nothing is hidden', () {
      expect(
        visibleFollowerCount(
          visiblePubkeyCount: 146,
          rawPubkeyCount: 146,
          authoritativeFollowerCount: 146,
        ),
        equals(146),
      );
    });

    test('subtracts followers the profile owner has blocked', () {
      // 5 of the fetched rows are blocked: 146 - 5 = 141.
      expect(
        visibleFollowerCount(
          visiblePubkeyCount: 175,
          rawPubkeyCount: 180,
          authoritativeFollowerCount: 146,
        ),
        equals(141),
      );
    });

    test(
      'is not floored by a relay list longer than the count (#8197)',
      () {
        // The real measured shape for @cptnbackfire: REST 146, relay-merged
        // union 180. A floor at the visible row count would display 180 and
        // move with relay coverage — the instability this issue reports.
        expect(
          visibleFollowerCount(
            visiblePubkeyCount: 180,
            rawPubkeyCount: 180,
            authoritativeFollowerCount: 146,
          ),
          equals(146),
        );
      },
    );

    test('blocking stays legible as relay coverage changes', () {
      // Same account, same 5 blocks, two runs where the union differed
      // (170 one day, 180 the next). The number must not move.
      final smallerUnion = visibleFollowerCount(
        visiblePubkeyCount: 165,
        rawPubkeyCount: 170,
        authoritativeFollowerCount: 146,
      );
      final largerUnion = visibleFollowerCount(
        visiblePubkeyCount: 175,
        rawPubkeyCount: 180,
        authoritativeFollowerCount: 146,
      );

      expect(smallerUnion, equals(largerUnion));
      expect(smallerUnion, equals(141));
    });

    test('never goes negative when hidden rows exceed the count', () {
      expect(
        visibleFollowerCount(
          visiblePubkeyCount: 0,
          rawPubkeyCount: 5,
          authoritativeFollowerCount: 2,
        ),
        equals(0),
      );
    });
  });

  group('followersYouFollow', () {
    final viewer = testPubkeyFromSeed(1);
    final ana = testPubkeyFromSeed(2);
    final theo = testPubkeyFromSeed(3);
    final stranger = testPubkeyFromSeed(4);

    test("keeps the people in both lists, in the viewer's order", () {
      expect(
        followersYouFollow(
          followers: [stranger, ana, theo],
          followingPubkeys: [theo, ana],
          currentUserPubkey: viewer,
        ),
        equals([theo, ana]),
      );
    });

    test('never names the viewer', () {
      expect(
        followersYouFollow(
          followers: [viewer, ana],
          followingPubkeys: [viewer, ana],
          currentUserPubkey: viewer,
        ),
        equals([ana]),
      );
    });

    test('is empty when nobody they follow follows the creator', () {
      expect(
        followersYouFollow(
          followers: [stranger],
          followingPubkeys: [ana],
          currentUserPubkey: null,
        ),
        isEmpty,
      );
    });
  });
}
