// ABOUTME: Bottom bar of the video effects editor: a category picker of
// ABOUTME: preview tiles, each showing its effect on the first clip, led by
// ABOUTME: the creator's recent and favourite effects.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:divine_ui/divine_ui.dart';
import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/effect_catalog/effect_catalog_cubit.dart';
import 'package:openvine/blocs/video_editor/effect_shortcuts/effect_shortcuts_cubit.dart';
import 'package:openvine/blocs/video_editor/effects_editor/video_editor_effects_cubit.dart';
import 'package:openvine/blocs/video_editor/picker_search/video_editor_picker_search_cubit.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/date_stamp.dart';
import 'package:openvine/models/video_editor/drops_effect_settings.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/effect_setting.dart';
import 'package:openvine/models/video_editor/effect_settings_catalog.dart';
import 'package:openvine/models/video_editor/effect_style.dart';
import 'package:openvine/models/video_editor/handheld_sway.dart';
import 'package:openvine/models/video_editor/heartbeat_pulse.dart';
import 'package:openvine/models/video_editor/remote_look.dart';
import 'package:openvine/models/video_editor/slow_zoom.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/emoji_atlas.dart';
import 'package:openvine/utils/local_search.dart';
import 'package:openvine/widgets/video_editor/effects_editor/video_editor_effect_settings_panel.dart';
import 'package:openvine/widgets/video_editor/favorite_feedback.dart';
import 'package:openvine/widgets/video_editor/video_editor_category_picker.dart';
import 'package:openvine/widgets/video_editor/video_editor_settings_transition.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show VideoEffect, VideoEffectParams, VideoEffectPreview, VideoEffectType;
import 'package:unified_logger/unified_logger.dart';

/// Bottom bar of the effects editor: a [VideoEditorCategoryPicker] of the
/// effects, one section per [EditorEffectCategory]. Opened on an effect of
/// the timeline, the grid starts at that effect's section. While the picked
/// effect's settings are open (see [VideoEditorEffectsState.showsSettings]),
/// the [VideoEditorEffectSettingsPanel] takes the picker's place.
///
/// The categories are led by the creator's own effects, from the
/// [EffectShortcutsCubit]: one row of the effects they used last, and their
/// favourites under a Favorites tab, shown once there is one. Pressing and
/// holding a tile stars its effect, or unstars it; see [FavoritePickerTile].
///
/// The looks of the effect catalog follow the ones in the app, in the order it
/// lists them, and so do its shader effects, each in its category, once this
/// device was found able to draw them. The recent and favourite effects leave
/// out what the catalog no longer offers.
///
/// The effects can be searched by name, or by their category's name; see
/// [VideoEditorCategoryPickerSearch].
///
/// Each tile shows its effect on the first clip's thumbnail, at full strength
/// and at the start of the effect, where the glitch always bursts. An intro or
/// outro tile plays it over and over instead, so an intro and the outro of the
/// same look can be told apart; see [IntroOutroTile]. The stutter tile pans in
/// steps, as a still has no frames to hold; see [StutterTile]. The handheld
/// sway tile sways, as a still one would not show it; see [HandheldSwayTile].
/// The slow zoom tile zooms in, for the same reason; see [SlowZoomTile].
class VideoEditorEffectsBottomBar extends ConsumerWidget {
  const VideoEditorEffectsBottomBar({super.key});

  /// The height the editor reserves for the bar above the system navigation
  /// bar.
  static double heightOf(BuildContext context) =>
      VideoEditorCategoryPicker.heightOf(context);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final thumbnailPath = ref.watch(
      clipManagerProvider.select((s) => s.firstClipOrNull?.thumbnailPath),
    );
    final selectedType = context.select(
      (VideoEditorEffectsCubit c) => c.state.selectedType,
    );
    final showsSettings = context.select(
      (VideoEditorEffectsCubit c) => c.state.showsSettings,
    );
    final shortcuts = context.select((EffectShortcutsCubit c) => c.state);
    final appliedTypes = context.select(
      (VideoEditorEffectsCubit c) => c.state.appliedTypes,
    );
    // Not the shader effects themselves: a new version of one equals the old.
    context.select(
      (EffectCatalogCubit c) => (c.state.catalog, c.state.shaderPaths),
    );
    final sections = _sectionsOf(context.read<EffectCatalogCubit>().state);
    final recent = _offered(shortcuts.recent, sections);
    final favorites = _offered(shortcuts.favorites, sections);
    // Above the transition, so a search outlasts a pick's settings.
    return BlocProvider(
      create: (_) => VideoEditorPickerSearchCubit<EditorEffectType>(),
      child: VideoEditorSettingsTransition(
        showsSettings: showsSettings,
        settings: const VideoEditorEffectSettingsPanel(),
        picker: VideoEditorCategoryPicker<Object, EditorEffectType>(
          sections: {
            if (appliedTypes.isNotEmpty)
              EffectShortcutSection.onVideo: appliedTypes,
            if (recent.isNotEmpty) EffectShortcutSection.recent: recent,
            if (favorites.isNotEmpty)
              EffectShortcutSection.favorites: favorites,
            ...sections,
          },
          sectionsWithoutTab: const {
            EffectShortcutSection.onVideo,
            EffectShortcutSection.recent,
          },
          singleRowSections: const {EffectShortcutSection.recent},
          categoryLabel: _sectionLabel,
          initialCategory: selectedType?.category,
          isSelected: (type) => type == selectedType,
          tileBuilder: (context, type, isSelected) => _EffectItem(
            type: type,
            isSelected: isSelected,
            thumbnailPath: thumbnailPath,
          ),
          sectionTileBuilders: {
            EffectShortcutSection.onVideo: (context, type) =>
                _AppliedEffectItem(type: type, thumbnailPath: thumbnailPath),
          },
          search: VideoEditorCategoryPickerSearch(
            entries: _searchEntries(context, sections),
            hintText: context.l10n.videoEditorEffectSearchHint,
            noResultsText: context.l10n.videoEditorEffectSearchNoResults,
          ),
        ),
      ),
    );
  }
}

/// Every effect of the categories, findable by its name and its category's.
List<LocalSearchEntry<EditorEffectType>> _searchEntries(
  BuildContext context,
  Map<EditorEffectCategory, List<EditorEffectType>> sections,
) => [
  for (final MapEntry(key: category, value: types) in sections.entries)
    for (final type in types)
      LocalSearchEntry(
        item: type,
        name: videoEffectLabel(context, type),
        keywords: [_categoryLabel(context, category)],
      ),
];

/// The sections of the effects picker before its categories.
enum EffectShortcutSection {
  /// The effects on the video, which a tap switches off and on again. Shown,
  /// like [recent] without a tab of its own, while there is one and the editor
  /// adds a new effect.
  onVideo,

  /// One row of the effects used last, the latest first. Shown once there is
  /// one, under the tab of the section after it: the [favorites], or the
  /// first category while there are none.
  recent,

  /// The creator's favourite effects, in the order they were added. Shown,
  /// with a tab of its own, once there is one.
  favorites,
}

/// The effects of each category, in picker order, with the looks and shader
/// effects [catalog] offers behind the ones in the app.
Map<EditorEffectCategory, List<EditorEffectType>> _sectionsOf(
  EffectCatalogState catalog,
) {
  final shaders = catalog.offeredShaders;
  return {
    for (final category in EditorEffectCategory.values)
      category: [
        ...category.types,
        if (category == EditorEffectCategory.looks)
          for (final look
              in catalog.catalog?.listedLooks ?? const <CatalogLook>[])
            EditorEffectType.custom(look.id),
        for (final shader in shaders)
          if (shader.category == category) shader,
      ],
  };
}

/// The effects among [types] that [sections] offer: all but the looks and
/// shader effects the catalog no longer does. A shader effect comes in the
/// version it offers, which its name alone does not tell.
List<EditorEffectType> _offered(
  List<EditorEffectType> types,
  Map<EditorEffectCategory, List<EditorEffectType>> sections,
) => [
  for (final type in types)
    if (!type.isRemoteLook && !type.isRemoteShader)
      type
    else
      ?sections.values
          .expand((offered) => offered)
          .where((offered) => offered == type)
          .firstOrNull,
];

class _EffectItem extends StatelessWidget {
  const _EffectItem({
    required this.type,
    required this.isSelected,
    required this.thumbnailPath,
  });

  final EditorEffectType type;
  final bool isSelected;
  final String? thumbnailPath;

  @override
  Widget build(BuildContext context) {
    final isFavorite = context.select(
      (EffectShortcutsCubit cubit) => cubit.state.isFavorite(type),
    );
    final look = type.isRemoteLook
        ? context.select(
            (EffectCatalogCubit cubit) =>
                cubit.state.catalog?.lookById(type.customId),
          )
        : null;
    return FavoritePickerTile(
      label: videoEffectLabel(context, type),
      isSelected: isSelected,
      isFavorite: isFavorite,
      onTap: () => _pick(context, look),
      toggle: () => context.read<EffectShortcutsCubit>().toggleFavorite(type),
      preview: _EffectTilePreview(
        type: type,
        thumbnailPath: thumbnailPath,
        lookTable: look?.tableHash,
      ),
    );
  }

  /// Picks the effect, and tries again to load the color table of [look] if
  /// that failed before.
  void _pick(BuildContext context, CatalogLook? look) {
    context.read<VideoEditorEffectsCubit>().selectType(
      type,
      remoteLook: look == null ? null : RemoteLook.of(look),
    );
    if (look == null) return;
    runDetached(
      context.read<EffectCatalogCubit>().keepTable(look.tableHash),
      'load the color table of the picked look',
      logName: 'VideoEditorEffectsBottomBar',
      category: LogCategory.video,
    );
  }
}

/// An effect on the video: checked while it is on, dimmed once it is switched
/// off.
class _AppliedEffectItem extends StatelessWidget {
  const _AppliedEffectItem({required this.type, required this.thumbnailPath});

  final EditorEffectType type;
  final String? thumbnailPath;

  @override
  Widget build(BuildContext context) {
    final isOn = context.select(
      (VideoEditorEffectsCubit cubit) =>
          !cubit.state.switchedOff.contains(type),
    );
    final lookTable = type.isRemoteLook
        ? context.select(
            (VideoEditorEffectsCubit cubit) => cubit.state.applied
                .where((effect) => effect.type == type)
                .firstOrNull
                ?.remoteLook
                ?.tableHash,
          )
        : null;
    return Stack(
      fit: .expand,
      children: [
        VideoEditorCategoryPickerTile(
          label: videoEffectLabel(context, type),
          isSelected: isOn,
          onTap: () =>
              context.read<VideoEditorEffectsCubit>().toggleApplied(type),
          preview: AnimatedOpacity(
            opacity: isOn ? 1 : 0.35,
            duration: const Duration(milliseconds: 150).autoReduceMotion(
              context,
            ),
            child: _EffectTilePreview(
              type: type,
              thumbnailPath: thumbnailPath,
              lookTable: lookTable,
            ),
          ),
        ),
        if (isOn) const _CheckBadge(),
      ],
    );
  }
}

/// The check on the preview of an effect that is on, where the favourites have
/// their star.
class _CheckBadge extends StatelessWidget {
  const _CheckBadge();

