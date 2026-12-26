// ABOUTME: Detail screen for viewing a sound and videos using that sound.
// ABOUTME: A hero with the sound's credit above a panel of actions and videos.

import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:feed_repository/feed_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/saved_sounds/saved_sounds_bloc.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/saved_sound.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/sound_library_service_provider.dart';
import 'package:openvine/providers/sounds_providers.dart';
import 'package:openvine/router/nav_extensions.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/services/nsfw_content_filter.dart';
import 'package:openvine/services/saved_sound_context_builder.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/video_update_stream.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/composable_video_grid.dart';
import 'package:openvine/widgets/library/saved_sound_status_tile.dart';
import 'package:openvine/widgets/list_action_buttons.dart';
import 'package:openvine/widgets/list_author_byline.dart';
import 'package:openvine/widgets/rounded_grid_viewport.dart';
import 'package:provider/provider.dart' as inherited_provider;
import 'package:sound_service/sound_service.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:videos_repository/videos_repository.dart'
    show isNewerVideoRevision, mergeRepublishedVideo;

const _soundDetailCreatorAttributionIdentifier =
    'sound_detail_creator_attribution';
const _soundDetailPublisherAttributionIdentifier =
    'sound_detail_publisher_attribution';

/// How long the screen's confirmation / failure snackbars stay up.
const _snackBarDuration = Duration(seconds: 2);

/// Top of the rounded panel the videos sit on: the sound's [actions], then
/// an optional [title] introducing the grid.
class _SoundPanelHeader extends StatelessWidget {
  const _SoundPanelHeader({required this.actions, this.title});

  final List<Widget> actions;

  /// Names the grid only when it is not the obvious one: videos using the
  /// sound need no label on the sound's own page.
  final String? title;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.vineColors.surfaceContainerHigh,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(VineTheme.shellInnerCornerRadius),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, title == null ? 16 : 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 24,
          children: [
            ListActionButtons(buttons: actions),
            if (title != null)
              Text(
                title,
                style: VineTheme.labelLargeFont(
                  color: context.vineColors.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
      ),
    );
  }
}

/// Screen displaying details of a specific sound and videos using it.
///
/// Features:
/// - Hero with the sound's title, credit, duration, and video count
/// - Save button that adds it to My Sounds, or Use Sound when the editor's
///   sound picker opened the page
/// - Row saying the sound is saved, which opens its private details
/// - Preview button to play/stop audio preview
/// - Grid of videos using this sound
class SoundDetailScreen extends ConsumerStatefulWidget {
  /// Route name for this screen.
  static const routeName = 'sound';

  /// Path pattern for this route.
  static const path = '/sound/:id';

  /// Query parameter saying what the page was opened for.
  static const purposeQueryParameter = 'for';

  /// Value of [purposeQueryParameter] when the editor's sound picker opened
  /// the page; see [choosesForVideo].
  static const chooseForVideoPurpose = 'video';

  /// Creates a SoundDetailScreen.
  ///
  /// [sound] is the audio event to display.
  /// [sourceVideo] is optional — provided for original sounds to show
  /// the video this sound came from.
  const SoundDetailScreen({
    required this.sound,
    this.sourceVideo,
    this.choosesForVideo = false,
    super.key,
  });

  /// The audio event to display details for.
  final AudioEvent sound;

  /// The source video for original sounds (when [AudioEvent.isOriginalSound]).
  final VideoEvent? sourceVideo;

  /// Whether Use Sound picks [sound] for the video being edited, closing the
  /// page with `true`, instead of saving it to My Sounds.
  ///
  /// The editor's sound picker opens the page this way, so a sound's credit
  /// can be read before it is chosen.
  final bool choosesForVideo;

  @override
  ConsumerState<SoundDetailScreen> createState() => _SoundDetailScreenState();
}

class _SoundDetailScreenState extends ConsumerState<SoundDetailScreen> {
  bool _isPlayingPreview = false;
  bool _isLoadingPreview = false;

  /// Whether the video feed overlay is showing
  bool _showingVideoFeed = false;

  /// Starting index for video feed
  int _videoFeedStartIndex = 0;

  /// List of videos for the feed (populated when grid loads)
  List<VideoEvent> _videosForFeed = [];

  /// Cached reference to audio service for safe disposal
  AudioPlaybackService? _audioService;

  /// Newer published revision of [SoundDetailScreen.sourceVideo], when edited
  /// while this screen is open.
  VideoEvent? _sourceVideoRevision;

