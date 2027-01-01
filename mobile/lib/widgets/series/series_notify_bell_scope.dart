// ABOUTME: Provides the series bell's cubit and builds its control for the
// ABOUTME: episode strip, or no control when the viewer cannot have one.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show CuratedList;
import 'package:openvine/blocs/notify_bell/notify_bell_cubit.dart';
import 'package:openvine/blocs/series_notify_bell/series_notify_bell_cubit.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/relay_gap_message.dart';
import 'package:openvine/widgets/series/series_episode_strip.dart';
import 'package:unified_logger/unified_logger.dart';

/// Builds [builder] with the bell that asks for [series]' next episode.
///
/// The bell is offered for someone else's public series while series play
/// in the series player and the viewer can sign; otherwise [builder] gets
/// null and the strip ends without one. Says so once a subscription is saved,
/// and when a change could not be.
class SeriesNotifyBellScope extends ConsumerWidget {
  /// Creates a [SeriesNotifyBellScope].
  const SeriesNotifyBellScope({
    required this.series,
    required this.builder,
    super.key,
  });

  /// The series playing, or null when the list is not one.
  final CuratedList? series;

  /// Builds the subtree that shows the bell.
  final Widget Function(SeriesFollowControl? follow) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final series = this.series;
    final author = series?.pubkey;
    final enabled = ref.watch(
      isFeatureEnabledProvider(FeatureFlag.seriesPlayer),
    );
    // The bell reads the viewer's kind 30000 list and publishes its
    // replacement, so it waits for a ready signer, not the identity alone.
    final viewerPubkey = ref.watch(
      nostrSessionProvider.select(
        (session) => session.isReadyForActiveClient ? session.pubkey : null,
      ),
    );
    if (series == null ||
        author == null ||
        !series.isPublic ||
        !enabled ||
        viewerPubkey == null ||
        viewerPubkey == author) {
      return builder(null);
    }
    final repository = ref.watch(notifySubscriptionsRepositoryProvider);
    final seriesCoordinate = '30005:$author:${series.id}';
    return BlocProvider(
      key: ValueKey((repository, viewerPubkey, seriesCoordinate)),
      create: (_) {
        final cubit = SeriesNotifyBellCubit(
          repository: repository,
          viewerPubkey: viewerPubkey,
          seriesCoordinate: seriesCoordinate,
        );
        runDetached(
          cubit.load(),
          'load series notifications',
          logName: 'SeriesNotifyBellScope',
          category: LogCategory.ui,
        );
        return cubit;
      },
      child: _SeriesNotifyBellControl(builder: builder),
    );
  }
}

class _SeriesNotifyBellControl extends StatelessWidget {
  const _SeriesNotifyBellControl({required this.builder});

  final Widget Function(SeriesFollowControl? follow) builder;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SeriesNotifyBellCubit, NotifyBellState>(
      listenWhen: (previous, current) =>
          (previous.status != current.status &&
              current.status == NotifyBellStatus.subscribed) ||
          current.isRefusalAfter(previous) ||
          current.isRetryAfter(previous) ||
          (previous.isSubscribed && !current.isSubscribed),
      listener: (context, state) {
        final l10n = context.l10n;
        // Also takes back the confirmation when the bell goes off again, and
        // the last refusal once the viewer tries again.
        final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
        switch (state.status) {
          case NotifyBellStatus.subscribed:
            messenger.showSnackBar(
              DivineSnackbarContainer.snackBar(
                l10n.seriesNotifyBellSubscribed,
                margin: SeriesEpisodeStrip.snackBarMarginOf(context),
              ),
            );
          case NotifyBellStatus.failure:
          case NotifyBellStatus.unavailable:
            if (state.relayGap case final gap?) {
              showRelayGapSnackBar(
                context,
                gap,
                margin: SeriesEpisodeStrip.snackBarMarginOf(context),
              );
              return;
            }
            messenger.showSnackBar(
              DivineSnackbarContainer.snackBar(
                l10n.profileNotifyUpdateFailed,
                error: true,
              ),
            );
          case NotifyBellStatus.initial:
          case NotifyBellStatus.checking:
          case NotifyBellStatus.ready:
          case NotifyBellStatus.saving:
            break;
        }
      },
      buildWhen: (previous, current) =>
          previous.isSubscribed != current.isSubscribed ||
          previous.isInteractive != current.isInteractive ||
          previous.isChecking != current.isChecking,
      builder: (context, state) {
        final cubit = context.read<SeriesNotifyBellCubit>();
        return builder((
          isFollowing: state.isSubscribed,
          isChecking: state.isChecking,
          onToggle: state.isInteractive
              ? () => unawaited(cubit.toggle())
              : null,
        ));
      },
    );
  }
}
