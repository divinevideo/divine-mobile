// ABOUTME: The settings of the picked video effect, shown in the effects
// ABOUTME: editor's bottom bar in place of the effects picker.

import 'package:collection/collection.dart' show DeepCollectionEquality;
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/audio_visualizer/video_editor_audio_visualizer_cubit.dart';
import 'package:openvine/blocs/video_editor/effects_editor/video_editor_effects_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/effect_setting.dart';
import 'package:openvine/models/video_editor/effect_settings_catalog.dart';
import 'package:openvine/models/video_editor/effect_sound_band.dart';
import 'package:openvine/widgets/video_editor/effects_editor/video_editor_effects_bottom_bar.dart';
import 'package:openvine/widgets/video_editor/video_editor_settings_panel.dart';

/// The settings of the picked effect: whether it fires on the beat, whether
/// its centre follows an object, then one card per [EffectSettingGroup] of
/// the settings [effectSettingsOf] lists for it, each only for an effect it
/// applies to, and last which part of the sound it follows.
///
/// It fills the bottom bar of the effects editor, under a row with a button
/// back to the effects picker, and scrolls on under the system navigation
/// bar.
class VideoEditorEffectSettingsPanel extends StatelessWidget {
  const VideoEditorEffectSettingsPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final type = context.select(
      (VideoEditorEffectsCubit c) => c.state.selectedType,
    );
    if (type == null) return const SizedBox.shrink();
    return VideoEditorSettingsPanel(
      title: context.l10n.videoEditorEffectSettingsTitle(
        videoEffectLabel(context, type),
      ),
      onBack: () =>
          context.read<VideoEditorEffectsCubit>().setSettingsOpen(open: false),
      children: [
        if (type.supportsOnBeat) const _OnBeatTile(),
        const _FollowsObjectTile(),
        for (final group in EffectSettingGroup.values)
          _SettingsGroup(group: group),
        if (type.canFollowSound) const _FollowSoundTile(),
      ],
    );
  }
}

/// What finding the beats for an effect on the beat came to, for the line
/// under the switch, or `null` when there is nothing to say.
String? onBeatStatusLabel(
  AppLocalizations l10n,
  VideoEditorEffectsState state,
) {
  if (!state.selectionOnBeat) return null;
  return switch (state.beatStatus) {
    VideoEditorBeatStatus.idle => null,
    VideoEditorBeatStatus.loading => l10n.videoEditorEffectsOnBeatFinding,
    VideoEditorBeatStatus.noSound => l10n.videoEditorEffectsOnBeatNoSound,
    VideoEditorBeatStatus.failed => l10n.videoEditorEffectsOnBeatNoBeat,
    VideoEditorBeatStatus.ready =>
      state.beats.isEmpty ? l10n.videoEditorEffectsOnBeatNoBeat : null,
  };
}

/// Fires the picked effect on the beat of the music, with a line saying when
/// there is no beat to follow.
class _OnBeatTile extends StatelessWidget {
  const _OnBeatTile();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final onBeat = context.select(
      (VideoEditorEffectsCubit c) => c.state.onBeat,
    );
    final status = context.select(
      (VideoEditorEffectsCubit c) => onBeatStatusLabel(l10n, c.state),
    );
    return BlocListener<VideoEditorEffectsCubit, VideoEditorEffectsState>(
      // Finding the beat ends somewhere the screen reader would not notice:
      // say so when there turns out to be nothing to follow.
      listenWhen: (previous, current) =>
          onBeatStatusLabel(l10n, previous) !=
              onBeatStatusLabel(l10n, current) &&
          current.beatStatus != VideoEditorBeatStatus.loading &&
          onBeatStatusLabel(l10n, current) != null,
      listener: (context, state) => SemanticsService.sendAnnouncement(
        View.of(context),
        onBeatStatusLabel(l10n, state)!,
        Directionality.of(context),
      ),
      child: VideoEditorSettingsCard(
        child: DivineSwitchTile(
          title: l10n.videoEditorEffectsOnBeat,
          subtitle: status,
          value: onBeat,
          onChanged: (value) =>
              context.read<VideoEditorEffectsCubit>().setOnBeat(onBeat: value),
        ),
      ),
    );
  }
}

