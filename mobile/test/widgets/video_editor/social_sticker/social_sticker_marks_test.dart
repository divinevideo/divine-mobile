// ABOUTME: Tests the link, list and note marks social stickers draw in place of
// ABOUTME: an emoji: read from the icons' path data into their 32 by 32 box.

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/widgets/video_editor/social_sticker/social_sticker_marks.dart';

void main() {
  group(SocialStickerMark, () {
    group('path', () {
      test('draws each mark inside its box, as its icon places it', () {
        const box = SocialStickerMark.box;
        final link = SocialStickerMark.link.path.getBounds();
        final note = SocialStickerMark.note.path.getBounds();
        final playlist = SocialStickerMark.playlist.path.getBounds();

        // linkSimple.svg: 27 wide and high from (2.5, 2.5).
        expect(link.left, closeTo(2.5, 0.01));
        expect(link.top, closeTo(2.5, 0.01));
        expect(link.width, closeTo(27, 0.01));
        expect(link.height, closeTo(27, 0.01));
        // music_note.svg: its note head bulges a little left of the origin
        // the icon places it at, (5.94, 4.62), and its stem a hair above.
        expect(note.left, closeTo(5.81, 0.01));
        expect(note.top, closeTo(4.61, 0.01));
        expect(note.width, closeTo(20.25, 0.05));
        expect(note.height, closeTo(22.9, 0.05));
        // playlist.svg: its lines start at the origin the icon places them
        // at, (3.75, 6.38), and its note's flag reaches furthest right.
        expect(playlist.left, closeTo(3.75, 0.01));
        expect(playlist.top, closeTo(6.38, 0.01));
        expect(playlist.width, closeTo(24.54, 0.05));
        expect(playlist.height, closeTo(19.32, 0.05));
        for (final bounds in [link, note, playlist]) {
          expect(bounds.right, lessThanOrEqualTo(box));
          expect(bounds.bottom, lessThanOrEqualTo(box));
        }
      });
    });
  });
}
