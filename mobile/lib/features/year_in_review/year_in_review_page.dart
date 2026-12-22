// ABOUTME: Entry point and repeatable private preview for Divine 2026 in Loops.

import 'dart:io';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show UserProfile, VideoEvent;
import 'package:openvine/config/official_accounts.dart' show kHqPubkeyHex;
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/features/year_in_review/year_in_review_cubit.dart';
import 'package:openvine/features/year_in_review/year_in_review_preview.dart';
import 'package:openvine/features/year_in_review/year_in_review_publish.dart';
import 'package:openvine/features/year_in_review/year_in_review_renderer.dart';
import 'package:openvine/features/year_in_review/year_in_review_repository.dart';
import 'package:openvine/features/year_in_review/year_in_review_sound_credits.dart';
import 'package:openvine/features/year_in_review/year_in_review_sound_credits_repository.dart';
import 'package:openvine/features/year_in_review/year_in_review_sound_takedowns.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/nip05_verification_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/permissions_providers.dart';
import 'package:openvine/providers/service_providers.dart';
import 'package:openvine/providers/sounds_providers.dart';
import 'package:openvine/providers/upload_media_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/services/gallery_save_service.dart';
import 'package:openvine/services/nip98_auth_service.dart' show HttpMethod;
import 'package:openvine/services/nip98_http_client.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/share_sheet.dart';
import 'package:openvine/widgets/gallery_permission_sheet.dart';
import 'package:openvine/widgets/profile/profile_tab_thumbnail.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show EditorVideo;
import 'package:unified_logger/unified_logger.dart';

const _communityListId = 'list_1794339500367';

class YearInReviewEntryTile extends ConsumerWidget {
  const YearInReviewEntryTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(
      isFeatureEnabledProvider(FeatureFlag.yearInReview),
    );
    final owner = ref.watch(nostrSessionProvider).signedInPubkey;
    if (!enabled || owner == null || !YearInReviewRenderer.isSupported) {
      return const SizedBox.shrink();
    }
    return DivineListTile(
      icon: DivineIconName.videoCamera,
      title: context.l10n.yearInReviewTitle,
      onTap: () => context.push(RoutePaths.yearInReview),
    );
  }
}

class YearInReviewPage extends ConsumerWidget {
  const YearInReviewPage({super.key});

  static const routeName = 'year-in-review';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(
      isFeatureEnabledProvider(FeatureFlag.yearInReview),
    );
    final session = ref.watch(nostrSessionProvider);
    final owner = session.signedInPubkey;
    return Scaffold(
      appBar: DiVineAppBar(
        title: context.l10n.yearInReviewTitle,
        showBackButton: true,
        onBackPressed: () =>
            context.safePop(fallback: RoutePaths.creatorAnalytics),
      ),
      body: !enabled || !YearInReviewRenderer.isSupported || owner == null
          ? Center(child: Text(context.l10n.yearInReviewUnavailable))
          : !session.isReadyForActiveClient
          ? const Center(child: DivineCircularProgressIndicator())
          : _YearInReviewSession(key: ValueKey(owner), owner: owner),
    );
  }
}

class _YearInReviewSession extends ConsumerWidget {
  const _YearInReviewSession({required this.owner, super.key});

  final String owner;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final base = Uri.parse(ref.watch(currentEnvironmentProvider).apiBaseUrl);
    final auth = ref.watch(nip98AuthServiceProvider);
    final authService = ref.watch(authServiceProvider);
    final videos = ref.watch(videosRepositoryProvider);
    final sounds = ref.watch(soundsRepositoryProvider);
    final http = ref.watch(_recapHttpClientProvider);
    final uploadManager = ref.watch(uploadManagerProvider);
    final eventPublisher = ref.watch(videoEventPublisherProvider);
    return BlocProvider(
      // The cubit captures every watched dependency, so a rebuilt one starts a
      // fresh session instead of signing through a stale instance.
      key: ValueKey(
        (
          owner,
          base,
          auth,
          authService,
          videos,
          sounds,
          http,
          uploadManager,
          eventPublisher,
        ),
      ),
      create: (_) {
        final publisher = YearInReviewPublisher(
          uploadManager: uploadManager,
          eventPublisher: eventPublisher,
          authService: authService,
        );
        final renderer = YearInReviewRenderer();
        return YearInReviewCubit(
          owner: owner,
          repository: YearInReviewRepository(
            baseUri: base,
            client: http,
            authorize: (uri, requestOwner) async {
              if (authService.currentPublicKeyHex != requestOwner) return null;
              final token = await auth.createAuthToken(
                url: uri.toString(),
                method: HttpMethod.get,
                reuseCached: false,
              );
              if (token?.signedEvent.pubkey != requestOwner ||
                  authService.currentPublicKeyHex != requestOwner) {
                return null;
              }
              return token?.authorizationHeader;
            },
            // Relay copies carry no moderation labels, so read Funnelcake's.
            loadVideos: (ids) => videos.getVideosForList(
              ids,
              includeFeedShape: false,
              apiOnly: true,
            ),
          ),
          render: renderer.render,
          cancelRender: renderer.cancel,
          loadManifestSounds: loadYearInReviewManifestSounds,
          soundTakedowns: YearInReviewSoundTakedowns(
            loadSound: sounds.fetchSoundByIdConfirmed,
            refreshPolicies: videos.refreshAudioReusePolicies,
          ),
          soundCreditsRepository: YearInReviewSoundCreditsRepository(
            loadSound: sounds.fetchSoundById,
          ),
          publish: (file, title, caption, recap, checkSounds) =>
              publisher.publish(
                file: file,
                ownerPubkey: owner,
                title: title,
                caption: caption,
                checkSounds: checkSounds,
                contentWarnings: recap.videos.expand(
                  (video) => video.contentWarningLabels,
                ),
              ),
        );
      },
      child: const YearInReviewView(),
    );
  }
}

