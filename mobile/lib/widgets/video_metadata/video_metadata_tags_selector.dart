// ABOUTME: Bottom-sheet widget for searching and managing video hashtags
// ABOUTME: Matches the UserPickerSheet pattern: rounded search field + list rows

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hashtag_repository/hashtag_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/tags_picker/tags_picker_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/utils/semantics_announcement.dart';
import 'package:openvine/widgets/private_key_search_warning.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_selection_tile.dart';

/// Opens the tags picker as a full-screen modal bottom sheet.
///
/// Returns the updated [Set<String>] of tags, or `null` if dismissed.
/// [stickerTags] are the hashtags of the hashtag stickers on the video:
/// they are shown and counted, but only go away with their sticker.
/// [publishedTags] are the tags a published video carried when its edit
/// began; they can come back above the hashtag limit.
Future<Set<String>?> showVideoMetadataTagsSelector(
  BuildContext context, {
  required Set<String> initialTags,
  Set<String> stickerTags = const {},
  Set<String> publishedTags = const {},
}) {
  return VineBottomSheet.show<Set<String>>(
    context: context,
    initialChildSize: 1,
    maxChildSize: 1,
    minChildSize: VineTheme.bottomSheetDismissFloor,
    showDragHandle: false,
    showHeader: false,
    buildScrollBody: (scrollController) => _TagsPickerSheet(
      initialTags: initialTags,
      stickerTags: stickerTags,
      publishedTags: publishedTags,
      scrollController: scrollController,
    ),
  );
}

/// Tile widget that shows the current tags and opens the picker sheet on tap.
class VideoMetadataTagsSelector extends ConsumerWidget {
  /// Creates a video metadata tags selector.
  const VideoMetadataTagsSelector({super.key});

  Future<void> _openSheet(BuildContext context, WidgetRef ref) async {
    FocusManager.instance.primaryFocus?.unfocus();

    final state = ref.read(videoEditorProvider);

    final result = await showVideoMetadataTagsSelector(
      context,
      initialTags: state.tags,
      stickerTags: state.stickerCredits.hashtags,
      publishedTags: state.publishedTags,
    );

    if (result != null && context.mounted) {
      ref.read(videoEditorProvider.notifier).updateMetadata(tags: result);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Show every existing tag, including legacy tags above the publish limit.
    final tags = ref.watch(
      videoEditorProvider.select(
        (s) => HashtagExtractor.normalizeHashtags([
          ...s.stickerCredits.hashtags,
          ...s.tags,
        ]).join(', '),
      ),
    );

    return VideoMetadataSelectionTile(
      icon: .hash,
      onTap: () => _openSheet(context, ref),
      semanticsLabel: context.l10n.videoMetadataTagsLabel,
      labelText: context.l10n.videoMetadataTagsLabel,
      value: tags,
    );
  }
}

// ─── Sheet ─────────────────────────────────────────────────────────────────

class _TagsPickerSheet extends ConsumerWidget {
  const _TagsPickerSheet({
    required this.initialTags,
    required this.stickerTags,
    required this.publishedTags,
    this.scrollController,
  });

  final Set<String> initialTags;
  final Set<String> stickerTags;
  final Set<String> publishedTags;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch the repo so the bloc is recreated if Riverpod ever rebuilds the
    // provider (auth flip, account switch). See state_management.md →
    // "Bridging Riverpod-provided dependencies into BlocProvider".
    final hashtagRepository = ref.watch(hashtagRepositoryProvider);
    return BlocProvider<TagsPickerBloc>(
      key: ValueKey(hashtagRepository),
      create: (_) => TagsPickerBloc(
        hashtagRepository: hashtagRepository,
        initialTags: initialTags,
        stickerTags: stickerTags,
        publishedTags: publishedTags,
      ),
      child: _TagsPickerView(scrollController: scrollController),
    );
  }
}

class _TagsPickerView extends StatefulWidget {
  const _TagsPickerView({this.scrollController});

  final ScrollController? scrollController;

  @override
  State<_TagsPickerView> createState() => _TagsPickerViewState();
}

