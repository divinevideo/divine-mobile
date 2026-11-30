// ABOUTME: BLoC for the video metadata tags picker sheet.
// ABOUTME: Sanitizes / dedups committed tags and searches suggestions.

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hashtag_repository/hashtag_repository.dart';
import 'package:openvine/constants/search_constants.dart';
import 'package:openvine/utils/nostr_key_utils.dart';

part 'tags_picker_event.dart';
part 'tags_picker_state.dart';

/// Result of parsing a tag-input text change into committable tokens
/// plus a remainder that should stay in the text field.
class TagsPickerInputParseResult {
  /// Creates a parse result.
  const TagsPickerInputParseResult({
    required this.completed,
    required this.remainder,
  });

  /// Tokens that are ready to be added to the selected tags.
  final List<String> completed;

  /// Trailing partial token that should remain in the text field.
  final String remainder;
}

/// Pure parser that decides which tokens are completed and which is a
/// remainder partial token, based on the new and previous text.
///
/// A "paste" is detected when [text] grew by more than one character vs
/// [previousText]; in that case the trailing token is also committed
/// (so pasting `"foo, bar, baz"` adds all three).
///
/// A trailing token longer than [HashtagExtractor.maxHashtagLength] is
/// committed too, so the bloc rejects it instead of leaving it in the field.
///
/// This is the parsing rule for the tags picker text field. The widget
/// is only responsible for forwarding the result to the controller and
/// dispatching the bloc events.
TagsPickerInputParseResult parseTagsPickerInput({
  required String text,
  required String previousText,
}) {
  final separators = HashtagExtractor.separatorPattern;
  if (!text.contains(separators)) {
    if (text.length > HashtagExtractor.maxHashtagLength) {
      return TagsPickerInputParseResult(completed: [text], remainder: '');
    }
    return TagsPickerInputParseResult(completed: const [], remainder: text);
  }
  final parts = text.split(separators);
  // Heuristic: input that grew by >1 character in a single notifier tick
  // is treated as a paste. Safe today because the field filters to
  // [a-zA-Z0-9 ] — if the allow-list is widened, autocorrect / IME
  // (e.g. CJK composition, swipe-to-type, `omw` → `on my way`) may land
  // here and unexpectedly commit a token.
  final isPaste = text.length - previousText.length > 1;
  if (isPaste) {
    return TagsPickerInputParseResult(
      completed: parts.where((p) => p.isNotEmpty).toList(),
      remainder: '',
    );
  }
  final remainder = parts.last;
  final remainderTooLong = remainder.length > HashtagExtractor.maxHashtagLength;
  return TagsPickerInputParseResult(
    completed: [
      ...parts.sublist(0, parts.length - 1).where((p) => p.isNotEmpty),
      if (remainderTooLong) remainder,
    ],
    remainder: remainderTooLong ? '' : remainder,
  );
}

/// BLoC that owns the state of the tags picker sheet.
///
/// Responsibilities:
///   * normalize, deduplicate and cap tokens before adding them to
///     [TagsPickerState.selectedTags], using the [HashtagExtractor] rules
///   * normalize and deduplicate the initial tags without applying the count
///     limit, so valid legacy tags above the limit stay available for editing
///   * debounce-restart hashtag search requests against [HashtagRepository]
///   * filter the resulting suggestions against already-selected tags
class TagsPickerBloc extends Bloc<TagsPickerEvent, TagsPickerState> {
  TagsPickerBloc({
    required HashtagRepository hashtagRepository,
    required Set<String> initialTags,
    Set<String> stickerTags = const {},
    Set<String> publishedTags = const {},
  }) : _hashtagRepository = hashtagRepository,
       super(
         TagsPickerState(
           selectedTags: HashtagExtractor.normalizeHashtags(
             initialTags,
           ).toSet(),
           stickerTags: stickerTags,
           publishedTags: publishedTags,
         ),
       ) {
    on<TagsPickerTagsAdded>(_onTagsAdded);
    on<TagsPickerSuggestionSelected>(_onSuggestionSelected);
    on<TagsPickerTagRemoved>(_onTagRemoved);
    on<TagsPickerSearchCleared>(_onSearchCleared);
    on<TagsPickerQueryChanged>(
      _onQueryChanged,
      transformer: debounceRestartable(),
    );
  }

  final HashtagRepository _hashtagRepository;