  @override
  void didUpdateWidget(SoundDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.sourceVideo?.id != oldWidget.sourceVideo?.id ||
        widget.sourceVideo?.addressableId !=
            oldWidget.sourceVideo?.addressableId) {
      _sourceVideoRevision = null;
    }
  }

  VideoEvent? get _currentSourceVideo {
    final source = widget.sourceVideo;
    if (source == null) return null;
    final revision = _sourceVideoRevision;
    return revision != null &&
            revision.addressableId == source.addressableId &&
            isNewerVideoRevision(revision, source)
        ? mergeRepublishedVideo(source, revision)
        : source;
  }

  AudioEvent get _currentSound {
    final sound = widget.sound;
    final source = _currentSourceVideo;
    if (!sound.isOriginalSound ||
        source == null ||
        identical(source, widget.sourceVideo)) {
      return sound;
    }
    final reuseTerms = originalSoundReuseTerms(source);
    return sound.copyWith(
      allowsReuse: reuseTerms ?? false,
      hasExplicitReuseConsent:
          source.audioReuseConsent == AudioReuseConsent.granted ||
          source.audioReuseConsent == AudioReuseConsent.declined,
      requiresCurrentReuseVerification:
          reuseTerms == true &&
          source.audioReuseConsent == AudioReuseConsent.unspecified,
    );
  }

  void _onSourceVideoUpdated(VideoEvent revision) {
    final source = widget.sourceVideo;
    final address = revision.addressableId;
    if (source == null ||
        address == null ||
        source.addressableId != address ||
        !isNewerVideoRevision(revision, source)) {
      return;
    }
    final previous = _sourceVideoRevision;
    if (previous != null && !isNewerVideoRevision(revision, previous)) return;
    setState(() => _sourceVideoRevision = revision);
    ref
      ..invalidate(audioReuseTermsProvider(widget.sound))
      ..invalidate(audioReuseConsentProvider(widget.sound));
  }

  @override
  void dispose() {
    // Stop any playing preview when leaving the screen
    if (_isPlayingPreview && _audioService != null) {
      runDetached(
        _audioService!.stop(),
        'stop sound preview during disposal',
        logName: 'SoundDetailScreen',
        category: LogCategory.ui,
      );
    }
    super.dispose();
  }

  Future<void> _togglePreview() async {
    if (_isLoadingPreview) return;

    // Cache audio service for safe disposal
    _audioService ??= ref.read(audioPlaybackServiceProvider);
    final audioService = _audioService!;

    if (_isPlayingPreview) {
      // Stop playing
      await audioService.stop();
      if (mounted) {
        setState(() {
          _isPlayingPreview = false;
        });
      }
      return;
    }

    // Check if sound has a URL to play
    if (widget.sound.url == null || widget.sound.url!.isEmpty) {
      Log.warning(
        'Cannot preview sound: no URL available (${widget.sound.id})',
        name: 'SoundDetailScreen',
        category: LogCategory.ui,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          DivineSnackbarContainer.snackBar(
            context.l10n.soundUnableToPreview,
            error: true,
            duration: _snackBarDuration,
          ),
        );
      }
      return;
    }

    setState(() {
      _isLoadingPreview = true;
    });

    try {
      Log.info(
        'Starting preview for sound: ${widget.sound.title} (${widget.sound.id})',
        name: 'SoundDetailScreen',
        category: LogCategory.ui,
      );

      await audioService.loadAudio(widget.sound.url!);
      // The page closed while the preview loaded; nothing would stop it.
      if (!mounted) return;
      setState(() {
        _isPlayingPreview = true;
        _isLoadingPreview = false;
      });
      await audioService.play();

      if (mounted) {
        setState(() {
          _isPlayingPreview = true;
          _isLoadingPreview = false;
        });
      }
    } catch (e) {
      Log.error(
        'Failed to preview sound: $e',
        name: 'SoundDetailScreen',
        category: LogCategory.ui,
      );
      if (mounted) {
        setState(() {
          _isPlayingPreview = false;
          _isLoadingPreview = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          DivineSnackbarContainer.snackBar(
            context.l10n.soundPreviewFailed,
            error: true,
            duration: _snackBarDuration,
          ),
        );
      }
    }
  }

  /// Whether the page picks the sound for a video instead of saving it.
  ///
  /// Only the picker that pushed the page waits for the answer. A page
  /// reloaded on the web, or opened from a link, saves as usual.
  bool get _picksForVideo => widget.choosesForVideo && context.canPop();

  void _onUseSound() {
    if (_picksForVideo) {
      // The picker attaches the sound; leaving the page stops its preview.
      context.safePop(result: true);
      return;
    }
    Log.info(
      'Saving sound to library: ${widget.sound.title} (${widget.sound.id})',
      name: 'SoundDetailScreen',
      category: LogCategory.ui,
    );

    unawaited(_saveSoundToLibrary());
  }

  Future<void> _saveSoundToLibrary() async {
    final viewer = ref.read(authServiceProvider).currentPublicKeyHex;
    AudioEvent sound;
    VideoEvent? source;
    // Consent covers only the source revision it was checked for, and an edit
    // can land while it is checked or while the preview stops. Sounds compare
    // equal across revisions, so the revision ids decide whether to ask again.
    do {
      source = _currentSourceVideo;
      sound = _currentSound;
      final permitted = await _mayReuse(sound, source: source, viewer: viewer);
      if (!mounted) return;
      if (!permitted ||
          ref.read(authServiceProvider).currentPublicKeyHex != viewer) {
        ScaffoldMessenger.of(context).showSnackBar(
          DivineSnackbarContainer.snackBar(
            context.l10n.soundReuseUnavailable,
            error: true,
          ),
        );
        return;
      }
      if (_isPlayingPreview && _audioService != null) {
        await _audioService!.stop();
        if (!mounted) return;
        setState(() {
          _isPlayingPreview = false;
        });
      }
    } while (_currentSourceVideo?.id != source?.id);

    SavedSoundSaveResult? result;
    try {
      if (ref.read(authServiceProvider).currentPublicKeyHex != viewer) return;
      result = await context.read<SavedSoundsBloc>().saveSound(
        sound,
        sourceContext: source == null
            ? null
            : const SavedSoundContextBuilder().fromVideo(
                source,
                creatorName: source.authorName,
              ),
      );
    } catch (_) {
      result = null;
    }
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      DivineSnackbarContainer.snackBar(
        switch (result) {
          SavedSoundSaveResult.saved => context.l10n.soundsSavedToLibrary,
          SavedSoundSaveResult.alreadySaved =>
            context.l10n.soundsAlreadySavedToLibrary,
          null => context.l10n.soundsSaveFailed,
        },
        error: result == null,
        duration: _snackBarDuration,
      ),
    );
  }

  /// Whether [viewer] may reuse [sound], asked fresh.
  ///
  /// The consent providers are keyed by a sound that compares equal across
  /// source revisions, and the server policy is looked up by address, so the
  /// declined or invalid terms of the [source] revision this screen holds are
  /// checked here when that video is the sound's own source.
  Future<bool> _mayReuse(
    AudioEvent sound, {
    required VideoEvent? source,
    required String? viewer,
  }) async {
    final isOwner =
        viewer != null && viewer.isNotEmpty && viewer == sound.pubkey;
    if (!isOwner) {
      if (audioReuseTermsFromEvent(sound) == false) return false;
      final address = source?.addressableId;
      if (source != null &&
          address != null &&
          address == sound.sourceVideoReference &&
          originalSoundReuseTerms(source) == false) {
        return false;
      }
    }
    try {
      ref.invalidate(audioReuseTermsProvider(sound));
      ref.invalidate(audioReuseConsentProvider(sound));
      return await ref.read(audioReuseConsentProvider(sound).future);
    } on Exception catch (_) {
      return false;
    }
  }

  /// Whether the viewer may reuse [SoundDetailScreen.sound].
  ///
  /// Explicit consent is accepted directly. Older Kind 1063 events are
  /// verified against their exact source video and otherwise fail closed.
  bool _canReuseSound() {
    final sound = _currentSound;
    final knownTerms = audioReuseTermsFromEvent(sound);
    // Keep the synchronously knowable owner gate local so the button does not
    // disappear for a frame on the creator's own sound.
    ref.watch(currentAuthStateProvider);
    final viewer = ref.watch(authServiceProvider).currentPublicKeyHex;
    if (viewer != null && viewer.isNotEmpty && viewer == sound.pubkey) {
      return true;
    }
    if (knownTerms == false) return false;
    return ref.watch(audioReuseConsentProvider(sound)).value ?? false;
  }

  /// Public reuse terms for [SoundDetailScreen.sound], or `null` while legacy
  /// consent is still being verified.
  bool? _reuseTerms() {
    final sound = _currentSound;
    if (audioReuseTermsFromEvent(sound) == false) return false;
    return ref.watch(audioReuseTermsProvider(sound)).value;
  }

  void _navigateToVideo(List<VideoEvent> videos, int index) {
    Log.info(
      'Showing video feed at index $index for video: ${videos[index].id}',
      name: 'SoundDetailScreen',
      category: LogCategory.ui,
    );

    // Stop preview if playing before showing video feed
    if (_isPlayingPreview && _audioService != null) {
      runDetached(
        _audioService!.stop(),
        'stop sound preview before opening video feed',
        logName: 'SoundDetailScreen',
        category: LogCategory.ui,
      );
      setState(() {
        _isPlayingPreview = false;
      });
    }

    // Show video feed overlay instead of navigating away
    setState(() {
      _videosForFeed = videos;
      _videoFeedStartIndex = index;
      _showingVideoFeed = true;
    });
  }

  void _closeVideoFeed() {
    Log.info(
      'Closing video feed overlay',
      name: 'SoundDetailScreen',
      category: LogCategory.ui,
    );
    setState(() {
      _showingVideoFeed = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.sourceVideo != null) {
      ref.listen(_soundVideoUpdatesProvider, (_, next) {
        if (next.asData?.value case final revision?) {
          _onSourceVideoUpdated(revision);
        }
      });
    }
    final currentSound = _currentSound;
    final currentSourceVideo = _currentSourceVideo;
    // A reused original sound carries the source video's id behind a `video_`
    // prefix; query usage/grid by the recovered event id that real reuses tag
    // in their `["e", <id>, relay, "audio"]` reference, not the synthetic id.
    final soundEventId = currentSound.attributionEventId ?? currentSound.id;
    final showsSourceVideo =
        currentSound.isOriginalSound && currentSourceVideo != null;
    final usageCountAsync = ref.watch(soundUsageCountProvider(soundEventId));
    final canReuseSound = _canReuseSound();
    final reuseAllowed = _reuseTerms();
    SavedSound? savedSound;
    try {
      savedSound = context.select<SavedSoundsBloc, SavedSound?>(
        (bloc) => bloc.state.sounds
            .where((record) => record.id == widget.sound.id)
            .firstOrNull,
      );
    } on inherited_provider.ProviderNotFoundException {
      // Standalone embeds can display sound details without a saved library.
    }
    final picksForVideo = _picksForVideo;

    // Everything above the grid scrolls with it, so a short viewport — or a
    // credit, tags and the saved sound row stacking up — never squeezes
    // the grid into a slot barely one row tall.
    final headerSlivers = <Widget>[
      SliverToBoxAdapter(
        child: _SoundHero(
          sound: currentSound,
          usageCount: usageCountAsync.value,
          reuseAllowed: reuseAllowed,
        ),
      ),
      if (savedSound != null)
        SliverToBoxAdapter(child: SavedSoundStatusTile(sound: savedSound)),
      SliverToBoxAdapter(
        child: _SoundPanelHeader(
          title: showsSourceVideo ? context.l10n.soundSourceVideo : null,
          actions: [
            DivineButton(
              label: _isPlayingPreview
                  ? context.l10n.soundStop
                  : context.l10n.soundPreview,
              type: DivineButtonType.secondary,
              leadingIcon: _isPlayingPreview
                  ? DivineIconName.squareFill
                  : DivineIconName.play,
              isLoading: _isLoadingPreview,
              semanticIdentifier: 'sound_detail_preview_button',
              onPressed: _togglePreview,
            ),
            // Saving is done once; the row above then says so. The picker can
            // still choose a sound that is already saved.
            if (canReuseSound && (picksForVideo || savedSound == null))
              DivineButton(
                label: picksForVideo
                    ? context.l10n.soundUseSound
                    : context.l10n.savedSoundSaveAction,
                leadingIcon: DivineIconName.plus,
                semanticIdentifier: 'sound_detail_use_button',
                onPressed: _onUseSound,
              ),
          ],
        ),
      ),
    ];

    return Scaffold(
      // One surface for the app bar and the hero, as on the list and series
      // pages; the videos sit on the rounded panel below it.
      backgroundColor: context.vineColors.nav,
      appBar: _showingVideoFeed
          ? null
          : DiVineAppBar(
              // The sound's title heads the hero below, so the bar has none.
              titleWidget: const SizedBox.shrink(),
              showBackButton: true,
              onBackPressed: context.safePop,
            ),
      body: Stack(
        children: [
          Semantics(
            identifier: 'sound_detail_screen_${widget.sound.id}',
            container: true,
            child: RoundedGridViewport(
              // When a source video is on hand (own original sound), show it
              // directly; otherwise query by the recovered audio event id.
              child: showsSourceVideo
                  ? _SoundVideoGrid(
                      videos: [currentSourceVideo],
                      headerSlivers: headerSlivers,
                      onVideoTap: _navigateToVideo,
                      applyFeedFilter: false,
                      placeholder: _VideosEmptyState(
                        title: context.l10n.soundVideosUnavailable,
                        message: context.l10n.soundCouldNotLoadDetails,
                      ),
                    )
                  : _VideosGrid(
                      audioEventId: soundEventId,
                      headerSlivers: headerSlivers,
                      onVideoTap: _navigateToVideo,
                    ),
            ),
          ),

          // Video feed overlay
          if (_showingVideoFeed && _videosForFeed.isNotEmpty)
            _SoundVideoFeedOverlay(
              videos: _videosForFeed,
              startIndex: _videoFeedStartIndex,
              soundTitle: widget.sound.title ?? context.l10n.soundOriginalSound,
              onClose: _closeVideoFeed,
            ),
        ],
      ),
    );
  }
}

