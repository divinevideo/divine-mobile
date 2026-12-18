// ABOUTME: The New series page of the series sheet: a required name, a
// ABOUTME: description, and one-video playback. Nothing is created until posting.

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_series_picker/new_video_series_form_cubit.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/list_info_sheet/list_info_fields.dart';
import 'package:openvine/widgets/series/continuous_playback_switch_tile.dart';

/// The New series form: the series name, an optional description, and,
/// while [FeatureFlag.seriesContinuousPlayback] is on, whether the series
/// plays as one video.
///
/// Starts from what [NewVideoSeriesFormCubit] holds, so leaving the page and
/// coming back keeps what was typed.
class NewVideoSeriesForm extends StatefulWidget {
  /// Creates the form.
  const NewVideoSeriesForm({this.scrollController, super.key});

  /// Scrolls the form; a sheet passes its own so dragging the form resizes it.
  final ScrollController? scrollController;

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
        const _ContinuousPlaybackTile(),
      ],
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
