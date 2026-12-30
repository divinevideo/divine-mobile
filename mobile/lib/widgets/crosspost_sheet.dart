// ABOUTME: Bottom sheet for manually crossposting an own video
// ABOUTME: Picks platforms, then hands off to CrosspostSubmissionQueue

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_crosspost/tiktok_review_cubit.dart';
import 'package:openvine/blocs/video_crosspost/video_crosspost_cubit.dart';
import 'package:openvine/blocs/video_crosspost/video_crosspost_state.dart';
import 'package:openvine/features/crossposting/crossposting_navigation.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/crosspost_models.dart';
import 'package:openvine/models/tiktok_review.dart';
import 'package:openvine/providers/crossposting_providers.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/crossposting/tiktok_review_sheet.dart';
import 'package:openvine/widgets/sheet_external_link.dart';

/// Shows the crosspost flow for the current user's own [video].
///
/// [connections] is the already-fetched connection list from the share
/// sheet, so the platform picker renders immediately.
Future<void> showCrosspostSheet({
  required BuildContext context,
  required VideoEvent video,
  required List<CrosspostingConnection> connections,
}) => showCrosspostSheetForEvent(
  context: context,
  container: ProviderScope.containerOf(context, listen: false),
  eventId: video.id,
  connections: connections,
);