  @override
  Widget build(BuildContext context) {
    // The tile tells screen readers that it is selected.
    return const IgnorePointer(
      child: ExcludeSemantics(
        child: Align(
          alignment: .topCenter,
          child: SizedBox.square(
            dimension: VideoEditorCategoryPickerTile.previewSize,
            child: Align(
              alignment: AlignmentDirectional.topEnd,
              child: Padding(
                padding: .all(5),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: VineTheme.vineGreen,
                    shape: BoxShape.circle,
                  ),
                  child: Padding(
                    padding: .all(2),
                    child: DivineIcon(
                      icon: .check,
                      size: 12,
                      color: VineTheme.onPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The frame of the video at [thumbnailPath] with the effect [type] on it.
class _EffectTilePreview extends StatelessWidget {
  const _EffectTilePreview({
    required this.type,
    required this.thumbnailPath,
    this.lookTable,
  });

  /// A playhead that never moves, so each tile shows a still.
  static final ValueListenable<Duration> _still = ValueNotifier(Duration.zero);

  final EditorEffectType type;
  final String? thumbnailPath;

  /// The hash of the color table of a look that is not in the app.
  final String? lookTable;

  @override
  Widget build(BuildContext context) {
    final path = thumbnailPath;
    // The camcorder's tile stamps the date a new one starts with, the
    // security cam's the date and time, and the emoji rain's rains the emoji
    // a new one starts with, once it is drawn.
    final dateStamp = context.select(
      (VideoEditorEffectsCubit cubit) => cubit.state.dateStamp,
    );
    final emojiPicture = context.select(
      (VideoEditorEffectsCubit cubit) =>
          cubit.state.emojiImages[EffectEmojiSetting.defaultEmoji],
    );
    return path == null || path.isEmpty
        ? const SizedBox.expand()
        : type.isRemoteLook
        ? _RemoteLookFiltered(
            lookId: type.customId,
            tableHash: lookTable,
            child: _Thumbnail(path: path),
          )
        : type.isRemoteShader
        ? _RemoteShaderThumbnail(type: type, path: path)
        : type == EditorEffectType.echo
        ? _EchoThumbnail(path: path)
        : type == EditorEffectType.stutter
        ? StutterTile(path: path)
        : type == EditorEffectType.handheldSway
        ? HandheldSwayTile(path: path)
        : type == EditorEffectType.slowZoom
        ? SlowZoomTile(path: path)
        : type == EditorEffectType.rainbowCycle
        ? RainbowCycleTile(path: path)
        : type.isIntroOutro
        ? IntroOutroTile(path: path, type: type)
        : type == EditorEffectType.emojiRain && emojiPicture == null
        ? _Thumbnail(path: path)
        : switch (shaderTileOf(type, dateStamp: dateStamp)) {
            final tile? => _ShaderThumbnail(
              path: path,
              tile: tile,
              texture: shaderTileTextureOf(type),
              picture: type == EditorEffectType.emojiRain ? emojiPicture : null,
            ),
            null => VideoEffectPreview(
              effects: [
                if (type.builtIn case final builtIn?)
                  VideoEffect(type: builtIn),
              ],
              position: _still,
              child: _Thumbnail(path: path),
            ),
          };
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    return Image.file(
      File(path),
      width: double.infinity,
      height: double.infinity,
      fit: .cover,
      excludeFromSemantics: true,
    );
  }
}

/// The echo tile: a still has no motion to trail, so the thumbnail is shown
/// with fading copies of itself shifted to the left instead.
class _EchoThumbnail extends StatelessWidget {
  const _EchoThumbnail({required this.path});

  final String path;

  /// Shift, as a share of the thumbnail's width inside the tile's border,
  /// and opacity of each copy, oldest first.
  static const List<(double, double)> _copies = [
    (-12 / 48, 0.22),
    (-8 / 48, 0.35),
    (-4 / 48, 0.5),
  ];

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: .expand,
      children: [
        _Thumbnail(path: path),
        for (final (dx, opacity) in _copies)
          FractionalTranslation(
            translation: Offset(dx, 0),
            child: Opacity(
              opacity: opacity,
              child: _Thumbnail(path: path),
            ),
          ),
      ],
    );
  }
}

/// The stutter tile: a still has no frames to hold, so the thumbnail pans
/// back and forth in steps instead, as a moving picture plays under the
/// stutter, a few frames a second.
///
/// With reduced motion it stands still.
@visibleForTesting
class StutterTile extends StatefulWidget {
  const StutterTile({required this.path, super.key});

  /// How long one round of the pan takes.
  static const loop = Duration(milliseconds: 2400);

  final String path;

  @override
  State<StutterTile> createState() => _StutterTileState();
}

class _StutterTileState extends State<StutterTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: StutterTile.loop,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      return;
    }
    if (!_controller.isAnimating) _controller.repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final thumbnail = Transform.scale(
      scale: _stutterTileZoom,
      child: _Thumbnail(path: widget.path),
    );
    if (MediaQuery.disableAnimationsOf(context)) return thumbnail;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => FractionalTranslation(
        translation: Offset(stutterTileShift(_controller.value), 0),
        child: child,
      ),
      child: thumbnail,
    );
  }
}

/// How much the stutter tile zooms into the thumbnail, so its pan never shows
/// an edge.
const _stutterTileZoom = 1.2;

/// How many steps one round of the stutter tile's pan takes: 7.5 a second,
/// in the middle of what the stutter plays at.
const _stutterTileSteps = 18;

/// Where the stutter tile's thumbnail stands, as a share of its width,
/// [loopValue] of the way through its round: a sway from side to side, held
/// at each of [_stutterTileSteps] steps.
@visibleForTesting
double stutterTileShift(double loopValue) {
  final step = (loopValue * _stutterTileSteps).floor() / _stutterTileSteps;
  return 0.08 * math.sin(2 * math.pi * step);
}

/// The handheld sway tile: the thumbnail sways as the effect sways the picture,
/// twice as far, so a tile that small shows it; see
/// [handheldSwayTileOf].
///
/// With reduced motion it stands still, moved and rolled as at
/// [handheldSwayTileStill] of the way through its loop.
@visibleForTesting
class HandheldSwayTile extends StatefulWidget {
  const HandheldSwayTile({required this.path, super.key});

  /// How long one loop of the sway takes.
  static const loop = Duration(milliseconds: 3200);

  final String path;

  @override
  State<HandheldSwayTile> createState() => _HandheldSwayTileState();
}

class _HandheldSwayTileState extends State<HandheldSwayTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: HandheldSwayTile.loop,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      return;
    }
    if (!_controller.isAnimating) _controller.repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return _ShaderThumbnail(
        path: widget.path,
        tile: handheldSwayTileOf(handheldSwayTileStill),
      );
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => _ShaderThumbnail(
        path: widget.path,
        tile: handheldSwayTileOf(_controller.value),
      ),
    );
  }
}

/// How far through its loop the handheld sway tile stands with reduced
/// motion, and in the picker's still: where it rolls about as far as it goes.
const handheldSwayTileStill = 0.75;

/// How many times as far as the effect the handheld sway tile sways.
const _handheldSwayTileReach = 2.0;

/// The sway the handheld sway tile sways with: the effect's at its default
/// settings, over the tile's loop.
final _handheldSwayTileSway = HandheldSway(
  loopSeconds: HandheldSwayTile.loop.inMicroseconds / 1e6,
);

/// The handheld sway tile [loopValue] of the way through its loop: the
/// thumbnail through the effect's own shader, moved, rolled and zoomed
/// [_handheldSwayTileReach] times as far as the effect would.
@visibleForTesting
ShaderTile handheldSwayTileOf(double loopValue) {
  final sway = _handheldSwayTileSway;
  final at = sway.at(loopValue * sway.loopSeconds);
  final bound = sway.bound;
  return (
    asset: 'shaders/handheld_sway.frag',
    values: [
      for (final value in [at.x, at.y, at.roll, bound.x, bound.y, bound.roll])
        value * _handheldSwayTileReach,
    ],
  );
}

/// The slow zoom tile: the thumbnail zooms in as the effect zooms the
/// picture at full strength and its default settings, once each [loop],
/// easing in and out; see [slowZoomTileOf].
///
/// With reduced motion it stands still, zoomed in as far as the move goes,
/// as at [slowZoomTileStill].
@visibleForTesting
class SlowZoomTile extends StatefulWidget {
  const SlowZoomTile({required this.path, super.key});

  /// How long one zoom of the tile takes.
  static const loop = Duration(milliseconds: 3000);

  final String path;

  @override
  State<SlowZoomTile> createState() => _SlowZoomTileState();
}

class _SlowZoomTileState extends State<SlowZoomTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: SlowZoomTile.loop,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      return;
    }
    if (!_controller.isAnimating) _controller.repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return _ShaderThumbnail(
        path: widget.path,
        tile: slowZoomTileOf(slowZoomTileStill),
      );
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => _ShaderThumbnail(
        path: widget.path,
        tile: slowZoomTileOf(_controller.value),
      ),
    );
  }
}

/// How far through its move the slow zoom tile stands with reduced motion,
/// and in the picker's still: at its end, zoomed in as far as it goes.
const slowZoomTileStill = 1.0;

/// The slow zoom tile [progress] of the way through its move: the thumbnail
/// through the effect's own shader, zoomed as the effect zooms at full
/// strength and its default settings, in towards the middle.
@visibleForTesting
ShaderTile slowZoomTileOf(double progress) {
  final at = const SlowZoom().at(progress);
  return (asset: 'shaders/slow_zoom.frag', values: [at.zoom, at.x, at.y]);
}

/// The rainbow cycle tile: the thumbnail's hues turn round the colour wheel,
/// once per [loop], through the effect's own shader; see
/// [rainbowCycleTileOf]. It turns faster than the effect does by default, so
/// the picker shows a whole turn in a few seconds, and still slower than the
/// effect's flash-safe top speed.
///
/// With reduced motion it stands still, turned [rainbowCycleTileStill] of the
/// way round.
@visibleForTesting
class RainbowCycleTile extends StatefulWidget {
  const RainbowCycleTile({required this.path, super.key});

  /// How long one turn of the tile takes.
  static const loop = Duration(seconds: 3);

  final String path;

  @override
  State<RainbowCycleTile> createState() => _RainbowCycleTileState();
}

class _RainbowCycleTileState extends State<RainbowCycleTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: RainbowCycleTile.loop,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      return;
    }
    if (!_controller.isAnimating) _controller.repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return _ShaderThumbnail(
        path: widget.path,
        tile: rainbowCycleTileOf(rainbowCycleTileStill),
      );
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => _ShaderThumbnail(
        path: widget.path,
        tile: rainbowCycleTileOf(_controller.value),
      ),
    );
  }
}

/// How far round the colour wheel the rainbow cycle tile stands with reduced
/// motion, and in the picker's still: a third of a turn, where reds lean
/// green and greens blue.
const double rainbowCycleTileStill = 1 / 3;

/// The rainbow cycle tile [turn] of the way round the colour wheel, at full
/// intensity, through the effect's own shader.
@visibleForTesting
ShaderTile rainbowCycleTileOf(double turn) => (
  asset: 'shaders/rainbow_cycle.frag',
  values: [1.0, 2 * math.pi * turn],
);

/// How the tile of an effect Divine draws itself shows it: the thumbnail
/// through [asset], the same shader the native effect runs, with [values] for
/// the uniforms after the texture size.
typedef ShaderTile = ({String asset, List<double> values});

/// Seconds after a beat at which the speed lines' tile shows them: every line
/// has rushed all the way in and barely started to fade.
const _speedLinesTileSeconds = 0.185;

/// Seconds into the particles at which their tiles show them.
const _particlesTileSeconds = 3.0;

/// Seconds into the shooting stars at which their tile shows them, when two
/// meteors are streaking across, one just past halfway.
const _shootingStarsTileSeconds = 3.5;

/// Seconds into the prism at which its tile shows it, when the rainbow lies
/// well inside the corner.
const _prismTileSeconds = 6.0;

/// The shader the shockwave and subwoofer tiles draw with, the one the native
/// `BassHitVideoEffect` runs; its last value is the style.
const _bassHitShader = 'shaders/bass_hit.frag';

/// The uniforms of the tile of the effect that hits, [type], [seconds] into
/// its animation: full strength, the [style] its shader branches on, its
/// default look (see [effectSettingsOf]), and for a blast its own colour,
/// red, green and blue from 0 to 1, last. A setting [type] does not have
/// takes the shader's own value, 1, or the middle of the frame.
@visibleForTesting
List<double> hitTileValues(
  EditorEffectType type, {
  required double seconds,
  required double style,
}) {
  double look(String key, {double fallback = 1}) =>
      effectSettingDefaultOf<double>(type, key, fallback: fallback);
  final color = effectSettingOf(type, EffectSettingKeys.color)?.defaultParam;
  return [
    1,
    seconds,
    style,
    look(EffectSettingKeys.reach),
    look(EffectSettingKeys.centerX, fallback: 0.5),
    look(EffectSettingKeys.centerY, fallback: 0.5),
    look(EffectSettingKeys.shake),
    look(EffectSettingKeys.punch),
    if (color is int)
      for (final shift in const [16, 8, 0]) ((color >> shift) & 0xFF) / 255
    else
      look(EffectSettingKeys.fringe),
  ];
}

/// The defaults of [type]'s settings under [keys], in that order, as its tile
/// shader reads them, so the tile shows the look a new effect starts with: a
/// colour as its red, green and blue from 0 to 1, anything else as a number.
List<double> _settingDefaults(EditorEffectType type, List<String> keys) => [
  for (final key in keys)
    ...switch (effectSettingOf(type, key)!) {
      EffectColorSetting(:final defaultColor) => _rgbOf(defaultColor),
      final setting => [(setting.defaultParam as num).toDouble()],
    },
];

/// The red, green and blue of the ARGB colour [argb], from 0 to 1.
List<double> _rgbOf(int argb) => [
  for (final shift in const [16, 8, 0]) ((argb >> shift) & 0xFF) / 255,
];

/// The colour splash's picked colour [argb] as its shader's `uKey`, as the
/// native `ColorSplashVideoEffect` hands it over: the direction of its hue on
/// the colour wheel (red along x, yellow at 60°, green at 120°), and how much
/// of it has a hue, none for a grey, which keeps no colour anywhere.
@visibleForTesting
List<double> colorSplashKeyOf(int argb) {
  final [red, green, blue] = _rgbOf(argb);
  final x = red - 0.5 * (green + blue);
  final y = 0.8660254 * (green - blue);
  final distance = math.sqrt(x * x + y * y);
  if (distance <= 0) return const [1, 0, 0];
  final share = ((distance - 0.04) / 0.08).clamp(0.0, 1.0);
  return [x / distance, y / distance, share * share * (3 - 2 * share)];
}

