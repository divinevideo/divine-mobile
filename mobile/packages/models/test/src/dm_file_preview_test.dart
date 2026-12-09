// ABOUTME: Tests the token a conversation's stored preview holds for a file
// ABOUTME: message, and reading it back, including what earlier builds stored.

import 'package:models/models.dart';
import 'package:test/test.dart';

void main() {
  group(DmFilePreview, () {
    group('forMimeType', () {
      test('is a photo for an image type', () {
        expect(
          DmFilePreview.forMimeType('image/jpeg'),
          equals(DmFilePreview.photo),
        );
      });

      test('is a video for a video type', () {
        expect(
          DmFilePreview.forMimeType('video/mp4'),
          equals(DmFilePreview.video),
        );
      });

      test('is audio for an audio type', () {
        expect(
          DmFilePreview.forMimeType('audio/mp4'),
          equals(DmFilePreview.audio),
        );
      });

      test('is a plain file for any other type', () {
        expect(
          DmFilePreview.forMimeType('application/pdf'),
          equals(DmFilePreview.file),
        );
      });

      test('is a plain file when the type is unknown', () {
        expect(DmFilePreview.forMimeType(null), equals(DmFilePreview.file));
      });
    });

    group('fromStoredPreview', () {
      test('reads back the token of every kind', () {
        for (final kind in DmFilePreview.values) {
          expect(DmFilePreview.fromStoredPreview(kind.token), kind);
        }
      });

      test('gives each kind its own token', () {
        final tokens = {for (final kind in DmFilePreview.values) kind.token};

        expect(tokens, hasLength(DmFilePreview.values.length));
      });

      test('reads the English text earlier builds stored', () {
        expect(
          DmFilePreview.fromStoredPreview('Sent a file'),
          equals(DmFilePreview.file),
        );
        expect(
          DmFilePreview.fromStoredPreview('Sent a photo'),
          equals(DmFilePreview.photo),
        );
        expect(
          DmFilePreview.fromStoredPreview('Sent a video'),
          equals(DmFilePreview.video),
        );
        expect(
          DmFilePreview.fromStoredPreview('Sent an audio message'),
          equals(DmFilePreview.audio),
        );
      });

      test("is null for a message's own text", () {
        expect(DmFilePreview.fromStoredPreview('see you at eight'), isNull);
      });

      test('is null for text that only contains a token', () {
        final text = 'look: ${DmFilePreview.video.token}';

        expect(DmFilePreview.fromStoredPreview(text), isNull);
      });
    });
  });
}
