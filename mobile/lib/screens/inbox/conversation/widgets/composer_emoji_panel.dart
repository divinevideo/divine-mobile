// ABOUTME: Emoji panel that stands in for the keyboard under the message
// ABOUTME: composer and types into the composer's own text controller.

import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart' hide Category;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/inbox/conversation/widgets/composer_edit_range.dart';
import 'package:openvine/screens/inbox/conversation/widgets/full_reaction_emoji_picker_sheet.dart';
import 'package:openvine/screens/inbox/dm_display_text.dart';
import 'package:pro_image_editor/emoji_picker.dart'
    show
        BottomActionBarConfig,
        ButtonMode,
        Category,
        CategoryEmoji,
        CategoryViewConfig,
        Config,
        Emoji,
        EmojiPicker,
        EmojiPickerState,
        EmojiPickerUtils,
        EmojiStateManager,
        EmojiViewConfig,
        EmojiViewState,
        ProEmojiPickerView,
        RecentEmoji,
        RecentTabBehavior,
        SkinToneConfig,
        getDefaultEmojiLocale,
        getIconForCategory;
import 'package:pro_image_editor/pro_image_editor.dart' show EmojiEditorStyle;
import 'package:unified_logger/unified_logger.dart';

/// The composer's recently used emoji: those in messages sent, not every
/// emoji tapped while writing.
///
/// The picker would record each tap at once, so an emoji tapped and deleted
/// again would still move to the front. The panel shows this list instead,
/// and [recordSent] adds the picks a sent message still holds. The list is
/// the one the reaction sheet keeps, so both show the same recent emoji.
class ComposerRecentEmoji {
  /// Creates the recent emoji of one composer.
  ComposerRecentEmoji({EmojiPickerUtils? utils})
    : _utils = utils ?? EmojiPickerUtils();

  final EmojiPickerUtils _utils;

  /// The panel's picker, which shows a new list as soon as it is recorded.
  final GlobalKey<EmojiPickerState> pickerKey = GlobalKey();

  Future<void>? _loading;
  List<Emoji> _recent = const [];

  /// Picked since the last send, in the order picked.
  final List<Emoji> _picked = [];

  /// Reads the stored list once; the panel waits for it before it builds.
  Future<void> load() => _loading ??= _read();