/// The defaults of the particles' size, speed and wind, as their tile shader
/// reads them after the style, no fade, so every particle shows in full, and
/// the fireworks' [bursts], none for the other particles.
List<double> _particleDefaults(
  EditorEffectType type, {
  List<double> bursts = _noBursts,
}) => [
  ..._settingDefaults(type, const [
    EffectSettingKeys.size,
    EffectSettingKeys.speed,
    EffectSettingKeys.wind,
  ]),
  1.0,
  ...bursts,
];

/// No fireworks: each of the particles shader's twelve bursts, as its age and
/// seed, a thousand seconds before its rocket even rises.
const _noBursts = <double>[
  -1000, 0, -1000, 0, -1000, 0, -1000, 0, //
  -1000, 0, -1000, 0, -1000, 0, -1000, 0, //
  -1000, 0, -1000, 0, -1000, 0, -1000, 0,
];

/// The fireworks' tile: a burst just opening, one whose sparks start to fall,
/// and a rocket on its way up, each as its age and seed, as the native
/// `FireworksShow` hands them over.
const _fireworksTileBursts = <double>[
  0.35, 2, 0.9, 1, -0.3, 3, -1000, 0, //
  -1000, 0, -1000, 0, -1000, 0, -1000, 0, //
  -1000, 0, -1000, 0, -1000, 0, -1000, 0,
];

/// The cosine and sine of [degrees].
List<double> _turnOf(double degrees) {
  final radians = degrees * math.pi / 180;
  return [math.cos(radians), math.sin(radians)];
}

/// The default of [type]'s setting under [key], in degrees.
double _degreesOf(EditorEffectType type, String key) =>
    effectSettingDefaultOf<double>(type, key, fallback: 0);

const List<String> _center = [
  EffectSettingKeys.centerX,
  EffectSettingKeys.centerY,
];

const List<String> _centerAndSize = [..._center, EffectSettingKeys.size];

/// The direction the window light's slats run across, when they lean
/// [degrees] from level: one slat every 12% of the shorter side along it.
List<double> _windowSlantOf(double degrees) {
  const length = 1.0965856;
  final radians = degrees * math.pi / 180;
  return [length * math.sin(radians), length * math.cos(radians)];
}

/// Seconds after the hit at which the shockwave tile shows it, when the ring
/// is halfway out.
const _shockwaveTileSeconds = 0.12;

/// The uniforms of the heartbeat's tile, [type]: full strength, the picture
/// pumped in and the vignette swollen as [HeartbeatPulse.tileSeconds] into a
/// beat, at the default punch.
@visibleForTesting
List<double> heartbeatTileValues(EditorEffectType type) => [
  1,
  effectSettingDefaultOf<double>(
        type,
        EffectSettingKeys.punch,
        fallback: 1,
      ) *
      HeartbeatPulse.pumpAt(HeartbeatPulse.tileSeconds),
  HeartbeatPulse.swellAt(HeartbeatPulse.tileSeconds),
];

/// The shader the plasma, energy wave and smoke burst tiles draw with, the
/// one the native `BlastVideoEffect` runs; its last value is the style.
const _blastShader = 'shaders/blast.frag';

/// Seconds after the blast at which the plasma and energy wave tiles show it,
/// when the hot core has opened into a ring.
const _blastTileSeconds = 0.17;

/// Seconds after the blast at which the smoke burst tile shows it, when the
/// smoke has spread about halfway out.
const _smokeBurstTileSeconds = 0.3;

/// How far the middle of the datamosh tile slides to the right each of its
/// three steps, as a share of the thumbnail's shorter side.
const _datamoshTileShift = 0.06;

/// How far the clone trail tile's subject walks to the right each frame, as a
/// share of the thumbnail's width: a tenth of it between the default clones,
/// five frames apart.
const _cloneTrailTileShift = 0.02;

/// The tape rewind tile's moment: the second frame of its first sweep, a
/// thirtieth of a second in, with the noise pattern of that frame and the
/// bands still half widened by the jump back.
const _tapeRewindTileValues = <double>[1 / 30, 1.0, 0.5];

/// The lightning tile: its first bolt at full brightness, with the picture
/// half lit by the flash, as just after a strike.
final List<double> _lightningTileValues = [0.45, 1.0, ...lightningBolt(0)];

/// How far the police lights tile shows its left light and its right one lit:
/// the left fully, just after it strikes, the right going dark.
const _policeLightsTilePulse = [1.0, 0.25];

/// The camcorder tile's values: at full strength, with its first grain
/// pattern, its REC lit and the date stamp a new one starts with, from
/// [dateStamp]; without a date while it is `null`.
@visibleForTesting
List<double> camcorderTileValues(DateStampDefaults? dateStamp) {
  const type = EditorEffectType.camcorder;
  final glyphs = dateStamp == null
      ? const <int>[]
      : camcorderStampGlyphs(
          effectSettingStartsOf(type, dateStamp: dateStamp),
        );
  return [
    1.0,
    0.0,
    ..._settingDefaults(type, const [EffectSettingKeys.grain]),
    1.0,
    1.0,
    glyphs.length.toDouble(),
    ..._settingDefaults(type, const [EffectSettingKeys.color]),
    ...glyphs.map((glyph) => glyph.toDouble()),
    for (var slot = glyphs.length; slot < dateStampSlots; slot++) -1.0,
  ];
}

/// Seconds into the digital rain at which its tile shows it, when drops run all
/// over the thumbnail.
const _digitalRainTileSeconds = 2.0;

/// Seconds into the underwater effect at which its tile shows it.
const _underwaterTileSeconds = 2.0;

/// How far the 3D tilt tile's card is turned about its upright and its level
/// axis, in radians: near the left end of its default sway.
const _tilt3dTile = [0.26, -0.1];

/// How far the film burn tile shows its holes grown: halfway through its
/// window, the first spot wide open, the second just caught and the edges
/// starting to char.
@visibleForTesting
const filmBurnTileProgress = 0.5;

/// The security cam tile's values: at full strength, with its first noise
/// pattern, and the timestamp a new one starts with, from [dateStamp],
/// standing at the time of day the video was recorded; the clock alone, at
/// midnight, while it is `null`.
@visibleForTesting
List<double> cctvTileValues(DateStampDefaults? dateStamp) {
  const type = EditorEffectType.cctv;
  final params = cctvTimestampParams(
    effectSettingStartsOf(type, dateStamp: dateStamp),
  );
  final line = cctvTimestampGlyphs(
    params[EditorVideoEffect.stampParam]! as List<int>,
    params[EffectSettingKeys.time] as int?,
  );
  return [
    1.0,
    0.0,
    ..._settingDefaults(type, const [
      EffectSettingKeys.grain,
      EffectSettingKeys.tint,
    ]),
    line.length.toDouble(),
    ...line.map((glyph) => glyph.toDouble()),
    for (var slot = line.length; slot < cctvTimestampSlots; slot++) -1.0,
  ];
}

