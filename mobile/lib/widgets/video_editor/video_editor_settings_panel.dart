// ABOUTME: The settings panel the effects and filter editors show in their
// ABOUTME: bottom bar: a header, cards of settings and their controls.

import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoDatePicker, CupertinoDatePickerMode, DatePickerDateOrder;
import 'package:divine_ui/divine_ui.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/date_stamp.dart';
import 'package:openvine/models/video_editor/effect_setting.dart';
import 'package:openvine/screens/inbox/conversation/widgets/full_reaction_emoji_picker_sheet.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/animation_picker_components.dart';
import 'package:openvine/widgets/video_editor/video_editor_color_picker_sheet.dart';
import 'package:openvine/widgets/video_editor/video_editor_color_row.dart';
import 'package:openvine/widgets/video_editor/video_editor_settings_transition.dart';

/// A settings panel in a sub-editor's bottom bar: a row with a button back
/// to the picker and the [title], over the [children], which scroll on under
/// the system navigation bar.
///
/// Shown through a [VideoEditorSettingsTransition], the row and then each of
/// the [children] come in one after another.
class VideoEditorSettingsPanel extends StatelessWidget {
  const VideoEditorSettingsPanel({
    required this.title,
    required this.onBack,
    required this.children,
    this.hasHeaderBackground = true,
    super.key,
  });

  /// The height of the row with the back button and the title.
  static const double headerHeight = 48;

  final String title;

  /// Goes back to the picker.
  final VoidCallback onBack;

  /// The cards of the panel, top to bottom.
  final List<Widget> children;

