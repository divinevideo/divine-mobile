// ABOUTME: The NIP-17 `subject` tag that names a group conversation: reading
// ABOUTME: it from a rumor's tags, and the longest name Divine sends.

import 'package:characters/characters.dart';

/// The longest group name, in grapheme clusters (user-perceived characters),
/// that `DmRepository.renameGroup` sends.
///
/// NIP-17 sets no limit. Counting grapheme clusters matches Flutter's
/// `TextField.maxLength`, so emoji and combining-script names agree across
/// the field, the cubit, and the repository.
const maxDmGroupSubjectLength = 80;

/// The length of [subject] in grapheme clusters, matching
/// [maxDmGroupSubjectLength].
int dmGroupSubjectLength(String subject) => subject.characters.length;

/// The `subject` tag's value in [tags], trimmed, or null when there is none
/// or it is blank.
///
/// When a rumor carries several, the last one counts, even a blank one.
String? dmSubjectOfTags(Iterable<List<String>> tags) {
  String? subject;
  for (final tag in tags) {
    if (tag.length >= 2 && tag[0] == 'subject') subject = tag[1];
  }
  return normalizedDmSubject(subject);
}

/// The trimmed subject, or null when there is no visible name.
String? normalizedDmSubject(String? subject) {
  final trimmed = subject?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}