/// The tile of [type], or `null` for an effect whose tile is drawn otherwise.
///
/// Each shows the effect at full strength, with every setting its shader reads
/// at its default (see [effectSettingsOf]), except an intro or outro: its
/// still is the one [IntroOutroTile] stands at with reduced motion, half
/// covered at its look's starting structure. The fisheye's and the pinch's
/// values are the `CIBumpDistortion` scales `FisheyeVideoEffect` uses at
/// intensity 1, the pinch's turned round; the heat haze shows its waves before
/// they rise, and shattered glass its first break (see
/// [shatteredGlassCells]); the handheld sway stands where its animated tile
/// does with reduced motion (see [HandheldSwayTile]), as does the slow zoom
/// (see [SlowZoomTile]), and the speed lines show
/// their first burst on the beat with every line rushed in; night vision shows its first noise pattern; the
/// drops show the default settings at a moment where two of them flow into
/// each other; disco and laser show their
/// first colours with the ball or the fan where it starts; the Time effects
/// stand the thumbnail in for their earlier frames, shifted as if the picture
/// moved to the right by their last value, a share of its width each frame,
/// except the clone trail, which has a disc cut from the middle of the
/// thumbnail walk to the right, its second value a share of the width each
/// frame, and leave its clones behind, and the tape rewind, which draws its
/// tape over the thumbnail a frame after it starts; the datamosh stands it in
/// for its reference, with the middle of the picture slid to the right as if
/// it moved, so its blocks drag the pixels beside them along; the pixel sort sorts the thumbnail as natively;
/// lightning shows its first bolt (see [lightningBolt]) just after it strikes;
/// the lens flare flares on the brightest spot of the thumbnail at full
/// sensitivity, so a dim one shows it too; the police lights show the
/// left light lit and the right one going dark;
/// the shockwave shows its ring halfway out and the subwoofer its cone bulged
/// out, right as they hit, the heartbeat its lub at its strongest (see
/// [heartbeatTileValues]), the plasma and energy wave their core opened into
/// a ring and the smoke burst its smoke halfway out; the particles' third value
/// is the style the native `ParticlesVideoEffect` draws; watercolour and oil
/// paint share one shader, told apart by their second value; the bass hits
/// share one and the blasts
/// another, told apart by their third (see [hitTileValues]). The looks share
/// one shader, which reads the look's table from
/// [lookTableAssets]; the ASCII shader reads its glyphs from [asciiGlyphsAsset]
/// and the camcorder's and the security cam's from [dateStampGlyphsAsset] (see
/// [shaderTileTextureOf]). The camcorder shows its first grain pattern with
/// its REC lit, and the date stamp a new one starts with, from [dateStamp]
/// (see [camcorderTileValues]), and the security cam its first noise pattern
/// and the timestamp a new one starts with, from [dateStamp] too (see
/// [cctvTileValues]). The film burn shows its holes halfway grown (see
/// [filmBurnTileProgress]).
@visibleForTesting
ShaderTile? shaderTileOf(
  EditorEffectType type, {
  DateStampDefaults? dateStamp,
}) => switch (type.customId) {
  timeSplitVideoEffectId => (
    asset: 'shaders/time_split.frag',
    values: [
      1.0,
      0.012,
      ..._settingDefaults(type, const [EffectSettingKeys.delay]),
    ],
  ),
  timeMirrorVideoEffectId => (
    asset: 'shaders/time_mirror.frag',
    values: [
      1.0,
      0.012,
      ..._settingDefaults(type, const [EffectSettingKeys.delay]),
    ],
  ),
  lenticularVideoEffectId => (
    asset: 'shaders/lenticular.frag',
    values: [
      1.0,
      0.0,
      2.0,
      0.012,
      ..._settingDefaults(type, const [EffectSettingKeys.delay]),
    ],
  ),
  longExposureVideoEffectId => (
    asset: 'shaders/long_exposure.frag',
    values: [
      1.0,
      0.008,
      ..._settingDefaults(type, const [
        EffectSettingKeys.length,
        EffectSettingKeys.sensitivity,
      ]),
    ],
  ),
  // The default sensitivity, 0.5, leaves the change that counts as movement
  // as it is.
  motionOnlyVideoEffectId => (
    asset: 'shaders/motion_only.frag',
    values: const [1.0, 0.03, 1.0],
  ),
  // At the default direction the top is now and the bottom furthest back.
  timeWarpVideoEffectId => (
    asset: 'shaders/time_warp.frag',
    values: const [7.0, 0.009, 0.0, -1.0, 1.0],
  ),
  // At full strength six clones follow the subject.
  cloneTrailVideoEffectId => (
    asset: 'shaders/clone_trail.frag',
    values: [
      6.0,
      _cloneTrailTileShift,
      ..._settingDefaults(type, const [EffectSettingKeys.spacing]),
    ],
  ),
  tapeRewindVideoEffectId => (
    asset: 'shaders/tape_rewind.frag',
    values: _tapeRewindTileValues,
  ),
  datamoshVideoEffectId => (
    asset: 'shaders/datamosh.frag',
    values: const [_datamoshTileShift],
  ),
  // At the default sensitivity, 0.5, a pixel needs a luma of 0.5 to be
  // sorted, and at the default direction the streaks run down.
  pixelSortVideoEffectId => (
    asset: 'shaders/pixel_sort.frag',
    values: [
      1.0,
      0.5,
      ..._settingDefaults(type, const [EffectSettingKeys.length]),
      0.0,
      -1.0,
      1.0,
    ],
  ),
  deepFriedVideoEffectId => (
    asset: 'shaders/deep_fried.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.color,
        EffectSettingKeys.size,
        EffectSettingKeys.grain,
      ]),
    ],
  ),
  // A still holds the cut line where the reach puts it: at its start, with no
  // window to drift over. At the default direction the streaks run down.
  pixelStretchVideoEffectId => (
    asset: 'shaders/pixel_stretch.frag',
    values: [
      1.0,
      0.0,
      0.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.reach,
        EffectSettingKeys.speed,
      ]),
      0.0,
      -1.0,
      1.0,
    ],
  ),
  fisheyeVideoEffectId => (
    asset: 'shaders/fisheye.frag',
    values: [0.8, ..._settingDefaults(type, _centerAndSize)],
  ),
  pinchVideoEffectId => (
    asset: 'shaders/fisheye.frag',
    values: [-0.8, ..._settingDefaults(type, _centerAndSize)],
  ),
  dropsVideoEffectId => (asset: 'shaders/drops.frag', values: _dropsTileValues),
  lightLeakVideoEffectId => (
    asset: 'shaders/light_leak.frag',
    values: [
      1.0,
      0.0,
      ..._turnOf(_degreesOf(type, EffectSettingKeys.hue)),
      ..._settingDefaults(type, const [
        EffectSettingKeys.size,
        EffectSettingKeys.speed,
      ]),
    ],
  ),
  lightRaysVideoEffectId => (
    asset: 'shaders/light_rays.frag',
    values: [
      1.0,
      0.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.centerX,
        EffectSettingKeys.color,
        EffectSettingKeys.length,
        EffectSettingKeys.speed,
      ]),
    ],
  ),
  anamorphicVideoEffectId => (
    asset: 'shaders/anamorphic.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.color,
        EffectSettingKeys.length,
        EffectSettingKeys.sensitivity,
      ]),
    ],
  ),
  prismVideoEffectId => (
    asset: 'shaders/prism.frag',
    values: [
      1.0,
      _prismTileSeconds,
      ..._settingDefaults(type, const [
        EffectSettingKeys.position,
        EffectSettingKeys.width,
        EffectSettingKeys.speed,
      ]),
    ],
  ),
  windowLightVideoEffectId => (
    asset: 'shaders/window_light.frag',
    values: [
      1.0,
      0.0,
      ..._windowSlantOf(_degreesOf(type, EffectSettingKeys.angle)),
      ..._settingDefaults(type, const [
        EffectSettingKeys.width,
        EffectSettingKeys.color,
        EffectSettingKeys.speed,
      ]),
    ],
  ),
  spotlightVideoEffectId => (
    asset: 'shaders/spotlight.frag',
    values: [
      1.0,
      0.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.size,
        EffectSettingKeys.speed,
      ]),
    ],
  ),
  discoVideoEffectId => (
    asset: 'shaders/disco.frag',
    values: [
      1.0,
      0.0,
      1.0,
      1.0,
      ..._settingDefaults(type, const [EffectSettingKeys.size]),
    ],
  ),
  laserVideoEffectId => (
    asset: 'shaders/laser.frag',
    values: [
      1.0,
      0.0,
      1.0,
      1.0,
      ..._settingDefaults(type, const [EffectSettingKeys.count]),
    ],
  ),
  lightningVideoEffectId => (
    asset: 'shaders/lightning.frag',
    values: [
      ..._lightningTileValues,
      ..._settingDefaults(type, const [EffectSettingKeys.color]),
      // The glow at the default colour, as the native effect draws it.
      0.55,
      0.65,
      1.0,
    ],
  ),
  // At full sensitivity, so a dim thumbnail flares too.
  lensFlareVideoEffectId => (
    asset: 'shaders/lens_flare.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.color,
        EffectSettingKeys.size,
      ]),
      1.0,
    ],
  ),
  policeLightsVideoEffectId => (
    asset: 'shaders/police_lights.frag',
    values: [
      1.0,
      ..._policeLightsTilePulse,
      ..._settingDefaults(type, const [
        EffectSettingKeys.color,
        EffectSettingKeys.color2,
        EffectSettingKeys.size,
      ]),
    ],
  ),
  auroraVideoEffectId => (
    asset: 'shaders/aurora.frag',
    values: [
      1.0,
      0.0,
      ..._turnOf(_degreesOf(type, EffectSettingKeys.hue)),
      ..._settingDefaults(type, const [
        EffectSettingKeys.reach,
        EffectSettingKeys.speed,
      ]),
    ],
  ),
  firelightVideoEffectId => (
    asset: 'shaders/firelight.frag',
    values: [
      1.0,
      0.0,
      0.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.centerX,
        EffectSettingKeys.color,
        EffectSettingKeys.reach,
        VideoEffectParams.flicker,
        EffectSettingKeys.speed,
      ]),
    ],
  ),
  blackLightVideoEffectId => (
    asset: 'shaders/black_light.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [EffectSettingKeys.glow]),
    ],
  ),
  // Developed far enough to show the picture through the last of the haze.
  instantPhotoVideoEffectId => (
    asset: 'shaders/instant_photo.frag',
    values: [
      1.0,
      0.75,
    ],
  ),
  webcamVideoEffectId => (
    asset: 'shaders/webcam.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.size,
        EffectSettingKeys.grain,
      ]),
      0.0,
    ],
  ),
  brokenScreenVideoEffectId => (
    asset: 'shaders/broken_screen.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.centerX,
        EffectSettingKeys.centerY,
        EffectSettingKeys.size,
        EffectSettingKeys.density,
      ]),
    ],
  ),
  // Characters twice the default size, which would be specks on a tile.
  digitalRainVideoEffectId => (
    asset: 'shaders/digital_rain.frag',
    values: [
      1.0,
      _digitalRainTileSeconds,
      2.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.speed,
        EffectSettingKeys.color,
      ]),
    ],
  ),
  chalkboardVideoEffectId => (
    asset: 'shaders/chalkboard.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.outline,
        EffectSettingKeys.color,
      ]),
    ],
  ),
  underwaterVideoEffectId => (
    asset: 'shaders/underwater.frag',
    values: [
      1.0,
      _underwaterTileSeconds,
      ..._settingDefaults(type, const [
        EffectSettingKeys.depth,
      ]),
    ],
  ),
  blackHoleVideoEffectId => (
    asset: 'shaders/black_hole.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.centerX,
        EffectSettingKeys.centerY,
        EffectSettingKeys.size,
      ]),
      // The gas before it turns.
      0.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.color,
      ]),
    ],
  ),
  insectEyeVideoEffectId => (
    asset: 'shaders/insect_eye.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.size,
      ]),
    ],
  ),
  // The rays at the default sensitivity and angle.
  starGlintVideoEffectId => (
    asset: 'shaders/star_glint.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.length,
      ]),
      0.6,
      ..._turnOf(_degreesOf(type, EffectSettingKeys.angle)),
    ],
  ),
  tilt3dVideoEffectId => (
    asset: 'shaders/tilt_3d.frag',
    values: [
      1.0,
      ..._tilt3dTile,
    ],
  ),
  frozenWindowVideoEffectId => (
    asset: 'shaders/frozen_window.frag',
    values: [
      1.0,
      0.0,
      ..._settingDefaults(type, const [EffectSettingKeys.length]),
    ],
  ),
  // Grains twice the default size, which would be specks on a tile.
  pixelDustVideoEffectId => (
    asset: 'shaders/pixel_dust.frag',
    values: [
      1.0,
      0.0,
      2.0,
    ],
  ),
  robotVisionVideoEffectId => (
    asset: 'shaders/robot_vision.frag',
    values: [
      1.0,
      0.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.size,
        EffectSettingKeys.centerX,
        EffectSettingKeys.centerY,
        EffectSettingKeys.color,
      ]),
    ],
  ),
  // Stitches, and below lines, twice the default size for the same reason.
  knittedVideoEffectId => (
    asset: 'shaders/knitted.frag',
    values: [
      1.0,
      2.0,
    ],
  ),
  lineReliefVideoEffectId => (
    asset: 'shaders/line_relief.frag',
    values: [
      1.0,
      2.0,
      ..._settingDefaults(type, const [EffectSettingKeys.color]),
    ],
  ),
  funhouseMirrorVideoEffectId => (
    asset: 'shaders/funhouse_mirror.frag',
    values: [
      1.0,
      0.0,
      ..._settingDefaults(type, const [EffectSettingKeys.size]),
    ],
  ),
  mirrorLakeVideoEffectId => (
    asset: 'shaders/mirror_lake.frag',
    values: [
      1.0,
      0.0,
      ..._settingDefaults(type, const [EffectSettingKeys.position]),
    ],
  ),
  // Fully grown.
  frostVideoEffectId => (
    asset: 'shaders/frost.frag',
    values: [
      1.0,
      1.0,
    ],
  ),
  neonFrameVideoEffectId => (
    asset: 'shaders/neon_frame.frag',
    values: [
      1.0,
      0.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.size,
        EffectSettingKeys.color,
      ]),
    ],
  ),
  // The beam on its way across, where the effect starts.
  passingCarVideoEffectId => (
    asset: 'shaders/passing_car.frag',
    values: [
      1.0,
      0.0,
      ..._settingDefaults(type, const [EffectSettingKeys.color]),
    ],
  ),
  // Photos, and below lines and ribs, larger than the default, which would be
  // specks on a tile, at a moment when none of the photos shows its back.
  photoRainVideoEffectId => (
    asset: 'shaders/photo_rain.frag',
    values: [
      1.0,
      3.5,
      1.7,
    ],
  ),
  scratchArtVideoEffectId => (
    asset: 'shaders/scratch_art.frag',
    values: [
      1.0,
      2.0,
    ],
  ),
  vinylVideoEffectId => (
    asset: 'shaders/vinyl.frag',
    values: [
      1.0,
      1.0,
      ..._settingDefaults(type, const [EffectSettingKeys.size]),
      -0.5,
    ],
  ),
  sandstormVideoEffectId => (
    asset: 'shaders/sandstorm.frag',
    values: [
      0.8,
      2.0,
      ..._settingDefaults(type, const [EffectSettingKeys.color]),
    ],
  ),
  // Early in the night, with the moon still up.
  dayNightVideoEffectId => (
    asset: 'shaders/day_night.frag',
    values: const [1.0, 0.42],
  ),
  // In autumn, the season a branch over a small picture shows best in.
  fourSeasonsVideoEffectId => (
    asset: 'shaders/four_seasons.frag',
    values: const [1.0, 0.5, 6.0],
  ),
  // Turned so two of its sides show.
  videoCubeVideoEffectId => (
    asset: 'shaders/video_cube.frag',
    values: const [0.7, 0.2, 1.5],
  ),
  burningMotionVideoEffectId => (
    asset: 'shaders/burning_motion.frag',
    values: const [1.0, 1.2, 0.3, 1.0, 0.03],
  ),
  // Emoji twice as large as by default, which would be specks on a tile.
  emojiMosaicVideoEffectId => (
    asset: 'shaders/emoji_mosaic.frag',
    values: const [1.0, 2.0],
  ),
  sandDrawingVideoEffectId => (
    asset: 'shaders/sand_drawing.frag',
    values: const [1.0, 1.4, 2.0],
  ),
  snowCoverVideoEffectId => (
    asset: 'shaders/snow_cover.frag',
    values: const [1.0, 3.0, 0.9],
  ),
  // When two of them float in the middle of it.
  ghostsVideoEffectId => (
    asset: 'shaders/ghosts.frag',
    values: const [1.0, 5.5, 1.6],
  ),
  // A third of the way to the next print.
  endlessZoomVideoEffectId => (
    asset: 'shaders/endless_zoom.frag',
    values: const [1.0, 0.55, 0.35, 0.0, 0.5, 0.5],
  ),
  zoetropeVideoEffectId => (
    asset: 'shaders/zoetrope.frag',
    values: [
      1.0,
      0.12,
      ..._settingDefaults(type, const [EffectSettingKeys.color]),
      0.03,
    ],
  ),
  // Squares and hearts larger than by default, which would be specks on a
  // tile.
  doodleNotebookVideoEffectId => (
    asset: 'shaders/doodle_notebook.frag',
    values: [
      1.0,
      0.0,
      1.6,
      ..._settingDefaults(type, const [EffectSettingKeys.color]),
    ],
  ),
  heartBokehVideoEffectId => (
    asset: 'shaders/heart_bokeh.frag',
    values: const [1.0, 0.0, 2.0, 0.32],
  ),
  // Shortly after a shot, when the pieces are spread widest.
  confettiCannonVideoEffectId => (
    asset: 'shaders/confetti_cannon.frag',
    values: const [1.0, 0.7, -1.0, 4.0, 0.0, 2.0, 1.8, 1.0],
  ),
  sparklerVideoEffectId => (
    asset: 'shaders/sparkler.frag',
    values: [
      1.0,
      2.4,
      1.2,
      ..._settingDefaults(type, const [
        EffectSettingKeys.figure,
        EffectSettingKeys.centerX,
        EffectSettingKeys.centerY,
      ]),
    ],
  ),
  snowVideoEffectId => (
    asset: 'shaders/particles.frag',
    values: [1.0, _particlesTileSeconds, 0.0, ..._particleDefaults(type)],
  ),
  confettiVideoEffectId => (
    asset: 'shaders/particles.frag',
    values: [1.0, _particlesTileSeconds, 1.0, ..._particleDefaults(type)],
  ),
  heartsVideoEffectId => (
    asset: 'shaders/particles.frag',
    values: [1.0, _particlesTileSeconds, 2.0, ..._particleDefaults(type)],
  ),
  sparklesVideoEffectId => (
    asset: 'shaders/particles.frag',
    values: [1.0, _particlesTileSeconds, 3.0, ..._particleDefaults(type)],
  ),
  rainVideoEffectId => (
    asset: 'shaders/particles.frag',
    values: [1.0, _particlesTileSeconds, 4.0, ..._particleDefaults(type)],
  ),
  leavesVideoEffectId => (
    asset: 'shaders/particles.frag',
    values: [1.0, _particlesTileSeconds, 5.0, ..._particleDefaults(type)],
  ),
  blossomsVideoEffectId => (
    asset: 'shaders/particles.frag',
    values: [1.0, _particlesTileSeconds, 6.0, ..._particleDefaults(type)],
  ),
  bubblesVideoEffectId => (
    asset: 'shaders/particles.frag',
    values: [1.0, _particlesTileSeconds, 7.0, ..._particleDefaults(type)],
  ),
  bokehVideoEffectId => (
    asset: 'shaders/particles.frag',
    values: [1.0, _particlesTileSeconds, 8.0, ..._particleDefaults(type)],
  ),
  notesVideoEffectId => (
    asset: 'shaders/particles.frag',
    values: [1.0, _particlesTileSeconds, 9.0, ..._particleDefaults(type)],
  ),
  starsVideoEffectId => (
    asset: 'shaders/particles.frag',
    values: [1.0, _particlesTileSeconds, 10.0, ..._particleDefaults(type)],
  ),
  firefliesVideoEffectId => (
    asset: 'shaders/particles.frag',
    values: [1.0, _particlesTileSeconds, 11.0, ..._particleDefaults(type)],
  ),
  embersVideoEffectId => (
    asset: 'shaders/particles.frag',
    values: [1.0, _particlesTileSeconds, 12.0, ..._particleDefaults(type)],
  ),
  moneyVideoEffectId => (
    asset: 'shaders/particles.frag',
    values: [1.0, _particlesTileSeconds, 13.0, ..._particleDefaults(type)],
  ),
  balloonsVideoEffectId => (
    asset: 'shaders/particles.frag',
    values: [1.0, _particlesTileSeconds, 14.0, ..._particleDefaults(type)],
  ),
  fireworksVideoEffectId => (
    asset: 'shaders/particles.frag',
    values: [
      1.0,
      _particlesTileSeconds,
      15.0,
      ..._particleDefaults(type, bursts: _fireworksTileBursts),
    ],
  ),
  fogVideoEffectId => (
    asset: 'shaders/particles.frag',
    values: [1.0, _particlesTileSeconds, 16.0, ..._particleDefaults(type)],
  ),
  butterfliesVideoEffectId => (
    asset: 'shaders/particles.frag',
    values: [1.0, _particlesTileSeconds, 17.0, ..._particleDefaults(type)],
  ),
  flamesVideoEffectId => (
    asset: 'shaders/particles.frag',
    values: [1.0, _particlesTileSeconds, 18.0, ..._particleDefaults(type)],
  ),
  shootingStarsVideoEffectId => (
    asset: 'shaders/particles.frag',
    values: [1.0, _shootingStarsTileSeconds, 19.0, ..._particleDefaults(type)],
  ),
  paperPlanesVideoEffectId => (
    asset: 'shaders/particles.frag',
    values: [1.0, _particlesTileSeconds, 20.0, ..._particleDefaults(type)],
  ),
  streamersVideoEffectId => (
    asset: 'shaders/particles.frag',
    values: [1.0, _particlesTileSeconds, 21.0, ..._particleDefaults(type)],
  ),
  dandelionsVideoEffectId => (
    asset: 'shaders/particles.frag',
    values: [1.0, _particlesTileSeconds, 22.0, ..._particleDefaults(type)],
  ),
  batsVideoEffectId => (
    asset: 'shaders/particles.frag',
    values: [1.0, _particlesTileSeconds, 23.0, ..._particleDefaults(type)],
  ),
  starFlightVideoEffectId => (
    asset: 'shaders/particles.frag',
    values: [1.0, _particlesTileSeconds, 24.0, ..._particleDefaults(type)],
  ),
  colorPowderVideoEffectId => (
    asset: 'shaders/particles.frag',
    values: [1.0, _particlesTileSeconds, 25.0, ..._particleDefaults(type)],
  ),
  emojiRainVideoEffectId => (
    asset: 'shaders/emoji_rain.frag',
    values: [
      1.0,
      _particlesTileSeconds,
      ..._settingDefaults(type, const [
        EffectSettingKeys.size,
        EffectSettingKeys.speed,
        EffectSettingKeys.wind,
        EffectSettingKeys.direction,
      ]),
      1.0,
    ],
  ),
  tiltShiftVideoEffectId => (
    asset: 'shaders/tilt_shift.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.focus,
        EffectSettingKeys.width,
        EffectSettingKeys.orientation,
      ]),
    ],
  ),
  swirlVideoEffectId => (
    asset: 'shaders/swirl.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [
        ..._centerAndSize,
        EffectSettingKeys.direction,
      ]),
    ],
  ),
  rippleVideoEffectId => (
    asset: 'shaders/ripple.frag',
    values: [
      1.0,
      0.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.centerX,
        EffectSettingKeys.centerY,
        EffectSettingKeys.spacing,
        EffectSettingKeys.speed,
      ]),
    ],
  ),
  flutedGlassVideoEffectId => (
    asset: 'shaders/fluted_glass.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [EffectSettingKeys.width]),
      // The direction across the ribs, with y up.
      ..._turnOf(_degreesOf(type, EffectSettingKeys.angle)),
    ],
  ),
  frostedGlassVideoEffectId => (
    asset: 'shaders/frosted_glass.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [EffectSettingKeys.frost]),
    ],
  ),
  tunnelVideoEffectId => (
    asset: 'shaders/tunnel.frag',
    values: const [1.0, 0.0, 1.0, 0.0],
  ),
  spiralTunnelVideoEffectId => (
    asset: 'shaders/tunnel.frag',
    values: const [1.0, 0.0, 1.0, 1.0],
  ),
  heatHazeVideoEffectId => (
    asset: 'shaders/heat_haze.frag',
    values: [
      1.0,
      0.0,
      0.0,
      ..._settingDefaults(type, const [EffectSettingKeys.size]),
    ],
  ),
  shatteredGlassVideoEffectId => (
    asset: 'shaders/shattered_glass.frag',
    values: [
      1.0,
      ..._settingDefaults(type, _center),
      shatteredGlassCells(
        effectSettingDefaultOf<double>(
          type,
          EffectSettingKeys.size,
          fallback: 1,
        ),
      ).toDouble(),
      0.0,
    ],
  ),
  tinyPlanetVideoEffectId => (
    asset: 'shaders/tiny_planet.frag',
    values: [
      1.0,
      1.0,
      ..._settingDefaults(type, const [EffectSettingKeys.size]),
      _degreesOf(type, EffectSettingKeys.angle) * math.pi / 180,
    ],
  ),
  zoomBlurVideoEffectId => (
    asset: 'shaders/zoom_blur.frag',
    values: [1.0, ..._settingDefaults(type, _center)],
  ),
  spinBlurVideoEffectId => (
    asset: 'shaders/spin_blur.frag',
    values: [1.0, ..._settingDefaults(type, _center)],
  ),
  handheldSwayVideoEffectId => handheldSwayTileOf(handheldSwayTileStill),
  slowZoomVideoEffectId => slowZoomTileOf(slowZoomTileStill),
  speedLinesVideoEffectId => (
    asset: 'shaders/speed_lines.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [
        ..._center,
        EffectSettingKeys.count,
        EffectSettingKeys.color,
        EffectSettingKeys.width,
        EffectSettingKeys.reach,
      ]),
      // The clock, which a burst leaves alone, and the first beat's burst.
      0.0,
      1.0,
      _speedLinesTileSeconds,
      0.0,
    ],
  ),
  shockwaveVideoEffectId => (
    asset: _bassHitShader,
    values: hitTileValues(type, seconds: _shockwaveTileSeconds, style: 0),
  ),
  subwooferVideoEffectId => (
    asset: _bassHitShader,
    values: hitTileValues(type, seconds: 0, style: 1),
  ),
  heartbeatVideoEffectId => (
    asset: 'shaders/heartbeat.frag',
    values: heartbeatTileValues(type),
  ),
  plasmaVideoEffectId => (
    asset: _blastShader,
    values: hitTileValues(type, seconds: _blastTileSeconds, style: 0),
  ),
  energyWaveVideoEffectId => (
    asset: _blastShader,
    values: hitTileValues(type, seconds: _blastTileSeconds, style: 1),
  ),
  smokeBurstVideoEffectId => (
    asset: _blastShader,
    values: hitTileValues(type, seconds: _smokeBurstTileSeconds, style: 2),
  ),
  comicVideoEffectId => (
    asset: 'shaders/comic.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.size,
        EffectSettingKeys.outline,
        EffectSettingKeys.levels,
      ]),
    ],
  ),
  eightBitVideoEffectId => (
    asset: 'shaders/eight_bit.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.size,
        EffectSettingKeys.levels,
      ]),
    ],
  ),
  anaglyphVideoEffectId => (
    asset: 'shaders/anaglyph.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [EffectSettingKeys.offset]),
    ],
  ),
  camcorderVideoEffectId => (
    asset: 'shaders/camcorder.frag',
    values: camcorderTileValues(dateStamp),
  ),
  handheldVideoEffectId => (
    asset: 'shaders/handheld.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.size,
        EffectSettingKeys.pixelGrid,
        EffectSettingKeys.color,
        EffectSettingKeys.color2,
      ]),
    ],
  ),
  filmBurnVideoEffectId => (
    asset: 'shaders/film_burn.frag',
    values: const [1.0, filmBurnTileProgress, 0.0, 0.0],
  ),
  ledWallVideoEffectId => (
    asset: 'shaders/led_wall.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [EffectSettingKeys.size]),
    ],
  ),
  cctvVideoEffectId => (
    asset: 'shaders/cctv.frag',
    values: cctvTileValues(dateStamp),
  ),
  risoVideoEffectId => (
    asset: 'shaders/riso.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.color,
        EffectSettingKeys.color2,
        EffectSettingKeys.offset,
      ]),
    ],
  ),
  watercolorVideoEffectId => (
    asset: 'shaders/paint.frag',
    values: [
      1.0,
      0.0,
      ..._settingDefaults(type, const [EffectSettingKeys.size]),
    ],
  ),
  oilPaintVideoEffectId => (
    asset: 'shaders/paint.frag',
    values: [
      1.0,
      1.0,
      ..._settingDefaults(type, const [EffectSettingKeys.size]),
    ],
  ),
  pencilSketchVideoEffectId => (
    asset: 'shaders/pencil_sketch.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.density,
        EffectSettingKeys.outline,
      ]),
    ],
  ),
  neonEdgesVideoEffectId => (
    asset: 'shaders/neon_edges.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.width,
        EffectSettingKeys.single,
        EffectSettingKeys.color,
      ]),
    ],
  ),
  asciiVideoEffectId => (
    asset: 'shaders/ascii.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.size,
        EffectSettingKeys.single,
        EffectSettingKeys.color,
      ]),
    ],
  ),
  stainedGlassVideoEffectId => (
    asset: 'shaders/stained_glass.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.size,
        EffectSettingKeys.outline,
      ]),
    ],
  ),
  thermalVideoEffectId => (
    asset: 'shaders/thermal.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [EffectSettingKeys.sensitivity]),
    ],
  ),
  nightVisionVideoEffectId => (
    asset: 'shaders/night_vision.frag',
    values: [
      1.0,
      0.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.grain,
        EffectSettingKeys.color,
      ]),
      // How far the default phosphor lifts towards white as it glows.
      0.5,
      0.0,
      0.4,
    ],
  ),
  xRayVideoEffectId => (
    asset: 'shaders/x_ray.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [EffectSettingKeys.color]),
    ],
  ),
  hologramVideoEffectId => (
    asset: 'shaders/hologram.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.color,
        VideoEffectParams.scanlines,
        EffectSettingKeys.fringe,
      ]),
      // The scanlines where they start, the band two fifths of the way up at
      // its default strength, and no flicker.
      0.0,
      0.4,
      ..._settingDefaults(type, const [VideoEffectParams.flicker]),
      1.0,
      0.0,
      0.0,
      0.0,
    ],
  ),
  embossVideoEffectId => (
    asset: 'shaders/emboss.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [EffectSettingKeys.depth]),
    ],
  ),
  blueprintVideoEffectId => (
    asset: 'shaders/blueprint.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.sensitivity,
        EffectSettingKeys.density,
      ]),
    ],
  ),
  popArtVideoEffectId => (
    asset: 'shaders/pop_art.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [EffectSettingKeys.grid]),
      // No fade: the whole print shows.
      1.0,
    ],
  ),
  paperCutVideoEffectId => (
    asset: 'shaders/paper_cut.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.layers,
        EffectSettingKeys.shadow,
      ]),
    ],
  ),
  crossStitchVideoEffectId => (
    asset: 'shaders/cross_stitch.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [
        EffectSettingKeys.size,
        EffectSettingKeys.color,
      ]),
    ],
  ),
  bricksVideoEffectId => (
    asset: 'shaders/bricks.frag',
    values: [
      1.0,
      ..._settingDefaults(type, const [EffectSettingKeys.size]),
    ],
  ),
  final id? when lookTableAssets.containsKey(id) => _lookTile,
  colorSplashVideoEffectId => (
    asset: 'shaders/color_splash.frag',
    values: [
      1.0,
      ...colorSplashKeyOf(
        effectSettingDefaultOf<int>(
          type,
          EffectSettingKeys.color,
          fallback: 0,
        ),
      ),
      ..._settingDefaults(type, const [
        EffectSettingKeys.range,
        EffectSettingKeys.softness,
      ]),
    ],
  ),
  // One shader draws both stylized looks, told apart by its second value.
  cyberpunkVideoEffectId => (
    asset: 'shaders/stylized_look.frag',
    values: const [1.0, 0.0],
  ),
  vaporwaveVideoEffectId => (
    asset: 'shaders/stylized_look.frag',
    values: const [1.0, 1.0],
  ),
  rainbowCycleVideoEffectId => rainbowCycleTileOf(rainbowCycleTileStill),
  _ when type.introOutroLook != null => (
    asset: _introOutroShader,
    values: introOutroTileValues(
      type,
      amount: _introOutroStillAmount,
      progress: _introOutroStillAmount,
      // Too little to see, but halfway through the burning paper only tells by
      // its sign whether it burns in or out.
      swing: type.placement == EditorEffectPlacement.ending ? 0.01 : -0.01,
    ),
  ),
  _ => null,
};