/// The block above the panel: the sound's title, who made and shared it, its
/// duration and use count, its licence, whether it may be remixed, and its
/// tags — laid out like a list or series page's hero.
class _SoundHero extends ConsumerStatefulWidget {
  const _SoundHero({
    required this.sound,
    required this.usageCount,
    required this.reuseAllowed,
  });

  final AudioEvent sound;

  /// How many videos reuse this sound, or `null` while unknown.
  final int? usageCount;
  final bool? reuseAllowed;

  @override
  ConsumerState<_SoundHero> createState() => _SoundHeroState();
}

class _SoundHeroState extends ConsumerState<_SoundHero> {
  String? _artistName;
  String? _license;
  String? _licenseUrl;
  String? _sourceUrl;

  /// Whether this bundled sound plays a changed copy of its recording: a cut
  /// of it, or the edited copy the app plays for a sound it no longer ships.
  /// A published sound says so in its own description instead.
  bool _isBundledChanged = false;

  @override
  void initState() {
    super.initState();
    _lookUpAttribution();
  }

  void _lookUpAttribution() {
    final sound = widget.sound;
    _artistName = sound.creatorName;
    _license = sound.licenseName;
    _licenseUrl = _launchableUrl(sound.licenseUrl);
    _sourceUrl = _launchableUrl(sound.source);
    if (sound.externalSource case final external?) {
      _artistName ??= external.creatorName;
      _license ??= external.license.name;
      _licenseUrl ??= _launchableUrl(external.license.url);
      _sourceUrl ??= _launchableUrl(external.sourceUrl);
    }
    if (!sound.isBundled) return;

    final soundId = sound.id.replaceFirst('${AudioEvent.bundledMarker}_', '');
    final service = ref.read(soundLibraryServiceSyncProvider);
    final vineSound = service.getSoundById(soundId);
    if (vineSound != null) {
      _artistName = vineSound.artist;
      _license = vineSound.license;
      _licenseUrl = _launchableUrl(vineSound.licenseUrl);
      _sourceUrl = _launchableUrl(vineSound.sourceUrl);
      _isBundledChanged = vineSound.isExcerpt || vineSound.isEdited;
    }
  }

