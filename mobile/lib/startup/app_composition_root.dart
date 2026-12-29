// ABOUTME: App-wide repository, bloc and listener composition above MaterialApp
// ABOUTME: Lifted out of _DivineAppState.build() so the tree is its own unit (#3337)

import 'dart:async';

import 'package:app_update_repository/app_update_repository.dart';
import 'package:app_version_client/app_version_client.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/app_update/app_update.dart';
import 'package:openvine/blocs/background_publish/background_publish_bloc.dart';
import 'package:openvine/blocs/camera_permission/camera_permission_bloc.dart';
import 'package:openvine/blocs/codec_heavy_surface/codec_heavy_surface_cubit.dart';
import 'package:openvine/blocs/email_verification/email_verification_cubit.dart';
import 'package:openvine/blocs/feed_reactions/feed_reactions_cubit.dart';
import 'package:openvine/blocs/locale/locale_cubit.dart';
import 'package:openvine/blocs/saved_sounds/saved_sounds_scope.dart';
import 'package:openvine/blocs/sound_requests/sound_requests_scope.dart';
import 'package:openvine/blocs/video_volume/video_volume_cubit.dart';
import 'package:openvine/collab_room/collab_room_providers.dart';
import 'package:openvine/features/appearance/bloc/text_size_cubit.dart';
import 'package:openvine/features/appearance/providers/appearance_providers.dart';
import 'package:openvine/features/appearance/repositories/text_size_repository.dart';
import 'package:openvine/features/people_lists/people_lists.dart';
import 'package:openvine/l10n/current_app_l10n.dart';
import 'package:openvine/l10n/email_verification_error_l10n.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/account_preferences_provider.dart';
import 'package:openvine/providers/account_sync_lifecycle_provider.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/creator_sync_provider.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/email_confirmation_providers.dart';
import 'package:openvine/providers/flash_check_provider.dart';
import 'package:openvine/providers/install_source_provider.dart';
import 'package:openvine/providers/layer_rasterizer_provider.dart';
import 'package:openvine/providers/post_live_activity_providers.dart';
import 'package:openvine/providers/private_videos_providers.dart';
import 'package:openvine/providers/profile_visits_repository_provider.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/publish_warnings_provider.dart';
import 'package:openvine/providers/saved_sounds_provider.dart';
import 'package:openvine/providers/scheduled_posts_providers.dart';
import 'package:openvine/providers/series_publish_providers.dart';
import 'package:openvine/providers/service_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/sounds_providers.dart';
import 'package:openvine/providers/video_publish_provider.dart'
    show willBeScheduled;
import 'package:openvine/services/challenges/challenge_video_success_store.dart';
import 'package:openvine/services/collaborator_invite_service.dart';
import 'package:openvine/services/locale_preference_service.dart';
import 'package:openvine/services/mention_resolution_service.dart';
import 'package:openvine/services/play_in_app_update_service.dart';
import 'package:openvine/services/video_editor/draft_render_parameters_service.dart';
import 'package:openvine/services/video_publish/series_part_cutter.dart';
import 'package:openvine/services/video_publish/video_publish_service.dart';
import 'package:openvine/startup/required_update_setup.dart';
import 'package:openvine/startup/upload_failure_listener.dart';
import 'package:openvine/startup/video_dm_send_outcome_listener.dart';
import 'package:openvine/widgets/app_lifecycle_handler.dart';
import 'package:openvine/widgets/app_shell_badge_scope.dart';
import 'package:openvine/widgets/email_confirmation/email_confirmation_sync.dart';
import 'package:openvine/widgets/geo_blocking_gate.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:permissions_service/permissions_service.dart';
import 'package:url_launcher/url_launcher.dart';

/// Provides every app-wide repository, bloc and global listener, then renders
/// [child] beneath them.
///
/// [child] is the [MaterialApp]: the locale, appearance and text size cubits it
/// reads are provided by this tree, so the app cannot be constructed above it.
class AppCompositionRoot extends ConsumerWidget {
  const AppCompositionRoot({
    required this.packageInfo,
    required this.child,
    super.key,
  });

  final PackageInfo packageInfo;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<VideoPublishService> createPublishService({
      required OnProgressChanged onProgress,
    }) async => createBackgroundPublishService(ref, onProgress: onProgress);

    // Capture the device database before asynchronous success callbacks. This
    // bookkeeping must outlive account-provider disposal and signer readiness.
    final successfulVideos = ChallengeVideoSuccessStore(
      ref.read(databaseProvider),
    );
    ref.watch(accountPreferenceSyncProvider);
    ref.watch(accountSyncLifecycleProvider);
    final oauthClient = ref.watch(oauthClientProvider);
    final authService = ref.watch(authServiceProvider);
    // Keep notification subscriptions aligned with confirmed follow changes
    // even when the profile that owns a bell is not mounted.
    ref.watch(notifySubscriptionsUnfollowCleanupProvider);

