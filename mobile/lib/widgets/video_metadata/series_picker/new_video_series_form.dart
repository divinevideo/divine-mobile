// ABOUTME: The shared form for creating a series in Explore, in Library or
// ABOUTME: while posting: the name, an optional description and tags.

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_series_picker/new_video_series_form_cubit.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/list_info_sheet/list_info_fields.dart';

/// The New series form: the series name, an optional description, and the
/// tags every new episode starts with.
///
/// Starts from what [NewVideoSeriesFormCubit] holds, so leaving the page and
/// coming back keeps what was typed.
class NewVideoSeriesForm extends StatefulWidget {
  /// Fills the space above the keyboard in Explore and Library.
  const NewVideoSeriesForm({this.scrollController, this.footer, super.key})
    : _fitFields = false;

  /// Fits the posting picker to the fields and lifts them above the keyboard.
  const NewVideoSeriesForm.forPicker({
    this.scrollController,
    this.footer,
    super.key,
  }) : _fitFields = true;

  final bool _fitFields;

  /// Scrolls the fields when the sheet is shorter than they are, and tells
  /// a sheet that fits itself to them how tall they are.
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
        if (widget.footer case final footer?) ...[
          const SizedBox(height: 16),
          footer,
        ],
      ),
      const _ContinuousPlaybackTile(),
      if (widget.footer case final footer?) ...[
        const SizedBox(height: 16),
        footer,
      ],
    ];
    // Explore gives the form the sheet's controller. The entire viewport,
    // including the space below the fields, must take part in the drag.
    if (!widget._fitFields) {
      return ListView(
        controller: widget.scrollController,
        padding: const EdgeInsets.all(16),
        children: fields,
      );
    }
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        controller: widget.scrollController,
        padding: const EdgeInsets.all(16),
        child: Column(children: fields),
      ),
      const _ContinuousPlaybackTile(),
      if (widget.footer case final footer?) ...[
        const SizedBox(height: 16),
        footer,
      ],
    ];
    // Explore gives the form the sheet's controller. The entire viewport,
    // including the space below the fields, must take part in the drag.
    if (!widget._fitFields) {
      return ListView(
        controller: widget.scrollController,
        padding: const EdgeInsets.all(16),
        children: fields,
      );
    }
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        controller: widget.scrollController,
        padding: const EdgeInsets.all(16),
        child: Column(children: fields),
      ),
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