/// The shader every intro and outro tile draws with, the one the native
/// `IntroOutroVideoEffect` runs.
const _introOutroShader = 'shaders/intro_outro.frag';

/// How far a still intro or outro tile is covered, and how far through its
/// effect it is: halfway, as where reduced motion stops it from playing. A
/// countdown stands at its 2.
const _introOutroStillAmount = 0.5;

/// The uniforms of the intro or outro [type]'s tile, covered by [amount] when
/// it is [progress] of the way through its effect: how far it is covered, the
/// structure of its look at the look's starting intensity, the look, which
/// the shader branches on, how far a moving curtain's or the blinds' bottom
/// trails behind, [swing] (see [introOutroSwing]), [progress] itself, the
/// seconds the tile has played its effect for, and a circle, the shape the
/// circle look starts in.
@visibleForTesting
List<double> introOutroTileValues(
  EditorEffectType type, {
  required double amount,
  required double progress,
  double swing = 0,
}) {
  final look = type.introOutroLook!;
  return [
    amount,
    look.startingIntensity,
    look.index.toDouble(),
    swing,
    progress,
    progress * _introOutroTilePlay,
    IrisShape.circle.index.toDouble(),
  ];
}

/// How far through its effect an intro or outro tile is, [loopValue] of the
/// way through its loop: it holds where the effect starts for a moment, plays
/// it, as the native effect does over its window, and holds where it ends.
@visibleForTesting
double introOutroTileProgress(double loopValue) {
  final seconds = loopValue * IntroOutroTile.loop.inMicroseconds / 1e6;
  return ((seconds - _introOutroTileHold) / _introOutroTilePlay).clamp(
    0.0,
    1.0,
  );
}