  void _onTagsAdded(TagsPickerTagsAdded event, Emitter<TagsPickerState> emit) {
    final next = _withAddedTags(event.rawTokens);
    if (next != state) emit(next);
  }

  void _onSuggestionSelected(
    TagsPickerSuggestionSelected event,
    Emitter<TagsPickerState> emit,
  ) {
    final next = _withAddedTags([event.tag]);
    if (next != state) emit(next);
  }

  void _onTagRemoved(
    TagsPickerTagRemoved event,
    Emitter<TagsPickerState> emit,
  ) {
    if (!state.selectedTags.contains(event.tag)) return;
    final updated = Set<String>.of(state.selectedTags)..remove(event.tag);
    emit(state.copyWith(selectedTags: updated, notice: TagsPickerNotice.none));
  }

  void _onSearchCleared(
    TagsPickerSearchCleared event,
    Emitter<TagsPickerState> emit,
  ) {
    emit(
      state.copyWith(
        status: TagsPickerStatus.initial,
        query: '',
        searchResults: const [],
      ),
    );
  }

  Future<void> _onQueryChanged(
    TagsPickerQueryChanged event,
    Emitter<TagsPickerState> emit,
  ) async {
    final query = event.query.trim();
    // Text holding a private key is never searched for; it resets like an
    // empty field.
    if (query.isEmpty || NostrKeyUtils.containsPrivateKey(query)) {
      // A commit that clears the field lands here one debounce later, so the
      // notice is kept.
      emit(
        state.copyWith(
          status: TagsPickerStatus.initial,
          query: '',
          searchResults: const [],
        ),
      );
      return;
    }

    // Typing a new tag clears a rejection notice, except the limit one. The
    // field keeps the turned-away text, so its own debounced query arrives
    // after the rejection.
    emit(
      state.copyWith(
        status: TagsPickerStatus.searching,
        query: query,
        notice: _keepsLimitNotice ? state.notice : TagsPickerNotice.none,
      ),
    );

    // HashtagRepository.searchHashtags is documented as never-throws and
    // falls back to an empty list on any upstream failure, so we don't need
    // a try/catch or a separate failure status here.
    final results = await _hashtagRepository.searchHashtags(query: query);
    emit(
      state.copyWith(status: TagsPickerStatus.success, searchResults: results),
    );
  }

  /// Adds every valid token the video has room for under
  /// [HashtagExtractor.isWithinCountLimit], counting the sticker tags, so a
  /// tag the video was published with can come back above the limit.
  ///
  /// A token over [HashtagExtractor.maxHashtagLength] is dropped and flagged
  /// with [TagsPickerNotice.tagTooLong] rather than truncated. A new tag that
  /// does not fit is dropped and flagged with
  /// [TagsPickerNotice.tagLimitReached], which wins over
  /// [TagsPickerNotice.tagTooLong] because no new tag fits until one is
  /// removed, and a limit notice already showing stays for any commit until
  /// then. A tag the video already has is not a rejection.
  TagsPickerState _withAddedTags(List<String> rawTokens) {
    final updated = Set<String>.of(state.selectedTags);
    var droppedForLength = false;
    var droppedForLimit = false;
    for (final raw in rawTokens) {
      final tag = HashtagExtractor.normalizeVideoHashtag(raw);
      if (tag == null) {
        if (raw.length > HashtagExtractor.maxHashtagLength) {
          droppedForLength = true;
        }
        continue;
      }
      // Checked before the limit, so a tag the video already has is never a
      // rejection.
      if (state.stickerTags.contains(tag) || updated.contains(tag)) continue;
      if (!HashtagExtractor.isWithinCountLimit({
        ...state.stickerTags,
        ...updated,
        tag,
      }, publishedTags: state.publishedTags)) {
        droppedForLimit = true;
        continue;
      }
      updated.add(tag);
    }
    final notice = droppedForLimit || _keepsLimitNotice
        ? TagsPickerNotice.tagLimitReached
        : droppedForLength
        ? TagsPickerNotice.tagTooLong
        : TagsPickerNotice.none;
    return state.copyWith(selectedTags: updated, notice: notice);
  }

  /// Whether a limit notice still applies: it stays until a tag is removed.
  bool get _keepsLimitNotice =>
      state.notice == TagsPickerNotice.tagLimitReached && state.isAtTagLimit;
}
