// ABOUTME: Bottom bar of the video editor's filter editor: a category picker
// ABOUTME: of preview tiles, each showing its filter on the first clip, led by
// ABOUTME: the creator's favourites, or the picked filter's settings.

import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/filter_editor/video_editor_filter_bloc.dart';
import 'package:openvine/blocs/video_editor/filter_favorites/filter_favorites_cubit.dart';
import 'package:openvine/blocs/video_editor/picker_search/video_editor_picker_search_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/editor_filter_category.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/utils/local_search.dart';
import 'package:openvine/widgets/video_editor/favorite_feedback.dart';
import 'package:openvine/widgets/video_editor/filter_editor/video_editor_filter_settings_panel.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:openvine/widgets/video_editor/video_editor_category_picker.dart';
import 'package:openvine/widgets/video_editor/video_editor_settings_transition.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

/// Bottom bar of the filter editor: a [VideoEditorCategoryPicker] of the
/// colour filters, one section per [EditorFilterCategory]. Opened on a filter
/// of the timeline, the grid starts at that filter's section. While the
/// picked filter's settings are open (see
/// [VideoEditorFilterState.showsSettings]), the
/// [VideoEditorFilterSettingsPanel] takes the picker's place.
///
/// The categories are led by the creator's favourites, from the
/// [FilterFavoritesCubit], under a Favorites tab, shown once there is one.
/// Pressing and holding a tile stars its filter, or unstars it; see
/// [FavoritePickerTile].
///
/// The filters can be searched by name, or by their category's name; see
/// [VideoEditorCategoryPickerSearch].
///
/// Each tile shows its filter on the first clip's thumbnail, over the tune
/// adjustments and blur already applied.
class VideoEditorFilterBottomBar extends ConsumerWidget {
  const VideoEditorFilterBottomBar({super.key});

  /// The height the editor reserves for the bar above the system navigation
  /// bar.
  static double heightOf(BuildContext context) =>
      VideoEditorCategoryPicker.heightOf(context);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final thumbnailPath = ref.watch(
      clipManagerProvider.select((s) => s.firstClipOrNull?.thumbnailPath),
    );
    final selectedName = context.select(
      (VideoEditorFilterBloc b) => b.state.selectedFilter?.name,
    );
    final showsSettings = context.select(
      (VideoEditorFilterBloc b) => b.state.showsSettings,
    );
    final favorites = context.select(
      (FilterFavoritesCubit c) => c.state.favorites,
    );
    // Above the transition, so a search outlasts a pick's settings.
    return BlocProvider(
      create: (_) => VideoEditorPickerSearchCubit<FilterModel>(),
      child: VideoEditorSettingsTransition(
        showsSettings: showsSettings,
        settings: const VideoEditorFilterSettingsPanel(),
        picker: VideoEditorCategoryPicker<Object, FilterModel>(
          sections: {
            if (favorites.isNotEmpty) _ShortcutSection.favorites: favorites,
            ..._sections,
          },
          categoryLabel: _sectionLabel,
          initialCategory: selectedName == null
              ? null
              : editorFilterCategoryOf(selectedName),
          isSelected: (filter) => filter.name == selectedName,
          tileBuilder: (context, filter, isSelected) => _FilterItem(
            filter: filter,
            isSelected: isSelected,
            thumbnailPath: thumbnailPath,
          ),
          search: VideoEditorCategoryPickerSearch(
            entries: _searchEntries(context),
            hintText: context.l10n.videoEditorFilterSearchHint,
            noResultsText: context.l10n.videoEditorFilterSearchNoResults,
          ),
        ),
      ),
    );
  }
}

class _FilterItem extends StatelessWidget {
  const _FilterItem({
    required this.filter,
    required this.isSelected,
    required this.thumbnailPath,
  });

  final FilterModel filter;
  final bool isSelected;
  final String? thumbnailPath;

  @override
  Widget build(BuildContext context) {
    final path = thumbnailPath;
    final stateManager = VideoEditorScope.of(context).editor?.stateManager;
    final isFavorite = context.select(
      (FilterFavoritesCubit c) => c.state.isFavorite(filter.name),
    );
    return FavoritePickerTile(
      label: filter.name,
      isSelected: isSelected,
      isFavorite: isFavorite,
      // The filter editor previews the pick through the overlay controls,
      // which follow the bloc.
      onTap: () => context.read<VideoEditorFilterBloc>().add(
        VideoEditorFilterSelected(filter),
      ),
      toggle: () =>
          context.read<FilterFavoritesCubit>().toggleFavorite(filter.name),
      preview: path == null || path.isEmpty
          ? const SizedBox.expand()
          : FilteredWidget(
              // Also the size the thumbnail is decoded at.
              width: VideoEditorCategoryPickerTile.previewSize,
              height: VideoEditorCategoryPickerTile.previewSize,
              enableCachedSize: true,
              // A preview needs none of the editor's configurations.
              configs: const ProImageEditorConfigs(),
              filters: filter.filters,
              tuneAdjustments: stateManager?.activeTuneAdjustments ?? [],
              blurFactor: stateManager?.activeBlur ?? 0,
              fit: .cover,
              image: EditorImage(file: File(path)),
            ),
    );
  }
}

/// Every filter, findable by its name and its category's.
List<LocalSearchEntry<FilterModel>> _searchEntries(BuildContext context) => [
  for (final MapEntry(key: category, value: filters) in _sections.entries)
    for (final filter in filters)
      LocalSearchEntry(
        item: filter,
        name: filter.name,
        keywords: [_categoryLabel(context, category)],
      ),
];

/// The sections of the filter picker before its categories.
enum _ShortcutSection {
  /// The creator's favourite filters, in the order they were added. Shown,
  /// with a tab of its own, once there is one.
  favorites,
}

/// The filters of each category, in picker order.
final Map<EditorFilterCategory, List<FilterModel>> _sections = {
  for (final category in EditorFilterCategory.values)
    category: category.filters,
};

/// The localized name of [section]: a [_ShortcutSection] or an
/// [EditorFilterCategory].
String _sectionLabel(BuildContext context, Object section) => switch (section) {
  _ShortcutSection.favorites => context.l10n.videoEditorEffectCategoryFavorites,
  final EditorFilterCategory category => _categoryLabel(context, category),
  _ => throw ArgumentError.value(section, 'section', 'Not a picker section'),
};

/// The localized name of [category].
String _categoryLabel(
  BuildContext context,
  EditorFilterCategory category,
) => switch (category) {
  EditorFilterCategory.natural => context.l10n.videoEditorFilterCategoryNatural,
  EditorFilterCategory.vibrant => context.l10n.videoEditorFilterCategoryVibrant,
  EditorFilterCategory.warm => context.l10n.videoEditorFilterCategoryWarm,
  EditorFilterCategory.cool => context.l10n.videoEditorFilterCategoryCool,
  EditorFilterCategory.vintage => context.l10n.videoEditorFilterCategoryVintage,
  EditorFilterCategory.blackAndWhite =>
    context.l10n.videoEditorFilterCategoryBlackAndWhite,
  EditorFilterCategory.tints => context.l10n.videoEditorFilterCategoryTints,
};