/// Seconds an intro or outro tile holds where the effect starts, then plays
/// it for; it holds where it ends for the rest of [IntroOutroTile.loop].
const _introOutroTileHold = 0.3;
const _introOutroTilePlay = 1.2;

/// The tile of an intro or outro: the thumbnail revealed or covered over and
/// over, so an intro and the outro of the same look, which would be the same
/// still, can be told apart.
///
/// With reduced motion it stands still, halfway covered; the countdown stands
/// at its 2.
@visibleForTesting
class IntroOutroTile extends StatefulWidget {
  const IntroOutroTile({required this.path, required this.type, super.key});

  /// How long one round of the tile takes.
  static const loop = Duration(milliseconds: 2400);

  final String path;
  final EditorEffectType type;

  @override
  State<IntroOutroTile> createState() => _IntroOutroTileState();
}

class _IntroOutroTileState extends State<IntroOutroTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: IntroOutroTile.loop,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      return;
    }
    if (!_controller.isAnimating) _controller.repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final ending = widget.type.placement == EditorEffectPlacement.ending;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final progress = introOutroTileProgress(_controller.value);
        return _ShaderThumbnail(
          path: widget.path,
          tile: still
              ? shaderTileOf(widget.type)!
              : (
                  asset: _introOutroShader,
                  values: introOutroTileValues(
                    widget.type,
                    amount: introOutroCoverage(progress, ending: ending),
                    progress: progress,
                    swing: introOutroSwing(progress, ending: ending),
                  ),
                ),
        );
      },
    );
  }
}

/// The asset [type]'s tile shader reads as its second texture, after the
/// thumbnail: a look's table, the ASCII glyphs or the camcorder's, or
/// [_emojiAtlasTexture] for the emoji mosaic. `null` for the others.
@visibleForTesting
String? shaderTileTextureOf(EditorEffectType type) => switch (type.customId) {
  asciiVideoEffectId => asciiGlyphsAsset,
  camcorderVideoEffectId || cctvVideoEffectId => dateStampGlyphsAsset,
  emojiMosaicVideoEffectId => _emojiAtlasTexture,
  final id? => lookTableAssets[id],
  null => null,
};

/// The tile of a look, from the table bound as its second texture: at full
/// strength.
const ShaderTile _lookTile = (asset: 'shaders/look.frag', values: [1.0]);

/// Stands for the atlas [drawEmojiAtlas] draws, where a tile names the asset of
/// its second texture.
const _emojiAtlasTexture = 'emoji atlas';

/// The drops' tile values: the intensity, the scale, the frost, the fringes
/// and each drop, seven seconds in.
final List<double> _dropsTileValues = () {
  const settings = DropsEffectSettings();
  return List<double>.unmodifiable([
    1.0,
    dropsScale(settings),
    settings.frost,
    settings.fringes,
    for (final drop in dropsLayout(settings, seconds: 7)) ...[
      drop.x,
      drop.y,
      drop.radius,
    ],
  ]);
}();

/// The tile of an effect Divine draws itself: the thumbnail at [path] as
/// [_ShaderFiltered] draws it.
class _ShaderThumbnail extends StatelessWidget {
  const _ShaderThumbnail({
    required this.path,
    required this.tile,
    this.texture,
    this.picture,
  });

  final String path;
  final ShaderTile tile;
  final String? texture;
  final String? picture;

  @override
  Widget build(BuildContext context) => _ShaderFiltered(
    tile: tile,
    texture: texture,
    picture: picture,
    child: _Thumbnail(path: path),
  );
}

/// [child] through the [tile]'s shader, which for a look or the ASCII effect
/// also reads a [texture], and for the emoji rain its emoji's [picture].
///
/// Shows the plain [child] where the backend has no shader image filter
/// (Skia), as the chroma-key preview does.
class _ShaderFiltered extends StatefulWidget {
  const _ShaderFiltered({
    required this.tile,
    required this.child,
    this.texture,
    this.picture,
    this.tablePath,
  });

  final Widget child;
  final ShaderTile tile;

  /// The asset bound as the shader's second texture: a look's lookup table,
  /// or the ASCII or camcorder glyphs, or [_emojiAtlasTexture]; `null` for the
  /// other effects.
  final String? texture;

  /// The picture bound as the shader's second texture instead of [texture]:
  /// a PNG, base64-encoded, as an emoji setting stores it (see
  /// [EffectEmojiSetting]); `null` for the effects without one.
  final String? picture;

  /// The file bound as the shader's second texture instead of [texture]: the
  /// color table of a look that is not in the app; `null` for the others.
  final String? tablePath;

  @override
  State<_ShaderFiltered> createState() => _ShaderFilteredState();
}

class _ShaderFilteredState extends State<_ShaderFiltered> {
  /// Each shader and each texture is read once, whichever tiles show it.
  static final _programs = <String, Future<ui.FragmentProgram>>{};
  static final _textures = <String, Future<ui.Image>>{};
  static final _pictures = <String, Future<ui.Image>>{};

  ui.FragmentShader? _shader;

  /// The decoded [_ShaderFiltered.tablePath]. Not shared as the others are:
  /// the catalog can list any number of looks.
  ui.Image? _table;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(_ShaderFiltered oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tile.asset != widget.tile.asset ||
        oldWidget.texture != widget.texture ||
        oldWidget.picture != widget.picture ||
        oldWidget.tablePath != widget.tablePath) {
      _release();
      _load();
    } else if (!listEquals(oldWidget.tile.values, widget.tile.values)) {
      final shader = _shader;
      if (shader != null) _configure(shader);
    }
  }

  void _load() {
    if (!ui.ImageFilter.isShaderFilterSupported) return;
    final asset = widget.tile.asset;
    final texture = widget.texture;
    final picture = widget.picture;
    final tablePath = widget.tablePath;
    Future<void> load() async {
      final program = await (_programs[asset] ??= ui.FragmentProgram.fromAsset(
        asset,
      ));
      final image = texture != null
          ? await (_textures[texture] ??= _decodeTexture(texture))
          : picture != null
          ? await (_pictures[picture] ??= _decodePicture(picture))
          : tablePath != null
          ? await _decode(await File(tablePath).readAsBytes())
          : null;
      if (!mounted ||
          widget.tile.asset != asset ||
          widget.texture != texture ||
          widget.picture != picture ||
          widget.tablePath != tablePath) {
        if (tablePath != null) image?.dispose();
        return;
      }
      if (tablePath != null) _table = image;
      final shader = _configure(program.fragmentShader());
      // Sampler 0 is the thumbnail, which the engine binds. Bilinear
      // filtering interpolates red and green within a slice of a look's
      // table, and scales the ASCII glyphs to their cells and the emoji to
      // their size, as the native renderers do.
      if (image != null) {
        shader.setImageSampler(1, image, filterQuality: ui.FilterQuality.low);
      }
      setState(() => _shader = shader);
    }

    runDetached(
      load(),
      'load the effect tile shader',
      logName: 'VideoEditorEffectsBottomBar',
      category: LogCategory.video,
    );
  }

  /// Decodes a look's table or the ASCII or camcorder glyphs, whose PNGs carry
  /// no colour profile, so the shader reads exactly the values the native
  /// renderers do.
  static Future<ui.Image> _decodeTexture(String asset) async {
    if (asset == _emojiAtlasTexture) return drawEmojiAtlas();
    final data = await rootBundle.load(asset);
    return _decode(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
  }

  /// Decodes an emoji's [picture], a PNG, base64-encoded.
  static Future<ui.Image> _decodePicture(String picture) =>
      _decode(base64Decode(picture));

  static Future<ui.Image> _decode(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  /// Uniforms 0 and 1 are the bound texture's size, which the engine sets.
  ui.FragmentShader _configure(ui.FragmentShader shader) {
    var index = 2;
    for (final value in widget.tile.values) {
      shader.setFloat(index++, value);
    }
    return shader;
  }

  void _release() {
    _shader?.dispose();
    _shader = null;
    _table?.dispose();
    _table = null;
  }

  @override
  void dispose() {
    _release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shader = _shader;
    if (shader == null) return widget.child;
    return ImageFiltered(
      imageFilter: ui.ImageFilter.shader(shader),
      child: widget.child,
    );
  }
}

/// [child] through a look that is not in the app, once its color table
/// [tableHash] is on the device; the plain [child] until then.
///
/// Loads the table when it shows, so the picker only downloads the looks
/// someone scrolls to.
class _RemoteLookFiltered extends StatefulWidget {
  const _RemoteLookFiltered({
    required this.lookId,
    required this.tableHash,
    required this.child,
  });

  final String? lookId;
  final String? tableHash;
  final Widget child;

  @override
  State<_RemoteLookFiltered> createState() => _RemoteLookFilteredState();
}

class _RemoteLookFilteredState extends State<_RemoteLookFiltered> {
  @override
  void initState() {
    super.initState();
    _keepTable();
  }

  @override
  void didUpdateWidget(_RemoteLookFiltered oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tableHash != widget.tableHash ||
        oldWidget.lookId != widget.lookId) {
      _keepTable();
    }
  }

  void _keepTable() {
    final tableHash = widget.tableHash;
    if (tableHash == null) return;
    final cubit = context.read<EffectCatalogCubit>();
    if (cubit.state.blockedLooks.contains(widget.lookId)) return;
    runDetached(
      cubit.keepTable(tableHash),
      'load the color table of a look tile',
      logName: 'VideoEditorEffectsBottomBar',
      category: LogCategory.video,
    );
  }

  @override
  Widget build(BuildContext context) {
    final path = context.select(
      (EffectCatalogCubit cubit) =>
          cubit.state.blockedLooks.contains(widget.lookId)
          ? null
          : cubit.state.tablePaths[widget.tableHash],
    );
    return path == null
        ? widget.child
        : _ShaderFiltered(
            tile: _lookTile,
            tablePath: path,
            child: widget.child,
          );
  }
}