final Provider<Nip98HttpClient> _recapHttpClientProvider = Provider.autoDispose(
  (ref) {
    final client = Nip98HttpClient(
      inner: ref.watch(instrumentedHttpClientFactoryProvider)(),
      authService: ref.watch(nip98AuthServiceProvider),
      trustedOrigin: Uri.parse(
        ref.watch(currentEnvironmentProvider).apiBaseUrl,
      ),
    );
    ref.onDispose(client.close);
    return client;
  },
);

class YearInReviewView extends ConsumerStatefulWidget {
  const YearInReviewView({super.key});

  @override
  ConsumerState<YearInReviewView> createState() => _YearInReviewViewState();
}

class _YearInReviewViewState extends ConsumerState<YearInReviewView> {
  final _caption = TextEditingController();
  bool _includeStats = true;
  bool _confirmPost = false;
  bool _omittedClips = false;

  @override
  void initState() {
    super.initState();
    _runRecapAction(
      context.read<YearInReviewCubit>().load(),
      'load year in review',
    );
  }

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<YearInReviewCubit>();
    final owner = cubit.owner;
    final profile = ref.watch(userProfileReactiveProvider(owner)).value;
    final claim = profile?.nip05;
    final verified =
        claim != null &&
        ref
                .watch(
                  nip05ClaimVerificationProvider(
                    Nip05Claim(pubkey: owner, nip05: claim),
                  ),
                )
                .asData
                ?.value ==
            Nip05VerificationStatus.verified;
    final creatorName =
        profile?.bestDisplayName ?? UserProfile.defaultDisplayNameFor(owner);
    final creatorIdentifier = verified ? profile?.displayNip05 ?? '' : '';