  /// [AudioEvent.source] carries free-text attribution ("Original Sound",
  /// "Artist via Freesound") as often as a real URL, so only an absolute URL
  /// becomes a tappable "View source" link — anything else would render a link
  /// that `canLaunchUrl` rejects on tap.
  static String? _launchableUrl(String? value) {
    if (value == null) return null;
    final uri = Uri.tryParse(value);
    return uri != null && uri.hasScheme && uri.hasAuthority ? value : null;
  }

  String get _formattedDuration {
    final seconds = widget.sound.duration;
    if (seconds == null || seconds <= 0) return '';
    if (seconds < 60) {
      return '${seconds.toStringAsFixed(1)}s';
    }
    final minutes = (seconds / 60).floor();
    final remainingSeconds = (seconds % 60).toStringAsFixed(0);
    return '$minutes:${remainingSeconds.padLeft(2, '0')}';
  }

  String? _videoCountText(AppLocalizations l10n) {
    return switch (widget.usageCount) {
      null => null,
      0 => l10n.soundNoVideoCount,
      1 => l10n.soundOneVideo,
      final count => l10n.soundVideoCount(count),
    };
  }

  @override
  Widget build(BuildContext context) {
    final sound = widget.sound;
    final profileCreditPubkey = _profileCreditPubkey(sound);
    // Divine's imported library changes most of its recordings before
    // sharing them (loudness, edge silence, length) and says so in the
    // event; the app plays those copies for the sounds it no longer ships,
    // two of them CC BY cuts of longer recordings. An Attribution licence
    // asks the credit to say so.
    final isEdited =
        sound.requiresAttribution &&
        (sound.isChangedFromOriginal || _isBundledChanged);
    // Matches the feed pill and the metadata sheet: a credited creator who is
    // not the signer means the signer only shared the sound. Bundled sounds
    // carry a marker pubkey rather than a real signer, so they are excluded
    // instead of being credited to a generated name.
    final showsSeparatePublisher =
        _artistName != null &&
        !sound.isBundled &&
        sound.creatorPubkey != sound.pubkey;
    final colors = context.vineColors;
    final l10n = context.l10n;
    final hasCreditDetails = _license != null || isEdited || _sourceUrl != null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, kListHeroBottomPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Semantics(
            header: true,
            child: Text(
              sound.title ?? l10n.soundOriginalSound,
              style: VineTheme.headlineSmallFont(color: colors.primaryText),
            ),
          ),
          if (profileCreditPubkey != null)
            ListAuthorByline(
              authorPubkey: profileCreditPubkey,
              name: _artistName,
              bylineFor: l10n.soundCreatorBy,
              semanticsIdentifier: _soundDetailCreatorAttributionIdentifier,
              onTap: () => context.pushOtherProfile(profileCreditPubkey),
            )
          else if (_artistName case final artistName?)
            Text(
              l10n.soundCreatorBy(artistName),
              style: VineTheme.labelLargeFont(color: colors.secondaryText),
            ),
          if (showsSeparatePublisher)
            ListAuthorByline(
              authorPubkey: sound.pubkey,
              bylineFor: l10n.soundSharedBy,
              semanticsIdentifier: _soundDetailPublisherAttributionIdentifier,
              onTap: () => context.pushOtherProfile(sound.pubkey),
            ),
          if (_metadataText(l10n) case final metadata when metadata.isNotEmpty)
            Text(
              metadata,
              style: VineTheme.labelLargeFont(color: colors.primaryText),
            ),
          if (hasCreditDetails)
            _CreditDetails(
              license: _license,
              licenseUrl: _licenseUrl,
              sourceUrl: _sourceUrl,
              isEdited: isEdited,
            ),
          if (widget.reuseAllowed case final reuseAllowed?)
            Text(
              reuseAllowed ? l10n.soundRemixingAllowed : l10n.soundCreditOnly,
              style: VineTheme.labelLargeFont(
                color: reuseAllowed
                    ? colors.accentBrand
                    : colors.onSurfaceVariant,
              ),
            ),
          if (sound.publicTags.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final tag in sound.publicTags)
                  Text(
                    '#$tag',
                    style: VineTheme.bodyMediumFont(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  String _metadataText(AppLocalizations l10n) {
    final duration = _formattedDuration;
    return [
      if (duration.isNotEmpty) duration,
      ?_videoCountText(l10n),
    ].join(' · ');
  }

  String? _profileCreditPubkey(AudioEvent sound) {
    if (sound.isBundled || sound.isLocalImport) return null;
    final creatorPubkey = sound.creatorPubkey;
    if (creatorPubkey != null && creatorPubkey.isNotEmpty) {
      return creatorPubkey;
    }
    if (_artistName == null) return sound.pubkey;
    return null;
  }
}

/// The licence the sound is shared under, whether it was changed from the
/// recording, and a link to its source, as one line under the credit.
class _CreditDetails extends StatelessWidget {
  const _CreditDetails({
    required this.isEdited,
    this.license,
    this.licenseUrl,
    this.sourceUrl,
  });

  final String? license;

  /// Makes [license] a link to the licence, whose text or link CC BY 4.0
  /// §3(a)(1)(C) asks a credit to include.
  final String? licenseUrl;

  /// Whether to say the sound was changed from the original recording, as
  /// CC BY 4.0 §3(a)(1)(B) asks of whoever shares a changed copy.
  final bool isEdited;

  final String? sourceUrl;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final license = this.license;
    final licenseUrl = this.licenseUrl;
    final sourceUrl = this.sourceUrl;
    final parts = <InlineSpan>[
      if (license != null)
        if (licenseUrl != null)
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: _ExternalLink(text: license, url: licenseUrl),
          )
        else
          TextSpan(text: license),
      if (isEdited) TextSpan(text: l10n.soundCreditEdited),
      if (sourceUrl != null)
        WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: _ExternalLink(text: l10n.soundViewSource, url: sourceUrl),
        ),
    ];
    return Text.rich(
      TextSpan(
        style: VineTheme.bodyMediumFont(
          color: context.vineColors.onSurfaceVariant,
        ),
        children: [
          for (final (index, part) in parts.indexed) ...[
            if (index > 0) const TextSpan(text: ' · '),
            part,
          ],
        ],
      ),
    );
  }
}

