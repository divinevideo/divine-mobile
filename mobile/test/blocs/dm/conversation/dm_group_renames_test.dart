// ABOUTME: Which messages of a group thread rename the group: a message with
// ABOUTME: no text that carries a name, or one whose name differs from before.

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/dm/conversation/dm_group_renames.dart';

DmMessage _message(
  String id, {
  required int createdAt,
  String content = 'hi',
  String? subject,
}) => DmMessage(
  id: id,
  conversationId: 'room',
  senderPubkey: 'sender',
  content: content,
  createdAt: createdAt,
  giftWrapId: 'wrap-$id',
  subject: subject,
);

void main() {
  group(dmGroupRenames, () {
    test('a message with no text that carries a name renames the group', () {
      final renames = dmGroupRenames([
        _message('rename', createdAt: 2, content: '', subject: 'Pier crew'),
        _message('hello', createdAt: 1),
      ]);

      expect(renames, equals({'rename': 'Pier crew'}));
    });

    test('counts a name-only message even as the oldest one shown', () {
      final renames = dmGroupRenames([
        _message('rename', createdAt: 1, content: ' ', subject: 'Pier crew'),
      ]);

      expect(renames, equals({'rename': 'Pier crew'}));
    });

    test('a message with text renames only when its name changes', () {
      final renames = dmGroupRenames([
        _message('third', createdAt: 3, subject: 'Night swim'),
        _message('second', createdAt: 2, subject: 'Pier crew'),
        _message('first', createdAt: 1, subject: 'Pier crew'),
      ]);

      expect(renames, equals({'third': 'Night swim'}));
    });

    test('a message with text and a name renames when it follows any '
        'message, named or not', () {
      final renames = dmGroupRenames([
        _message('named', createdAt: 2, subject: 'Pier crew'),
        _message('plain', createdAt: 1),
      ]);

      expect(renames, equals({'named': 'Pier crew'}));
    });

    test('the oldest message shown, with text, renames nothing', () {
      final renames = dmGroupRenames([
        _message('named', createdAt: 1, subject: 'Pier crew'),
      ]);

      expect(renames, isEmpty);
    });

    test('compares trimmed names and ignores blank ones', () {
      final renames = dmGroupRenames([
        _message('blank', createdAt: 3, subject: '   '),
        _message('spaced', createdAt: 2, subject: ' Pier crew '),
        _message('first', createdAt: 1, subject: 'Pier crew'),
      ]);

      expect(renames, isEmpty);
    });

    test('a repeated name-only rename is still a rename', () {
      final renames = dmGroupRenames([
        _message('again', createdAt: 2, content: '', subject: 'Pier crew'),
        _message('first', createdAt: 1, content: '', subject: 'Pier crew'),
      ]);

      expect(renames, equals({'again': 'Pier crew', 'first': 'Pier crew'}));
    });
  });
}