/// Says the centre of the picked effect follows the object the user framed,
/// in place of the sliders that would move it, with a button that stops it
/// following; nothing while it follows none.
class _FollowsObjectTile extends StatelessWidget {
  const _FollowsObjectTile();

  @override
  Widget build(BuildContext context) {
    final follows = context.select(
      (VideoEditorEffectsCubit c) => c.state.selectionCenterPath != null,
    );
    if (!follows) return const SizedBox.shrink();
    final l10n = context.l10n;
    return VideoEditorSettingsCard(
      child: Padding(
        padding: const .all(16),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: Text(
                l10n.videoEditorEffectFollowsFramed,
                style: VineTheme.titleMediumFont(
                  color: context.vineColors.primaryText,
                ),
              ),
            ),
            DivineButton(
              label: l10n.videoEditorEffectStopFollowing,
              type: .secondary,
              size: .small,
              onPressed: () =>
                  context.read<VideoEditorEffectsCubit>().stopFollowing(),
            ),
          ],
        ),
      ),
    );
  }
}

/// What reading the sound for an effect that follows it came to, for the line
/// under its choices, or `null` when there is nothing to say: [band] is the
/// part the picked effect follows, and [status] where reading the sound
/// stands.
String? followSoundStatusLabel(
  AppLocalizations l10n,
  EffectSoundBand? band,
  VideoEditorAudioLevelStatus status,
) {
  if (band == null) return null;
  return switch (status) {
    VideoEditorAudioLevelStatus.idle ||
    VideoEditorAudioLevelStatus.ready => null,
    VideoEditorAudioLevelStatus.loading =>
      l10n.videoEditorEffectsFollowSoundListening,
    VideoEditorAudioLevelStatus.noSound => l10n.videoEditorEffectsOnBeatNoSound,
    VideoEditorAudioLevelStatus.failed =>
      l10n.videoEditorEffectsFollowSoundFailed,
  };
}