/// [text] as a link that opens [url] outside the app: the sound's source or
/// its licence.
class _ExternalLink extends StatelessWidget {
  const _ExternalLink({required this.text, required this.url});

  final String text;
  final String url;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: DivineTextLink(
        text: text,
        style: VineTheme.bodyMediumFont(color: context.vineColors.link)
            .copyWith(
              decoration: TextDecoration.underline,
              decorationColor: context.vineColors.link,
            ),
        onTap: () async {
          final uri = Uri.parse(url);
          if (await canLaunchUrl(uri)) {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          }
        },
      ),
    );
  }
}

final StreamProvider<VideoEvent> _soundVideoUpdatesProvider =
    StreamProvider.autoDispose(
      (ref) => videoUpdatesOf(ref.watch(videoEventServiceProvider)),
    );

/// The videos on the rounded panel, below [headerSlivers], with
/// [placeholder] on the panel while there are none to show.
///
/// The grid a list page uses: edge to edge, two columns on a phone, and each
/// tile in its own video's shape.
class _SoundVideoGrid extends ConsumerStatefulWidget {
  const _SoundVideoGrid({
    required this.videos,
    required this.headerSlivers,
    required this.onVideoTap,
    this.placeholder,
    this.applyFeedFilter = true,
  });

  final List<VideoEvent> videos;
  final List<Widget> headerSlivers;
  final void Function(List<VideoEvent> videos, int index) onVideoTap;
  final Widget? placeholder;

