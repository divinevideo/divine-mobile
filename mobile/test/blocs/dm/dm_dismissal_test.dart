// ABOUTME: Tests which DM chats the viewer may dismiss (#12038).

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/blocs/dm/dm_dismissal.dart';

void main() {
  group('canDismissDm', () {
    for (final (isModerationChat, isRead, isDmRestricted, expected) in [
      (false, true, false, true),
      (false, false, false, true),
      (false, false, true, true),
      (true, true, false, true),
      (true, false, false, false),
      (true, true, true, false),
      (true, false, true, false),
    ]) {
      test(
        '${expected ? 'allows' : 'refuses'} '
        '${isRead ? 'a read' : 'an unread'} '
        '${isModerationChat ? 'moderation' : 'ordinary'} chat '
        'for ${isDmRestricted ? 'a protected minor' : 'an adult'}',
        () {
          expect(
            canDismissDm(
              isModerationChat: isModerationChat,
              isRead: isRead,
              isDmRestricted: () => isDmRestricted,
            ),
            equals(expected),
          );
        },
      );
    }
  });
}