/// The thumbnail at [path] with the shader effect [type] on it, or as it is
/// until that is drawn and for an effect nothing draws any more.
///
/// The renderer of the preview and the export draws it: Flutter only draws
/// shaders that are in the app.
class _RemoteShaderThumbnail extends StatefulWidget {
  const _RemoteShaderThumbnail({required this.type, required this.path});

  final EditorEffectType type;
  final String path;

  @override
  State<_RemoteShaderThumbnail> createState() => _RemoteShaderThumbnailState();
}

class _RemoteShaderThumbnailState extends State<_RemoteShaderThumbnail> {
  @override
  void initState() {
    super.initState();
    _draw();
  }

  @override
  void didUpdateWidget(_RemoteShaderThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Not the types: a new version of one equals the old.
    if (oldWidget.type.remoteShader != widget.type.remoteShader ||
        oldWidget.path != widget.path) {
      _draw();
    }
  }

  void _draw() {
    final shader = widget.type.remoteShader;
    final cubit = context.read<EffectCatalogCubit>();
    if (shader == null || _isBlocked(cubit.state)) return;
    runDetached(
      cubit.drawTile(shader, picturePath: widget.path),
      'draw the tile of a shader effect',
      logName: 'VideoEditorEffectsBottomBar',
      category: LogCategory.video,
    );
  }

  bool _isBlocked(EffectCatalogState state) =>
      state.catalog?.isBlocked(widget.type.customId!) ?? false;

  @override
  Widget build(BuildContext context) {
    final picture = context.select(
      (EffectCatalogCubit cubit) => _isBlocked(cubit.state)
          ? null
          : cubit.state.shaderTiles[(widget.type.remoteShader, widget.path)],
    );
    return Stack(
      fit: .expand,
      children: [
        _Thumbnail(path: widget.path),
        if (picture != null)
          Image.memory(picture, fit: .cover, excludeFromSemantics: true),
      ],
    );
  }
}

/// The thumbnail at [path] with every effect of [style] on it, each drawn as on
/// its own tile of the picker and in the order the export draws them: the
/// custom ones first, then the built-in ones.
///
/// An intro or an outro is left out, as a still shows the video in between,
/// and so is an effect without a still tile, such as the echo or a loaded
/// shader effect.
class EffectStylePreview extends StatelessWidget {
  /// Creates the preview of [style] on the picture at [path].
  const EffectStylePreview({
    required this.path,
    required this.style,
    this.dateStamp,
    super.key,
  });

  /// The picture's file.
  final String path;

  /// The effects to show on it.
  final EffectStyle style;

  /// When the video was recorded, which a date stamp shows.
  final DateStampDefaults? dateStamp;

  /// A playhead that never moves, so the preview is a still.
  static final ValueListenable<Duration> _still = ValueNotifier(Duration.zero);

  @override
  Widget build(BuildContext context) {
    final builtIn = [for (final effect in style.effects) ?effect.effect];
    Widget picture = _Thumbnail(path: path);
    for (final effect in customVideoEffectsInRenderOrder([
      for (final effect in style.effects)
        if (!effect.type.isIntroOutro) ?effect.custom,
    ])) {
      final type = EditorEffectType.custom(effect.id);
      if (type.isRemoteLook) {
        picture = _RemoteLookFiltered(
          lookId: effect.id,
          tableHash: RemoteLook.ofEffect(effect)?.tableHash,
          child: picture,
        );
        continue;
      }
      final tile = shaderTileOf(type, dateStamp: dateStamp);
      if (tile == null) continue;
      picture = _ShaderFiltered(
        tile: tile,
        texture: shaderTileTextureOf(type),
        child: picture,
      );
    }
    return builtIn.isEmpty
        ? picture
        : VideoEffectPreview(
            effects: [
              for (final effect in builtIn)
                VideoEffect(type: effect.type, intensity: effect.intensity),
            ],
            position: _still,
            child: picture,
          );
  }
}

/// The name the catalog gives the look or shader effect [type], in the user's
/// language where it has one, or what its category is called while there is no
/// catalog to say.
String _catalogLabel(BuildContext context, EditorEffectType type) {
  final catalog = context.read<EffectCatalogCubit>().state.catalog;
  final language = Localizations.localeOf(context).languageCode;
  return catalog?.lookById(type.customId)?.nameIn(language) ??
      catalog?.shaderById(type.customId)?.nameIn(language) ??
      _categoryLabel(context, type.category);
}