/// Shows the crosspost flow for the current user's own event [eventId].
///
/// For callers that hold the event id but no [VideoEvent] yet, such as the
/// post-publish confirmation while the event is still propagating.
///
/// Completes when the picker closes; the submission continues in
/// [crosspostSubmissionQueueProvider].
Future<void> showCrosspostSheetForEvent({
  required BuildContext context,
  required ProviderContainer container,
  required String eventId,
  required List<CrosspostingConnection> connections,
}) {
  final repository = container.read(crosspostingRepositoryProvider);
  // Captured while the opener is mounted: it may be gone when Crosspost is
  // tapped. The sheet opens on the root navigator, so pop that one.
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;
  final navigator = Navigator.of(context, rootNavigator: true);
  return VineBottomSheet.show<void>(
    context: context,
    showHeaderDivider: false,
    children: [
      BlocProvider(
        create: (_) {
          final picker = VideoCrosspostCubit(
            repository: repository,
            eventId: eventId,
            initialConnections: connections,
          );
          // A previously hidden linked account must not silently join a post.
          if (picker.state.selectedPlatforms.contains('x')) {
            picker.togglePlatform('x');
          }
          return picker;
        },
        child: Builder(
          builder: (sheetContext) {
            var submitted = false;
            return CrosspostSheetView(
              onSubmit: () async {
                if (submitted) return;
                submitted = true;
                final state = sheetContext.read<VideoCrosspostCubit>().state;
                final selected = state.selectedConnections;
                final accounts = selected.where(
                  (c) => c.platform.wireName == 'tiktok',
                );
                TikTokConfirmation? confirmation;
                if (accounts.isNotEmpty) {
                  try {
                    final owner = container.read(
                      crosspostingOwnerPubkeyProvider,
                    );
                    if (owner == null ||
                        owner.isEmpty ||
                        accounts.length != 1 ||
                        !identical(
                          repository,
                          container.read(crosspostingRepositoryProvider),
                        )) {
                      messenger.showSnackBar(
                        DivineSnackbarContainer.snackBar(
                          l10n.tiktokPreviewError,
                          error: true,
                        ),
                      );
                      return;
                    }
                    confirmation =
                        await VineBottomSheet.show<TikTokConfirmation>(
                          context: sheetContext,
                          contentTitle: l10n.tiktokReview,
                          initialChildSize: 0.9,
                          closeSemanticLabel: l10n.commonClose,
                          buildScrollBody: (controller) => Material(
                            type: MaterialType.transparency,
                            child: SingleChildScrollView(
                              controller: controller,
                              child: BlocProvider(
                                create: (_) {
                                  final cubit = TikTokReviewCubit(
                                    repository,
                                    eventId,
                                    accounts.single,
                                    owner,
                                  );
                                  unawaited(cubit.load());
                                  return cubit;
                                },
                                child: TikTokReviewSheet(
                                  destinations: [
                                    for (final c in selected)
                                      c.platform.displayName,
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                    if (confirmation == null || !sheetContext.mounted) return;
                    if (owner !=
                        container.read(crosspostingOwnerPubkeyProvider)) {
                      messenger.showSnackBar(
                        DivineSnackbarContainer.snackBar(
                          l10n.tiktokPreviewError,
                          error: true,
                        ),
                      );
                      return;
                    }
                  } finally {
                    submitted = false;
                  }
                  submitted = true;
                }
                if (!identical(
                  repository,
                  container.read(crosspostingRepositoryProvider),
                )) {
                  submitted = false;
                  messenger.showSnackBar(
                    DivineSnackbarContainer.snackBar(
                      l10n.crosspostReviewAgain,
                      error: true,
                    ),
                  );
                  return;
                }
                navigator.pop();
                messenger.showSnackBar(
                  DivineSnackbarContainer.snackBar(
                    confirmation == null
                        ? l10n.crosspostStarted
                        : l10n.tiktokProcessing,
                  ),
                );
                runDetached(
                  _submitInBackground(
                    container: container,
                    eventId: eventId,
                    connections: selected,
                    youtube: state.youtube,
                    confirmation: confirmation,
                    messenger: messenger,
                    l10n: l10n,
                  ),
                  'submit crosspost in background',
                  logName: 'CrosspostSheet',
                  category: LogCategory.system,
                );
              },
              onReconnect: () {
                navigator.pop();
                unawaited(openCrosspostingSetup(container));
              },
            );
          },
        ),
      ),
    ],
  );
}

Future<void> _submitInBackground({
  required ProviderContainer container,
  required String eventId,
  required List<CrosspostingConnection> connections,
  required ScaffoldMessengerState messenger,
  required AppLocalizations l10n,
  TikTokConfirmation? confirmation,
  YouTubeConfirmation? youtube,
}) async {
  void showFailure(String message) {
    if (!messenger.mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(DivineSnackbarContainer.snackBar(message, error: true));
  }

  final notifiedFailures = <String>{};
  void onUpdate(VideoCrosspostState state) {
    if (!messenger.mounted) return;
    if (state.status == VideoCrosspostStatus.submitFailed) {
      showFailure(_submitErrorText(l10n, state.submitError));
      return;
    }
    // A duplicate submission returns the original upload and its audience.
    // Preserve the other destinations’ results and never retry that upload.
    final failures = [
      if (youtube != null)
        for (final job in state.jobs)
          if (job.platform == 'youtube' &&
              job.youtubePrivacyStatus != youtube.audience.name &&
              notifiedFailures.add('visibility:${job.id}'))
            l10n.crosspostAudienceMismatch,
      for (final job in state.jobs)
        if (job.status == CrosspostJobStatus.failed &&
            notifiedFailures.add(job.id))
          l10n.crosspostPlatformFailure(
            crosspostPlatformDisplayName(job.platform),
            _jobFailureText(l10n, job.errorCode),
          )
        else if (job.status == CrosspostJobStatus.needsReauth &&
            notifiedFailures.add(job.id))
          l10n.crosspostReconnectPrompt(
            crosspostPlatformDisplayName(job.platform),
          ),
    ];
    if (failures.isNotEmpty) showFailure(failures.join('\n'));
  }

  // Listen for the whole submission so an account change still cancels it.
  final subscription = container.listen(
    crosspostSubmissionQueueProvider,
    (_, _) {},
  );
  try {
    await subscription.read().submit(
      eventId: eventId,
      connections: connections,
      onUpdate: onUpdate,
      youtube: youtube,
      confirmation: confirmation,
    );
  } catch (_) {
    // Not a crossposter response, so retrying later would not help.
    showFailure(l10n.crosspostFailedGeneric);
    // runDetached logs it, and reports invariant violations.
    rethrow;
  } finally {
    subscription.close();
  }
}

String _submitErrorText(
  AppLocalizations l10n,
  VideoCrosspostSubmitError? error,
) => switch (error) {
  VideoCrosspostSubmitError.reviewAgain => l10n.crosspostReviewAgain,
  VideoCrosspostSubmitError.notOwner => l10n.crosspostErrorNotOwner,
  VideoCrosspostSubmitError.notEligible => l10n.crosspostErrorNotEligible,
  VideoCrosspostSubmitError.notConnected => l10n.crosspostErrorNotConnected,
  VideoCrosspostSubmitError.unauthorized => l10n.crosspostErrorUnauthorized,
  VideoCrosspostSubmitError.signingUnavailable => l10n.crosspostFailedGeneric,
  VideoCrosspostSubmitError.network || null => l10n.crosspostErrorNetwork,
};

String _jobFailureText(AppLocalizations l10n, String? errorCode) =>
    switch (errorCode) {
      'ambiguous_post_result' => l10n.crosspostUnknownResult,
      'provider_payment_required' => l10n.crosspostProviderBilling,
      'not_owner' => l10n.crosspostErrorNotOwner,
      'not_eligible' => l10n.crosspostErrorNotEligible,
      'not_connected' => l10n.crosspostErrorNotConnected,
      'unauthorized' => l10n.crosspostErrorUnauthorized,
      'network' => l10n.crosspostErrorNetwork,
      _ => l10n.crosspostFailedGeneric,
    };

/// Platform ids are brand names; they render as-is in every locale.
String crosspostPlatformDisplayName(String platform) => switch (platform) {
  'instagram' => 'Instagram',
  'tiktok' => 'TikTok',
  'x' => 'X',
  'youtube' => 'YouTube',
  _ => platform,
};

@visibleForTesting
class CrosspostSheetView extends StatelessWidget {
  @visibleForTesting
  const CrosspostSheetView({this.onReconnect, this.onSubmit, super.key});

  /// Replaces the sheet's own submit; the job view renders only when null.
  final VoidCallback? onSubmit;

  final VoidCallback? onReconnect;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: BlocBuilder<VideoCrosspostCubit, VideoCrosspostState>(
          builder: (context, state) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: switch (state.status) {
                VideoCrosspostStatus.initial ||
                VideoCrosspostStatus.loadingConnections ||
                VideoCrosspostStatus.connectionsFailed ||
                VideoCrosspostStatus.ready ||
                VideoCrosspostStatus.submitting => [
                  const _SheetTitle(),
                  const SizedBox(height: 8),
                  Text(
                    context.l10n.crosspostSheetSubtitle,
                    textAlign: TextAlign.center,
                    style: VineTheme.bodyLargeFont(
                      color: context.vineColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  for (final connection in state.connectedConnections)
                    _PlatformRow(
                      connection: connection,
                      selected: state.selectedPlatforms.contains(
                        connection.platform.wireName,
                      ),
                      enabled: state.status == VideoCrosspostStatus.ready,
                    ),
                  if (state.selectedPlatforms.contains('youtube'))
                    _YouTubeOptions(state: state),
                  const SizedBox(height: 16),
                  DivineButton(
                    label: state.selectedPlatforms.contains('tiktok')
                        ? context.l10n.tiktokReview
                        : context.l10n.crosspostSubmit,
                    isLoading: state.status == VideoCrosspostStatus.submitting,
                    onPressed:
                        state.status == VideoCrosspostStatus.ready &&
                            state.canSubmit
                        ? onSubmit ??
                              () => context.read<VideoCrosspostCubit>().submit()
                        : null,
                    expanded: true,
                  ),
                ],
                VideoCrosspostStatus.submitFailed => [
                  const _SheetTitle(),
                  const SizedBox(height: 16),
                  Text(
                    _submitErrorText(context.l10n, state.submitError),
                    textAlign: TextAlign.center,
                    style: VineTheme.bodyLargeFont(
                      color: context.vineColors.onSurfaceVariant,
                    ),
                  ),
                  if (state.selectedPlatforms.contains('youtube'))
                    _YouTubeOptions(state: state),
                  const SizedBox(height: 16),
                  DivineButton(
                    label: state.selectedPlatforms.contains('tiktok')
                        ? context.l10n.tiktokReview
                        : context.l10n.crosspostSubmit,
                    onPressed: state.canSubmit
                        ? onSubmit ??
                              () => context.read<VideoCrosspostCubit>().submit()
                        : null,
                    expanded: true,
                  ),
                  const SizedBox(height: 12),
                  _CloseButton(label: context.l10n.crosspostDone),
                ],
                VideoCrosspostStatus.polling ||
                VideoCrosspostStatus.finished => [
                  const _SheetTitle(),
                  const SizedBox(height: 16),
                  for (final job in state.jobs)
                    _JobRow(job: job, onReconnect: onReconnect),
                  if (state.pollTimedOut) ...[
                    const SizedBox(height: 8),
                    Text(
                      context.l10n.crosspostStillWorking,
                      textAlign: TextAlign.center,
                      style: VineTheme.bodySmallFont(
                        color: context.vineColors.secondaryText,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  _CloseButton(label: context.l10n.crosspostDone),
                ],
              },
            );
          },
        ),
      ),
    );
  }
}

class _SheetTitle extends StatelessWidget {
  const _SheetTitle();

  @override
  Widget build(BuildContext context) {
    return Text(
      context.l10n.crosspostSheetTitle,
      textAlign: TextAlign.center,
      style: VineTheme.headlineSmallFont(color: context.vineColors.primaryText),
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DivineButton(
      label: label,
      type: DivineButtonType.secondary,
      onPressed: () => Navigator.of(context).pop(),
      expanded: true,
    );
  }
}

class _YouTubeOptions extends StatelessWidget {
  const _YouTubeOptions({required this.state});
  final VideoCrosspostState state;

  @override
  Widget build(BuildContext context) {
    final channel = state.youtubeChannel;
    final id = channel?.externalAccountId;
    if (channel == null || id == null || id.trim().isEmpty) {
      return Text(context.l10n.crosspostReviewAgain);
    }
    final name = channel.externalAccountName?.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text(
          context.l10n.crosspostYouTubeChannel(
            name == null || name.isEmpty ? id : '$name ($id)',
          ),
          style: VineTheme.bodyMediumFont(
            color: context.vineColors.primaryText,
          ),
        ),
        DropdownMenu<YouTubeAudience>(
          selectOnly: true,
          expandedInsets: EdgeInsets.zero,
          initialSelection: state.youtube?.audience,
          enabled: state.status == VideoCrosspostStatus.ready,
          dropdownMenuEntries: [
            DropdownMenuEntry(
              value: YouTubeAudience.private,
              label: context.l10n.crosspostPrivate,
            ),
            DropdownMenuEntry(
              value: YouTubeAudience.unlisted,
              label: context.l10n.crosspostUnlisted,
            ),
            DropdownMenuEntry(
              value: YouTubeAudience.public,
              label: context.l10n.crosspostPublic,
            ),
          ],
          onSelected: (value) {
            if (value != null) {
              context.read<VideoCrosspostCubit>().confirmYouTube(value);
            }
          },
        ),
      ],
    );
  }
}

class _PlatformRow extends StatelessWidget {
  const _PlatformRow({
    required this.connection,
    required this.selected,
    required this.enabled,
  });

  final CrosspostingConnection connection;
  final bool selected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final name = connection.platform.displayName;
    final account = connection.externalAccountName;
    return Semantics(
      button: true,
      label: name,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled
            ? () => context.read<VideoCrosspostCubit>().togglePlatform(
                connection.platform.wireName,
              )
            : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            spacing: 12,
            children: [
              DivineSpriteCheckbox(
                state: !enabled
                    ? DivineCheckboxState.disabled
                    : selected
                    ? DivineCheckboxState.selected
                    : DivineCheckboxState.unselected,
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: VineTheme.titleMediumFont(
                        color: context.vineColors.primaryText,
                      ),
                    ),
                    if (account != null && account.isNotEmpty)
                      Text(
                        account,
                        style: VineTheme.bodySmallFont(
                          color: context.vineColors.secondaryText,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JobRow extends StatelessWidget {
  const _JobRow({required this.job, required this.onReconnect});

  final CrosspostJob job;
  final VoidCallback? onReconnect;

  @override
  Widget build(BuildContext context) {
    final name = crosspostPlatformDisplayName(job.platform);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            spacing: 12,
            children: [
              if (job.status.isPending)
                SizedBox(
                  width: 20,
                  height: 20,
                  child: DivineCircularProgressIndicator(
                    strokeWidth: 2,
                    color: context.vineColors.accentPositive,
                  ),
                )
              else
                DivineIcon(
                  icon: switch (job.status) {
                    CrosspostJobStatus.posted ||
                    CrosspostJobStatus.skipped => DivineIconName.checkCircle,
                    _ => DivineIconName.warningCircle,
                  },
                  size: 20,
                  color:
                      job.status == CrosspostJobStatus.posted ||
                          job.status == CrosspostJobStatus.skipped
                      ? context.vineColors.accentPositive
                      : VineTheme.error,
                ),
              Expanded(
                child: Text(
                  name,
                  style: VineTheme.titleMediumFont(
                    color: context.vineColors.primaryText,
                  ),
                ),
              ),
              Text(
                _statusLabel(context, job.status),
                style: VineTheme.bodySmallFont(
                  color: context.vineColors.secondaryText,
                ),
              ),
            ],
          ),
          if (job.status == CrosspostJobStatus.posted &&
              job.externalPostUrl != null)
            SheetExternalLink(
              url: job.externalPostUrl!,
              builder: (_, open) => _ViewPostLink(onTap: open),
            ),
          if (job.status == CrosspostJobStatus.failed)
            Text(
              _jobFailureText(context.l10n, job.errorCode),
              style: VineTheme.bodySmallFont(color: VineTheme.error),
            ),
          if (job.status == CrosspostJobStatus.needsReauth)
            _ReconnectPrompt(platformName: name, onReconnect: onReconnect),
        ],
      ),
    );
  }

  String _statusLabel(
    BuildContext context,
    CrosspostJobStatus status,
  ) => switch (status) {
    CrosspostJobStatus.queued => context.l10n.crosspostStatusQueued,
    CrosspostJobStatus.uploading => context.l10n.crosspostStatusUploading,
    CrosspostJobStatus.dispatching => context.l10n.crosspostStatusProcessing,
    CrosspostJobStatus.processing ||
    CrosspostJobStatus.unknown => context.l10n.crosspostStatusProcessing,
    CrosspostJobStatus.posted => context.l10n.crosspostStatusPosted,
    CrosspostJobStatus.failed => context.l10n.crosspostStatusFailed,
    CrosspostJobStatus.needsReauth => context.l10n.crosspostStatusNeedsReauth,
    CrosspostJobStatus.skipped => context.l10n.crosspostStatusSkipped,
  };
}

class _ViewPostLink extends StatelessWidget {
  const _ViewPostLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = context.l10n.crosspostViewPost;
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            spacing: 6,
            children: [
              Text(
                label,
                style: VineTheme.labelLargeFont(
                  color: context.vineColors.accentPositive,
                ),
              ),
              DivineIcon(
                icon: DivineIconName.arrowUpRight,
                size: 16,
                color: context.vineColors.accentPositive,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReconnectPrompt extends StatelessWidget {
  const _ReconnectPrompt({
    required this.platformName,
    required this.onReconnect,
  });

  final String platformName;
  final VoidCallback? onReconnect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(
          context.l10n.crosspostReconnectPrompt(platformName),
          style: VineTheme.bodySmallFont(
            color: context.vineColors.secondaryText,
          ),
        ),
        DivineButton(
          label: context.l10n.crosspostReconnect,
          type: DivineButtonType.secondary,
          size: DivineButtonSize.small,
          onPressed: onReconnect,
        ),
      ],
    );
  }
}