/// Lets the picked effect grow and shrink with how loud a part of the
/// video's sound is, with a line saying when there is no sound to follow.
class _FollowSoundTile extends StatelessWidget {
  const _FollowSoundTile();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final band = context.select(
      (VideoEditorEffectsCubit c) => c.state.soundBand,
    );
    final status = context.select(
      (VideoEditorAudioVisualizerCubit c) =>
          followSoundStatusLabel(l10n, band, c.state.status),
    );
    return BlocListener<
      VideoEditorAudioVisualizerCubit,
      VideoEditorAudioVisualizerState
    >(
      // Reading the sound ends somewhere the screen reader would not notice:
      // say so when there turns out to be nothing to follow.
      listenWhen: (previous, current) =>
          followSoundStatusLabel(l10n, band, previous.status) !=
              followSoundStatusLabel(l10n, band, current.status) &&
          current.status != VideoEditorAudioLevelStatus.loading &&
          followSoundStatusLabel(l10n, band, current.status) != null,
      listener: (context, state) => SemanticsService.sendAnnouncement(
        View.of(context),
        followSoundStatusLabel(l10n, band, state.status)!,
        Directionality.of(context),
      ),
      child: VideoEditorSettingsCard(
        child: Padding(
          padding: const .all(16),
          child: Column(
            crossAxisAlignment: .start,
            spacing: 8,
            children: [
              VideoEditorChoiceControl(
                label: l10n.videoEditorEffectsFollowSound,
                choices: [
                  (value: 0, label: l10n.videoEditorEffectsFollowSoundOff),
                  for (final option in EffectSoundBand.values)
                    (
                      value: option.param,
                      label: switch (option) {
                        .whole => l10n.videoEditorEffectsFollowSoundWhole,
                        .bass => l10n.videoEditorEffectsFollowSoundBass,
                        .mids => l10n.videoEditorEffectsFollowSoundMids,
                        .highs => l10n.videoEditorEffectsFollowSoundHighs,
                      },
                    ),
                ],
                selected: band?.param ?? 0,
                onChanged: (value) => context
                    .read<VideoEditorEffectsCubit>()
                    .setSoundBand(EffectSoundBand.of(value)),
              ),
              if (status != null)
                Text(
                  status,
                  style: VineTheme.bodyMediumFont(
                    color: context.vineColors.mutedText,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The settings that place an effect's centre, which a centre following an
/// object leaves out.
const Set<String> _centerKeys = {
  EffectSettingKeys.centerX,
  EffectSettingKeys.centerY,
};

/// The settings of the picked effect in [group], on one card under its
/// title, with a button that puts them back to their defaults. While the
/// effect's centre follows an object, the ones that would place it are left
/// out.
class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.group});

  final EffectSettingGroup group;

  @override
  Widget build(BuildContext context) {
    final type = context.select(
      (VideoEditorEffectsCubit c) => c.state.selectedType,
    );
    // The overrides only change when a setting does, so the cards rebuild no
    // more often than that.
    final overrides = context.select(
      (VideoEditorEffectsCubit c) => c.state.settingValues,
    );
    final onBeat = context.select(
      (VideoEditorEffectsCubit c) => c.state.selectionOnBeat,
    );
    final dateStamp = context.select(
      (VideoEditorEffectsCubit c) => c.state.dateStamp,
    );
    final emojiImages = context.select(
      (VideoEditorEffectsCubit c) => c.state.emojiImages,
    );
    // While the centre follows an object, its sliders would not move it.
    final followsObject = context.select(
      (VideoEditorEffectsCubit c) => c.state.selectionCenterPath != null,
    );
    if (type == null) return const SizedBox.shrink();
    final values = effectSettingValuesOf(
      type,
      overrides,
      dateStamp: dateStamp,
      emojiImages: emojiImages,
    );
    final starts = effectSettingStartsOf(
      type,
      dateStamp: dateStamp,
      emojiImages: emojiImages,
    );
    final settings = [
      for (final setting in effectSettingsOf(type))
        if (setting.group == group &&
            !(followsObject && _centerKeys.contains(setting.key)))
          setting,
    ];
    final visible = [
      for (final setting in settings)
        if (setting.isShown(values, onBeat: onBeat)) setting,
    ];
    if (visible.isEmpty) return const SizedBox.shrink();
    final changed = settings.any(
      (setting) => !const DeepCollectionEquality().equals(
        values[setting.key],
        starts[setting.key],
      ),
    );
    final l10n = context.l10n;
    final cubit = context.read<VideoEditorEffectsCubit>();
    return VideoEditorSettingsGroupCard(
      title: switch (group) {
        EffectSettingGroup.timing => l10n.videoEditorEffectTimingTitle,
        EffectSettingGroup.look => l10n.videoEditorEffectLookTitle,
        EffectSettingGroup.motion => l10n.videoEditorEffectMotionTitle,
      },
      settings: visible,
      values: values,
      onChanged: cubit.setSetting,
      onShuffle: cubit.shuffle,
      onPickEmoji: cubit.pickEmoji,
      onPickingFromPicture: (picking) =>
          cubit.setPickingFromPicture(picking: picking),
      resetLabel: switch (group) {
        EffectSettingGroup.timing => l10n.videoEditorEffectTimingReset,
        EffectSettingGroup.look => l10n.videoEditorEffectLookReset,
        EffectSettingGroup.motion => l10n.videoEditorEffectMotionReset,
      },
      onReset: changed ? () => cubit.resetSettings(group) : null,
    );
  }
}
