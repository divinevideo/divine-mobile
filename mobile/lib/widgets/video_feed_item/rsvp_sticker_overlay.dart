// ABOUTME: An RSVP sticker on the playing video, drawn over its frames with who
// ABOUTME: is coming, taking the viewer's own answer and setting its reminder.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show VideoEvent, VideoStickerRegion;
import 'package:openvine/blocs/rsvp_sticker/rsvp_sticker_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/notifications_providers.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/relay_gap_message.dart';
import 'package:openvine/widgets/video_editor/social_sticker/interactive_sticker_card.dart';
import 'package:unified_logger/unified_logger.dart';

/// The RSVP [region] on [video] with who is coming, taking the viewer's
/// answer while [isActive].
///
/// It reads who is coming as soon as the feed builds its video, the ones it
/// loads ahead included, so they are in when the viewer swipes to it.
/// [onInteraction] is called when the viewer taps it, so the feed does not
/// move on under them.
class RsvpStickerOverlay extends ConsumerWidget {
  const RsvpStickerOverlay({
    required this.region,
    required this.video,
    required this.data,
    required this.isActive,
    this.onInteraction,
    super.key,
  });

  final VideoStickerRegion region;
  final VideoEvent video;

  /// The sticker as the region publishes it.
  final SocialStickerData data;

  final bool isActive;
  final VoidCallback? onInteraction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(rsvpRepositoryProvider);
    final notifications = ref.watch(notificationServiceProvider);
    final session = ref.watch(nostrSessionProvider);
    final viewer = session.pubkey;
    final start = data.countdownEnd;
    if (start == null) return const SizedBox.shrink();
    // Ignored rather than built without its buttons, which would read who is
    // coming again once the video plays.
    return IgnorePointer(
      ignoring: !isActive,
      child: BlocProvider(
        // Another account has its own answer, and a read made before the
        // relays were up found no one. A block or a protected-minor verdict
        // does not replace the card: it would drop an answer on its way.
        key: ValueKey((
          repository,
          notifications,
          region.target,
          viewer,
          session.isReadyForActiveClient,
        )),
        create: (_) {
          final cubit = RsvpStickerCubit(
            repository: repository,
            notifications: notifications,
            address: region.target,
            start: start,
            viewer: viewer,
            videoId: video.id,
            videoAddress: video.addressableId,
          );
          runDetached(
            cubit.load(),
            'load who is coming for an RSVP sticker',
            logName: 'RsvpStickerOverlay',
            category: LogCategory.ui,
          );
          return cubit;
        },
        child: BlocListener<RsvpStickerCubit, RsvpStickerState>(
          listenWhen: (previous, current) =>
              previous.response != current.response,
          listener: (context, state) {
            // What was said about the last answer no longer holds.
            final messenger = ScaffoldMessenger.maybeOf(context)
              ?..hideCurrentSnackBar();
            if (state.relayGap case final gap?) {
              showRelayGapSnackBar(context, gap);
              return;
            }
            final l10n = context.l10n;
            final message = switch ((state.response, state.reminder)) {
              (RsvpResponseStatus.failed, _) => l10n.videoStickerRsvpFailed,
              (RsvpResponseStatus.refused, _) =>
                l10n.videoStickerRsvpUnavailable,
              (RsvpResponseStatus.joined, RsvpReminderStatus.set) =>
                l10n.videoStickerRsvpJoined,
              (
                RsvpResponseStatus.joined,
                RsvpReminderStatus.notificationsOff,
              ) =>
                l10n.videoStickerCountdownNotificationsOff,
              // The button says the rest.
              _ => null,
            };
            if (message == null) return;
            messenger?.showSnackBar(DivineSnackbarContainer.snackBar(message));
          },
          child: _RsvpStickerView(
            video: video,
            data: data,
            isSignedIn: viewer != null,
            canAnswer: session.isReadyForActiveClient,
            onInteraction: onInteraction,
          ),
        ),
      ),
    );
  }
}

/// The sticker with who is coming once that is read, written in the viewer's
/// own language and clock; nobody until then, or when it could not be read.
class _RsvpStickerView extends ConsumerWidget {
  const _RsvpStickerView({
    required this.video,
    required this.data,
    required this.isSignedIn,
    required this.canAnswer,
    required this.onInteraction,
  });

  final VideoEvent video;
  final SocialStickerData data;
  final bool isSignedIn;
  final bool canAnswer;
  final VoidCallback? onInteraction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Bumped when the viewer blocks or mutes someone, or is blocked.
    ref.listen(
      blocklistVersionProvider,
      (_, _) => context.read<RsvpStickerCubit>().blocksChanged(),
    );
    final state = context.watch<RsvpStickerCubit>().state;
    final ready = state.status == RsvpStickerStatus.ready;
    final attendance = state.attendance;
    final responses = ready
        ? StickerResponses(
            count: attendance.count,
            countIsAtLeast: attendance.countIsAtLeast,
            latest: [
              for (final pubkey in attendance.going.take(maxStickerAvatars))
                StickerResponsePreview(
                  pubkey: pubkey,
                  avatarUrl: ref
                      .watch(fetchUserProfileProvider(pubkey))
                      .value
                      ?.picture,
                ),
            ],
          )
        : null;
    return InteractiveStickerCopy(
      data: data.copyWith(
        localeName: Localizations.localeOf(context).toString(),
        use24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
      ),
      responses: responses,
      isGoing: attendance.isGoing,
      onRsvp: ready ? () => _answer(context) : null,
    );
  }

  void _answer(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<RsvpStickerCubit>();
    final reason = !isSignedIn
        ? l10n.videoStickerRsvpSignIn
        : !cubit.mayAnswer
        ? l10n.videoStickerRsvpUnavailable
        : !canAnswer
        ? l10n.videoStickerPollNotReady
        : null;
    if (reason != null) {
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(DivineSnackbarContainer.snackBar(reason));
      return;
    }
    onInteraction?.call();
    runDetached(
      cubit.toggled(
        reminderTitle: data.countdownTitle ?? l10n.videoEditorSocialStickerRsvp,
        reminderBody: l10n.videoStickerRsvpReminderBody,
      ),
      'answer an RSVP sticker',
      logName: 'RsvpStickerOverlay',
      category: LogCategory.ui,
    );
  }
}