  /// Whether the row with the back button and the title is set off by the
  /// darker band the tabs of a category picker have; off for a panel that
  /// takes the place of something without one.
  final bool hasHeaderBackground;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        VideoEditorSettingsEntrance(
          order: 0,
          child: _Header(
            title: title,
            onBack: onBack,
            hasBackground: hasHeaderBackground,
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: .fromLTRB(16, 8, 16, 16 + bottomInset),
            child: Column(
              crossAxisAlignment: .stretch,
              spacing: 8,
              children: [
                for (final (index, child) in children.indexed)
                  VideoEditorSettingsEntrance(
                    // The card keeps its place among the others by its key.
                    key: child.key,
                    order: index + 1,
                    child: child,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.onBack,
    required this.hasBackground,
  });

  final String title;
  final VoidCallback onBack;
  final bool hasBackground;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: VideoEditorSettingsPanel.headerHeight,
      ),
      child: ColoredBox(
        color: hasBackground
            ? context.vineColors.surfaceContainerHigh
            : VineTheme.transparent,
        child: Padding(
          // Without the band, the button lines up with the cards below.
          padding: hasBackground
              ? const .symmetric(horizontal: 8)
              : const .fromLTRB(16, 12, 16, 4),
          child: Row(
            spacing: hasBackground ? 4 : 12,
            children: [
              DivineIconButton(
                icon: .caretLeft,
                type: hasBackground ? .ghost : .secondary,
                size: .small,
                semanticLabel: context.l10n.commonBack,
                onPressed: onBack,
              ),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: VineTheme.titleSmallFont(
                      color: context.vineColors.onSurface,
                    ),
                    maxLines: 1,
                    overflow: .ellipsis,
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

/// A card of [settings] under its [title], each at its value in [values],
/// with a button that puts them back: enabled while [onReset] is not `null`.
///
/// Shows nothing when [settings] is empty.
class VideoEditorSettingsGroupCard extends StatelessWidget {
  const VideoEditorSettingsGroupCard({
    required this.title,
    required this.settings,
    required this.values,
    required this.onChanged,
    required this.resetLabel,
    required this.onReset,
    this.onShuffle,
    this.onPickEmoji,
    this.onPickingFromPicture,
    super.key,
  });

  final String title;

  /// The settings the card shows, top to bottom.
  final List<EffectSetting> settings;

  /// The value of each setting, as it is stored, by its key.
  final EffectSettingValues values;

  /// Sets the setting stored under the key to the value.
  final void Function(String key, Object value) onChanged;

  /// Gives the setting stored under the key a new random arrangement.
  final ValueChanged<String>? onShuffle;

  /// Sets the emoji setting stored under the key to the emoji; see
  /// [EffectEmojiSetting].
  final void Function(String key, String emoji)? onPickEmoji;

  /// Told `true` when the Pick color sheet of a colour the effect looks for
  /// in the picture opens, and `false` when it closes; see
  /// [EffectColorSetting.picksFromPicture].
  final ValueChanged<bool>? onPickingFromPicture;

  final String resetLabel;
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    if (settings.isEmpty) return const SizedBox.shrink();
    return VideoEditorSettingsCard(
      child: Padding(
        padding: const .symmetric(vertical: 16),
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: 8,
          children: [
            Padding(
              padding: const .symmetric(horizontal: 16),
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  style: VineTheme.titleSmallFont(
                    color: context.vineColors.onSurface,
                  ),
                ),
              ),
            ),
            for (final setting in settings)
              VideoEditorSettingControl(
                key: ValueKey(setting.key),
                setting: setting,
                value: values[setting.key] ?? setting.defaultParam,
                values: values,
                onChanged: (value) => onChanged(setting.key, value),
                onShuffle: onShuffle == null
                    ? null
                    : () => onShuffle!(setting.key),
                onPickEmoji: onPickEmoji == null
                    ? null
                    : (emoji) => onPickEmoji!(setting.key, emoji),
                onPickingFromPicture: onPickingFromPicture,
              ),
            Padding(
              padding: const .symmetric(horizontal: 16),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: DivineButton(
                  label: resetLabel,
                  leadingIcon: DivineIconName.arrowCounterClockwise,
                  size: .small,
                  type: .secondary,
                  onPressed: onReset,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What [label] is called.
String effectSettingLabel(
  AppLocalizations l10n,
  EffectSettingLabel label,
) => switch (label) {
  EffectSettingLabel.duration => l10n.videoEditorEffectHitDuration,
  EffectSettingLabel.repeat => l10n.videoEditorEffectHitRepeat,
  EffectSettingLabel.interval => l10n.videoEditorEffectHitInterval,
  EffectSettingLabel.horizontal => l10n.videoEditorEffectHitHorizontal,
  EffectSettingLabel.vertical => l10n.videoEditorEffectHitVertical,
  EffectSettingLabel.reach => l10n.videoEditorEffectHitReach,
  EffectSettingLabel.size => l10n.videoEditorDropsSizeLabel,
  EffectSettingLabel.shake => l10n.videoEditorEffectHitShake,
  EffectSettingLabel.punch => l10n.videoEditorEffectHitPunch,
  EffectSettingLabel.fringes => l10n.videoEditorDropsFringesLabel,
  EffectSettingLabel.color => l10n.videoEditorTuneColor,
  EffectSettingLabel.count => l10n.videoEditorDropsCountLabel,
  EffectSettingLabel.speed => l10n.videoEditorDropsSpeedLabel,
  EffectSettingLabel.frost => l10n.videoEditorDropsFrostLabel,
  EffectSettingLabel.shuffle => l10n.videoEditorDropsShuffle,
  EffectSettingLabel.focus => l10n.videoEditorEffectSettingFocus,
  EffectSettingLabel.width => l10n.videoEditorEffectSettingWidth,
  EffectSettingLabel.direction => l10n.videoEditorEffectSettingDirection,
  EffectSettingLabel.spacing => l10n.videoEditorEffectSettingSpacing,
  EffectSettingLabel.angle => l10n.videoEditorEffectSettingAngle,
  EffectSettingLabel.hue => l10n.videoEditorEffectSettingHue,
  EffectSettingLabel.length => l10n.videoEditorEffectSettingLength,
  EffectSettingLabel.sensitivity => l10n.videoEditorEffectSettingSensitivity,
  EffectSettingLabel.position => l10n.videoEditorEffectSettingPosition,
  EffectSettingLabel.wind => l10n.videoEditorEffectSettingWind,
  EffectSettingLabel.dotSize => l10n.videoEditorEffectSettingDotSize,
  EffectSettingLabel.outline => l10n.videoEditorEffectSettingOutline,
  EffectSettingLabel.depth => l10n.videoEditorEffectSettingDepth,
  EffectSettingLabel.levels => l10n.videoEditorEffectSettingLevels,
  EffectSettingLabel.pixelSize => l10n.videoEditorEffectSettingPixelSize,
  EffectSettingLabel.offset => l10n.videoEditorEffectSettingOffset,
  EffectSettingLabel.brushSize => l10n.videoEditorEffectSettingBrushSize,
  EffectSettingLabel.density => l10n.videoEditorEffectSettingDensity,
  EffectSettingLabel.grain => l10n.videoEditorEffectSettingGrain,
  EffectSettingLabel.grid => l10n.videoEditorEffectSettingGrid,
  EffectSettingLabel.layers => l10n.videoEditorEffectSettingLayers,
  EffectSettingLabel.shadow => l10n.videoEditorEffectSettingShadow,
  EffectSettingLabel.firstInk => l10n.videoEditorEffectSettingFirstInk,
  EffectSettingLabel.secondInk => l10n.videoEditorEffectSettingSecondInk,
  EffectSettingLabel.leftLight => l10n.videoEditorEffectSettingLeftLight,
  EffectSettingLabel.rightLight => l10n.videoEditorEffectSettingRightLight,
  EffectSettingLabel.colors => l10n.videoEditorEffectSettingColors,
  EffectSettingLabel.originalColors =>
    l10n.videoEditorEffectSettingOriginalColors,
  EffectSettingLabel.singleColor => l10n.videoEditorEffectSettingSingleColor,
  EffectSettingLabel.circle => l10n.videoEditorShapeMaskCircle,
  EffectSettingLabel.heart => l10n.videoEditorShapeMaskHeart,
  EffectSettingLabel.star => l10n.videoEditorShapeMaskStar,
  EffectSettingLabel.triangle => l10n.videoEditorShapeMaskTriangle,
  EffectSettingLabel.diamond => l10n.videoEditorShapeMaskDiamond,
  EffectSettingLabel.hexagon => l10n.videoEditorShapeMaskHexagon,
  EffectSettingLabel.loop => l10n.videoEditorEffectSettingLoop,
  EffectSettingLabel.delay => l10n.videoEditorEffectSettingDelay,
  EffectSettingLabel.down => l10n.videoEditorEffectSettingDown,
  EffectSettingLabel.up => l10n.videoEditorEffectSettingUp,
  EffectSettingLabel.right => l10n.videoEditorEffectSettingRight,
  EffectSettingLabel.left => l10n.videoEditorEffectSettingLeft,
  EffectSettingLabel.frequency => l10n.videoEditorEffectSettingFrequency,
  EffectSettingLabel.distance => l10n.videoEditorEffectSettingDistance,
  EffectSettingLabel.scanlines => l10n.videoEditorEffectSettingScanlines,
  EffectSettingLabel.grainSize => l10n.videoEditorEffectSettingGrainSize,
  EffectSettingLabel.sepia => l10n.videoEditorEffectSettingSepia,
  EffectSettingLabel.flicker => l10n.videoEditorEffectSettingFlicker,
  EffectSettingLabel.glow => l10n.videoEditorEffectSettingGlow,
  EffectSettingLabel.vignette => l10n.videoEditorEffectSettingVignette,
  EffectSettingLabel.tempo => l10n.videoEditorEffectSettingTempo,
  EffectSettingLabel.wavelength => l10n.videoEditorEffectSettingWavelength,
  EffectSettingLabel.recLight => l10n.videoEditorEffectSettingRecLight,
  EffectSettingLabel.dateStamp => l10n.videoEditorEffectSettingDateStamp,
  EffectSettingLabel.date => l10n.videoEditorEffectSettingDate,
  EffectSettingLabel.dateFormat => l10n.videoEditorEffectSettingDateFormat,
  EffectSettingLabel.time => l10n.videoEditorEffectSettingTime,
  EffectSettingLabel.lightShade => l10n.videoEditorEffectSettingLightShade,
  EffectSettingLabel.darkShade => l10n.videoEditorEffectSettingDarkShade,
  EffectSettingLabel.range => l10n.videoEditorEffectSettingRange,
  EffectSettingLabel.softness => l10n.videoEditorEffectSettingSoftness,
  EffectSettingLabel.shape => l10n.videoEditorEffectSettingShape,
  EffectSettingLabel.emoji => l10n.videoEditorEffectSettingEmoji,
  EffectSettingLabel.roll => l10n.videoEditorEffectSettingRoll,
  EffectSettingLabel.brightness => l10n.videoEditorTuneBrightness,
  EffectSettingLabel.contrast => l10n.videoEditorTuneContrast,
  EffectSettingLabel.saturation => l10n.videoEditorTuneSaturation,
  EffectSettingLabel.exposure => l10n.videoEditorTuneExposure,
  EffectSettingLabel.fade => l10n.videoEditorTuneFade,
  EffectSettingLabel.temperature => l10n.videoEditorTuneTemperature,
  EffectSettingLabel.tint => l10n.videoEditorTuneTint,
  EffectSettingLabel.strength => l10n.videoEditorEffectSettingStrength,
  EffectSettingLabel.horizontalOption =>
    l10n.videoEditorEffectSettingHorizontal,
  EffectSettingLabel.verticalOption => l10n.videoEditorEffectSettingVertical,
  EffectSettingLabel.clockwise => l10n.videoEditorEffectSettingClockwise,
  EffectSettingLabel.anticlockwise =>
    l10n.videoEditorEffectSettingAnticlockwise,
  EffectSettingLabel.zoomIn => l10n.videoEditorEffectSettingZoomIn,
  EffectSettingLabel.zoomOut => l10n.videoEditorEffectSettingZoomOut,
};

/// The control of one [setting] at [value], as it is stored: a slider, a
/// colour row, a switch, a row of options, a shuffle button, a date wheel, a
/// row of ways to write a date or a row of emoji.
///
/// [onChanged] gets the new value as it is stored; [onShuffle] runs when a
/// shuffle button is tapped, and [onPickEmoji] gets the emoji picked in a row
/// of emoji, whose picture the owner draws. [values] holds the other settings of the same
/// effect, by key: a row of ways to write a date shows each with the date
/// stored under [EffectSettingKeys.date]. [onPickingFromPicture] hears when
/// the Pick color sheet of a colour the effect looks for in the picture opens
/// (`true`) and closes (`false`); see [EffectColorSetting.picksFromPicture].
class VideoEditorSettingControl extends StatelessWidget {
  const VideoEditorSettingControl({
    required this.setting,
    required this.value,
    required this.onChanged,
    this.onShuffle,
    this.onPickEmoji,
    this.onPickingFromPicture,
    this.values = const {},
    super.key,
  });

  final EffectSetting setting;
  final Object value;
  final ValueChanged<Object> onChanged;
  final VoidCallback? onShuffle;
  final ValueChanged<String>? onPickEmoji;
  final ValueChanged<bool>? onPickingFromPicture;
  final EffectSettingValues values;

  /// The keys a date and the way it is written are stored under, which
  /// each control reads the other from; the catalog's
  /// `EffectSettingKeys.date` and `EffectSettingKeys.dateFormat`.
  static const _dateKey = 'date';
  static const _dateFormatKey = 'dateFormat';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final label = effectSettingLabel(l10n, setting.label);
    const padding = EdgeInsets.symmetric(horizontal: 16);
    return switch (setting) {
      final EffectSliderSetting slider => Padding(
        padding: padding,
        child: _SettingsSlider(
          label: label,
          value: slider.valueOf(value),
          min: slider.min,
          max: slider.max,
          divisions: slider.divisions,
          format: switch (slider.unit) {
            EffectSliderUnit.share => null,
            EffectSliderUnit.count => (value) => '${value.round()}',
            EffectSliderUnit.seconds =>
              (value) => l10n.videoEditorEffectSeconds(
                NumberFormat.decimalPattern(l10n.localeName).format(value),
              ),
            EffectSliderUnit.degrees => (value) => '${value.round()}°',
          },
          onChanged: (value) => onChanged(slider.paramOf(value)),
        ),
      ),
      EffectColorSetting(:final picksFromPicture) => _ColorControl(
        label: label,
        color: colorFromArgb32(value as int),
        onChanged: (color) => onChanged(color.toARGB32()),
        onPicking: picksFromPicture ? onPickingFromPicture : null,
      ),
      final EffectToggleSetting toggle => DivineSwitchTile(
        title: label,
        subtitle: value == true
            ? null
            : switch (toggle.offHint) {
                EffectSettingHint.once => l10n.videoEditorEffectHitOnce,
                null => null,
              },
        value: value == true,
        onChanged: onChanged,
      ),
      final EffectChoiceSetting choice => Padding(
        padding: padding,
        child: VideoEditorChoiceControl(
          label: label,
          choices: [
            for (final option in choice.choices)
              (
                value: option.value,
                label: effectSettingLabel(l10n, option.label),
              ),
          ],
          selected: value as int,
          onChanged: onChanged,
        ),
      ),
      EffectDateSetting() => _DateControl(
        label: label,
        day: value as int,
        order: switch (values[_dateFormatKey]) {
          final int index when index < DateStampLayout.values.length =>
            DateStampLayout.values[index].order,
          _ => null,
        },
        onChanged: onChanged,
      ),
      EffectTimeSetting() => _TimeControl(
        label: label,
        second: value as int,
        onChanged: onChanged,
      ),
      EffectDateFormatSetting() => Padding(
        padding: padding,
        child: VideoEditorChoiceControl(
          label: label,
          choices: [
            for (final layout in DateStampLayout.values)
              if (layout.text(values[_dateKey] as int? ?? 0) case final sample?)
                (value: layout.index, label: sample),
          ],
          selected: value as int,
          onChanged: onChanged,
        ),
      ),
      EffectShuffleSetting() => Padding(
        padding: padding,
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: DivineButton(
            label: label,
            leadingIcon: DivineIconName.arrowsClockwise,
            size: .small,
            type: .secondary,
            onPressed: onShuffle,
          ),
        ),
      ),
      EffectEmojiSetting() => Padding(
        padding: padding,
        child: _EmojiControl(
          label: label,
          selected: EffectEmojiSetting.textOf(value),
          onPicked: onPickEmoji,
        ),
      ),
    };
  }
}

/// A labelled row of emoji to pick from, the [selected] one marked and
/// first when it is none of [_quickPicks], and a button to the full emoji
/// picker.
class _EmojiControl extends StatelessWidget {
  const _EmojiControl({
    required this.label,
    required this.selected,
    required this.onPicked,
  });

  /// The emoji offered without opening the full picker.
  static const _quickPicks = <String>[
    EffectEmojiSetting.defaultEmoji,
    '❤️',
    '🎉',
    '🔥',
    '⭐',
    '🍕',
    '🌸',
    '👻',
  ];

  final String label;
  final String selected;

  /// Gets the picked emoji; `null` disables the row.
  final ValueChanged<String>? onPicked;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final onPicked = this.onPicked;
    Future<void> pickMore() async {
      final picked = await FullReactionEmojiPickerSheet.show(context: context);
      if (picked != null && picked.isNotEmpty) onPicked?.call(picked);
    }

    return Column(
      crossAxisAlignment: .start,
      spacing: 8,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            style: VineTheme.bodyMediumFont(color: colors.onSurface),
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final emoji in [
              if (!_quickPicks.contains(selected)) selected,
              ..._quickPicks,
            ])
              AnimationPickerChip(
                selected: emoji == selected,
                onTap: onPicked == null ? null : () => onPicked(emoji),
                semanticLabel: '$label: $emoji',
                child: ExcludeSemantics(
                  child: Text(
                    emoji,
                    maxLines: 1,
                    style: VineTheme.titleMediumFont(color: colors.onSurface),
                  ),
                ),
              ),
            AnimationPickerChip(
              selected: false,
              onTap: onPicked == null ? null : pickMore,
              semanticLabel: context.l10n.videoEditorEffectSettingMoreEmoji,
              child: DivineIcon(
                icon: DivineIconName.plus,
                color: colors.secondaryText,
                size: 20,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The editor palette with a button to the custom colour picker.
class _ColorControl extends StatelessWidget {
  const _ColorControl({
    required this.label,
    required this.color,
    required this.onChanged,
    this.onPicking,
  });

  final String label;
  final Color color;
  final ValueChanged<Color> onChanged;

  /// Told `true` while the Pick color sheet is open and `false` once it
  /// closes, or `null` when nobody needs to know.
  final ValueChanged<bool>? onPicking;

  @override
  Widget build(BuildContext context) {
    Future<void> pickColor() async {
      onPicking?.call(true);
      final Color? picked;
      try {
        picked = await showFullColorPicker(context, initialColor: color);
      } finally {
        onPicking?.call(false);
      }
      if (picked != null) onChanged(picked);
    }

    return Column(
      crossAxisAlignment: .stretch,
      spacing: 8,
      children: [
        // The row announces its label itself.
        ExcludeSemantics(
          child: Padding(
            padding: const .symmetric(horizontal: 16),
            child: Text(
              label,
              style: VineTheme.bodyMediumFont(
                color: context.vineColors.onSurface,
              ),
            ),
          ),
        ),
        VideoEditorColorRow(
          selected: color,
          onSelected: onChanged,
          onCustom: pickColor,
          padding: const .symmetric(horizontal: 16),
          semanticLabel: label,
        ),
      ],
    );
  }
}

/// A labelled row of options, the [selected] one marked.
class VideoEditorChoiceControl extends StatelessWidget {
  const VideoEditorChoiceControl({
    required this.label,
    required this.choices,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final String label;

  /// The options, each the value it stores and what it is called.
  final List<({int value, String label})> choices;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return Column(
      crossAxisAlignment: .start,
      spacing: 8,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            style: VineTheme.bodyMediumFont(color: colors.onSurface),
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final choice in choices)
              AnimationPickerChip(
                selected: choice.value == selected,
                onTap: () => onChanged(choice.value),
                semanticLabel: '$label: ${choice.label}',
                child: ExcludeSemantics(
                  child: Text(
                    choice.label,
                    maxLines: 1,
                    style: VineTheme.labelMediumFont(
                      color: choice.value == selected
                          ? colors.accentBrand
                          : colors.secondaryText,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// A labelled wheel to pick a day on, between [minDateStampDay] and
/// [maxDateStampDay], its columns in [order] when it is set and in the
/// locale's order otherwise.
///
/// The wheel reads its start only once, so it starts over when [day] changes
/// from outside, as a reset does, but not while it is turned.
class _DateControl extends StatefulWidget {
  const _DateControl({
    required this.label,
    required this.day,
    required this.order,
    required this.onChanged,
  });

  final String label;

  /// The day, as [dateStampDayOf] gives it; one that is none shows today.
  final int day;

  final DateStampOrder? order;

  final ValueChanged<Object> onChanged;

  @override
  State<_DateControl> createState() => _DateControlState();
}

class _DateControlState extends State<_DateControl> {
  /// The day the wheel last reported.
  int? _turnedTo;

  /// Bumped to start the wheel over.
  int _start = 0;

  @override
  void didUpdateWidget(_DateControl oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.day != oldWidget.day && widget.day != _turnedTo) _start++;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final today = DateTime.now();
    final shown =
        dateStampDateOf(widget.day) ??
        DateTime(today.year, today.month, today.day);
    return Column(
      crossAxisAlignment: .stretch,
      spacing: 8,
      children: [
        ExcludeSemantics(
          child: Padding(
            padding: const .symmetric(horizontal: 16),
            child: Text(
              widget.label,
              style: VineTheme.bodyMediumFont(color: colors.onSurface),
            ),
          ),
        ),
        Semantics(
          label: widget.label,
          container: true,
          child: SizedBox(
            height: 160,
            child: CupertinoDatePicker(
              key: ValueKey((_start, widget.order)),
              mode: CupertinoDatePickerMode.date,
              dateOrder: switch (widget.order) {
                DateStampOrder.dayMonthYear => DatePickerDateOrder.dmy,
                DateStampOrder.monthDayYear => DatePickerDateOrder.mdy,
                DateStampOrder.yearMonthDay => DatePickerDateOrder.ymd,
                null => null,
              },
              initialDateTime: shown,
              minimumDate: dateStampDateOf(minDateStampDay),
              maximumDate: dateStampDateOf(maxDateStampDay),
              backgroundColor: colors.surfaceContainer,
              onDateTimeChanged: (date) {
                final day = dateStampDayOf(date);
                _turnedTo = day;
                widget.onChanged(day);
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// A labelled wheel to pick a time of day on, in hours and minutes of a
/// 24-hour clock, as a date stamp writes it. The seconds [second] holds stay
/// as they are, so the clock keeps the second the video was recorded at.
///
/// The wheel reads its start only once, so it starts over when [second]
/// changes from outside, as a reset does, but not while it is turned.
class _TimeControl extends StatefulWidget {
  const _TimeControl({
    required this.label,
    required this.second,
    required this.onChanged,
  });

  final String label;

  /// The time of day, as [dateStampSecondOf] gives it.
  final int second;

  final ValueChanged<Object> onChanged;

  @override
  State<_TimeControl> createState() => _TimeControlState();
}

class _TimeControlState extends State<_TimeControl> {
  /// The time the wheel last reported.
  int? _turnedTo;

  /// Bumped to start the wheel over.
  int _start = 0;

  @override
  void didUpdateWidget(_TimeControl oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.second != oldWidget.second && widget.second != _turnedTo) {
      _start++;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final second = widget.second % dateStampSecondsPerDay;
    return Column(
      crossAxisAlignment: .stretch,
      spacing: 8,
      children: [
        ExcludeSemantics(
          child: Padding(
            padding: const .symmetric(horizontal: 16),
            child: Text(
              widget.label,
              style: VineTheme.bodyMediumFont(color: colors.onSurface),
            ),
          ),
        ),
        Semantics(
          label: widget.label,
          container: true,
          child: SizedBox(
            height: 160,
            child: CupertinoDatePicker(
              key: ValueKey(_start),
              mode: CupertinoDatePickerMode.time,
              use24hFormat: true,
              initialDateTime: DateTime(
                2000,
                1,
                1,
                second ~/ 3600,
                second ~/ 60 % 60,
              ),
              backgroundColor: colors.surfaceContainer,
              onDateTimeChanged: (time) {
                final turned =
                    time.hour * 3600 + time.minute * 60 + second % 60;
                _turnedTo = turned;
                widget.onChanged(turned);
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// A rounded card a group of settings sits on.
class VideoEditorSettingsCard extends StatelessWidget {
  const VideoEditorSettingsCard({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.vineColors.surfaceContainer,
        borderRadius: .circular(16),
      ),
      // The tiles' ink needs a surface of its own.
      child: Material(type: MaterialType.transparency, child: child),
    );
  }
}

/// A labelled slider of an effect's settings, with its value on the right:
/// a share from 0 to 100 unless [format] says otherwise.
class _SettingsSlider extends StatelessWidget {
  const _SettingsSlider({
    required this.label,
    required this.value,
    required this.onChanged,
    this.format,
    this.min = 0,
    this.max = 1,
    this.divisions,
  });

  final String label;
  final double value;
  final ValueChanged<double> onChanged;

  /// Writes the value, for the eye and for screen readers alike.
  final String Function(double value)? format;
  final double min;
  final double max;
  final int? divisions;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      children: [
        // The slider announces its label and value itself.
        ExcludeSemantics(
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: VineTheme.bodyMediumFont(
                    color: context.vineColors.onSurface,
                  ),
                ),
              ),
              Text(
                format?.call(value) ?? '${(value * 100).round()}',
                style: VineTheme.bodyMediumFont(
                  color: context.vineColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        DivineSlider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          semanticLabel: label,
          semanticValue: format,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
