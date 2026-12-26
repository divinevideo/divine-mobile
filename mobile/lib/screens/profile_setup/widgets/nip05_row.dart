import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/profile_editor/profile_editor_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/router/routes/settings_routes.dart';
import 'package:openvine/screens/profile_setup/widgets/profile_setup_rows.dart';
import 'package:openvine/screens/settings/nip05_settings_screen.dart';

/// Entry point to the external NIP-05 flow.
///
/// The username field above claims a divine.video handle; this row is for
/// pointing the profile at a NIP-05 address on a domain the user controls.
/// Both live on [Nip05SettingsScreen], which already owns the mode switch and
/// its confirmation step.
class Nip05Row extends StatelessWidget {
  /// Creates the NIP-05 row.
  const Nip05Row({super.key});

  @override
  Widget build(BuildContext context) {
    final usesOwnAddress = context.select(
      (ProfileEditorBloc bloc) => bloc.state.nip05Mode == Nip05Mode.external_,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProfileSelectRow(
          label: context.l10n.profileSetupUseOwnNip05,
          onTap: () => _openNip05Settings(context),
        ),
        // Someone already using their own address must not be told to skip it.
        if (!usesOwnAddress)
          ProfileFieldSupportingText(
            context.l10n.profileSetupUseOwnNip05Helper,
          ),
      ],
    );
  }

  Future<void> _openNip05Settings(BuildContext context) async {
    final editorBloc = context.read<ProfileEditorBloc>();
    final savedAddress = await const Nip05SettingsRouteData().push<String>(
      context,
    );
    if (savedAddress == null || editorBloc.isClosed) return;
    // That screen saves through its own bloc, so this form has to be told.
    editorBloc
      ..add(InitialExternalNip05Set(savedAddress))
      ..add(const Nip05ModeChanged(Nip05Mode.external_));
  }
}
