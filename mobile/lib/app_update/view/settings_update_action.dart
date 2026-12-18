import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/app_update/app_update.dart';
import 'package:openvine/l10n/l10n.dart';

/// A persistent Settings action for an update found during this session.
///
/// Unlike the transient banner or dialog, this remains available after the
/// user dismisses an update nudge.
class SettingsUpdateAction extends StatelessWidget {
  /// Creates the Settings update action.
  const SettingsUpdateAction({super.key});

  @override
  Widget build(BuildContext context) {
    final AppUpdateBloc bloc;
    try {
      bloc = context.read<AppUpdateBloc>();
    } on ProviderNotFoundException {
      // Settings is also rendered in isolated previews and test harnesses.
      // Update availability is optional in those contexts.
      return const SizedBox.shrink();
    }

    return BlocSelector<AppUpdateBloc, AppUpdateState, bool>(
      bloc: bloc,
      selector: (state) =>
          state.status == AppUpdateStatus.resolved &&
          state.latestVersion != null &&
          state.downloadUrl != null,
      builder: (context, visible) {
        if (!visible) return const SizedBox.shrink();
        return DivineButton(
          label: context.l10n.settingsUpdateAvailable,
          type: DivineButtonType.link,
          size: DivineButtonSize.small,
          onPressed: () => bloc.add(const AppUpdateStartRequested()),
        );
      },
    );
  }
}