class _TagsPickerViewState extends State<_TagsPickerView> {
  final _searchController = TextEditingController();
  String _previousText = '';
  bool _suppressNextEmptyChange = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final text = _searchController.text;
    if (_suppressNextEmptyChange && text.isEmpty) {
      _suppressNextEmptyChange = false;
      _previousText = '';
      return;
    }
    _suppressNextEmptyChange = false;
    final previous = _previousText;

    final parsed = parseTagsPickerInput(text: text, previousText: previous);

    // No committable tokens. Two sub-cases:
    //   1. No separator at all (typical typing) — forward as search query.
    //   2. Separator(s) but only empty tokens (e.g. ' ' or ',,,') — clear
    //      the field so we don't leave separator junk visible underneath
    //      an empty-state pane.
    if (parsed.completed.isEmpty) {
      if (parsed.remainder != text) {
        _previousText = parsed.remainder;
        _searchController.value = TextEditingValue(
          text: parsed.remainder,
          selection: TextSelection.collapsed(offset: parsed.remainder.length),
        );
        return;
      }
      _previousText = text;
      context.read<TagsPickerBloc>().add(TagsPickerQueryChanged(text));
      return;
    }

    final bloc = context.read<TagsPickerBloc>();
    _announceLimitRejection(bloc.state, parsed.completed);
    bloc.add(TagsPickerTagsAdded(parsed.completed));
    _previousText = parsed.remainder;
    _searchController.value = TextEditingValue(
      text: parsed.remainder,
      selection: TextSelection.collapsed(offset: parsed.remainder.length),
    );
    // Listener re-fires with the cleaned text. The cleaned text never
    // contains a separator, so the re-entry hits the `completed.isEmpty`
    // branch above and dispatches at most one `TagsPickerQueryChanged` —
    // no unbounded recursion.
  }

  void _addTag(String raw) {
    final bloc = context.read<TagsPickerBloc>();
    if (bloc.state.turnsAwayAtLimit(raw)) {
      // Kept in the field so the creator can add it once they remove a tag.
      _announceLimitRejection(bloc.state, [raw]);
      bloc.add(TagsPickerTagsAdded([raw]));
      return;
    }
    bloc
      ..add(TagsPickerTagsAdded([raw]))
      ..add(const TagsPickerSearchCleared());
    _previousText = '';
    _searchController.clear();
  }

  /// Announces a limit rejection that leaves the hint's text unchanged.
  ///
  /// The hint's live region announces a change of text. A repeat of the
  /// rejection on screen changes nothing, and neither does any rejection
  /// whose warning is the limit line already shown.
  void _announceLimitRejection(TagsPickerState state, List<String> tokens) {
    if (!tokens.any(state.turnsAwayAtLimit)) return;
    final tagsToRemove = state.tagsToRemoveForRoom;
    final isRepeat = state.notice == TagsPickerNotice.tagLimitReached;
    if (!isRepeat && tagsToRemove != null) return;
    announceDetached(
      context,
      _tagLimitWarning(context.l10n, tagsToRemove),
      description: 'announce tag limit rejection',
      logName: 'VideoMetadataTagsSelector',
    );
  }

  void _addSuggestionTag(String raw) {
    context.read<TagsPickerBloc>().add(TagsPickerSuggestionSelected(raw));
    _previousText = '';
    _suppressNextEmptyChange = true;
    _searchController.clear();
  }

  void _removeTag(String tag) {
    context.read<TagsPickerBloc>().add(TagsPickerTagRemoved(tag));
  }

  static const _searchInputBorderRadius = 20.0;

  @override
  Widget build(BuildContext context) {
    final hintText = context.l10n.videoMetadataTagsPickerSearchHint;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VineBottomSheetHeader(
          showDivider: false,
          leadingAction: DivineIconButton(
            icon: .x,
            type: .secondary,
            size: .small,
            semanticLabel:
                context.l10n.videoMetadataTagsPickerCancelSemanticLabel,
            onPressed: context.pop,
          ),
          title: Text(
            context.l10n.videoMetadataTags,
            style: VineTheme.titleMediumFont(color: context.vineColors.onNav),
          ),
          trailingAction: DivineIconButton(
            icon: .check,
            size: .small,
            semanticLabel:
                context.l10n.videoMetadataTagsPickerConfirmSemanticLabel,
            onPressed: () => context.pop(
              Set<String>.unmodifiable(
                context.read<TagsPickerBloc>().state.selectedTags,
              ),
            ),
          ),
        ),

        // Search field — same style as UserPickerSheet
        Semantics(
          textField: true,
          label: hintText,
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            decoration: BoxDecoration(
              color: context.vineColors.surfaceContainer,
              borderRadius: BorderRadius.circular(_searchInputBorderRadius),
            ),
            // Not single-line on purpose: Flutter deletes line breaks from a
            // single-line field before any formatter runs, which glued every
            // pasted list into one giant tag. The formatter below turns them
            // into separators instead, and return still submits via `done`.
            child: TextField(
              controller: _searchController,
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.done,
              minLines: 1,
              maxLines: 2,
              autofocus: true,
              autocorrect: false,
              enableSuggestions: false,
              inputFormatters: const [HashtagInputFormatter()],
              onSubmitted: _addTag,
              cursorColor: context.vineColors.accentPositive,
              style: VineTheme.bodyLargeFont(
                color: context.vineColors.onSurface,
              ),
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: VineTheme.bodyLargeFont(
                  color: context.vineColors.onSurfaceMuted,
                ),
                prefixIcon: Padding(
                  padding: const EdgeInsets.only(left: 16, right: 8),
                  child: DivineIcon(
                    icon: DivineIconName.search,
                    color: context.vineColors.onSurfaceMuted,
                  ),
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(_searchInputBorderRadius),
                  borderSide: BorderSide(
                    color: context.vineColors.accentPositive,
                    width: 2,
                  ),
                ),
                disabledBorder: InputBorder.none,
                filled: false,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
              ),
            ),
          ),
        ),

        _TagInputHint(controller: _searchController),

        ValueListenableBuilder(
          valueListenable: _searchController,
          builder: (context, value, _) => PrivateKeySearchWarning(
            query: value.text,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          ),
        ),

        BlocSelector<
          TagsPickerBloc,
          TagsPickerState,
          (Set<String>, Set<String>)
        >(
          selector: (s) => (s.selectedTags, s.stickerTags),
          builder: (context, tags) {
            final (selectedTags, stickerTags) = tags;
            final hasTags = selectedTags.isNotEmpty || stickerTags.isNotEmpty;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeInOut,
                  alignment: Alignment.topCenter,
                  child: hasTags
                      ? ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 128),
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: _SelectedTagsChipRow(
                              stickerTags: stickerTags.toList(),
                              tags:
                                  selectedTags
                                      .where(
                                        (tag) => !stickerTags.contains(tag),
                                      )
                                      .toList()
                                    ..sort(),
                              onRemove: _removeTag,
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
                if (hasTags)
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: context.vineColors.outlineDisabled,
                  ),
              ],
            );
          },
        ),

        BlocSelector<TagsPickerBloc, TagsPickerState, bool>(
          selector: (s) => s.status == TagsPickerStatus.searching,
          builder: (context, isLoading) {
            return AnimatedOpacity(
              opacity: isLoading ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 200),
              child: DivineLinearProgressIndicator(
                backgroundColor: Colors.transparent,
                color: context.vineColors.accentPositive,
                minHeight: 2,
              ),
            );
          },
        ),

        Expanded(
          child: BlocBuilder<TagsPickerBloc, TagsPickerState>(
            builder: (context, state) {
              if (state.query.isEmpty) {
                if (state.allTags.isEmpty) {
                  return const _EmptyState();
                }
                return const SizedBox.shrink();
              }

              final sanitized = state.sanitizedQuery;
              final resultTags = [
                if (state.canAddQuery) sanitized,
                ...state.suggestions.where(
                  (s) => s.toLowerCase() != sanitized.toLowerCase(),
                ),
              ];

              if (resultTags.isEmpty) {
                // At the limit the hint above already says why.
                if (state.isAtTagLimit) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    child: Text(
                      context.l10n.videoMetadataTagsPickerNoResults,
                      style: VineTheme.bodyMediumFont(
                        color: context.vineColors.onSurfaceMuted,
                      ),
                    ),
                  ),
                );
              }

              return SingleChildScrollView(
                controller: widget.scrollController,
                padding: EdgeInsets.only(
                  top: 16,
                  left: 16,
                  right: 16,
                  bottom: MediaQuery.paddingOf(context).bottom + 16,
                ),
                child: Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (final tag in resultTags)
                      _SuggestionChip(
                        key: ValueKey(tag),
                        label: tag,
                        onTap: () => _addSuggestionTag(tag),
                      ),
                  ],
                ),
              );
            },
          ),
        ),

        SizedBox(height: MediaQuery.viewInsetsOf(context).bottom),
      ],
    );
  }
}