/// The localized name of [type], or of "no effect" for `null`.
String videoEffectLabel(BuildContext context, EditorEffectType? type) {
  if (type == null) return context.l10n.videoEditorEffectNone;
  if (type.builtIn case final builtIn?) {
    return builtInVideoEffectLabel(context, builtIn);
  }
  if (type.isRemoteLook || type.isRemoteShader) {
    return _catalogLabel(context, type);
  }
  // The others Divine renders itself.
  return switch (type.customId) {
    timeSplitVideoEffectId => context.l10n.videoEditorEffectTimeSplit,
    timeMirrorVideoEffectId => context.l10n.videoEditorEffectTimeMirror,
    lenticularVideoEffectId => context.l10n.videoEditorEffectLenticular,
    longExposureVideoEffectId => context.l10n.videoEditorEffectLongExposure,
    motionOnlyVideoEffectId => context.l10n.videoEditorEffectMotionOnly,
    stutterVideoEffectId => context.l10n.videoEditorEffectStutter,
    timeWarpVideoEffectId => context.l10n.videoEditorEffectTimeWarp,
    cloneTrailVideoEffectId => context.l10n.videoEditorEffectCloneTrail,
    tapeRewindVideoEffectId => context.l10n.videoEditorEffectTapeRewind,
    datamoshVideoEffectId => context.l10n.videoEditorEffectDatamosh,
    pixelSortVideoEffectId => context.l10n.videoEditorEffectPixelSort,
    deepFriedVideoEffectId => context.l10n.videoEditorEffectDeepFried,
    pixelStretchVideoEffectId => context.l10n.videoEditorEffectPixelStretch,
    fisheyeVideoEffectId => context.l10n.videoEditorEffectFisheye,
    pinchVideoEffectId => context.l10n.videoEditorEffectPinch,
    dropsVideoEffectId => context.l10n.videoEditorEffectDrops,
    lightLeakVideoEffectId => context.l10n.videoEditorEffectLightLeak,
    lightRaysVideoEffectId => context.l10n.videoEditorEffectLightRays,
    anamorphicVideoEffectId => context.l10n.videoEditorEffectAnamorphic,
    prismVideoEffectId => context.l10n.videoEditorEffectPrism,
    windowLightVideoEffectId => context.l10n.videoEditorEffectWindowLight,
    spotlightVideoEffectId => context.l10n.videoEditorEffectSpotlight,
    discoVideoEffectId => context.l10n.videoEditorEffectDisco,
    laserVideoEffectId => context.l10n.videoEditorEffectLaser,
    lightningVideoEffectId => context.l10n.videoEditorEffectLightning,
    lensFlareVideoEffectId => context.l10n.videoEditorEffectLensFlare,
    policeLightsVideoEffectId => context.l10n.videoEditorEffectPoliceLights,
    auroraVideoEffectId => context.l10n.videoEditorEffectAurora,
    firelightVideoEffectId => context.l10n.videoEditorEffectFirelight,
    blackLightVideoEffectId => context.l10n.videoEditorEffectBlackLight,
    instantPhotoVideoEffectId => context.l10n.videoEditorEffectInstantPhoto,
    webcamVideoEffectId => context.l10n.videoEditorEffectWebcam,
    brokenScreenVideoEffectId => context.l10n.videoEditorEffectBrokenScreen,
    digitalRainVideoEffectId => context.l10n.videoEditorEffectDigitalRain,
    chalkboardVideoEffectId => context.l10n.videoEditorEffectChalkboard,
    underwaterVideoEffectId => context.l10n.videoEditorEffectUnderwater,
    blackHoleVideoEffectId => context.l10n.videoEditorEffectBlackHole,
    insectEyeVideoEffectId => context.l10n.videoEditorEffectInsectEye,
    starGlintVideoEffectId => context.l10n.videoEditorEffectStarGlint,
    tilt3dVideoEffectId => context.l10n.videoEditorEffectTilt3d,
    frozenWindowVideoEffectId => context.l10n.videoEditorEffectFrozenWindow,
    pixelDustVideoEffectId => context.l10n.videoEditorEffectPixelDust,
    robotVisionVideoEffectId => context.l10n.videoEditorEffectRobotVision,
    knittedVideoEffectId => context.l10n.videoEditorEffectKnitted,
    lineReliefVideoEffectId => context.l10n.videoEditorEffectLineRelief,
    funhouseMirrorVideoEffectId => context.l10n.videoEditorEffectFunhouseMirror,
    mirrorLakeVideoEffectId => context.l10n.videoEditorEffectMirrorLake,
    frostVideoEffectId => context.l10n.videoEditorEffectFrost,
    neonFrameVideoEffectId => context.l10n.videoEditorEffectNeonFrame,
    passingCarVideoEffectId => context.l10n.videoEditorEffectPassingCar,
    photoRainVideoEffectId => context.l10n.videoEditorEffectPhotoRain,
    scratchArtVideoEffectId => context.l10n.videoEditorEffectScratchArt,
    vinylVideoEffectId => context.l10n.videoEditorEffectVinyl,
    sandstormVideoEffectId => context.l10n.videoEditorEffectSandstorm,
    dayNightVideoEffectId => context.l10n.videoEditorEffectDayNight,
    fourSeasonsVideoEffectId => context.l10n.videoEditorEffectFourSeasons,
    videoCubeVideoEffectId => context.l10n.videoEditorEffectCube,
    burningMotionVideoEffectId => context.l10n.videoEditorEffectBurningMotion,
    emojiMosaicVideoEffectId => context.l10n.videoEditorEffectEmojiMosaic,
    sandDrawingVideoEffectId => context.l10n.videoEditorEffectSandDrawing,
    snowCoverVideoEffectId => context.l10n.videoEditorEffectSnowCover,
    sparklerVideoEffectId => context.l10n.videoEditorEffectSparkler,
    ghostsVideoEffectId => context.l10n.videoEditorEffectGhosts,
    endlessZoomVideoEffectId => context.l10n.videoEditorEffectEndlessZoom,
    zoetropeVideoEffectId => context.l10n.videoEditorEffectZoetrope,
    doodleNotebookVideoEffectId => context.l10n.videoEditorEffectDoodleNotebook,
    heartBokehVideoEffectId => context.l10n.videoEditorEffectHeartBokeh,
    confettiCannonVideoEffectId => context.l10n.videoEditorEffectConfettiCannon,
    snowVideoEffectId => context.l10n.videoEditorEffectSnow,
    confettiVideoEffectId => context.l10n.videoEditorEffectConfetti,
    heartsVideoEffectId => context.l10n.videoEditorEffectHearts,
    sparklesVideoEffectId => context.l10n.videoEditorEffectSparkles,
    rainVideoEffectId => context.l10n.videoEditorEffectRain,
    leavesVideoEffectId => context.l10n.videoEditorEffectLeaves,
    blossomsVideoEffectId => context.l10n.videoEditorEffectBlossoms,
    bubblesVideoEffectId => context.l10n.videoEditorEffectBubbles,
    bokehVideoEffectId => context.l10n.videoEditorEffectBokeh,
    notesVideoEffectId => context.l10n.videoEditorEffectMusicNotes,
    starsVideoEffectId => context.l10n.videoEditorEffectStars,
    firefliesVideoEffectId => context.l10n.videoEditorEffectFireflies,
    embersVideoEffectId => context.l10n.videoEditorEffectEmbers,
    moneyVideoEffectId => context.l10n.videoEditorEffectMoney,
    balloonsVideoEffectId => context.l10n.videoEditorEffectBalloons,
    fireworksVideoEffectId => context.l10n.videoEditorEffectFireworks,
    fogVideoEffectId => context.l10n.videoEditorEffectFog,
    butterfliesVideoEffectId => context.l10n.videoEditorEffectButterflies,
    flamesVideoEffectId => context.l10n.videoEditorEffectFlames,
    shootingStarsVideoEffectId => context.l10n.videoEditorEffectShootingStars,
    paperPlanesVideoEffectId => context.l10n.videoEditorEffectPaperPlanes,
    streamersVideoEffectId => context.l10n.videoEditorEffectStreamers,
    dandelionsVideoEffectId => context.l10n.videoEditorEffectDandelions,
    batsVideoEffectId => context.l10n.videoEditorEffectBats,
    starFlightVideoEffectId => context.l10n.videoEditorEffectStarFlight,
    colorPowderVideoEffectId => context.l10n.videoEditorEffectColorPowder,
    emojiRainVideoEffectId => context.l10n.videoEditorEffectEmojiRain,
    tiltShiftVideoEffectId => context.l10n.videoEditorEffectTiltShift,
    swirlVideoEffectId => context.l10n.videoEditorEffectSwirl,
    rippleVideoEffectId => context.l10n.videoEditorEffectRipple,
    flutedGlassVideoEffectId => context.l10n.videoEditorEffectFlutedGlass,
    frostedGlassVideoEffectId => context.l10n.videoEditorEffectFrostedGlass,
    tunnelVideoEffectId => context.l10n.videoEditorEffectTunnel,
    spiralTunnelVideoEffectId => context.l10n.videoEditorEffectSpiralTunnel,
    heatHazeVideoEffectId => context.l10n.videoEditorEffectHeatHaze,
    shatteredGlassVideoEffectId => context.l10n.videoEditorEffectShatteredGlass,
    tinyPlanetVideoEffectId => context.l10n.videoEditorEffectTinyPlanet,
    zoomBlurVideoEffectId => context.l10n.videoEditorEffectZoomBlur,
    spinBlurVideoEffectId => context.l10n.videoEditorEffectSpinBlur,
    handheldSwayVideoEffectId => context.l10n.videoEditorEffectHandheldSway,
    speedLinesVideoEffectId => context.l10n.videoEditorEffectSpeedLines,
    shockwaveVideoEffectId => context.l10n.videoEditorEffectShockwave,
    subwooferVideoEffectId => context.l10n.videoEditorEffectSubwoofer,
    heartbeatVideoEffectId => context.l10n.videoEditorEffectHeartbeat,
    slowZoomVideoEffectId => context.l10n.videoEditorEffectSlowZoom,
    plasmaVideoEffectId => context.l10n.videoEditorEffectPlasma,
    energyWaveVideoEffectId => context.l10n.videoEditorEffectEnergyWave,
    smokeBurstVideoEffectId => context.l10n.videoEditorEffectSmokeBurst,
    comicVideoEffectId => context.l10n.videoEditorEffectComic,
    eightBitVideoEffectId => context.l10n.videoEditorEffectEightBit,
    anaglyphVideoEffectId => context.l10n.videoEditorEffectAnaglyph,
    camcorderVideoEffectId => context.l10n.videoEditorEffectCamcorder,
    handheldVideoEffectId => context.l10n.videoEditorEffectHandheld,
    filmBurnVideoEffectId => context.l10n.videoEditorEffectFilmBurn,
    ledWallVideoEffectId => context.l10n.videoEditorEffectLedWall,
    cctvVideoEffectId => context.l10n.videoEditorEffectCctv,
    risoVideoEffectId => context.l10n.videoEditorEffectRiso,
    watercolorVideoEffectId => context.l10n.videoEditorEffectWatercolor,
    oilPaintVideoEffectId => context.l10n.videoEditorEffectOilPaint,
    pencilSketchVideoEffectId => context.l10n.videoEditorEffectPencilSketch,
    neonEdgesVideoEffectId => context.l10n.videoEditorEffectNeonEdges,
    asciiVideoEffectId => context.l10n.videoEditorEffectAscii,
    stainedGlassVideoEffectId => context.l10n.videoEditorEffectStainedGlass,
    thermalVideoEffectId => context.l10n.videoEditorEffectThermal,
    nightVisionVideoEffectId => context.l10n.videoEditorEffectNightVision,
    xRayVideoEffectId => context.l10n.videoEditorEffectXRay,
    hologramVideoEffectId => context.l10n.videoEditorEffectHologram,
    embossVideoEffectId => context.l10n.videoEditorEffectEmboss,
    blueprintVideoEffectId => context.l10n.videoEditorEffectBlueprint,
    popArtVideoEffectId => context.l10n.videoEditorEffectPopArt,
    paperCutVideoEffectId => context.l10n.videoEditorEffectPaperCut,
    crossStitchVideoEffectId => context.l10n.videoEditorEffectCrossStitch,
    bricksVideoEffectId => context.l10n.videoEditorEffectBricks,
    tealOrangeLookId => context.l10n.videoEditorEffectTealOrange,
    warmFilmLookId => context.l10n.videoEditorEffectWarmFilm,
    slideFilmLookId => context.l10n.videoEditorEffectSlideFilm,
    coolFilmLookId => context.l10n.videoEditorEffectCoolFilm,
    matteLookId => context.l10n.videoEditorEffectMatte,
    bleachBypassLookId => context.l10n.videoEditorEffectBleachBypass,
    crossProcessLookId => context.l10n.videoEditorEffectCrossProcess,
    goldenHourLookId => context.l10n.videoEditorEffectGoldenHour,
    moonlightLookId => context.l10n.videoEditorEffectMoonlight,
    silverLookId => context.l10n.videoEditorEffectSilver,
    infraredLookId => context.l10n.videoEditorEffectInfrared,
    horrorLookId => context.l10n.videoEditorEffectHorror,
    colorSplashVideoEffectId => context.l10n.videoEditorEffectColorSplash,
    cyberpunkVideoEffectId => context.l10n.videoEditorEffectCyberpunk,
    vaporwaveVideoEffectId => context.l10n.videoEditorEffectVaporwave,
    rainbowCycleVideoEffectId => context.l10n.videoEditorEffectRainbowCycle,
    introFadeVideoEffectId => context.l10n.videoEditorEffectFadeIn,
    outroFadeVideoEffectId => context.l10n.videoEditorEffectFadeOut,
    introCircleVideoEffectId => context.l10n.videoEditorEffectCircleOpen,
    outroCircleVideoEffectId => context.l10n.videoEditorEffectCircleClose,
    introCinemaVideoEffectId => context.l10n.videoEditorEffectCinemaOpen,
    outroCinemaVideoEffectId => context.l10n.videoEditorEffectCinemaClose,
    introCurtainVideoEffectId => context.l10n.videoEditorEffectCurtainOpen,
    outroCurtainVideoEffectId => context.l10n.videoEditorEffectCurtainClose,
    introFocusVideoEffectId => context.l10n.videoEditorEffectFocusIn,
    outroFocusVideoEffectId => context.l10n.videoEditorEffectFocusOut,
    introTvVideoEffectId => context.l10n.videoEditorEffectTvOn,
    outroTvVideoEffectId => context.l10n.videoEditorEffectTvOff,
    introCountdownVideoEffectId => context.l10n.videoEditorEffectCountdown,
    introGlitchVideoEffectId => context.l10n.videoEditorEffectGlitchIn,
    outroGlitchVideoEffectId => context.l10n.videoEditorEffectGlitchOut,
    introPixelateVideoEffectId => context.l10n.videoEditorEffectPixelateIn,
    outroPixelateVideoEffectId => context.l10n.videoEditorEffectPixelateOut,
    introShutterVideoEffectId => context.l10n.videoEditorEffectShutterOpen,
    outroShutterVideoEffectId => context.l10n.videoEditorEffectShutterClose,
    introBlindsVideoEffectId => context.l10n.videoEditorEffectBlindsOpen,
    outroBlindsVideoEffectId => context.l10n.videoEditorEffectBlindsClose,
    introEyesVideoEffectId => context.l10n.videoEditorEffectEyesOpen,
    outroEyesVideoEffectId => context.l10n.videoEditorEffectEyesClose,
    introInkVideoEffectId => context.l10n.videoEditorEffectInkIn,
    outroInkVideoEffectId => context.l10n.videoEditorEffectInkOut,
    introZipperVideoEffectId => context.l10n.videoEditorEffectZipperOpen,
    outroZipperVideoEffectId => context.l10n.videoEditorEffectZipperClose,
    introBurnVideoEffectId => context.l10n.videoEditorEffectBurnIn,
    outroBurnVideoEffectId => context.l10n.videoEditorEffectBurnOut,
    introFogVideoEffectId => context.l10n.videoEditorEffectFoggyGlass,
    outroFogVideoEffectId => context.l10n.videoEditorEffectFoggedUp,
    introWiperVideoEffectId => context.l10n.videoEditorEffectSnowWiper,
    outroWiperVideoEffectId => context.l10n.videoEditorEffectSnowedIn,
    introScratchCardVideoEffectId => context.l10n.videoEditorEffectScratchOff,
    outroScratchCardVideoEffectId => context.l10n.videoEditorEffectScratchCard,
    introBalloonsVideoEffectId => context.l10n.videoEditorEffectBalloonsAway,
    outroBalloonsVideoEffectId => context.l10n.videoEditorEffectBalloonWall,
    introCloudsVideoEffectId => context.l10n.videoEditorEffectCloudsPart,
    outroCloudsVideoEffectId => context.l10n.videoEditorEffectCloudsClose,
    introPetalsVideoEffectId => context.l10n.videoEditorEffectPetalsAway,
    outroPetalsVideoEffectId => context.l10n.videoEditorEffectRosePetals,
    _ => context.l10n.videoEditorEffectEcho,
  };
}

/// The localized name of the picker section [section]: an
/// [EffectShortcutSection] or an [EditorEffectCategory].
String _sectionLabel(BuildContext context, Object section) => switch (section) {
  EffectShortcutSection.onVideo =>
    context.l10n.videoEditorEffectCategoryOnVideo,
  EffectShortcutSection.recent => context.l10n.videoEditorEffectCategoryRecent,
  EffectShortcutSection.favorites =>
    context.l10n.videoEditorEffectCategoryFavorites,
  final EditorEffectCategory category => _categoryLabel(context, category),
  _ => throw ArgumentError.value(section, 'section', 'Not a picker section'),
};

/// The localized name of [category].
String _categoryLabel(
  BuildContext context,
  EditorEffectCategory category,
) => switch (category) {
  EditorEffectCategory.retro => context.l10n.videoEditorEffectCategoryRetro,
  EditorEffectCategory.art => context.l10n.videoEditorEffectCategoryArt,
  EditorEffectCategory.glitch => context.l10n.videoEditorEffectCategoryGlitch,
  EditorEffectCategory.distort => context.l10n.videoEditorEffectCategoryDistort,
  EditorEffectCategory.light => context.l10n.videoEditorEffectCategoryLight,
  EditorEffectCategory.motion => context.l10n.videoEditorEffectCategoryMotion,
  EditorEffectCategory.time => context.l10n.videoEditorEffectCategoryTime,
  EditorEffectCategory.particles =>
    context.l10n.videoEditorEffectCategoryParticles,
  EditorEffectCategory.looks => context.l10n.videoEditorEffectCategoryLooks,
  EditorEffectCategory.intro => context.l10n.videoEditorEffectCategoryIntro,
  EditorEffectCategory.outro => context.l10n.videoEditorEffectCategoryOutro,
};

/// The localized name of the built-in effect [type].
String builtInVideoEffectLabel(
  BuildContext context,
  VideoEffectType type,
) => switch (type) {
  VideoEffectType.glitch => context.l10n.videoEditorEffectGlitch,
  VideoEffectType.rgbSplit => context.l10n.videoEditorEffectRgbSplit,
  VideoEffectType.vhs => context.l10n.videoEditorEffectVhs,
  VideoEffectType.tvStatic => context.l10n.videoEditorEffectTvStatic,
  VideoEffectType.oldFilm => context.l10n.videoEditorEffectOldFilm,
  VideoEffectType.pixelate => context.l10n.videoEditorEffectPixelate,
  VideoEffectType.pixelPulse => context.l10n.videoEditorEffectPixelPulse,
  VideoEffectType.strobe => context.l10n.videoEditorEffectStrobe,
  VideoEffectType.negativeFlash => context.l10n.videoEditorEffectNegativeFlash,
  VideoEffectType.vignette => context.l10n.videoEditorEffectVignette,
  VideoEffectType.blockGlitch => context.l10n.videoEditorEffectBlockGlitch,
  VideoEffectType.filmGrain => context.l10n.videoEditorEffectFilmGrain,
  VideoEffectType.signalInterference =>
    context.l10n.videoEditorEffectSignalInterference,
  VideoEffectType.crt => context.l10n.videoEditorEffectCrt,
  VideoEffectType.shake => context.l10n.videoEditorEffectShake,
  VideoEffectType.zoomPulse => context.l10n.videoEditorEffectZoomPulse,
  VideoEffectType.mirror => context.l10n.videoEditorEffectMirror,
  VideoEffectType.kaleidoscope => context.l10n.videoEditorEffectKaleidoscope,
  VideoEffectType.splitScreen => context.l10n.videoEditorEffectSplitScreen,
  VideoEffectType.wave => context.l10n.videoEditorEffectWave,
  VideoEffectType.glow => context.l10n.videoEditorEffectGlow,
};
