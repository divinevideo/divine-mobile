// ABOUTME: The shared form for creating a series in Explore, in Library or
// ABOUTME: while posting: the name, an optional description, tags and playback.

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_series_picker/new_video_series_form_cubit.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/list_info_sheet/list_info_fields.dart';
import 'package:openvine/widgets/series/continuous_playback_switch_tile.dart';

/// The New series form: the series name, an optional description, the tags
/// every new episode starts with, and, while
/// [FeatureFlag.seriesContinuousPlayback] is on, whether the series plays as
/// one video.
///
/// Starts from what [NewVideoSeriesFormCubit] holds, so leaving the page and
/// coming back keeps what was typed.
class NewVideoSeriesForm extends StatefulWidget {
  /// Creates the form.
  const NewVideoSeriesForm({this.scrollController, this.footer, super.key});

  /// Scrolls the form; a sheet passes its own so dragging the form resizes it.
  final ScrollController? scrollController;

  /// Optional actions and visibility information for standalone creation.
  final Widget? footer;

  @override
  State<NewVideoSeriesForm> createState() => _NewVideoSeriesFormState();
}

class _NewVideoSeriesFormState extends State<NewVideoSeriesForm> {
  late final TextEditingController _name;
  late final TextEditingController _description;

  @override
  void initState() {
    super.initState();
    final typed = context.read<NewVideoSeriesFormCubit>().state;
    _name = TextEditingController(text: typed.name);
    _description = TextEditingController(text: typed.description);
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final form = context.read<NewVideoSeriesFormCubit>();
    return ListView(
      controller: widget.scrollController,
      padding: const EdgeInsets.all(16),
      children: [
        ListNameField(
          controller: _name,
          labelText: context.l10n.videoSeriesNameLabel,
          autofocus: true,
          onChanged: form.nameChanged,
        ),
        const SizedBox(height: 16),
        ListDescriptionField(
          controller: _description,
          onChanged: form.descriptionChanged,
        ),
        const _EpisodeTagsField(),
        const _ContinuousPlaybackTile(),
        if (widget.footer case final footer?) ...[
          const SizedBox(height: 16),
          footer,
        ],
      ],
    );
  }
}

class _EpisodeTagsField extends ConsumerWidget {
  const _EpisodeTagsField();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(isFeatureEnabledProvider(FeatureFlag.seriesEpisodeTags))) {
      return const SizedBox.shrink();
    }
    final tags = context.select(
      (NewVideoSeriesFormCubit form) => form.state.tags,
    );
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: ListEpisodeTagsField(
        tags: tags,
        onChanged: context.read<NewVideoSeriesFormCubit>().tagsChanged,
      ),
    );
  }
}

class _ContinuousPlaybackTile extends ConsumerWidget {
  const _ContinuousPlaybackTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offered = ref.watch(
      isFeatureEnabledProvider(FeatureFlag.seriesContinuousPlayback),
    );
    if (!offered) return const SizedBox.shrink();
    final continuous = context.select(
      (NewVideoSeriesFormCubit form) => form.state.continuous,
    );
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: ContinuousPlaybackSwitchTile(
        value: continuous,
        onChanged: (value) => context
            .read<NewVideoSeriesFormCubit>()
            .continuousChanged(continuous: value),
      ),
    );
  }
}