/// Keeps the tags field to what a hashtag can contain.
///
/// Every separator [HashtagExtractor.separatorPattern] knows — line breaks,
/// tabs, non-breaking and other Unicode spaces, commas and `#` — becomes a
/// single space, so a pasted list splits into separate tags. Any other
/// character is dropped, and typing past [HashtagExtractor.maxHashtagLength]
/// in the current tag is ignored.
@visibleForTesting
class HashtagInputFormatter extends TextInputFormatter {
  /// Creates the formatter.
  const HashtagInputFormatter();

  static final _disallowed = RegExp('[^a-zA-Z0-9 ]');

  static String _clean(String text) => text
      .replaceAll(HashtagExtractor.separatorPattern, ' ')
      .replaceAll(_disallowed, '');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = _clean(newValue.text);
    final isTyping = newValue.text.length == oldValue.text.length + 1;
    if (isTyping &&
        text.split(' ').last.length > HashtagExtractor.maxHashtagLength) {
      return oldValue;
    }
    if (text == newValue.text) return newValue;

    final selection = newValue.selection;
    final offset = selection.isValid
        ? _clean(newValue.text.substring(0, selection.extentOffset)).length
        : text.length;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}

/// The warning for a tag turned away at the limit: how many of the video's
/// tags to remove, or the limit alone when removing tags in this sheet cannot
/// make room because sticker hashtags fill it.
String _tagLimitWarning(AppLocalizations l10n, int? tagsToRemove) {
  const max = HashtagExtractor.maxHashtagsPerVideo;
  return tagsToRemove == null
      ? l10n.videoMetadataTagsPickerTagLimitReached(max)
      : l10n.videoMetadataTagsPickerTagLimitRemoveCount(max, tagsToRemove);
}