    return BlocBuilder<YearInReviewCubit, YearInReviewState>(
      builder: (context, state) {
        final recap = state.recap;
        final file = state.file;
        final l10n = context.l10n;
        final stats = recap == null
            ? const <YearInReviewRenderStat>[]
            : _stats(context, recap);
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (recap != null && file == null) ...[
                  Text(
                    l10n.yearInReviewTitle,
                    style: VineTheme.displayMediumFont(
                      color: context.vineColors.primaryText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(l10n.yearInReviewThrough(_date(context, recap.lastDay))),
                  const SizedBox(height: 12),
                  DivineSwitchTile(
                    title: l10n.yearInReviewIncludeStats,
                    value: _includeStats,
                    onChanged: state.isBusy
                        ? null
                        : (value) => setState(() => _includeStats = value),
                  ),
                  if (_includeStats)
                    for (final metric in stats)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text('${metric.value} · ${metric.label}'),
                      ),
                  if (recap.videos.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      l10n.yearInReviewTopVideos(recap.videos.length),
                      style: VineTheme.headlineSmallFont(
                        color: context.vineColors.primaryText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _RankedVideos(videos: recap.videos),
                  ],
                  const SizedBox(height: 16),
                  DivineButton(
                    label: l10n.yearInReviewPreview,
                    isLoading:
                        state.operation == YearInReviewOperation.rendering,
                    onPressed:
                        state.isBusy || (!_includeStats && recap.videos.isEmpty)
                        ? null
                        : () {
                            // A recap made again starts from its own preview.
                            setState(() {
                              _confirmPost = false;
                              _omittedClips = false;
                            });
                            _runRecapAction(
                              cubit.render(
                                _request(
                                  context,
                                  recap,
                                  stats,
                                  creatorName: creatorName,
                                  creatorIdentifier: creatorIdentifier,
                                ),
                              ),
                              'render year in review',
                            );
                          },
                  ),
                ],
                if (file != null) ...[
                  YearInReviewPreview(
                    file: file,
                    playbackEnabled: !_confirmPost && !state.isBusy,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.yearInReviewThrough(_date(context, recap!.lastDay)),
                  ),
                  if (_omittedClips) Text(l10n.yearInReviewClipsUnavailable),
                  const SizedBox(height: 12),
                  if (state.published case final location?) ...[
                    DivineButton(
                      label: l10n.clickableTextViewVideoLink,
                      onPressed: () => context.push(
                        RoutePaths.videoDetailForId(location.pathSegments.last),
                      ),
                    ),
                    const SizedBox(height: 8),
                    DivineButton(
                      label: l10n.yearInReviewSharePost,
                      onPressed: () => _runRecapAction(
                        showShareSheet(context, ShareParams(uri: location)),
                        'share published year in review',
                      ),
                    ),
                  ] else if (_confirmPost) ...[
                    Text(l10n.yearInReviewPublicPost),
                    const SizedBox(height: 8),
                    DivineTextField(
                      controller: _caption,
                      labelText: l10n.videoMetadataDescriptionLabel,
                      keyboardType: .multiline,
                      textInputAction: .newline,
                      minLines: 1,
                      maxLines: 10,
                      maxLength: 500,
                    ),
                    DivineButton(
                      label: l10n.videoMetadataPostButton,
                      isLoading:
                          state.operation == YearInReviewOperation.publishing,
                      onPressed: state.isBusy
                          ? null
                          : () => _runRecapAction(
                              cubit.publish(
                                title: l10n.yearInReviewTitle,
                                caption: _caption.text.trim(),
                              ),
                              'publish year in review',
                            ),
                    ),
                    DivineButton(
                      label: l10n.commonCancel,
                      type: DivineButtonType.secondary,
                      onPressed: state.isBusy
                          ? null
                          : () => setState(() => _confirmPost = false),
                    ),
                  ] else
                    DivineButton(
                      label: l10n.yearInReviewPost,
                      onPressed: () => setState(() => _confirmPost = true),
                    ),
                  const SizedBox(height: 8),
                  DivineButton(
                    label: l10n.shareVideoLabel,
                    type: DivineButtonType.secondary,
                    onPressed: state.isBusy
                        ? null
                        : () => _runRecapAction(
                            showShareSheet(
                              context,
                              ShareParams(
                                files: [
                                  XFile(file.path, mimeType: 'video/mp4'),
                                ],
                                fileNameOverrides: const [
                                  'divine-2026-in-loops.mp4',
                                ],
                              ),
                            ),
                            'share year in review video',
                          ),
                  ),
                  const SizedBox(height: 8),
                  DivineButton(
                    label: l10n.shareSheetSaveToGallery,
                    type: DivineButtonType.secondary,
                    onPressed: state.isBusy
                        ? null
                        : () => _runRecapAction(
                            _save(file),
                            'save year in review',
                          ),
                  ),
                ],
                if (state.operation == YearInReviewOperation.loading)
                  const Center(child: DivineCircularProgressIndicator()),
                if (state.failure != null) ...[
                  const SizedBox(height: 12),
                  Text(l10n.commonSomethingWentWrong),
                  if (state.failure == YearInReviewFailure.load)
                    DivineButton(
                      label: l10n.commonRetry,
                      onPressed: () =>
                          _runRecapAction(cubit.load(), 'retry year in review'),
                    ),
                ],
                const SizedBox(height: 20),
                DivineListTile(
                  icon: DivineIconName.videoCamera,
                  title: l10n.yearInReviewCommunity,
                  onTap: () => context.push(
                    RoutePaths.curatedListByAuthorFor(
                      pubkey: kHqPubkeyHex,
                      listId: _communityListId,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<YearInReviewRenderStat> _stats(
    BuildContext context,
    YearInReviewRecap recap,
  ) {
    final l10n = context.l10n;
    final format = NumberFormat.decimalPattern(l10n.localeName);
    final since = recap.viewerStatsStart;
    return [
      YearInReviewRenderStat(
        value: format.format(recap.posts),
        label: l10n.yearInReviewPosts,
      ),
      if (recap.uniqueViewers case final viewers?)
        YearInReviewRenderStat(
          value: l10n.yearInReviewApproximateValue(format.format(viewers)),
          label: since != null
              ? l10n.yearInReviewViewersSince(_date(context, since))
              : l10n.analyticsUniqueViewers,
        ),
      if (recap.likes case final likes?)
        YearInReviewRenderStat(
          value: format.format(likes),
          label: l10n.analyticsLikes,
        ),
      if (recap.comments case final comments?)
        YearInReviewRenderStat(
          value: format.format(comments),
          label: l10n.analyticsComments,
        ),
    ];
  }

  List<YearInReviewRenderStat> _clipStats(
    BuildContext context,
    VideoEvent video,
  ) {
    final l10n = context.l10n;
    final format = NumberFormat.compact(locale: l10n.localeName);
    final hasLoops =
        video.originalLoops != null ||
        video.liveLoops != null ||
        video.loopCountSnapshot != null ||
        int.tryParse(video.rawTags['views'] ?? '') != null;
    final loops = hasLoops ? video.totalLoops : null;
    return [
      if (loops != null && loops >= 0)
        YearInReviewRenderStat(
          value: format.format(loops),
          label: l10n.metadataLoopsLabel(loops),
        ),
      if (video.nostrLikeCount case final likes? when likes >= 0)
        YearInReviewRenderStat(
          value: format.format(likes),
          label: l10n.analyticsLikes,
        ),
      if (video.nostrCommentCount case final comments? when comments >= 0)
        YearInReviewRenderStat(
          value: format.format(comments),
          label: l10n.analyticsComments,
        ),
    ];
  }

  YearInReviewRenderRequest _request(
    BuildContext context,
    YearInReviewRecap recap,
    List<YearInReviewRenderStat> stats, {
    required String creatorName,
    required String creatorIdentifier,
  }) {
    final l10n = context.l10n;
    final ranked = recap.videos.indexed.toList().reversed;
    return YearInReviewRenderRequest(
      title: l10n.yearInReviewTitle,
      endTitle: l10n.yearInReviewTagline,
      creatorName: creatorName,
      creatorIdentifier: creatorIdentifier,
      rankingLabel: l10n.yearInReviewTopVideos(recap.videos.length),
      periodLabel: l10n.yearInReviewThrough(_date(context, recap.lastDay)),
      clipsUnavailableLabel: l10n.yearInReviewClipsUnavailable,
      textDirection: Directionality.of(context),
      stats: _includeStats ? stats : const [],
      onOmittedClips: (_) {
        if (mounted) setState(() => _omittedClips = true);
      },
      clips: [
        for (final (index, video) in ranked)
          if (yearInReviewSource(video) case final url?)
            YearInReviewRenderClip(
              url: url,
              title: '#${index + 1}',
              includeAudio: !yearInReviewHasUnknownSound(video),
              audioSources: {?video.addressableId},
              soundCredits: yearInReviewSoundCredits(video),
              bundledSoundId: yearInReviewBundledSoundId(video),
              soundEventId: yearInReviewSoundEventId(video),
              stats: _includeStats ? _clipStats(context, video) : const [],
            ),
      ],
    );
  }

  static String _date(BuildContext context, DateTime date) =>
      DateFormat.yMMMd(context.l10n.localeName).format(date);

  Future<void> _save(File file) async {
    final saver = ref.read(gallerySaveServiceProvider);
    final video = EditorVideo.file(file);
    var result = await saver.saveVideoToGallery(video);
    if (result is GallerySavePermissionDenied &&
        !await isGalleryPermissionDismissedForever()) {
      if (!mounted) return;
      final choice = await showGalleryPermissionSheet(
        context,
        permissionsService: ref.read(permissionsServiceProvider),
      );
      if (choice != GalleryPermissionChoice.openedSettings &&
          choice != GalleryPermissionChoice.granted) {
        return;
      }
      result = await saver.saveVideoToGallery(video);
      // Settings opens outside the app, so this retry can run before access
      // changes. Stay quiet then, as the other gallery saves do.
      if (result is GallerySavePermissionDenied) return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result is GallerySaveSuccess
              ? context.l10n.watermarkDownloadDone
              : context.l10n.commonSomethingWentWrong,
        ),
      ),
    );
  }
}

class _RankedVideos extends StatelessWidget {
  const _RankedVideos({required this.videos});

  final List<VideoEvent> videos;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final (index, video) in videos.indexed)
        SizedBox(
          width: 95,
          child: Column(
            children: [
              if (video.contentWarningLabels.isEmpty)
                AspectRatio(
                  aspectRatio: 1,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: ProfileTabThumbnail(
                      thumbnailUrl: video.thumbnailUrl,
                      blurhash: video.blurhash,
                    ),
                  ),
                ),
              DivineButton(
                label: '#${index + 1}',
                semanticLabel: video.title?.isNotEmpty ?? false
                    ? video.title
                    : null,
                type: DivineButtonType.secondary,
                onPressed: () =>
                    context.push(RoutePaths.videoDetailForId(video.id)),
              ),
            ],
          ),
        ),
    ],
  );
}

void _runRecapAction(Future<void> operation, String description) {
  runDetached(
    operation,
    description,
    logName: 'YearInReviewView',
    category: LogCategory.video,
  );
}
