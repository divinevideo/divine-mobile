import 'package:badge_repository/badge_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/nostr_sdk.dart';

void main() {
  group(BadgeDefinitionDraft, () {
    group('applyTo', () {
      test('writes every filled-in field of a new badge, trimmed', () {
        const draft = BadgeDefinitionDraft(
          name: ' Scene Stealer ',
          description: ' Steals the scroll. ',
          imageUrl: ' https://media.divine.video/scene.png ',
        );

        expect(
          draft.applyTo([
            ['d', 'scene-stealer'],
          ]),
          [
            ['d', 'scene-stealer'],
            ['name', 'Scene Stealer'],
            ['description', 'Steals the scroll.'],
            ['image', 'https://media.divine.video/scene.png'],
          ],
        );
      });

      test('leaves out an empty description', () {
        const draft = BadgeDefinitionDraft(
          name: 'Scene Stealer',
          description: '  ',
          imageUrl: 'https://media.divine.video/scene.png',
        );

        // An empty description tag parses back as '' rather than null, which
        // reads downstream as "has a description" and renders a blank line.
        expect(
          draft.applyTo([
            ['d', 'scene-stealer'],
          ]),
          [
            ['d', 'scene-stealer'],
            ['name', 'Scene Stealer'],
            ['image', 'https://media.divine.video/scene.png'],
          ],
        );
      });

      test('changes only the edited field and keeps every other tag', () {
        final opened = _definition(_richTags);

        expect(
          _draftOf(
            opened,
            description: 'Steals every scene.',
          ).applyTo(_richTags, opened: opened),
          [
            ['d', 'scene-stealer'],
            ['t', 'comedy'],
            ['name', 'Scene Stealer', 'en'],
            ['description', 'Steals every scene.'],
            ['image', 'https://media.divine.video/scene.png', '1024x1024'],
            ['thumb', 'https://media.divine.video/scene-512.png', '512x512'],
            ['thumb', 'https://media.divine.video/scene-256.png', '256x256'],
            ['r', 'https://example.com/rules'],
          ],
        );
      });

      test('keeps what another app changed in a field left alone', () {
        final opened = _definition(_richTags);
        final newer = [
          ['d', 'scene-stealer'],
          ['name', 'Scene Thief'],
          ['description', 'Steals the scroll.'],
          ['image', 'https://media.divine.video/thief.png', '800x800'],
        ];

        expect(
          _draftOf(opened, description: 'Mine.').applyTo(newer, opened: opened),
          [
            ['d', 'scene-stealer'],
            ['name', 'Scene Thief'],
            ['description', 'Mine.'],
            ['image', 'https://media.divine.video/thief.png', '800x800'],
          ],
        );
      });

      test('an edited field wins over what another app wrote there', () {
        final opened = _definition(_richTags);
        final newer = [
          ['d', 'scene-stealer'],
          ['name', 'Scene Thief'],
        ];

        expect(
          _draftOf(opened, name: 'Scene Boss').applyTo(newer, opened: opened),
          [
            ['d', 'scene-stealer'],
            ['name', 'Scene Boss'],
          ],
        );
      });

      test('new artwork drops the size and thumbnails of the old one', () {
        final opened = _definition(_richTags);

        expect(
          _draftOf(
            opened,
            imageUrl: 'https://media.divine.video/new.png',
          ).applyTo(_richTags, opened: opened),
          [
            ['d', 'scene-stealer'],
            ['t', 'comedy'],
            ['name', 'Scene Stealer', 'en'],
            ['description', 'Steals the scroll.'],
            ['image', 'https://media.divine.video/new.png'],
            ['r', 'https://example.com/rules'],
          ],
        );
      });

      test('an emptied description removes its tag', () {
        final opened = _definition(_richTags);

        final tags = _draftOf(
          opened,
          description: '',
        ).applyTo(_richTags, opened: opened);

        expect(tags.map((tag) => tag.first), isNot(contains('description')));
        expect(tags, hasLength(_richTags.length - 1));
      });

      test('replaces a repeated field once, at its first place', () {
        final repeated = [
          ['d', 'scene-stealer'],
          ['name', 'Scene Stealer'],
          <String>[],
          ['name', 'Old Name'],
          ['image', 'https://media.divine.video/scene.png'],
        ];
        final opened = _definition(repeated);

        expect(
          _draftOf(opened, name: 'Scene Boss').applyTo(
            repeated,
            opened: opened,
          ),
          [
            ['d', 'scene-stealer'],
            ['name', 'Scene Boss'],
            <String>[],
            ['image', 'https://media.divine.video/scene.png'],
          ],
        );
      });

      test('does not change the tags it was given', () {
        final opened = _definition(_richTags);
        final given = [
          for (final tag in _richTags) [...tag],
        ];

        _draftOf(
          opened,
          name: 'Scene Boss',
          description: '',
          imageUrl: 'https://media.divine.video/new.png',
        ).applyTo(given, opened: opened);

        expect(given, _richTags);
      });
    });
  });
}

/// A definition carrying everything another NIP-58 client may write.
const _richTags = [
  ['d', 'scene-stealer'],
  ['t', 'comedy'],
  ['name', 'Scene Stealer', 'en'],
  ['description', 'Steals the scroll.'],
  ['image', 'https://media.divine.video/scene.png', '1024x1024'],
  ['thumb', 'https://media.divine.video/scene-512.png', '512x512'],
  ['thumb', 'https://media.divine.video/scene-256.png', '256x256'],
  ['r', 'https://example.com/rules'],
];

Nip58BadgeDefinition _definition(List<List<String>> tags) =>
    Nip58BadgeParser.parseDefinition(
      Event(getPublicKey('1' * 64), EventKind.badgeDefinition, tags, ''),
    )!;

/// The form as [opened] fills it, with the given fields retyped.
BadgeDefinitionDraft _draftOf(
  Nip58BadgeDefinition opened, {
  String? name,
  String? description,
  String? imageUrl,
}) => BadgeDefinitionDraft(
  name: name ?? opened.name ?? '',
  description: description ?? opened.description ?? '',
  imageUrl: imageUrl ?? opened.imageUrl ?? '',
);