    // Wrap with geo-blocking check first, then lifecycle handler
    // The two app-shell badge cubits + their repository-sync listeners live
    // in AppShellBadgeScope so this tree and its test pump the exact same eager
    // (`lazy: false`) wiring that stops the #6115 re-entrant create.
    final scopedApp = SavedSoundsScope(
      service: ref.watch(savedSoundsServiceProvider),
      // A stream, not a watched value: SavedSoundsScope sits above
      // MaterialApp.router, so keying its BlocProvider on the resolved
      // repository would re-inflate the whole app shell every time it
      // resolves (#6477/#6480). The bloc subscribes and re-points itself.
      syncRepositoryStream: ref.read(soundSyncRepositoryStreamProvider),
      // Resolved at call time for the same reason: the deletion service is
      // rebuilt with the relay client and auth service, and the bloc outlives
      // both.
      contentDeletionService: () =>
          ref.read(contentDeletionServiceProvider.future),
      onPublishedSoundDeleted: (soundId) =>
          ref.read(soundsRepositoryProvider).removeCachedSound(soundId),
      child: AppShellBadgeScope(
        child: MultiBlocProvider(
          providers: [
            RepositoryProvider.value(
              value: ref.watch(newProfileVideosRepositoryProvider),
            ),
            BlocProvider(
              lazy: false,
              create: (_) => VideoVolumeCubit(
                sharedPreferences: ref.read(sharedPreferencesProvider),
              ),
            ),
            BlocProvider(
              create: (_) => FeedReactionsCubit(
                sharedPreferences: ref.read(sharedPreferencesProvider),
              ),
            ),
            // App-global signal: a codec-heavy surface (camera/editor/exporter)
            // is open, so background feeds must release their hardware decoders.
            BlocProvider(create: (_) => CodecHeavySurfaceCubit()),
            BlocProvider(
              create: (_) => LocaleCubit(
                localePreferenceService: LocalePreferenceService(
                  sharedPreferences: ref.read(sharedPreferencesProvider),
                  accountPreferences: ref.read(accountPreferenceStoreProvider),
                ),
                preloadLocale: preloadAppUiLocalizationsFor,
              ),
            ),
            BlocProvider.value(value: ref.read(appearanceCubitProvider)),
            BlocProvider(
              create: (_) => TextSizeCubit(
                TextSizeRepository(ref.read(sharedPreferencesProvider)),
              ),
            ),
            BlocProvider(
              create: (_) => BackgroundPublishBloc(
                videoPublishServiceFactory: createPublishService,
                draftStorageService: ref.read(draftStorageServiceProvider),
                foregroundSession: ref.read(publishForegroundSessionProvider),
                liveActivity: ref.read(postLiveActivityRepositoryProvider),
                currentOwnerPubkey: () =>
                    ref.read(authServiceProvider).currentPublicKeyHex,
                isScheduledDraft: (draft) => willBeScheduled(
                  draft,
                  ref.read(scheduledPostsRepositoryProvider),
                ),
                onRetrySettled: ref.read(publishWarningsProvider),
                challengeVideoSuccess: successfulVideos.record,
                challengeDraftCleanup: successfulVideos.discardDrafts,
                challengeHandoff: (draft, signedVideo) async {
                  final session = await ref.read(
                    challengeAppSessionProvider.future,
                  );
                  if (session == null) {
                    throw StateError('Challenge owner session unavailable');
                  }
                  await session.recordPublished(draft, signedVideo);
                },
              ),
            ),
            BlocProvider(
              create: (_) => CameraPermissionBloc(
                permissionsService: const PermissionHandlerPermissionsService(),
              )..add(const CameraPermissionRefresh()),
            ),
            BlocProvider.value(
              value: ref.watch(emailConfirmationCubitProvider),
            ),
            BlocProvider(
              key: ValueKey((oauthClient, authService)),
              create: (_) => EmailVerificationCubit(
                oauthClient: oauthClient,
                authService: authService,
                analyticsTracker: ref.read(authAnalyticsTrackerProvider),
              ),
            ),
            // Keep list state above routes and follow repository changes without
            // rebuilding the navigator when the signed-in account changes.
            BlocProvider(
              create: (_) {
                final authService = ref.read(authServiceProvider);
                final ownerPubkeyStream = authService.authStateStream
                    .map((_) => authService.currentPublicKeyHex)
                    .distinct();
                return PeopleListsBloc(
                  repository: ref.read(peopleListsRepositoryProvider),
                  repositoryStream: ref.read(
                    peopleListsRepositoryIdentityStreamProvider,
                  ),
                  ownerPubkeyStream: ownerPubkeyStream,
                  initialOwnerPubkey: authService.currentPublicKeyHex,
                )..add(const PeopleListsStarted());
              },
            ),
          ],
          // Global listener for email verification failures - shows snackbar
          // when verification times out or fails while user is elsewhere in app
          child: BlocListener<EmailVerificationCubit, EmailVerificationState>(
            listenWhen: (previous, current) =>
                current.status == EmailVerificationStatus.failure &&
                previous.status != EmailVerificationStatus.failure,
            listener: (context, state) {
              final messenger = ScaffoldMessenger.maybeOf(context);
              final errorCode = state.errorCode;
              if (messenger != null && errorCode != null) {
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      context.l10n.emailVerificationErrorMessage(errorCode),
                    ),
                    backgroundColor: VineTheme.error,
                    behavior: SnackBarBehavior.floating,
                    duration: const Duration(seconds: 5),
                  ),
                );
              }
            },
            child: EmailConfirmationSync(
              child: UploadFailureListener(
                child: VideoDmSendOutcomeListener(
                  child: GeoBlockingGate(
                    child: AppLifecycleHandler(
                      child: SoundRequestsScope(child: child),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    // Above SavedSoundsScope, which re-keys on the account and so remounts
    // everything below it once the saved session is restored. Below it, the
    // blocs would restart: one would find the version check already done today
    // and hide the update it had just announced, the other would lose a
    // required update that was just found. Keep the dialog listener here too
    // so a prompt waiting for the navigator survives the same remount.
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => AppUpdateBloc(
            repository: AppUpdateRepository(
              appVersionClient: AppVersionClient(),
              sharedPreferences: ref.read(sharedPreferencesProvider),
              currentVersion: packageInfo.version,
              // Real install source resolved at startup (Play / App Store
              // / TestFlight / Zapstore / sideload) — decides whether Update
              // runs Play's in-app update or opens a store link.
              installSource: ref.read(installSourceProvider),
              inAppUpdater: const PlayInAppUpdateService(),
              openStoreLink: (uri) =>
                  launchUrl(uri, mode: LaunchMode.externalApplication),
            ),
          )..add(const AppUpdateCheckRequested()),
        ),
        // RequiredUpdateGate asks it to check, once the first frame is out.
        BlocProvider(
          create: (_) => RequiredUpdateBloc(
            repository: createRequiredUpdateRepository(
              sharedPreferences: ref.read(sharedPreferencesProvider),
              currentVersion: packageInfo.version,
              installSource: ref.read(installSourceProvider),
            ),
          ),
        ),
      ],
      child: UpdateDialogListener(child: scopedApp),
    );
  }
}

/// Builds the [VideoPublishService] a [BackgroundPublishBloc] retry runs on.
///
/// A retried draft keeps its `scheduledAt`, so it needs the scheduled-post
/// outbox as much as the first attempt did; without it the service would
/// post the video straight away (#3538).
@visibleForTesting
VideoPublishService createBackgroundPublishService(
  WidgetRef ref, {
  required OnProgressChanged onProgress,
}) {
  final profileRepository = ref.read(profileRepositoryProvider);
  return VideoPublishService(
    rerenderDraft: DraftRenderParametersService(
      rasterizer: ref.read(layerRasterizerProvider),
      bakeCapturedChromaKey: ref
          .read(clipManagerProvider.notifier)
          .bakeCapturedChromaKey,
    ).renderDraft,
    checkFlashes: ref.read(flashCheckServiceProvider).measureDraft,
    uploadManager: ref.read(uploadManagerProvider),
    authService: ref.read(authServiceProvider),
    videoEventPublisher: ref.read(videoEventPublisherProvider),
    blossomService: ref.read(blossomUploadServiceProvider),
    draftService: ref.read(draftStorageServiceProvider),
    mentionResolutionService: profileRepository == null
        ? null
        : MentionResolutionService(profileRepository: profileRepository),
    collaboratorInviteService: CollaboratorInviteService(
      dmRepository: ref.read(dmRepositoryProvider),
      l10n: currentAppL10n(ref.read(sharedPreferencesProvider)),
    ),
    scheduledPostsRepository: ref.read(scheduledPostsRepositoryProvider),
    privateVideosRepository: ref.read(privateVideosRepositoryProvider),
    onCollabVideoPublished: (roomId, address) =>
        ref.read(collabRoomServiceProvider).markPosted(roomId, address),
    appendToSeries: ref.read(appendSeriesEpisodeProvider),
    cutSeriesPart: SeriesPartCutter(
      attachCreatorIdentity: ref.read(creatorIdentityProofProvider).attach,
      signing: (
        currentPubkey: () => ref.read(authServiceProvider).currentPublicKeyHex,
        factory: ref.read(c2paCreatorBindingFactoryProvider),
      ),
    ).cut,
    performanceMonitor: ref.read(performanceMonitoringServiceProvider),
    isDmRestricted: () => ref.read(isDmRestrictedProvider),
    onProgressChanged: ({required String draftId, required double progress}) {
      onProgress(draftId: draftId, progress: progress);
    },
  );
}
