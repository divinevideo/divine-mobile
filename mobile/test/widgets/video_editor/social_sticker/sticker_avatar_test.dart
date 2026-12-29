// ABOUTME: Tests a person's avatar on a sticker: without a picture it is the
// ABOUTME: figure their profile shows, in the same color.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:openvine/widgets/video_editor/social_sticker/sticker_avatar.dart';

import '../../../helpers/test_provider_overrides.dart';
import '../../../helpers/test_pubkeys.dart';

void main() {
  group(StickerAvatar, () {
    group('renders', () {
      testWidgets('the figure a profile shows for the same person', (
        tester,
      ) async {
        final pubkey = testPubkeyFromSeed(1);
        await tester.pumpWidget(
          testMaterialApp(
            home: Column(
              children: [
                UserAvatar(pubkey: pubkey),
                StickerAvatar(
                  pubkey: pubkey,
                  pictureUrl: null,
                  ring: Colors.white,
                  size: 72,
                ),
              ],
            ),
          ),
        );

        UserAvatarPlaceholderTone toneIn(Type avatar) => tester
            .widget<UserAvatarPlaceholder>(
              find.descendant(
                of: find.byType(avatar),
                matching: find.byType(UserAvatarPlaceholder),
              ),
            )
            .tone;
        expect(toneIn(StickerAvatar), equals(toneIn(UserAvatar)));
      });
    });
  });
}
