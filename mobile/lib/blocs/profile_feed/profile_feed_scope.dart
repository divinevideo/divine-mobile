// ABOUTME: Riverpod->BLoC bridge that provides a keyed ProfileFeedCubit.
// ABOUTME: Reused at every profile-feed entry point (in-shell and off-shell).

import 'package:analytics/analytics.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/profile_feed/profile_feed_cubit.dart';
import 'package:openvine/blocs/profile_feed/profile_feed_retry_triggers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/observability/screen_load_telemetry.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/relay_providers.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/video_nostr_enrichment.dart';
import 'package:unified_logger/unified_logger.dart';

/// Tells every live [ProfileFeedCubit] when a failed load is worth retrying;
/// see [profileFeedRetryTriggers].
final profileFeedRetryTriggersProvider = Provider<Stream<void>>((ref) {
  final nostrClient = ref.watch(nostrServiceProvider);
  return profileFeedRetryTriggers(
    relayStatuses: nostrClient.relayStatusStream,
    initialRelayStatuses: nostrClient.relayStatuses,
    connectivity: ref.watch(connectivityRelayReconnectProvider),
    foregroundResumes: ref.watch(appForegroundResumesProvider),
  );
});

/// Provides a [ProfileFeedCubit] for [userIdHex], keyed so it is recreated when
/// any identity-flippable dependency changes (content, Divine-host or
/// camera-verified filter version → fresh repo cache; repo/service/blocklist
/// instance swaps on account switch). Blocklist-version changes do NOT recreate
/// the cubit (that would drop optimistic state); instead they are forwarded as
/// a [ProfileFeedFiltersChanged] event so the feed re-filters in place (#4782).
///
/// Reused at every profile-feed entry point — including off-shell pushed routes
/// — so each subtree provides its own cubit and continuity comes from the
/// repository author cache, not a shared provider (avoids the cross-route
/// `ProviderNotFoundException` hazard).
class ProfileFeedScope extends ConsumerWidget {
  const ProfileFeedScope({
    required this.userIdHex,
    required this.child,
    this.loadEntryPoint,
    super.key,
  });

  /// The author's hex pubkey.
  final String userIdHex;

  /// The [ScreenLoadEntryPoint] to time this profile's load as, when this
  /// scope is a profile screen rather than one of its other uses (the
  /// fullscreen feed opened from the grid, the unavailable pins page).
  final String? loadEntryPoint;

  /// The subtree that consumes the provided [ProfileFeedCubit].
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contentFilterVersion = ref.watch(contentFilterVersionProvider);
    final divineHostFilterVersion = ref.watch(divineHostFilterVersionProvider);
    final blocklistVersion = ref.watch(blocklistVersionProvider);
    final videosRepository = ref.watch(videosRepositoryProvider);
    final videoEventService = ref.watch(videoEventServiceProvider);
    final blocklistRepository = ref.watch(contentBlocklistRepositoryProvider);
    final profilePinsRepository = ref.watch(profilePinsRepositoryProvider);
    final retryTriggers = ref.watch(profileFeedRetryTriggersProvider);
    final enrichmentAttemptTracker = NostrTagEnrichmentAttemptTracker();
    final loadEntryPoint = this.loadEntryPoint;

    // A filter change replaces the repository. The videos the old filter kept
    // out come only with a new request, which the recreated cubit makes.
    ref.listen(
      videosRepositoryProvider,
      (_, _) => runDetached(
        videoEventService.unsubscribeFromUserVideos(userIdHex),
        'end the profile request made under the old filters',
        logName: 'ProfileFeedScope',
        category: LogCategory.video,
      ),
    );

