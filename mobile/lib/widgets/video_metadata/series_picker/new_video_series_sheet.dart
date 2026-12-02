// ABOUTME: The New series form opened from the series sheet: a name, which is
// ABOUTME: required, and a description. Nothing is created until the post.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_series_picker/new_video_series_form_cubit.dart';
import 'package:openvine/extensions/modal_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/utils/pause_aware_modals.dart';
import 'package:openvine/widgets/list_info_sheet/list_info_check_button.dart';
import 'package:openvine/widgets/list_info_sheet/list_info_fields.dart';
import 'package:openvine/widgets/list_info_sheet/list_info_sheet_layout.dart';

/// Asks for the name and description of a new series. Returns the series to
/// create when its check is tapped, or null when the form is closed.
///
/// The series is created when the post goes out, so a form left behind
/// creates nothing.
Future<NewVideoSeries?> showNewVideoSeriesSheet(BuildContext context) async {
  final form = NewVideoSeriesFormCubit();
  final formKey = GlobalKey();
  try {
    return await context.showVideoPausingVineBottomSheet<NewVideoSeries>(
      scrollable: false,
      expanded: false,
      isScrollControlled: true,
      title: Text(context.l10n.videoSeriesNewSeries),
      headerPadding: listInfoSheetHeaderPadding,
      headerLeadingAction: DivineIconButton(
        icon: DivineIconName.x,
        type: DivineIconButtonType.secondary,
        size: DivineIconButtonSize.small,
        semanticLabel: context.l10n.commonClose,
        // The body's context belongs to the sheet's own route, so the pop is
        // skipped once that route is already on its way out.
        onPressed: () => formKey.currentContext?.popModalIfMounted(),
      ),
      trailing: const _CreateButton(),
      contentWrapper: (_, sheet) => BlocProvider<NewVideoSeriesFormCubit>.value(
        value: form,
        child: sheet,
      ),
      body: _NewSeriesForm(key: formKey),
    );
  } finally {
    await form.close();
  }
}

/// The header's check: hands back the series once it has a name.
class _CreateButton extends StatelessWidget {
  const _CreateButton();

  @override
  Widget build(BuildContext context) {
    final canCreate = context.select(
      (NewVideoSeriesFormCubit form) => form.series != null,
    );
    return ListInfoCheckButton(
      semanticLabel: context.l10n.listDone,
      isSaving: false,
      onPressed: canCreate
          ? () => context.popModalIfMounted(
              context.read<NewVideoSeriesFormCubit>().series,
            )
          : null,
    );
  }
}

class _NewSeriesForm extends StatefulWidget {
  const _NewSeriesForm({super.key});

  @override
  State<_NewSeriesForm> createState() => _NewSeriesFormState();
}

class _NewSeriesFormState extends State<_NewSeriesForm> {
  final _name = TextEditingController();
  final _description = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final form = context.read<NewVideoSeriesFormCubit>();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          ListNameField(
            controller: _name,
            labelText: context.l10n.videoSeriesNameLabel,
            autofocus: true,
            onChanged: form.nameChanged,
          ),
          ListDescriptionField(
            controller: _description,
            onChanged: form.descriptionChanged,
          ),
        ],
      ),
    );
  }
}
