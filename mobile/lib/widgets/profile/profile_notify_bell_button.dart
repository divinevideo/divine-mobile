// ABOUTME: Follow-gated bell on a creator's profile that subscribes the
// ABOUTME: viewer to their new posts. Optimistic, reverts on publish failure.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/notify_bell/notify_bell_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/icon_button_spinner.dart';
import 'package:openvine/widgets/relay_gap_message.dart';

/// Bell toggle shown next to Follow once the viewer follows the creator.
///
/// Expects a [NotifyBellCubit] above it — `ProfileActionButtons` provides one
/// so the cubit outlives this widget's follow-gated mount and can still run
/// unfollow teardown after the bell disappears.
class ProfileNotifyBellButton extends StatelessWidget {
  const ProfileNotifyBellButton({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<NotifyBellCubit, NotifyBellState>(
      listenWhen: (previous, current) =>
          current.isRefusalAfter(previous) || current.isRetryAfter(previous),
      listener: (context, state) {
        // Also takes back the last refusal once the viewer tries again.
        final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
        switch (state.status) {
          case NotifyBellStatus.failure:
          case NotifyBellStatus.unavailable:
            if (state.relayGap case final gap?) {
              showRelayGapSnackBar(context, gap);
              return;
            }
            messenger.showSnackBar(
              DivineSnackbarContainer.snackBar(
                context.l10n.profileNotifyUpdateFailed,
                error: true,
              ),
            );
          case NotifyBellStatus.initial:
          case NotifyBellStatus.checking:
          case NotifyBellStatus.ready:
          case NotifyBellStatus.saving:
          case NotifyBellStatus.subscribed:
            break;
        }
      },
      builder: (context, state) {
        if (state.isChecking) return const IconButtonSpinner();
        final l10n = context.l10n;
        return DivineIconButton(
          icon: .bellSimple,
          // Filled while subscribed so the on state reads at a glance in a row
          // of otherwise-secondary buttons.
          type: state.isSubscribed
              ? DivineIconButtonType.primary
              : DivineIconButtonType.secondary,
          size: .small,
          semanticLabel: state.isSubscribed
              ? l10n.profileNotifyBellOn
              : l10n.profileNotifyBellOff,
          tooltip: state.isSubscribed
              ? l10n.profileNotifyBellOn
              : l10n.profileNotifyBellOff,
          onPressed: state.isInteractive
              ? () => context.read<NotifyBellCubit>().toggle()
              : null,
        );
      },
    );
  }
}
