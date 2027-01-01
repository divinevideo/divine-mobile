// ABOUTME: Tests for DmSticker: a sticker as a NIP-30 emoji message, and
// ABOUTME: reading a received message back as one.

import 'package:divine_ui/divine_ui.dart' show DivineStickerName;
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart'
    show
        DmMessage,
        LocalizedText,
        StickerAnimation,
        StickerData,
        StickerPackData;
import 'package:openvine/models/dm_sticker.dart';

import '../helpers/test_pubkeys.dart';

DmMessage _message(
  String content, {
  List<List<String>> tags = const [],
  int kind = 14,
}) => DmMessage(
  id: 'a' * 64,
  conversationId: 'b' * 64,
  senderPubkey: testPubkeyFromSeed(1),
  content: content,
  createdAt: 1,
  giftWrapId: 'd' * 64,
  messageKind: kind,
  tags: tags,
);

void main() {
  group(DmSticker, () {
    const sticker = DivineStickerName.balloonDog;
    const publicUrl =
        'https://app.divine.video/assets/assets/divine_stickers/balloon_dog.webp';
    const animatedUrl =
        'https://static.divine.video/stickers/v1/balloon_dog.webp';

    group('fromAssetPath', () {
      test('finds the sticker bundled at the path', () {
        expect(
          DmSticker.fromAssetPath('assets/divine_stickers/balloon_dog.webp'),
          equals(sticker),
        );
      });

      test('rejects a path outside the Divine set', () {
        expect(DmSticker.fromAssetPath('assets/stickers/cat.svg'), isNull);
        expect(
          DmSticker.fromAssetPath('assets/divine_stickers/not_a_sticker.webp'),
          isNull,
        );
        expect(DmSticker.fromAssetPath(null), isNull);
      });
    });

    group('fromStickerData', () {
      StickerData picked({String? assetPath, StickerAnimation? animation}) =>
          StickerData(
            assetPath: assetPath ?? 'assets/divine_stickers/balloon_dog.webp',
            animation: animation,
            description: const LocalizedText({'en': 'Balloon dog'}),
            tags: const [],
            packData: StickerPackData.fallback,
          );

      test('reads a still sticker as still', () {
        expect(
          DmSticker.fromStickerData(picked()),
          equals((name: sticker, animated: false)),
        );
      });

      test('reads a sticker picked moving as moving', () {
        expect(
          DmSticker.fromStickerData(
            picked(animation: const StickerAnimation(width: 512, height: 512)),
          ),
          equals((name: sticker, animated: true)),
        );
      });

      test('rejects a sticker outside the Divine set', () {
        expect(
          DmSticker.fromStickerData(picked(assetPath: 'assets/stickers/x.svg')),
          isNull,
        );
      });
    });

    group('contentFor and emojiTagFor', () {
      test('carry the shortcode and the public copy', () {
        expect(DmSticker.contentFor(sticker), equals(':balloon_dog:'));
        expect(
          DmSticker.emojiTagFor(sticker),
          equals(['emoji', 'balloon_dog', publicUrl]),
        );
      });

      test('point a moving sticker at its published moving version', () {
        expect(
          DmSticker.emojiTagFor(sticker, animated: true),
          equals(['emoji', 'balloon_dog', animatedUrl]),
        );
      });
    });

    group('of', () {
      test('reads a message as the sticker it carries', () {
        final message = _message(
          DmSticker.contentFor(sticker),
          tags: [DmSticker.emojiTagFor(sticker)],
        );

        expect(
          DmSticker.of(message),
          equals((name: sticker, animated: false)),
        );
      });

      test('reads a message pointing at the moving version as moving', () {
        final message = _message(
          DmSticker.contentFor(sticker),
          tags: [DmSticker.emojiTagFor(sticker, animated: true)],
        );

        expect(
          DmSticker.of(message),
          equals((name: sticker, animated: true)),
        );
      });

      test('leaves a moving copy hosted anywhere else as text', () {
        final message = _message(
          ':balloon_dog:',
          tags: [
            [
              'emoji',
              'balloon_dog',
              'https://static.divine.video/stickers/v2/balloon_dog.webp',
            ],
          ],
        );

        expect(DmSticker.of(message), isNull);
      });

      test('leaves a typed shortcode without its tag as text', () {
        expect(DmSticker.of(_message(':balloon_dog:')), isNull);
      });

      test("leaves another client's emoji of the same name as text", () {
        final message = _message(
          ':balloon_dog:',
          tags: [
            ['emoji', 'balloon_dog', 'https://example.com/balloon_dog.png'],
          ],
        );

        expect(DmSticker.of(message), isNull);
      });

      test('leaves a shortcode inside other text as text', () {
        final message = _message(
          'look :balloon_dog:',
          tags: [DmSticker.emojiTagFor(sticker)],
        );

        expect(DmSticker.of(message), isNull);
      });

      test('leaves a file message alone', () {
        final message = _message(
          ':balloon_dog:',
          tags: [DmSticker.emojiTagFor(sticker)],
          kind: 15,
        );

        expect(DmSticker.of(message), isNull);
      });

      test('leaves a file captioned with a shortcode a file', () {
        final message = _message(
          'https://blossom.example/encrypted',
          kind: 15,
          tags: [
            ['alt', DmSticker.contentFor(sticker)],
            DmSticker.emojiTagFor(sticker),
          ],
        );

        expect(DmSticker.of(message), isNull);
      });
    });

    group('isShortcode', () {
      test('matches a sticker shortcode on its own', () {
        expect(DmSticker.isShortcode(' :balloon_dog: '), isTrue);
      });

      test('rejects other text and unknown names', () {
        expect(DmSticker.isShortcode('hi :balloon_dog:'), isFalse);
        expect(DmSticker.isShortcode(':not_a_sticker:'), isFalse);
      });
    });

    group('nameOfShortcode', () {
      test('names the sticker whose shortcode the text is', () {
        expect(DmSticker.nameOfShortcode(' :balloon_dog: '), equals(sticker));
      });

      test('names nothing for other text and unknown names', () {
        expect(DmSticker.nameOfShortcode('hi :balloon_dog:'), isNull);
        expect(DmSticker.nameOfShortcode(':not_a_sticker:'), isNull);
      });
    });

    group('ofContent', () {
      test('reads content and tags as the sticker they carry', () {
        expect(
          DmSticker.ofContent(':balloon_dog:', [
            ['emoji', 'balloon_dog', animatedUrl],
          ]),
          equals((name: sticker, animated: true)),
        );
      });

      test('leaves content without its tag as text', () {
        expect(DmSticker.ofContent(':balloon_dog:', const []), isNull);
        expect(DmSticker.ofContent(null, const []), isNull);
      });
    });
  });
}
