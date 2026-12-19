// ABOUTME: The rule that decides which composer text changes count as the
// ABOUTME: person typing a message, and so ask for a typing signal.

/// Whether the composer going from [previous] to [current] is the person
/// typing a message.
///
/// Only text that grew counts: deleting, clearing and moving the caret never
/// do. A text starting with `/` is a command being entered, not a message.
bool isTypingInput({required String previous, required String current}) =>
    current.isNotEmpty &&
    current.length > previous.length &&
    !current.startsWith('/');