/// Explains the hashtag limits under the field: a character counter for the
/// tag being typed once it gets long, and a helper line when a tag is too
/// long or the video already has the maximum number of tags. When a tag was
/// turned away for that limit, the line turns the warning colour and says
/// how many tags to remove, when removing tags here can make room.
class _TagInputHint extends StatelessWidget {
  const _TagInputHint({required this.controller});

  static const _counterThreshold = 40;

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final (isAtTagLimit, notice, tagsToRemove) = context.select(
      (TagsPickerBloc bloc) => (
        bloc.state.isAtTagLimit,
        bloc.state.notice,
        bloc.state.tagsToRemoveForRoom,
      ),
    );
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final length = value.text.trim().length;
        const max = HashtagExtractor.maxHashtagLength;
        final l10n = context.l10n;
        final limitRejected = notice == TagsPickerNotice.tagLimitReached;
        final helper = limitRejected
            ? _tagLimitWarning(l10n, tagsToRemove)
            : isAtTagLimit
            ? l10n.videoMetadataTagsPickerTagLimitReached(
                HashtagExtractor.maxHashtagsPerVideo,
              )
            : notice == TagsPickerNotice.tagTooLong || length >= max
            ? l10n.videoMetadataTagsPickerTagTooLong(max)
            : null;
        final showCounter = !isAtTagLimit && length >= _counterThreshold;
        if (helper == null && !showCounter) return const SizedBox.shrink();