    return BlocProvider<ProfileFeedCubit>(
      key: ValueKey((
        userIdHex,
        contentFilterVersion,
        divineHostFilterVersion,
        videosRepository,
        videoEventService,
        blocklistRepository,
        profilePinsRepository,
        retryTriggers,
      )),
      create: (_) => ProfileFeedCubit(
        authorPubkey: userIdHex,
        videosRepository: videosRepository,
        videoEventService: videoEventService,
        blocklistRepository: blocklistRepository,
        profilePinsRepository: profilePinsRepository,
        enrichVideos: (videos) => enrichVideosWithNostrTags(
          videos,
          nostrService: ref.read(nostrServiceProvider),
          callerName: 'ProfileFeedCubit',
          attemptTracker: enrichmentAttemptTracker,
        ),
        retryTriggers: retryTriggers,
        loadTelemetry: loadEntryPoint == null
            ? null
            : ScreenLoadTelemetry(
                tracker: ref.read(surfacePerformanceTrackerProvider),
                surface: AnalyticsSurface.profile,
                entryPoint: loadEntryPoint,
              ),
      ),
      child: ProfileFeedFeedbackListeners(
        child: _BlocklistVersionForwarder(
          version: blocklistVersion,
          child: child,
        ),
      ),
    );
  }
}

/// Surfaces transient profile-feed failures without coupling the provider
/// bridge to snackbar behavior.
class ProfileFeedFeedbackListeners extends StatelessWidget {
  const ProfileFeedFeedbackListeners({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<ProfileFeedCubit, ProfileFeedState>(
          listenWhen: (previous, current) =>
              !previous.hasLoadMoreError && current.hasLoadMoreError,
          listener: (context, state) {
            ScaffoldMessenger.of(context).showSnackBar(
              DivineSnackbarContainer.snackBar(
                context.l10n.profileFeedLoadMoreError,
                error: true,
              ),
            );
          },
        ),
        BlocListener<ProfileFeedCubit, ProfileFeedState>(
          listenWhen: (previous, current) =>
              previous.pinFeedback != current.pinFeedback &&
              current.pinFeedback != ProfileFeedPinFeedback.none,
          listener: (context, state) {
            final l10n = context.l10n;
            final (message, isError) = switch (state.pinFeedback) {
              ProfileFeedPinFeedback.pinned => (
                l10n.profilePinSuccess,
                false,
              ),
              ProfileFeedPinFeedback.unpinned => (
                l10n.profileUnpinSuccess,
                false,
              ),
              ProfileFeedPinFeedback.pinLimitReached => (
                l10n.profilePinLimitReached(ProfileFeedState.maxPinnedVideos),
                true,
              ),
              ProfileFeedPinFeedback.pinConnectionFailed => (
                l10n.profilePinConnectionFailed,
                true,
              ),
              ProfileFeedPinFeedback.pinFailed => (
                l10n.profilePinFailed,
                true,
              ),
              ProfileFeedPinFeedback.unpinFailed => (
                l10n.profileUnpinFailed,
                true,
              ),
              ProfileFeedPinFeedback.none => (null, false),
            };
            if (message == null) return;
            ScaffoldMessenger.of(context).showSnackBar(
              DivineSnackbarContainer.snackBar(message, error: isError),
            );
          },
        ),
      ],
      child: child,
    );
  }
}

/// Forwards blocklist-version changes into the ancestor [ProfileFeedCubit] as a
/// [ProfileFeedFiltersChanged] event (the cubit is intentionally NOT re-keyed
/// on blocklist version, so optimistic state survives a block/unblock).
class _BlocklistVersionForwarder extends StatefulWidget {
  const _BlocklistVersionForwarder({
    required this.version,
    required this.child,
  });

  final int version;
  final Widget child;

  @override
  State<_BlocklistVersionForwarder> createState() =>
      _BlocklistVersionForwarderState();
}

class _BlocklistVersionForwarderState
    extends State<_BlocklistVersionForwarder> {
  @override
  void didUpdateWidget(_BlocklistVersionForwarder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.version != widget.version) {
      context.read<ProfileFeedCubit>().add(const ProfileFeedFiltersChanged());
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