  /// Applies feed visibility to reused videos. The source tile is a direct
  /// reference and skips this filter.
  final bool applyFeedFilter;

  @override
  ConsumerState<_SoundVideoGrid> createState() => _SoundVideoGridState();
}

/// The viewer's content preferences, applied as the feeds apply them: these
/// videos are loaded by id, outside the repository's filtered readers.
VideoEvent? Function(VideoEvent video) _contentPreferencesFor(WidgetRef ref) {
  ref
    ..watch(contentFilterVersionProvider)
    ..watch(adultContentVerificationVersionProvider);
  return createContentPreferenceApplier(
    ref.watch(contentFilterServiceProvider),
    moderationLabelService: ref.watch(moderationLabelServiceProvider),
    viewerPubkey: () => ref.read(nostrSessionProvider).signedInPubkey,
  );
}

class _SoundVideoGridState extends ConsumerState<_SoundVideoGrid> {
  final _revisions = <String, VideoEvent>{};

  void _onVideoUpdated(VideoEvent revision) {
    final address = revision.addressableId;
    if (address == null ||
        !widget.videos.any(
          (video) =>
              video.addressableId == address &&
              isNewerVideoRevision(revision, video),
        )) {
      return;
    }
    final previous = _revisions[address];
    if (previous != null && !isNewerVideoRevision(revision, previous)) return;
    setState(() => _revisions[address] = revision);
  }

