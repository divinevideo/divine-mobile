// ABOUTME: The New series page of the series sheet: a name, which is required,
// ABOUTME: and a description. Nothing is created until the post goes out.

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_series_picker/new_video_series_form_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/list_info_sheet/list_info_fields.dart';

/// The New series form: the series name and an optional description.
///
/// Starts from what [NewVideoSeriesFormCubit] holds, so leaving the page and
/// coming back keeps what was typed.
class NewVideoSeriesForm extends StatefulWidget {
  /// Creates the form.
  const NewVideoSeriesForm({super.key});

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
      ],
    );
  }
}
