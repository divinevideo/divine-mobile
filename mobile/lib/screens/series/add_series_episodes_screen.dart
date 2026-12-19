// ABOUTME: Full-screen picker that adds a creator's published videos to one of
// ABOUTME: their series, in the order they are tapped (#11408).

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/series_episode_picker/series_episode_picker_cubit.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/utils/semantics_announcement.dart';
import 'package:openvine/widgets/series/series_episode_picker.dart';

const String _logName = 'AddSeriesEpisodesScreen';

/// Lets the owner of a series add videos they already published to it.
///
/// Pops with how many videos were added, or null when none was.
class AddSeriesEpisodesScreen extends StatelessWidget {
  const AddSeriesEpisodesScreen({
    required this.ownerPubkey,
    required this.listId,
    super.key,
  });

  /// GoRouter name for this route.
  static const routeName = 'seriesAddEpisodes';

  /// The signed-in account's pubkey, as lowercase hex.
  final String ownerPubkey;

  /// The series' d-tag.
  final String listId;

  @override
  Widget build(BuildContext context) => SeriesEpisodePickerScope(
    ownerPubkey: ownerPubkey,
    listId: listId,
    messageBuilder: (_, message) => _MessageScaffold(child: message),
    child: const AddSeriesEpisodesView(),
  );
}

/// The picker, over the nearest [SeriesEpisodePickerCubit] and the
/// [ProfileFeedCubit] of the series' owner.
class AddSeriesEpisodesView extends StatelessWidget {
  @visibleForTesting
  const AddSeriesEpisodesView({super.key});

  @override
  Widget build(BuildContext context) {
    final (adding, added) = context.select(
      (SeriesEpisodePickerCubit cubit) => (
        cubit.state.status == SeriesEpisodePickerStatus.adding,
        cubit.state.addedCount,
      ),
    );
    return BlocListener<SeriesEpisodePickerCubit, SeriesEpisodePickerState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: _onStatusChanged,
      // Leaving mid-add would drop its outcome while the publishes go on, and
      // a system back would leave without the count of the videos added.
      child: PopScope<int>(
        canPop: !adding && added == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _leave(context);
        },
        child: Scaffold(
          backgroundColor: context.vineColors.nav,
          appBar: DiVineAppBar(
            title: context.l10n.seriesAddEpisodesAction,
            showBackButton: true,
            backButtonSemanticLabel: context.l10n.commonBack,
            onBackPressed: () => _leave(context),
          ),
          body: AbsorbPointer(
            absorbing: adding,
            child: const SeriesEpisodePickerGrid(),
          ),
          bottomNavigationBar: const SeriesEpisodePickerAddBar(),
        ),
      ),
    );
  }

  static void _onStatusChanged(
    BuildContext context,
    SeriesEpisodePickerState state,
  ) {
    switch (state.status) {
      case SeriesEpisodePickerStatus.selecting ||
          SeriesEpisodePickerStatus.adding:
        break;
      case SeriesEpisodePickerStatus.success:
        _leave(context);
      case SeriesEpisodePickerStatus.failure:
        final message = context.l10n.seriesAddEpisodesFailure(
          state.selected.length,
        );
        announceDetached(
          context,
          message,
          description: 'announce episodes that were not added',
          logName: _logName,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          DivineSnackbarContainer.snackBar(message, error: true),
        );
    }
  }

  static void _leave(BuildContext context) {
    final state = context.read<SeriesEpisodePickerCubit>().state;
    if (state.status == SeriesEpisodePickerStatus.adding) return;
    // A link or a web reload opens this as the only page.
    if (context.canPop()) {
      context.pop(state.addedCount == 0 ? null : state.addedCount);
    } else {
      context.safePop();
    }
  }
}

class _MessageScaffold extends StatelessWidget {
  const _MessageScaffold({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.vineColors.nav,
    appBar: DiVineAppBar(
      title: context.l10n.seriesAddEpisodesAction,
      showBackButton: true,
      backButtonSemanticLabel: context.l10n.commonBack,
      onBackPressed: context.safePop,
    ),
    body: Center(child: child),
  );
}