  VideoEvent _withLatestRevision(VideoEvent video) {
    final revision = _revisions[video.addressableId];
    return revision != null && isNewerVideoRevision(revision, video)
        ? mergeRepublishedVideo(video, revision)
        : video;
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = widget.placeholder;
    var visibleVideos = widget.videos;
    if (visibleVideos.isNotEmpty) {
      ref.watch(videoDeletionVersionProvider);
      final videoEventService = ref.watch(videoEventServiceProvider);
      ref.listen(_soundVideoUpdatesProvider, (_, next) {
        if (next.asData?.value case final revision?) _onVideoUpdated(revision);
      });
      final applyContentPreferences = widget.applyFeedFilter
          ? _contentPreferencesFor(ref)
          : null;
      visibleVideos = [
        for (final video in visibleVideos.map(_withLatestRevision))
          if (!videoEventService.isVideoEventKnownDeleted(video) &&
              (!widget.applyFeedFilter ||
                  !videoEventService.shouldHideVideo(video)))
            if (applyContentPreferences == null)
              video
            else
              ?applyContentPreferences(video),
      ];
    }
    return ComposableVideoGrid(
      videos: visibleVideos,
      useMasonryLayout: true,
      // The last row stays clear of the home indicator.
      padding: EdgeInsets.only(
        bottom: 4 + MediaQuery.paddingOf(context).bottom,
      ),
      backgroundColor: context.vineColors.surfaceContainerHigh,
      headerSlivers: widget.headerSlivers,
      onVideoTap: (videos, index, _) => widget.onVideoTap(videos, index),
      emptyBuilder: placeholder == null ? null : () => placeholder,
    );
  }
}

/// Grid of the videos that use the sound published as [audioEventId].
class _VideosGrid extends ConsumerWidget {
  const _VideosGrid({
    required this.audioEventId,
    required this.headerSlivers,
    required this.onVideoTap,
  });

  final String audioEventId;
  final List<Widget> headerSlivers;
  final void Function(List<VideoEvent> videos, int index) onVideoTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // One widget for every state of the query, so the scroll view and the
    // header slivers inside it keep their state when the ids arrive.
    return _VideosGridContent(
      audioEventId: audioEventId,
      videoIds: ref.watch(videosUsingSoundProvider(audioEventId)),
      headerSlivers: headerSlivers,
      onVideoTap: onVideoTap,
    );
  }
}

/// Placeholder content centred in whatever is left of the panel below the
/// header, growing past it — and scrolling — when the content is taller.
class _PlaceholderLayout extends StatelessWidget {
  const _PlaceholderLayout({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      ),
    );
  }
}

/// Placeholder shown while the videos for a sound load.
class _VideosLoadingState extends StatelessWidget {
  const _VideosLoadingState();

  @override
  Widget build(BuildContext context) {
    return const _PlaceholderLayout(
      children: [BrandedLoadingIndicator(size: 60)],
    );
  }
}

