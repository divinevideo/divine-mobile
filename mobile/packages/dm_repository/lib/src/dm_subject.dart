// ABOUTME: The NIP-17 `subject` tag that names a group conversation: reading
// ABOUTME: it from a rumor's tags, and the longest name Divine sends.

/// The longest group name, in characters, that `DmRepository.renameGroup`
/// sends.
///
/// NIP-17 sets no limit. This keeps a name short enough to read as a title in
/// the inbox and the thread's header.
const maxDmGroupSubjectLength = 80;

/// The `subject` tag's value in [tags], trimmed, or null when there is none
/// or it is blank.
///
/// When a rumor carries several, the last one counts, as on the receive path.
String? dmSubjectOfTags(Iterable<List<String>> tags) {
  String? subject;
  for (final tag in tags) {
    if (tag.length >= 2 && tag[0] == 'subject') subject = tag[1];
  }
  final trimmed = subject?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}
