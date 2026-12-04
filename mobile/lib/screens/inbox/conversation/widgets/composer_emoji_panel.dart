// ABOUTME: Emoji panel that stands in for the keyboard under the message
// ABOUTME: composer and types into the composer's own text controller.

import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/inbox/conversation/widgets/full_reaction_emoji_picker_sheet.dart';
// The editor's continuous emoji list and the category state its tabs drive;
// the package's main library exports neither.
import 'package:pro_image_editor/features/emoji_editor/services/emoji_state_manager.dart';
import 'package:pro_image_editor/features/emoji_editor/widgets/emoji_picker_view.dart';
import 'package:pro_image_editor/plugins/emoji_picker_flutter/emoji_picker_flutter.dart'
    show
        BottomActionBarConfig,
        ButtonMode,
        CategoryEmoji,
        CategoryViewConfig,
        Config,
        EmojiPicker,
        EmojiViewConfig,
        EmojiViewState,
        SkinToneConfig,
        getIconForCategory;
import 'package:pro_image_editor/pro_image_editor.dart' show EmojiEditorStyle;

/// Emoji picker shown in place of the keyboard.
///
/// Uses the emoji list `pro_image_editor`'s emoji editor shows: every
/// category in one scrolling list, with tabs that jump to a category and
/// follow the scroll. It shares its recently used emoji with the reaction
/// sheet. A pick goes in at the cursor of [controller], replacing any
/// selection, and the delete key removes the character before the cursor,
/// as a keyboard's would.
class ComposerEmojiPanel extends StatelessWidget {
  /// Creates an emoji panel that types into [controller].
  const ComposerEmojiPanel({
    required this.controller,
    this.bottomPadding = 0,
    super.key,
  });

  /// The composer's controller, which picked emoji are typed into.
  final TextEditingController controller;

  /// Room left free at the bottom, such as for the home indicator.
  ///
  /// The panel reaches the screen's edge, as the keyboard does. The caller
  /// passes the system's inset as is: below a scaffold that makes room for
  /// the keyboard, [MediaQuery] shrinks it while the keyboard is up, and the
  /// emoji would shift as the keyboard slid away.
  final double bottomPadding;

  /// Emoji the editor fits across 400 logical pixels, plus one; the panel
  /// sizes its grid the same way.
  static const double _columnsPer400 = 10;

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
      categoryTitleStyle: VineTheme.labelLargeFont(
        color: colors.secondaryText,
      ),
    );
    return ColoredBox(
      color: colors.surface,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomPadding),
        child: LayoutBuilder(
          builder: (context, constraints) => EmojiPicker(
            textEditingController: controller,
            config: Config(
              height: constraints.maxHeight,
              locale: Localizations.localeOf(context),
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
                backgroundColor: colors.surface,
                indicatorColor: colors.accentPositive,
                iconColor: colors.onSurfaceMuted,
                iconColorSelected: colors.primaryText,
                dividerColor: colors.surfaceContainer,
                customCategoryView:
                    (config, state, tabController, pageController) =>
                        _CategoryBar(
                          config: config,
                          state: state,
                          tabController: tabController,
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
            customWidget: (config, state, showSearchBar) => ProEmojiPickerView(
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
  });

  final Config config;
  final EmojiViewState state;
  final TabController tabController;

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
                onTap: (index) => EmojiStateManager.of(
                  context,
                )?.setActiveCategory(categories[index].category),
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
            onLongPress: state.onBackspaceLongPressed,
            semanticLabel: context.l10n.commonDelete,
            semanticIdentifier: 'dm_emoji_backspace_button',
          ),
        ],
      ),
    );
  }
}