  Future<void> _read() async {
    try {
      _recent = _emojiOf(await _utils.getRecentEmojis());
    } on Exception catch (error, stackTrace) {
      // Recent emoji are a convenience: without them the panel still offers
      // every emoji, so a failed read shows none rather than no panel.
      Log.warning(
        'Could not read recent emoji',
        name: 'ComposerRecentEmoji',
        category: LogCategory.ui,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// The picker's emoji with this list as its recent category.
  ///
  /// A tear-off of one instance stays equal across builds, so the picker
  /// does not reload each time the panel rebuilds.
  List<CategoryEmoji> emojiSet(Locale locale) => [
    CategoryEmoji(Category.RECENT, _recent),
    ...getDefaultEmojiLocale(locale),
  ];

  /// The category the panel opens on: the recent emoji, or the smileys while
  /// there are none, since the list leaves an empty category out.
  Category get initialCategory =>
      _recent.isEmpty ? Category.SMILEYS : Category.RECENT;

  /// Notes an emoji picked from the panel; it counts once it is sent.
  void picked(Emoji emoji) => _picked.add(emoji);

  /// Moves the picks that [text] still holds to the front of the list, the
  /// latest first. Picks deleted again before sending are dropped.
  Future<void> recordSent(String text) async {
    final sent = [
      for (final emoji in _picked)
        if (text.contains(emoji.emoji)) emoji,
    ];
    _picked.clear();
    if (sent.isEmpty) return;
    for (final emoji in sent) {
      await _utils.addEmojiToRecentlyUsed(key: pickerKey, emoji: emoji);
    }
    final recent = await _utils.getRecentEmojis();
    _recent = _emojiOf(recent);
    pickerKey.currentState?.updateRecentEmoji(recent, refresh: true);
  }

  static List<Emoji> _emojiOf(List<RecentEmoji> recent) => [
    for (final entry in recent) entry.emoji,
  ];
}

/// Emoji picker shown in place of the keyboard.
///
/// Uses the emoji list `pro_image_editor`'s emoji editor shows: every
/// category in one scrolling list, with tabs that jump to a category and
/// follow the scroll. Its recent emoji are [recentEmoji], which change only
/// once a message is sent.
///
/// The panel edits [controller] itself, by the field's own rules, rather than
/// letting the picker do it: the picker's delete key also removes the
/// character before a selection, and its picks bypass the field's length
/// limit. A pick replaces the selection, or goes in at the cursor, unless the
/// text would then run past [maxLength]. The delete key removes the selection,
/// or else the character before the cursor, as a keyboard's would; held, it
/// removes the word before the cursor.
class ComposerEmojiPanel extends StatelessWidget {
  /// Creates an emoji panel that types into [controller].
  const ComposerEmojiPanel({
    required this.controller,
    required this.maxLength,
    required this.recentEmoji,
    this.bottomPadding = 0,
    this.onChanged,
    super.key,
  });

  /// The composer's controller, which picked emoji are typed into.
  final TextEditingController controller;

  /// The recent emoji shown first, which change only once a message is sent.
  final ComposerRecentEmoji recentEmoji;

  /// The field's own limit, in characters, which a pick must not exceed, or
  /// null when the field has none.
  final int? maxLength;

  /// Room left free at the bottom, such as for the home indicator.
  ///
  /// The panel reaches the screen's edge, as the keyboard does. The caller
  /// passes the system's inset as is: below a scaffold that makes room for
  /// the keyboard, [MediaQuery] shrinks it while the keyboard is up, and the
  /// emoji would shift as the keyboard slid away.
  final double bottomPadding;

  /// Called with the new text after a pick or a delete changes it, as a
  /// [TextField]'s `onChanged` is for typing: writing to [controller] does
  /// not call that one.
  final ValueChanged<String>? onChanged;

  /// Emoji the editor fits across 400 logical pixels, plus one; the panel
  /// sizes its grid the same way.
  static const double _columnsPer400 = 10;

  void _edit(TextEditingValue value) {
    final textChanged = value.text != controller.text;
    controller.value = value;
    if (textChanged) onChanged?.call(value.text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final isApple = switch (defaultTargetPlatform) {
      TargetPlatform.iOS || TargetPlatform.macOS => true,
      _ => false,
    };
    final buttonMode = isApple ? ButtonMode.CUPERTINO : ButtonMode.MATERIAL;
    final i18n = FullReactionEmojiPickerSheet.buildI18n(context.l10n);
    final style = EmojiEditorStyle(
      backgroundColor: colors.surface,
      categoryTitlePadding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      categoryTitleStyle: VineTheme.labelLargeFont(color: colors.secondaryText),
    );
    return ColoredBox(
      color: colors.surface,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomPadding),
        child: FutureBuilder<void>(
          future: recentEmoji.load(),
          builder: (context, snapshot) =>
              snapshot.connectionState != ConnectionState.done
              ? const SizedBox.expand()
              : LayoutBuilder(
                  builder: (context, constraints) => EmojiPicker(
                    key: recentEmoji.pickerKey,
                    onEmojiSelected: (_, emoji) {
                      _edit(
                        _typeAtSelection(
                          controller.value,
                          emoji.emoji,
                          maxLength: maxLength,
                        ),
                      );
                      recentEmoji.picked(emoji);
                    },
                    onBackspacePressed: () =>
                        _edit(_deleteBackward(controller.value)),
                    config: Config(
                      height: constraints.maxHeight,
                      locale: Localizations.localeOf(context),
                      emojiSet: recentEmoji.emojiSet,
                      // The editor's grid: edge to edge, no spacing, 28 recent emoji.
                      emojiViewConfig: EmojiViewConfig(
                        columns: math
                            .max(
                              1,
                              _columnsPer400 / 400 * constraints.maxWidth - 1,
                            )
                            .floor(),
                        emojiSizeMax: 32,
                        backgroundColor: colors.surface,
                        buttonMode: buttonMode,
                      ),
                      categoryViewConfig: CategoryViewConfig(
                        initCategory: recentEmoji.initialCategory,
                        backgroundColor: colors.surface,
                        indicatorColor: colors.accentPositive,
                        iconColor: colors.onSurfaceMuted,
                        iconColorSelected: colors.primaryText,
                        dividerColor: colors.surfaceContainer,
                        // The picker would record every tap; the recent category is
                        // [recentEmoji]'s, which only a send changes.
                        recentTabBehavior: RecentTabBehavior.NONE,
                        customCategoryView:
                            (config, state, tabController, pageController) =>
                                _CategoryBar(
                                  config: config,
                                  state: state,
                                  tabController: tabController,
                                  onDeleteWord: () => _edit(
                                    _deleteWordBackward(controller.value),
                                  ),
                                ),
                      ),
                      // The delete key sits in the category bar, and searching would
                      // need the keyboard this panel replaces.
                      bottomActionBarConfig: const BottomActionBarConfig(
                        enabled: false,
                      ),
                      skinToneConfig: SkinToneConfig(
                        dialogBackgroundColor: colors.surfaceContainer,
                        indicatorColor: colors.onSurfaceMuted,
                      ),
                    ),
                    customWidget: (config, state, showSearchBar) =>
                        ProEmojiPickerView(
                          config: config,
                          state: state,
                          showSearchBar: showSearchBar,
                          scrollController: null,
                          i18nEmojiEditor: i18n,
                          emojiEditorStyle: style,
                        ),
                  ),
                ),
        ),
      ),
    );
  }
}

/// Category tabs, which scroll the list to their category, with the delete
/// key at their end.
class _CategoryBar extends StatelessWidget {
  const _CategoryBar({
    required this.config,
    required this.state,
    required this.tabController,
    required this.onDeleteWord,
  });

  final Config config;
  final EmojiViewState state;
  final TabController tabController;

  /// Removes the word before the cursor, for a held delete key.
  final VoidCallback onDeleteWord;

  @override
  Widget build(BuildContext context) {
    final categoryConfig = config.categoryViewConfig;
    final List<CategoryEmoji> categories = state.categoryEmoji;
    return ColoredBox(
      color: categoryConfig.backgroundColor,
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: categoryConfig.tabBarHeight,
              child: TabBar(
                controller: tabController,
                labelColor: categoryConfig.iconColorSelected,
                unselectedLabelColor: categoryConfig.iconColor,
                indicatorColor: categoryConfig.indicatorColor,
                dividerColor: categoryConfig.dividerColor,
                labelPadding: EdgeInsets.zero,
                // The list's own scroll moves the selected tab; a tap only
                // asks the list to scroll to the category.
                onTap: (index) =>
                    EmojiStateManager.of(context)
                        ?.setActiveCategory(categories[index].category),
                tabs: [
                  for (final category in categories)
                    Tab(
                      icon: Icon(
                        getIconForCategory(
                          categoryConfig.categoryIcons,
                          category.category,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          DivineIconButton(
            icon: DivineIconName.backspace,
            type: DivineIconButtonType.ghostSecondary,
            size: DivineIconButtonSize.small,
            onPressed: state.onBackspacePressed,
            onLongPress: onDeleteWord,
            semanticLabel: context.l10n.commonDelete,
            semanticIdentifier: 'dm_emoji_backspace_button',
          ),
        ],
      ),
    );
  }
}

/// [value] with [text] in place of its selection, or at its cursor, unless
/// the result would run past [maxLength] characters.
///
/// Applies the field's own `maxLength` rule, so a pick at the limit is
/// refused as a typed character would be. A field that never had a cursor
/// takes the text at its end.
TextEditingValue _typeAtSelection(
  TextEditingValue value,
  String text, {
  required int? maxLength,
}) {
  final selection = composerEditRange(value);
  final typed = value.text.replaceRange(selection.start, selection.end, text);
  final offset = selection.start + text.length;
  return LengthLimitingTextInputFormatter(maxLength).formatEditUpdate(
    value,
    TextEditingValue(
      text: typed,
      selection: TextSelection.collapsed(offset: offset),
    ),
  );
}

/// [value] with its selection removed, or, when nothing is selected, the
/// character before its cursor.
TextEditingValue _deleteBackward(TextEditingValue value) {
  final selection = composerEditRange(value);
  if (!selection.isCollapsed) return _withoutRange(value, selection);
  final before = selection.textBefore(value.text);
  if (before.isEmpty) return value;
  final kept = before.characters.skipLast(1).toString();
  return _withoutRange(
    value,
    TextRange(start: kept.length, end: selection.start),
  );
}

/// [value] with its selection removed, or, when nothing is selected, the
/// word before its cursor and any whitespace between the two.
///
/// Any whitespace ends a word. Only the cursor's line is searched for one; at
/// its start, just the line break goes. What follows the cursor decides about
/// the whitespace in front of the word: text keeps it, more whitespace drops
/// the part on this line, and the end of a line drops line breaks too.
TextEditingValue _deleteWordBackward(TextEditingValue value) {
  final selection = composerEditRange(value);
  if (!selection.isCollapsed) return _withoutRange(value, selection);
  final before = selection.textBefore(value.text);
  final after = selection.textAfter(value.text);
  final lineStart = before.lastIndexOf(dmLineBreakRuns) + 1;
  if (lineStart == before.length) return _deleteBackward(value);
  final line = before.substring(lineStart).trimRight();
  var start = lineStart + line.lastIndexOf(_whitespace) + 1;
  if (after.isEmpty || after.startsWith(dmLineBreakRuns)) {
    start = before.substring(0, start).trimRight().length;
  } else if (after.startsWith(_whitespace)) {
    start = lineStart + before.substring(lineStart, start).trimRight().length;
  }
  return _withoutRange(value, TextRange(start: start, end: selection.start));
}

/// Any whitespace character, the separator between words.
final RegExp _whitespace = RegExp(r'\s');

/// [value] without the text in [range], with the cursor where it was.
TextEditingValue _withoutRange(TextEditingValue value, TextRange range) {
  if (range.isCollapsed) return value;
  return TextEditingValue(
    text: value.text.replaceRange(range.start, range.end, ''),
    selection: TextSelection.collapsed(offset: range.start),
  );
}