/// Placeholder shown when no video is available for the sound.
class _VideosEmptyState extends StatelessWidget {
  const _VideosEmptyState({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return _PlaceholderLayout(
      children: [
        DivineIcon(
          icon: DivineIconName.filmSlate,
          size: 64,
          color: context.vineColors.mutedText,
        ),
        const SizedBox(height: 16),
        Text(
          title,
          style: VineTheme.titleMediumFont(
            color: context.vineColors.primaryText,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          message,
          style: VineTheme.bodyMediumFont(
            color: context.vineColors.onSurfaceMuted,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// Placeholder shown when the videos for a sound failed to load.
class _VideosErrorState extends StatelessWidget {
  const _VideosErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _PlaceholderLayout(
      children: [
        const DivineIcon(
          icon: DivineIconName.warningCircle,
          size: 64,
          color: VineTheme.likeRed,
        ),
        const SizedBox(height: 16),
        Text(
          l10n.soundFailedToLoadVideos,
          style: VineTheme.titleMediumFont(
            color: context.vineColors.primaryText,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        DivineButton(
          label: l10n.soundRetry,
          leadingIcon: DivineIconName.arrowClockwise,
          onPressed: onRetry,
        ),
      ],
    );
  }
}

/// The grid for the ids [videoIds] resolves to, fetching each video before
/// showing it, with a placeholder on the panel while they load, when there
/// are none, and when the query failed.
class _VideosGridContent extends ConsumerStatefulWidget {
  const _VideosGridContent({
    required this.audioEventId,
    required this.videoIds,
    required this.headerSlivers,
    required this.onVideoTap,
  });

  final String audioEventId;
  final AsyncValue<List<String>> videoIds;
  final List<Widget> headerSlivers;
  final void Function(List<VideoEvent> videos, int index) onVideoTap;

  @override
  ConsumerState<_VideosGridContent> createState() => _VideosGridContentState();
}

class _VideosGridContentState extends ConsumerState<_VideosGridContent> {
  /// The answer [_videoEvents] was fetched for; a new one fetches again.
  List<String>? _fetchedIds;
  Map<String, VideoEvent?> _videoEvents = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchNewIds();
  }

  @override
  void didUpdateWidget(_VideosGridContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    _fetchNewIds();
  }

  void _fetchNewIds() {
    final ids = widget.videoIds.value;
    if (ids == null || ids.isEmpty || identical(ids, _fetchedIds)) return;
    _fetchedIds = ids;
    runDetached(
      _fetchVideoEvents(ids),
      'load sound videos',
      logName: 'VideosGridContent',
      category: LogCategory.ui,
    );
  }

  Future<void> _fetchVideoEvents(List<String> ids) async {
    setState(() {
      _isLoading = true;
    });

    final videoEventService = ref.read(videoEventServiceProvider);
    final nostrService = ref.read(nostrServiceProvider);
    final events = <String, VideoEvent?>{};

    for (final videoId in ids) {
      // First try to get from cache
      var video = videoEventService.getVideoById(videoId);

      // If not in cache, fetch from Nostr
      if (video == null) {
        try {
          final event = await nostrService.fetchEventById(videoId);
          if (event != null) {
            video = VideoEvent.fromNostrEvent(event);
          }
        } catch (e) {
          Log.error(
            'Failed to fetch video $videoId: $e',
            name: 'SoundDetailScreen',
            category: LogCategory.video,
          );
        }
      }

      events[videoId] = video;
    }

    // A newer answer started its own fetch, which owns the grid now.
    if (!mounted || !identical(ids, _fetchedIds)) return;
    setState(() {
      _videoEvents = events;
      _isLoading = false;
    });
    ref
        .read(screenAnalyticsServiceProvider)
        .markDataLoaded(
          PageLoadObserver.screenNameOf(context),
          dataMetrics: {'video_count': events.length},
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final videoIds = widget.videoIds;
    if (videoIds.value case final ids? when ids.isNotEmpty) {
      ref.watch(divineHostFilterVersionProvider);
      ref.watch(videoProvenanceFilterVersionProvider);
      ref.watch(contentFilterVersionProvider);
      // Re-filter the grid when a block/mute arrives so a newly blocked
      // author's videos disappear without leaving the screen (#4782 residual
      // leak).
      ref.watch(blocklistVersionProvider);
    }
    final fetched = videoIds.hasError || _isLoading ? null : videoIds.value;
    return _SoundVideoGrid(
      videos: fetched != null && identical(fetched, _fetchedIds)
          ? [for (final id in fetched) ?_videoEvents[id]]
          : const [],
      headerSlivers: widget.headerSlivers,
      onVideoTap: widget.onVideoTap,
      placeholder: videoIds.when(
        loading: () => const _VideosLoadingState(),
        error: (_, _) => _VideosErrorState(
          onRetry: () =>
              ref.invalidate(videosUsingSoundProvider(widget.audioEventId)),
        ),
        data: (ids) {
          if (ids.isEmpty) {
            return _VideosEmptyState(
              title: l10n.soundNoVideosYet,
              message: l10n.soundBeFirstToUse,
            );
          }
          if (_isLoading || !identical(ids, _fetchedIds)) {
            return const _VideosLoadingState();
          }
          return _VideosEmptyState(
            title: l10n.soundVideosUnavailable,
            message: l10n.soundCouldNotLoadDetails,
          );
        },
      ),
    );
  }
}

/// Full-screen video feed overlay for browsing videos using a sound.
///
/// Shows a swipeable pooled feed with a header showing sound info
/// and a close button to return to the grid view.
class _SoundVideoFeedOverlay extends ConsumerWidget {
  const _SoundVideoFeedOverlay({
    required this.videos,
    required this.startIndex,
    required this.soundTitle,
    required this.onClose,
  });

  final List<VideoEvent> videos;
  final int startIndex;
  final String soundTitle;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Stack(
      children: [
        PooledFullscreenVideoFeedScreen(
          source: VideoListViewSource(videos),
          feedRepository: StaticFeedRepository(),
          initialIndex: startIndex,
          contextTitle: soundTitle,
        ),

        // Header with close button and sound title
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    VineTheme.backgroundColor.withValues(alpha: 0.7),
                    VineTheme.transparent,
                  ],
                ),
              ),
              child: Row(
                children: [
                  // Close button
                  DivineIconButton(
                    icon: DivineIconName.x,
                    type: DivineIconButtonType.ghostOverMedia,
                    size: DivineIconButtonSize.small,
                    tooltip: context.l10n.soundCloseTooltip,
                    semanticLabel: context.l10n.soundCloseTooltip,
                    onPressed: onClose,
                  ),

                  // Sound title
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 6,
                      children: [
                        const DivineIcon(
                          icon: DivineIconName.musicNote,
                          color: VineTheme.vineGreen,
                          size: 18,
                        ),
                        Flexible(
                          child: Text(
                            soundTitle,
                            // Fixed light text: the backdrop here is a video
                            // frame, not a palette surface.
                            style: VineTheme.labelLargeFont(
                              color: VineTheme.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Balances the leading close button so the title stays
                  // optically centred.
                  const SizedBox(width: 48),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
