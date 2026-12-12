// ABOUTME: Which messages in a group thread rename the group, and to what,
// ABOUTME: so the thread can mark each rename with a line. A rename with
// ABOUTME: text keeps its bubble, under the line.

import 'package:models/models.dart';

/// For each message in [newestFirst] that renames the group, the name it
/// gives, keyed by message id.
///
/// NIP-17 names a room with the newest `subject` sent to it. A message with
/// no text that carries a name is a rename, as Divine sends one. A message
/// with text renames the group only when its name differs from the name
/// before it: some clients repeat the name on every message. The oldest
/// message shown has nothing before it, so only a rename with no text counts
/// there.
Map<String, String> dmGroupRenames(List<DmMessage> newestFirst) {
  final renames = <String, String>{};
  String? current;
  var hasEarlier = false;
  for (final message in newestFirst.reversed) {
    final subject = message.subject?.trim();
    if (subject != null && subject.isNotEmpty) {
      final isNameOnly = message.content.trim().isEmpty;
      if (isNameOnly || (hasEarlier && subject != current)) {
        renames[message.id] = subject;
      }
      current = subject;
    }
    hasEarlier = true;
  }
  return renames;
}