        final style = VineTheme.bodySmallFont(
          color: context.vineColors.onSurfaceMuted,
        );
        // Not muted, and not the brand green: a tag the creator typed was
        // just dropped.
        final helperStyle = limitRejected
            ? VineTheme.bodySmallFont(color: context.vineColors.accentWarning)
            : style;
        return Padding(
          padding: const EdgeInsets.fromLTRB(32, 0, 32, 8),
          child: Row(
            spacing: 8,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: helper == null
                    ? const SizedBox.shrink()
                    : Semantics(
                        liveRegion: true,
                        child: Text(helper, style: helperStyle),
                      ),
              ),
              if (showCounter)
                Semantics(
                  label: l10n.videoMetadataTagsPickerCharacterCount(
                    length,
                    max,
                  ),
                  child: ExcludeSemantics(
                    child: Text('$length/$max', style: style),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Chip for a search-result hashtag — tap to add it to the selection.
class _SuggestionChip extends StatelessWidget {
  const _SuggestionChip({required this.label, required this.onTap, super.key});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: context.l10n.videoMetadataTagsPickerAddTag(label),
      child: GestureDetector(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: context.vineColors.surfaceContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.only(left: 16, top: 8, bottom: 8),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: .ellipsis,
                    style: VineTheme.titleSmallFont(
                      color: context.vineColors.onSurface,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(
                  left: 8,
                  right: 12,
                  top: 8,
                  bottom: 8,
                ),
                child: DivineIcon(
                  icon: .plus,
                  size: 16,
                  color: context.vineColors.accentPositive,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
      child: Column(
        mainAxisAlignment: .center,
        spacing: 16,
        children: [
          DivineIcon(
            icon: .search,
            size: 40,
            color: context.vineColors.onSurfaceMuted,
          ),
          Text(
            context.l10n.videoMetadataTagsPickerEmptyHint,
            style: VineTheme.bodyMediumFont(
              color: context.vineColors.onSurfaceMuted,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _SelectedTagsChipRow extends StatelessWidget {
  const _SelectedTagsChipRow({
    required this.stickerTags,
    required this.tags,
    required this.onRemove,
  });

  /// The hashtags of the hashtag stickers, which cannot be removed here.
  final List<String> stickerTags;
  final List<String> tags;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          for (final tag in stickerTags)
            _StickerTagChip(key: ValueKey('sticker-$tag'), label: tag),
          for (final tag in tags)
            _TagChip(
              key: ValueKey(tag),
              label: tag,
              onRemove: () => onRemove(tag),
            ),
        ],
      ),
    );
  }
}

/// A hashtag that comes from a hashtag sticker on the video, marked with a
/// sticker in place of the remove button: it goes away with its sticker.
class _StickerTagChip extends StatelessWidget {
  const _StickerTagChip({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.videoMetadataTagsPickerStickerTag(label),
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.vineColors.surfaceContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.only(left: 16, right: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    label,
                    style: VineTheme.titleSmallFont(
                      color: context.vineColors.onSurface,
                    ),
                    maxLines: 1,
                    overflow: .ellipsis,
                  ),
                ),
              ),
              DivineIcon(
                icon: .sticker,
                size: 16,
                color: context.vineColors.onSurfaceMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TagChip extends StatefulWidget {
  const _TagChip({required this.label, required this.onRemove, super.key});

  final String label;
  final VoidCallback onRemove;

  @override
  State<_TagChip> createState() => _TagChipState();
}

class _TagChipState extends State<_TagChip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  bool _isRemoving = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    );
    _fadeAnimation = curved;
    _scaleAnimation = Tween<double>(begin: 0.75, end: 1.0).animate(curved);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleRemove() async {
    if (_isRemoving) return;
    _isRemoving = true;
    await _controller.reverse();
    widget.onRemove();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: context.vineColors.surfaceContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.only(left: 16, top: 8, bottom: 8),
                  child: Text(
                    widget.label,
                    style: VineTheme.titleSmallFont(
                      color: context.vineColors.onSurface,
                    ),
                    maxLines: 1,
                    overflow: .ellipsis,
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: context.l10n.videoMetadataDeleteTagHint(widget.label),
                child: GestureDetector(
                  onTap: _handleRemove,
                  child: Padding(
                    padding: const EdgeInsets.only(
                      left: 8,
                      right: 12,
                      top: 8,
                      bottom: 8,
                    ),
                    child: DivineIcon(
                      icon: .x,
                      size: 16,
                      color: context.vineColors.onSurface,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
