import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:funnelcake_api_client/funnelcake_api_client.dart'
    show SoundListSort;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart'
    show AudioEvent, AudioEventKind, SoundKind, VineSound, VineSoundKind;
import 'package:openvine/blocs/saved_sounds/saved_sounds_bloc.dart';
import 'package:openvine/blocs/song_catalog/song_catalog_cubit.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/extensions/divine_sound_extensions.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/features/video_sound_match/video_sound_match_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/mixins/reduced_motion_tab_controller_mixin.dart';
import 'package:openvine/models/paged_sounds.dart';
import 'package:openvine/models/saved_sound.dart';
import 'package:openvine/models/sound_cover.dart';
import 'package:openvine/observability/sound_picker_telemetry.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/saved_sounds_provider.dart';
import 'package:openvine/providers/service_providers.dart';
import 'package:openvine/providers/song_catalog_providers.dart';
import 'package:openvine/providers/sound_library_service_provider.dart';
import 'package:openvine/providers/sounds_providers.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/screens/sound_detail_screen.dart';
import 'package:openvine/screens/video_editor/video_audio_editor_timing_screen.dart';
import 'package:openvine/services/local_audio_import_service.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/dismiss_keyboard.dart';
import 'package:openvine/utils/semantics_announcement.dart';
import 'package:openvine/widgets/audio/sound_list_tile.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/private_key_search_warning.dart';
import 'package:openvine/widgets/search_clear_button.dart';
import 'package:openvine/widgets/unfocus_on_sheet_dismiss.dart';
import 'package:openvine/widgets/video_editor/audio_editor/audio_category_bar.dart';
import 'package:openvine/widgets/video_editor/audio_editor/audio_editor_selection_overlay.dart';
import 'package:openvine/widgets/video_editor/audio_editor/audio_kind_filter_pill.dart';
import 'package:openvine/widgets/video_editor/audio_editor/audio_list_tile.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:sound_service/sound_service.dart';
import 'package:sounds_repository/sounds_repository.dart'
    show
        SoundSearchResults,
        SoundSearchSource,
        linkDivineSounds,
        rankForYouSounds,
        rankSearchMatches;
import 'package:unified_logger/unified_logger.dart';

class AudioSelectionBottomSheet extends ConsumerStatefulWidget {
  const AudioSelectionBottomSheet({
    required this.scrollController,
    this.localAudioImportService,
    this.pickAudioFile,
    this.videoSoundMatch,
    this.enableLoopLength = false,
    @visibleForTesting this.audioService,
    @visibleForTesting this.telemetry,
    super.key,
  });

  /// The sheet's controller, which the lists drive so a drag on them closes
  /// the sheet.
  final ScrollController scrollController;
  final LocalAudioImportService? localAudioImportService;
  final Future<XFile?> Function()? pickAudioFile;

  /// The sounds that fit the video being edited, which For you lists first.
  /// The editor finds them as it opens, so they are usually there before the
  /// picker is; without a video, as in the camera, there is none.
  final VideoSoundMatchCubit? videoSoundMatch;

  /// Whether the timing screen a picked song opens lets its loop be shorter
  /// than the longest video. Only the editor does: the camera records its
  /// takes against the whole sound.
  final bool enableLoopLength;
  final AudioPlaybackService? audioService;
  final SoundPickerTelemetry? telemetry;

  /// Presents the picker as a full-height sheet, closed by dragging it down.
  /// It has no title row, so the lists get the room.
  ///
  /// [enableLoopLength] is passed on to the sheet.
  static Future<AudioEvent?> show(
    BuildContext context, {
    VideoSoundMatchCubit? videoSoundMatch,
    bool enableLoopLength = false,
  }) {
    return VineBottomSheet.show<AudioEvent>(
      context: context,
      maxChildSize: 1,
      initialChildSize: 1,
      minChildSize: VineTheme.bottomSheetDismissFloor,
      // The sheet's own messenger: a sound the reuse check refuses says so in
      // a snackbar, which would otherwise land on the editor's scaffold,
      // underneath the sheet.
      contentWrapper: (_, sheet) => ScaffoldMessenger(
        child: Scaffold(
          backgroundColor: VineTheme.transparent,
          resizeToAvoidBottomInset: false,
          body: sheet,
        ),
      ),
      buildScrollBody: (scrollController) => AudioSelectionBottomSheet(
        scrollController: scrollController,
        videoSoundMatch: videoSoundMatch,
        enableLoopLength: enableLoopLength,
      ),
    );
  }

  /// Starts loading what the picker opens on, For you with its covers and
  /// Divine's own sounds, so a picker opened soon after shows them at once
  /// instead of after the second or two their relay queries take.
  ///
  /// They stay loaded for a few minutes, so calling this again meanwhile
  /// costs nothing.
  static void preload(WidgetRef ref) {
    // The covers wait on For you, so reading them loads both.
    ref
      ..read(forYouSoundCoversProvider)
      ..read(divineSoundsProvider);
  }

  @override
  ConsumerState<AudioSelectionBottomSheet> createState() =>
      _AudioSelectionBottomSheetState();
}

class _AudioSelectionBottomSheetState
    extends ConsumerState<AudioSelectionBottomSheet>
    with TickerProviderStateMixin, ReducedMotionTabControllerMixin {
  late final AudioPlaybackService _audioService;
  late final SoundPickerTelemetry _telemetry;
  final _searchController = TextEditingController();
  String? _loadedSoundId;
  AudioEvent? _selectedItem;
  AudioCategory _category = .forYou;

  /// The kind every list is narrowed to, or `null` for all sounds.
  SoundKind? _kind;
  String _searchQuery = '';

  /// [_searchQuery] as it stood when the user last paused typing.
  ///
  /// The search is keyed on this rather than on every keystroke: one provider
  /// instance is created per distinct string, so an undebounced field would
  /// send a search per character.
  String _debouncedQuery = '';
  Timer? _searchDebounce;

  /// The search whose answer the community tabs show, once one has landed;
  /// only the tabs that order their matches as it did show it.
  ///
  /// Kept while the next search is in flight, under a bar that says so, so
  /// the list changes once, when the next answer lands. Narrowing the loaded
  /// rows as typed meanwhile would show other rows first, which Funnelcake's
  /// ranked, typo-tolerant answer then swaps out about a second later. A tab
  /// that orders its matches another way shows rows standing in for its own
  /// answer until that lands.
  _SoundSearch? _shownSearch;

  /// Who answered the last search, or `null` before any was answered.
  ///
  /// Once the relays have, because Funnelcake could not, a search shows the
  /// rows that match as typed at once: what the relays find is appended to
  /// them, so nothing swaps them out.
  SoundSearchSource? _lastSearchSource;

  /// The search [_answerListener] waits on.
  _SoundSearch? _awaitedSearch;
  ProviderSubscription<AsyncValue<PagedSounds>>? _answerListener;
  bool _isLoadingAudio = false;

  /// Whether a sound's page is open over the picker, or the sound chosen
  /// there is being attached. The page plays its own preview, and attaching
  /// may open the segment screen, so a preview here that finishes loading
  /// meanwhile stays paused.
  bool _showsDetails = false;

  /// How tall the card of the picked sound is, so the lists can scroll
  /// their last rows clear of it.
  final _selectionCardHeight = ValueNotifier<double>(0);

  /// How long the field must be quiet before the search is sent.
  static const _searchDebounceDelay = Duration(milliseconds: 350);

  /// The sound picked last and where it was picked, so how the pick ends is
  /// reported against the tab it came from.
  _Pick? _pick;

  /// Waits for the open tab's list, to report how long it took to show.
  ProviderSubscription<AsyncValue<PagedSounds>>? _tabLoadListener;
  StreamSubscription<SavedSoundsState>? _savedSoundsListener;

  /// The search being timed: the query the open tab sends, the kind it is
  /// narrowed to and the order of its equally good matches.
  String _timedSearchQuery = '';
  SoundKind? _timedSearchKind;
  SoundListSort? _timedSearchSort;
  ProviderSubscription<AsyncValue<SoundSearchResults>>? _searchListener;

  /// The lists shown, in tab order: Songs only while the song catalog is
  /// there.
  List<AudioCategory> get _categories => AudioCategory.available(
    songs: ref.read(songCatalogRepositoryProvider) != null,
  );

  @override
  int get tabCount => _categories.length;

  @override
  void initState() {
    super.initState();
    _audioService = widget.audioService ?? AudioPlaybackService();
    // A preview plays once, then stops and goes back to its start, so its
    // row and play button stop showing it as playing.
    _audioService.setRewindsAtEnd(rewinds: true);
    _telemetry =
        widget.telemetry ??
        SoundPickerTelemetry(
          surfaceTracker: ref.read(surfacePerformanceTrackerProvider),
          analytics: ref.read(analyticsEventSinkProvider),
          performanceMonitor: ref.read(performanceMonitoringServiceProvider),
        );
    _timeTabLoad(_category, isFirstTab: true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    syncTabController();
  }

  @override
  void dispose() {
    runDetached(
      _audioService.dispose(),
      'dispose audio playback service',
      logName: 'AudioSelectionBottomSheet',
      category: LogCategory.ui,
    );
    _searchDebounce?.cancel();
    _searchController.dispose();
    _selectionCardHeight.dispose();
    _stopWatchingTabLoad();
    _searchListener?.close();
    _answerListener?.close();
    _telemetry.dispose();
    super.dispose();
  }

  @override
  void onTabChanged() {
    if (tabController.indexIsChanging) return;
    final newCategory = _categories[tabController.index];
    if (_category != newCategory) {
      setState(() => _category = newCategory);
      _onCategoryOpened(newCategory);
    }
  }

  void _selectCategory(AudioCategory category) {
    final changed = _category != category;
    setState(() {
      _category = category;
      tabController.animateTo(_categories.indexOf(category));
    });
    if (changed) _onCategoryOpened(category);
  }

  void _onCategoryOpened(AudioCategory category) {
    _timeTabLoad(category, isFirstTab: false);
    _syncSearch();
  }

  /// Times [category] until its list first shows, if it has not shown yet.
  ///
  /// Listens to the list the build reads for the open tab, so it loads
  /// nothing the picker would not load anyway.
  void _timeTabLoad(AudioCategory category, {required bool isFirstTab}) {
    _stopWatchingTabLoad();
    final tab = _tabOf(category);
    if (tab == null) {
      // Whichever tab was being timed, the user has left it.
      _telemetry.dismissTabLoad();
      return;
    }
    if (!_telemetry.startTabLoad(tab, isFirstTab: isFirstTab)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _telemetry.markTabVisible(tab);
    });

    final ProviderListenable<AsyncValue<PagedSounds>> list;
    switch (tab) {
      case SoundPickerTab.forYou:
        list = forYouSoundsProvider;
      case SoundPickerTab.popular:
        list = popularSoundsProvider;
      case SoundPickerTab.newest:
        list = trendingSoundsProvider;
      case SoundPickerTab.mySounds:
        _timeSavedSoundsLoad();
        return;
    }
    _tabLoadListener = _listenUntilSettled(list, (
      sounds, {
      required wasSettled,
    }) {
      final paged = sounds.value;
      if (paged == null) {
        _telemetry.failTabLoad(tab);
      } else {
        _telemetry.completeTabLoad(
          tab,
          itemCount: paged.sounds.length,
          hasMore: paged.hasMore,
          wasLoaded: wasSettled,
        );
      }
    });
  }

  /// Times My sounds, which shows the library once it has loaded from
  /// storage.
  void _timeSavedSoundsLoad() {
    final bloc = context.read<SavedSoundsBloc>();
    bool settle(SavedSoundsState state, {required bool wasLoaded}) {
      if (state.status != SavedSoundsStatus.loaded) return false;
      _telemetry.completeTabLoad(
        SoundPickerTab.mySounds,
        itemCount: state.sounds.length,
        wasLoaded: wasLoaded,
      );
      return true;
    }

    if (settle(bloc.state, wasLoaded: true)) return;
    _savedSoundsListener = bloc.stream.listen((state) {
      if (settle(state, wasLoaded: false)) _stopWatchingTabLoad();
    });
  }

  void _stopWatchingTabLoad() {
    _tabLoadListener?.close();
    _tabLoadListener = null;
    unawaited(_savedSoundsListener?.cancel());
    _savedSoundsListener = null;
  }

  /// The debounced query the open tab sends out as a sound search: every
  /// tab's but My sounds', whose query is often a private label, and Songs',
  /// which asks the song catalog instead.
  String get _sentSearchQuery => switch (_category) {
    AudioCategory.forYou ||
    AudioCategory.popular ||
    AudioCategory.newest => _debouncedQuery,
    AudioCategory.songs || AudioCategory.mySounds => '',
  };

  /// The search the open tab sends out, among every sound, with its equally
  /// good matches in the tab's order ([_searchSortOf]).
  _SoundSearch get _sentSearch => (
    query: _sentSearchQuery,
    kind: _kind,
    sort: _searchSortOf(_category),
  );

  /// How [category] orders the sounds a search finds equally well: New the
  /// newest first. Popular keeps Funnelcake's own order, which already ranks
  /// them by use and trend and puts talking clips and later copies of an
  /// audio file after the rest; For you searches as Popular does, as the
  /// accounts the viewer follows have too few sounds to search on their own.
  /// `null` for Popular, For you and the lists that send no search.
  static SoundListSort? _searchSortOf(AudioCategory category) =>
      switch (category) {
        AudioCategory.newest => SoundListSort.recent,
        AudioCategory.forYou ||
        AudioCategory.popular ||
        AudioCategory.songs ||
        AudioCategory.mySounds => null,
      };

  /// Follows the search the open tab sends: times it, and shows its answer
  /// once it lands.
  void _syncSearch() {
    _syncSearchTiming();
    _awaitSearchAnswer();
  }

  /// Shows the answer to the search the open tab sends in place of the one
  /// shown, once it has landed.
  void _awaitSearchAnswer() {
    final search = _sentSearch;
    if (search == _awaitedSearch) return;
    _awaitedSearch = search;
    _answerListener?.close();
    _answerListener = null;
    if (!soundSearchSendsQuery(search.query)) return;

    _answerListener = _listenUntilSettled(_searchPagesOf(search), (
      pages, {
      required wasSettled,
    }) {
      // A newer edit can still be debouncing when this answer lands.
      if (search.query != _searchQuery) {
        _awaitedSearch = null;
        return;
      }
      // A failed search tells nothing about who would have answered it.
      final source = pages.hasValue
          ? ref.read(_searchResultsOf(search)).value?.source
          : null;
      setState(() {
        _shownSearch = search;
        _lastSearchSource = source ?? _lastSearchSource;
      });
    });
  }

  /// Times the search the open tab sends for the debounced query, the chosen
  /// kind and the tab's order.
  ///
  /// A search still in flight when the query, the kind or the order changes
  /// is reported abandoned: the picker stops listening to it. For you and
  /// Popular send the same search, so moving between them abandons nothing.
  void _syncSearchTiming() {
    final query = _sentSearchQuery;
    final sort = _searchSortOf(_category);
    if (query == _timedSearchQuery &&
        _kind == _timedSearchKind &&
        sort == _timedSearchSort) {
      return;
    }
    _timedSearchQuery = query;
    _timedSearchKind = _kind;
    _timedSearchSort = sort;
    _searchListener?.close();
    _searchListener = null;
    _telemetry.abandonSearch();
    if (!soundSearchSendsQuery(query)) return;

    _telemetry.startSearch();
    _searchListener = _listenUntilSettled(
      soundSearchResultsProvider(query, kind: _kind, sort: sort),
      (results, {required wasSettled}) {
        final answer = results.value;
        if (answer == null) {
          _telemetry.failSearch();
        } else {
          _telemetry.completeSearch(
            answer.sounds.length,
            source: answer.source,
            relays: answer.relays,
          );
        }
      },
    );
  }

  /// Hands [onSettled] the first value or error [provider] holds, with
  /// whether it held it already when this started listening.
  ///
  /// The caller closes the subscription when the tab or query changes, not
  /// once it settles: the build watches the same provider for that long, and
  /// an auto-disposed one closed before the build watched it would be built,
  /// and its relay query sent, a second time.
  ProviderSubscription<AsyncValue<T>> _listenUntilSettled<T>(
    ProviderListenable<AsyncValue<T>> provider,
    void Function(AsyncValue<T> settled, {required bool wasSettled}) onSettled,
  ) {
    var isFirst = true;
    var isSettled = false;
    return ref.listenManual<AsyncValue<T>>(provider, (_, next) {
      final wasSettled = isFirst;
      isFirst = false;
      if (isSettled || (!next.hasValue && !next.hasError)) return;
      isSettled = true;
      onSettled(next, wasSettled: wasSettled);
    }, fireImmediately: true);
  }

  void _onSearchChanged(String query) {
    _searchDebounce?.cancel();
    final typed = query.toLowerCase().trim();
    if (typed.isEmpty) {
      // Nothing is searched, so the lists show unsearched at once, and the
      // next search starts afresh rather than under this one's answer.
      setState(() {
        _searchQuery = '';
        _debouncedQuery = '';
        _shownSearch = null;
      });
      _syncSearch();
      return;
    }
    setState(() => _searchQuery = typed);
    if (_searchQuery == _debouncedQuery) {
      // An edit back to the dispatched query can use its settled answer.
      _awaitSearchAnswer();
      return;
    }
    _searchDebounce = Timer(_searchDebounceDelay, () {
      if (!mounted) return;
      setState(() => _debouncedQuery = _searchQuery);
      _syncSearch();
    });
  }

  /// The community [sounds] of a list that match the search.
  ///
  /// Not narrowed by kind here: with a kind chosen, every community list
  /// comes from Funnelcake's sound index narrowed to it already
  /// ([soundsOfKindProvider]), by the sounds' audio rather than by tags
  /// almost no sound carries.
  List<AudioEvent> _filterAudioEvents(List<AudioEvent> sounds) {
    if (_searchQuery.isEmpty) return sounds;
    return sounds
        .where((sound) => sound.matchesSearch(_searchQuery))
        .toList(growable: false);
  }

  /// Whether [sound] is of the chosen kind. A sound of unknown kind only
  /// shows while no kind is chosen.
  bool _isOfKind(AudioEvent sound) => _kind == null || sound.soundKind == _kind;

  /// The newest community sounds to show for the current query while the
  /// search shows the rows that match as typed ([_SearchView.typed]).
  ///
  /// The loaded page is filtered first, so the list narrows on the first
  /// keystroke instead of blanking while a debounced query is in flight. Once
  /// the relays' [searchResults] have answered for exactly what is typed, the
  /// sounds they reached that the page did not hold are appended; the search
  /// was narrowed to the chosen kind already.
  ///
  /// Appended rather than swapped in, for two reasons: rows the user can
  /// already see stay where they are when the answer lands, and the list
  /// cannot lose one if the repository's cache no longer holds the loaded
  /// page — as it briefly does not while a refresh is in flight.
  List<AudioEvent> _communitySounds(
    List<AudioEvent> loaded,
    AsyncValue<SoundSearchResults> searchResults,
  ) {
    final matches = _filterAudioEvents(loaded);
    if (_searchQuery.isEmpty) return matches;
    if (_debouncedQuery != _searchQuery) return matches;
    final reached = searchResults.value?.sounds;
    if (reached == null) return matches;
    final listed = matches.map((sound) => sound.id).toSet();
    return [
      ...matches,
      ...reached.where((sound) => listed.add(sound.id)),
    ];
  }

  static SoundSearchResultsProvider _searchResultsOf(_SoundSearch search) =>
      soundSearchResultsProvider(
        search.query,
        kind: search.kind,
        sort: search.sort,
      );

  static SoundSearchPagesProvider _searchPagesOf(_SoundSearch search) =>
      soundSearchPagesProvider(
        search.query,
        kind: search.kind,
        sort: search.sort,
      );

  static SoundSearchCoversProvider _searchCoversOf(_SoundSearch search) =>
      soundSearchCoversProvider(
        search.query,
        kind: search.kind,
        sort: search.sort,
      );

  /// [matches] by how well their title fits [query], the search typed when
  /// none is given, Divine's first among equals; as given while nothing is
  /// searched.
  List<T> _bySearchFit<T>(
    List<T> matches, {
    required String? Function(T item) titleOf,
    required AudioEvent Function(T item) audioOf,
    String? query,
  }) {
    final searched = query ?? _searchQuery;
    if (searched.isEmpty) return matches;
    return rankSearchMatches(
      matches,
      searched,
      titleOf: titleOf,
      isDivine: (item) => audioOf(item).isDivine,
    );
  }

  List<AudioEvent> _soundsBySearchFit(
    List<AudioEvent> matches, {
    String? query,
  }) => _bySearchFit(
    matches,
    titleOf: (sound) => sound.title,
    audioOf: (s) => s,
    query: query,
  );

  /// The "For you" list unsearched: the first page of followed sounds ranked
  /// in among Divine's own, and each later page ranked on its own after it.
  ///
  /// A later page holds only sounds older than the first's, so ranking it in
  /// with the rest would move rows the user has scrolled past.
  List<AudioEvent> _rankedForYou(
    List<List<AudioEvent>> followedPages,
    List<AudioEvent> divineSounds,
  ) {
    final now = clock.now();
    return [
      ...rankForYouSounds(
        followed: followedPages.firstOrNull ?? const [],
        divine: divineSounds,
        now: now,
      ),
      for (final page in followedPages.skip(1))
        ...rankForYouSounds(followed: page, divine: const [], now: now),
    ];
  }

  /// The cover the picked sound's row shows: the one it was published with,
  /// a saved sound's cover, or the frame of its source video.
  SoundCover? _selectedCover({
    required List<SavedSound> savedSounds,
    required Map<String, SoundCover?>? savedSourceCovers,
    required List<Map<String, SoundCover?>?> coversBySourceVideo,
  }) {
    final selected = _selectedItem;
    if (selected == null) return null;
    if (SoundCover.publishedWith(selected) case final cover?) return cover;
    if (_songCover(selected) case final cover?) return cover;
    for (final saved in savedSounds) {
      if (saved.id != selected.id) continue;
      final cover = SoundCover.forSavedSound(
        saved,
        sourceCovers: savedSourceCovers,
      );
      if (cover != null) return cover;
    }
    final reference = selected.sourceVideoReference;
    if (reference == null) return null;
    for (final covers in coversBySourceVideo) {
      if (covers?[reference] case final cover?) return cover;
    }
    return null;
  }

  /// Whether [sound] was taken from a video [lookup] looked for and did not
  /// find, deleted or hidden from this viewer, or whose creator lets no one
  /// else reuse its sound.
  ///
  /// Such a sound would not pass the reuse check, so its row would only
  /// refuse a tap. A sound [lookup] has not reached yet is not left out.
  bool _cannotBeReused(
    AudioEvent sound,
    AsyncValue<Map<String, SoundCover?>>? lookup,
  ) => SoundCover.cannotBeReused(
    sound,
    lookup == null || lookup.hasError ? null : lookup.value,
    viewerPubkeyHex: ref.read(authServiceProvider).currentPublicKeyHex,
  );

  /// Loads [sound] into the preview player, stopping whatever played, and
  /// returns it with the duration the file reports when the event carried
  /// none, so the overlay and the row can show it.
  Future<AudioEvent> _loadPreview(AudioEvent sound) async {
    // From here the player no longer holds the sound it held, so a sound
    // picked while this loads is loaded anew rather than played from it.
    _loadedSoundId = null;
    // Paused rather than stopped: stopping releases the platform player, and
    // building the next one adds about a tenth of a second to every preview.
    await _audioService.pause();
    final loadedDuration = sound.isLocalImport && sound.localFilePath != null
        ? await _audioService.loadAudioFromFile(sound.localFilePath!)
        // Streamed, so a long song starts without waiting for all of it.
        : await _audioService.loadAudio(sound.url!, streamUnlessCached: true);
    _loadedSoundId = sound.id;
    if (sound.duration == null && loadedDuration != null) {
      return sound.copyWith(duration: loadedDuration.inMilliseconds / 1000.0);
    }
    return sound;
  }

  Future<void> _togglePlayPause({bool enforcePlay = false}) async {
    if (_selectedItem == null) {
      return;
    }

    if (_audioService.isPlaying && !enforcePlay) {
      await _audioService.pause();
      await _audioService.seek(.zero);
      return;
    }

    final sound = _selectedItem!;

    if (sound.url == null || sound.url!.isEmpty) {
      Log.warning(
        'Cannot preview sound: no URL available (${sound.id})',
        name: 'AudioSelectionBottomSheet',
        category: LogCategory.ui,
      );
      return;
    }

    final shouldReload = _loadedSoundId != sound.id;

    Log.debug(
      'Starting preview: ${sound.title ?? sound.id}',
      name: 'AudioSelectionBottomSheet',
      category: LogCategory.ui,
    );

    try {
      // A sound just loaded, or played to its end, is at its start already,
      // and seeking there anyway holds the preview up while the player
      // buffers again.
      if (_audioService.position > .zero) await _audioService.seek(.zero);
      var resolvedSound = sound;
      if (shouldReload) {
        if (mounted) setState(() => _isLoadingAudio = true);
        try {
          resolvedSound = await _loadPreview(sound);
        } finally {
          // A sound picked meanwhile owns the flag, which holds Done while
          // its reuse check runs.
          if (mounted && _selectedItem?.id == sound.id) {
            setState(() => _isLoadingAudio = false);
          }
        }
      }

      // Another sound was picked while this one loaded; that one plays.
      if (!mounted || _selectedItem?.id != sound.id) return;
      setState(() {
        _selectedItem = resolvedSound;
      });
      if (_showsDetails) return;
      // Blocks here for the entire duration of playback — only
      // releases once the song finishes playing to the end or was paused.
      await _audioService.play();
    } catch (e) {
      Log.error(
        'Failed to preview sound: $e',
        name: 'AudioSelectionBottomSheet',
        category: LogCategory.ui,
      );
      _reportPreviewFailure(sound, e);
    } finally {
      if (_selectedItem == sound) {
        await _audioService.pause();
        if (mounted) setState(() {});
      }
    }
  }

  Future<void> _selectSound(AudioEvent sound) async {
    // Tapping the picked sound again unpicks it.
    if (_selectedItem?.id == sound.id) return _deselectSound();
    _pick = _Pick(
      soundId: sound.id,
      source: _pickSourceOf(_category),
      searched: _searchQuery.isNotEmpty,
    );

    // Bundled / imported / provider-catalog sounds carry their own terms and
    // never reach the resolver. Everything else — including the creator's own
    // sounds — is decided by `audioReuseConsentProvider`, which owns the owner
    // exception this call site used to be missing.
    var preview = sound;
    if (_needsReuseConsent(sound)) {
      // A sound the check refuses must not play, so the preview waits for it,
      // with the row picked and the overlay loading. The file loads
      // meanwhile, and a sound picked from a list hands the check the source
      // video its cover came from, so both take about as long.
      setState(() {
        _selectedItem = sound;
        _isLoadingAudio = true;
      });
      final loading = _loadPreview(sound).then<AudioEvent?>(
        (loaded) => loaded,
        // The preview below reloads and reports a file that would not load.
        onError: (Object _) => null,
      );
      final canReuse = await ref.read(audioReuseConsentProvider(sound).future);
      // Another tap came in meanwhile; that one decides.
      if (!mounted || _selectedItem?.id != sound.id) return;
      if (!canReuse) {
        await _refuseReuse(sound);
        return;
      }
      final loaded = await loading;
      if (!mounted || _selectedItem?.id != sound.id) return;
      preview = loaded ?? sound;
      setState(() => _isLoadingAudio = false);
    }

    Log.info(
      'Sound selected: ${sound.title ?? 'Untitled'} (${sound.id})',
      name: 'AudioSelectionBottomSheet',
      category: LogCategory.ui,
    );
    setState(() {
      _selectedItem = preview;
    });
    await _togglePlayPause(enforcePlay: true);
  }

  /// Whether reusing [sound] needs its creator's consent, which
  /// `audioReuseConsentProvider` decides, including the owner exception.
  /// Bundled, imported and provider-catalog sounds carry their own terms.
  static bool _needsReuseConsent(AudioEvent sound) =>
      !sound.isBundled &&
      !sound.isLocalImport &&
      !sound.isExternalProviderSound;

  /// Opens [sound]'s page over the picker, with the preview paused, and
  /// attaches the sound if Use Sound is tapped there.
  ///
  /// The picker stays underneath, so its tab, search and pick are as they
  /// were on coming back.
  Future<void> _showDetails(AudioEvent sound) async {
    if (_showsDetails) return;
    _showsDetails = true;
    // Coming back would otherwise focus the search again and raise the
    // keyboard over the list.
    dismissKeyboard();
    try {
      await _audioService.pause();
      if (!mounted) return;
      final chosen = await SoundDetailRouteData(
        id: sound.id,
        purpose: SoundDetailScreen.chooseForVideoPurpose,
        $extra: sound,
      ).push<bool>(context);
      if (chosen == true && mounted) await _chooseSound(sound);
    } finally {
      _showsDetails = false;
    }
  }

  /// Attaches [sound], chosen on its page, as Use does for the picked sound.
  Future<void> _chooseSound(AudioEvent sound) async {
    // A long-pressed row, or the card tapped while it fades out after an
    // unpick, can be a sound other than the picked one.
    if (_selectedItem?.id != sound.id) {
      _pick = _Pick(
        soundId: sound.id,
        source: _pickSourceOf(_category),
        searched: _searchQuery.isNotEmpty,
      );
      setState(() {
        _selectedItem = sound;
        _isLoadingAudio = false;
      });
    }
    if (_needsReuseConsent(sound)) {
      // Decided already for the page's Use Sound, so this answers at once.
      final canReuse = await ref.read(audioReuseConsentProvider(sound).future);
      if (!mounted || _selectedItem?.id != sound.id) return;
      if (!canReuse) return _refuseReuse(sound);
    }
    await _handleDoneSelection();
  }

  /// Leaves no sound picked and stops the preview. A reuse check or a file
  /// still loading for the sound finds it unpicked and stops there.
  Future<void> _deselectSound() async {
    _pick = null;
    setState(() {
      _selectedItem = null;
      _isLoadingAudio = false;
    });
    await _audioService.pause();
    await _audioService.seek(.zero);
  }

  /// Unpicks [sound], whose creator does not allow reusing it, and says so.
  Future<void> _refuseReuse(AudioEvent sound) async {
    _reportPick(SoundPickOutcome.reuseBlocked);
    _pick = null;
    await _audioService.stop();
    if (!mounted) return;
    setState(() {
      _selectedItem = null;
      _isLoadingAudio = false;
    });
    Log.info(
      'Sound selection blocked because reuse consent could not be verified: '
      '${sound.id}',
      name: 'AudioSelectionBottomSheet',
      category: LogCategory.ui,
    );
    // Replace rather than enqueue: the messenger outlives this sheet, so a
    // burst of blocked taps would otherwise leave a backlog of identical
    // toasts trailing the user into the editor (#6769).
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(context.l10n.soundReuseUnavailable),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  Future<void> _importAudio() async {
    final picker =
        widget.pickAudioFile ??
        () => ref
            .read(audioFilePickerServiceProvider)
            .pickAudioFile(typeGroupLabel: context.l10n.audioPickerTypeGroup);

    try {
      final file = await picker();
      if (file == null) return;
      final filePath = file.path;
      if (filePath.isEmpty) return;

      final imported =
          await (widget.localAudioImportService ?? LocalAudioImportService())
              .importAudioFile(
                sourcePath: filePath,
                displayName: file.name,
              );

      if (!mounted) return;
      _pick = _Pick(
        soundId: imported.id,
        source: SoundPickSource.imported,
        searched: _searchQuery.isNotEmpty,
      );
      setState(() => _selectedItem = imported);
      await _togglePlayPause(enforcePlay: true);
    } on LocalAudioImportException catch (e) {
      Log.warning(
        'Audio import refused (${e.reason.name}): ${e.message}',
        name: 'AudioSelectionBottomSheet',
        category: LogCategory.ui,
      );
      _reportImportFailure();
      if (!mounted) return;
      final l10n = context.l10n;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(switch (e.reason) {
            LocalAudioImportFailureReason.unsupportedType =>
              l10n.soundsImportUnsupportedFormat,
            LocalAudioImportFailureReason.unreadableSource ||
            LocalAudioImportFailureReason.copyFailed ||
            LocalAudioImportFailureReason.decodeFailed =>
              l10n.soundsImportUnreadable,
          }),
        ),
      );
    } catch (e, s) {
      Log.error(
        'Failed to import audio: $e',
        name: 'AudioSelectionBottomSheet',
        category: LogCategory.ui,
        error: e,
        stackTrace: s,
      );
      _reportImportFailure();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.videoEditorAudioImportFailed)),
      );
    }
  }

  Future<void> _handleDoneSelection() async {
    // Before the segment screen a long sound opens: the keyboard would cover
    // it, or come back with the search's focus once that screen closes.
    dismissKeyboard();
    await _audioService.stop();
    if (!mounted) return;

    if (_selectedItem == null) {
      context.pop();
      return;
    }

    var sound = _selectedItem!;
    if (sound.duration == null) {
      final resolvedDuration = await _resolveDurationSecs(sound);
      if (!mounted) return;
      if (resolvedDuration != null) {
        sound = sound.copyWith(duration: resolvedDuration);
        setState(() => _selectedItem = sound);
      }
    }

    // A 60s recording plays up to a minute of the sound.
    final maxDuration = ref.read(clipManagerProvider).maxOutputDuration;
    if (sound.duration == null ||
        sound.duration! > (maxDuration.inMilliseconds / 1000.0)) {
      final timingResult = await Navigator.of(context).push<AudioTimingResult>(
        PageRouteBuilder(
          settings: const RouteSettings(name: 'audio_timing'),
          opaque: false,
          barrierColor: VineTheme.transparent,
          transitionsBuilder: (_, animation, _, child) =>
              FadeTransition(opacity: animation, child: child),
          pageBuilder: (_, _, _) => VideoAudioEditorTimingScreen(
            sound: sound,
            enableDeleteButton: false,
            enableLoopLength: widget.enableLoopLength,
            maxDuration: maxDuration,
          ),
        ),
      );

      if (timingResult != null && mounted) {
        switch (timingResult) {
          case AudioTimingConfirmed(:final sound):
            _complete(sound);
          case AudioTimingDeleted():
            break;
        }
      }
    } else {
      _complete(sound);
    }
  }

  void _complete(AudioEvent sound) {
    _reportPick(SoundPickOutcome.attached);
    context.pop(sound);
  }

  /// Reports how the current pick ended, against where it was picked.
  void _reportPick(SoundPickOutcome outcome) {
    final pick = _pick;
    if (pick == null) return;
    _telemetry.reportPick(
      source: pick.source,
      outcome: outcome,
      searched: pick.searched,
    );
  }

  /// Reports a preview of [sound] that failed with [error], once per pick.
  ///
  /// A failure after the user moved on to another sound is theirs to ignore:
  /// the later pick interrupted this one's download.
  void _reportPreviewFailure(AudioEvent sound, Object error) {
    final pick = _pick;
    if (!mounted ||
        pick == null ||
        pick.soundId != sound.id ||
        _selectedItem?.id != sound.id ||
        pick.failureReported) {
      return;
    }
    pick.failureReported = true;
    _reportPick(
      error is RemoteAudioDownloadException
          ? SoundPickOutcome.downloadFailed
          : SoundPickOutcome.failed,
    );
  }

  void _reportImportFailure() => _telemetry.reportPick(
    source: SoundPickSource.imported,
    outcome: SoundPickOutcome.failed,
    searched: _searchQuery.isNotEmpty,
  );

  /// The tab [category] is timed as, or `null` for Songs: its list comes from
  /// the song catalog, which the load telemetry of the sound lists leaves out.
  static SoundPickerTab? _tabOf(AudioCategory category) => switch (category) {
    AudioCategory.forYou => SoundPickerTab.forYou,
    AudioCategory.popular => SoundPickerTab.popular,
    AudioCategory.newest => SoundPickerTab.newest,
    AudioCategory.songs => null,
    AudioCategory.mySounds => SoundPickerTab.mySounds,
  };

  static SoundPickSource _pickSourceOf(AudioCategory category) =>
      switch (category) {
        AudioCategory.forYou => SoundPickSource.forYou,
        AudioCategory.popular => SoundPickSource.popular,
        AudioCategory.newest => SoundPickSource.newest,
        AudioCategory.songs => SoundPickSource.songs,
        AudioCategory.mySounds => SoundPickSource.mySounds,
      };

  /// Resolves the audio duration in seconds via [ProVideoEditor.getMetadata].
  /// Returns `null` if no source is available or metadata extraction fails.
  Future<double?> _resolveDurationSecs(AudioEvent sound) async {
    final assetPath = sound.assetPath;
    final url = sound.url;
    final localPath = sound.localFilePath;
    if ((assetPath == null || assetPath.isEmpty) &&
        (url == null || url.isEmpty) &&
        (localPath == null || localPath.isEmpty)) {
      return null;
    }
    try {
      final metadata = await ProVideoEditor.instance.getMetadata(
        localPath != null
            ? EditorVideo.file(File(localPath))
            : EditorVideo.autoSource(assetPath: assetPath, networkUrl: url),
      );
      final secs = metadata.duration.inMilliseconds / 1000.0;
      return secs > 0 ? secs : null;
    } catch (e, s) {
      Log.error(
        'Failed to resolve duration for sound ${sound.id}: $e',
        name: 'AudioSelectionBottomSheet',
        category: LogCategory.ui,
        error: e,
        stackTrace: s,
      );
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    // The owner exemption follows account changes just as the tap check does.
    ref.watch(currentAuthStateProvider);
    // The Songs list comes and goes with its flag. Watching the catalog
    // rebuilds the picker when it does, and the tabs follow here: the open
    // one keeps its place, so it is read back from the controller.
    final songCatalog = ref.watch(songCatalogRepositoryProvider);
    final categories = AudioCategory.available(songs: songCatalog != null);
    if (syncTabController()) _category = categories[tabController.index];
    final bundledSoundsAsync = ref.watch(soundLibraryServiceProvider);
    // Batched like the counts below and just as supplementary: a row whose
    // cover comes from its source video shows its colour tile until its
    // list's covers load, then the video's cover if it has one. Every list
    // keeps its own covers, so a tab that swipes in shows the ones it already
    // has. A failed lookup settles as no covers, so the other lists still
    // load after it.
    Map<String, SoundCover?>? settled(
      AsyncValue<Map<String, SoundCover?>> covers,
    ) => covers.hasError ? const {} : covers.value;
    // The open list loads first and the others once its covers are in, so
    // their relay queries do not hold it up: with all three loading at once,
    // For you's covers took 0.71-0.87 s against 0.43-0.57 s alone.
    // With a kind chosen, the community lists come from Funnelcake's sound
    // index narrowed to it, as the tags that would tell are almost never set.
    final kind = _kind;
    final forYouList = kind == null
        ? forYouSoundsProvider
        : soundsOfKindProvider(kind, SoundListOfKind.followed);
    final popularList = kind == null
        ? popularSoundsProvider
        : soundsOfKindProvider(kind, SoundListOfKind.popular);
    final newestList = kind == null
        ? trendingSoundsProvider
        : soundsOfKindProvider(kind, SoundListOfKind.newest);
    final forYouCoverList = kind == null
        ? forYouSoundCoversProvider
        : soundsOfKindCoversProvider(kind, SoundListOfKind.followed);
    final popularCoverList = kind == null
        ? popularSoundCoversProvider
        : soundsOfKindCoversProvider(kind, SoundListOfKind.popular);
    final newestCoverList = kind == null
        ? trendingSoundCoversProvider
        : soundsOfKindCoversProvider(kind, SoundListOfKind.newest);
    // The list the open tab shows: For you shows Popular's while a query is
    // typed, so a search there does not wait on For you's own covers.
    final shownList =
        _category == AudioCategory.forYou && _searchQuery.isNotEmpty
        ? AudioCategory.popular
        : _category;
    final openCovers = switch (shownList) {
      AudioCategory.forYou => settled(ref.watch(forYouCoverList)),
      AudioCategory.popular => settled(ref.watch(popularCoverList)),
      AudioCategory.newest => settled(ref.watch(newestCoverList)),
      AudioCategory.songs ||
      AudioCategory.mySounds => const <String, SoundCover?>{},
    };
    bool loads(AudioCategory category) =>
        category == shownList || openCovers != null;
    final forYouAsync = loads(.forYou)
        ? ref.watch(forYouList)
        : const AsyncLoading<PagedSounds>();
    final divineSoundsAsync = loads(.forYou)
        ? ref.watch(divineSoundsProvider)
        : null;
    final popularAsync = loads(.popular)
        ? ref.watch(popularList)
        : const AsyncLoading<PagedSounds>();
    final nostrSoundsAsync = loads(.newest)
        ? ref.watch(newestList)
        : const AsyncLoading<PagedSounds>();
    final forYouLookup = loads(.forYou) ? ref.watch(forYouCoverList) : null;
    final popularLookup = loads(.popular) ? ref.watch(popularCoverList) : null;
    final trendingLookup = loads(.newest) ? ref.watch(newestCoverList) : null;
    final forYouCovers = forYouLookup == null ? null : settled(forYouLookup);
    final popularCovers = popularLookup == null ? null : settled(popularLookup);
    final trendingCovers = trendingLookup == null
        ? null
        : settled(trendingLookup);
    // The newest list comes with Funnelcake's counts; read from the relays
    // instead, it has none, and its rows show no count.
    final usageCounts = loads(.newest)
        ? nostrSoundsAsync.value?.usageCounts
        : null;
    final savedSoundsState = context.watch<SavedSoundsBloc>().state;
    final savedSourcesLookup = loads(.mySounds)
        ? ref.watch(
            savedSoundSourcesProvider(
              SoundSourceReferences(
                savedSoundsState.sounds.map((sound) => sound.audio),
              ),
            ),
          )
        : null;
    final savedSourceCovers =
        savedSourcesLookup == null || savedSourcesLookup.hasError
        ? null
        : savedSourcesLookup.value;
    // Searched as whole records, not as their bare audio: the label and
    // hashtags the user filed a sound under live on the record, and they are
    // the words they will reach for here.
    final matchingSavedSounds = _bySearchFit(
      savedSoundsState.sounds
          .where((sound) => sound.matchesSearch(_searchQuery))
          .where((sound) => _isOfKind(sound.audio))
          .toList(growable: false),
      // The row shows the owner's label, so that is the title that fits.
      titleOf: (sound) => sound.personalLabel ?? sound.audio.title,
      audioOf: (sound) => sound.audio,
    );
    // The open tab sends the search out, among every sound, with equally good
    // matches in its own order: New the newest first, For you and Popular in
    // Funnelcake's. My sounds keeps its query local, as there it is often a
    // private label, which must not go out as a search.
    final sent = _sentSearch;
    final searchResults = ref.watch(_searchResultsOf(sent));
    // Watched while the answer before stays on screen, so what this one
    // finds, and its covers, load meanwhile.
    ref.watch(_searchPagesOf(sent));
    final searchLookup = ref.watch(_searchCoversOf(sent));
    final searchCovers = settled(searchLookup);
    // The same holds for the song catalog, which is asked from the device:
    // it only hears what is searched while its own list is open.
    final songsQuery = _category == AudioCategory.songs ? _debouncedQuery : '';

    // The answer the community tabs show for the typed query: the last one
    // that landed, until the next one does. A tab that orders its matches
    // another way waits for its own instead.
    final shown = _shownSearch;
    final shownResults = shown == null
        ? null
        : ref.watch(_searchResultsOf(shown));
    final shownPages = shown == null ? null : ref.watch(_searchPagesOf(shown));
    final shownLookup = shown == null
        ? null
        : ref.watch(_searchCoversOf(shown));
    final shownCovers = shownLookup == null ? null : settled(shownLookup);
    // Funnelcake's answer, which a tab lists in its order in place of its own
    // list narrowed to the words as typed: Funnelcake finds sounds despite
    // typos, ranks them, and narrows them to the kind by their audio rather
    // than by tags most sounds lack.
    final _FoundSounds? foundAnswer = switch ((
      shown,
      shownResults?.value?.source,
      shownPages?.value,
    )) {
      (final search?, SoundSearchSource.funnelcake, final pages?) => (
        search: search,
        pages: pages,
      ),
      _ => null,
    };
    final shownWasAnswered =
        shownPages != null && (shownPages.hasValue || shownPages.hasError);
    // Where Funnelcake does not answer, the rows that match as typed show at
    // once, and what the relays find is appended to them. A search not sent
    // shows them too.
    final searchesAsTyped =
        !soundSearchSendsQuery(_searchQuery) ||
        (shownWasAnswered
            ? foundAnswer == null
            : _lastSearchSource == SoundSearchSource.relays);
    _SearchView searchViewIn(AudioCategory tab) {
      if (_searchQuery.isEmpty) return _SearchView.none;
      if (searchesAsTyped) return _SearchView.typed;
      // An answer in another tab's order is no answer for this one.
      return foundAnswer != null &&
              foundAnswer.search.sort == _searchSortOf(tab)
          ? _SearchView.found
          : _SearchView.pending;
    }

    // The answer shown is to a search typed earlier; the next one's is on
    // its way.
    final foundIsStale =
        foundAnswer != null &&
        (foundAnswer.search.query != _searchQuery ||
            foundAnswer.search.kind != _kind);
    final loadMoreFound = shown == null
        ? null
        : ref.read(_searchPagesOf(shown).notifier).loadMore;
    // The search whose answer the open tab shows, which a screen reader
    // hears how many sounds it found as it lands.
    final answeredSearch = switch (searchViewIn(_category)) {
      _SearchView.found when !foundIsStale => (_category, foundAnswer?.search),
      _SearchView.typed
          when _debouncedQuery == _searchQuery &&
              soundSearchSendsQuery(_searchQuery) &&
              searchResults.hasValue =>
        (_category, sent),
      _ => null,
    };
    Object? answeredIn(AudioCategory tab) =>
        tab == _category ? answeredSearch : null;

    final bundledVineSounds =
        bundledSoundsAsync.whenOrNull(data: (service) => service.sounds) ??
        <VineSound>[];
    // Divine's sounds: the ones the app ships, each tied to the event Divine
    // published for it, then the published ones it does not ship. Tied before
    // they are narrowed, so a shipped sound a search leaves out cannot let
    // its published event back in as a sound of its own.
    final linkedDivineSounds = linkDivineSounds(
      shipped: [
        for (final (index, sound) in bundledVineSounds.indexed)
          AudioEvent.fromBundledSound(sound, index: index),
      ],
      published: divineSoundsAsync?.value ?? const [],
    );
    // Shipped sounds are matched as their manifest entries, whose tags the
    // converted sounds do not carry.
    final shippedSounds = {
      for (final sound in bundledVineSounds)
        '${AudioEvent.bundledMarker}_${sound.id}': sound,
    };
    List<AudioEvent> divineSoundsMatching(String query, SoundKind? kind) => [
      for (final sound in linkedDivineSounds)
        if (switch (shippedSounds[sound.id]) {
          final shipped? when sound.isBundled =>
            shipped.matchesSearch(query) &&
                (kind == null || shipped.soundKind == kind),
          _ =>
            !sound.isBundled &&
                sound.matchesSearch(query) &&
                (kind == null || sound.soundKind == kind),
        })
          sound,
    ];
    final divineSounds = divineSoundsMatching(_searchQuery, _kind);
    // Outside My sounds, importing is offered where a search came up empty:
    // the sound the user wanted is not here, so it may be on their device.
    final searchEmptyState = _SearchEmptyState(
      hasQuery: _searchQuery.isNotEmpty,
      onImport: _importAudio,
    );
    final listScrollController = widget.scrollController;

    final categoryBar = AudioCategoryBar(
      controller: tabController,
      categories: categories,
      onSelect: _selectCategory,
    );
    // However the picker closes, the keyboard goes with it: iOS can otherwise
    // leave it stranded over the editor.
    final searchInput = UnfocusOnSheetDismiss(
      child: _PickerSearchInput(
        controller: _searchController,
        onChanged: _onSearchChanged,
        // The kind narrows every list as the search does, so it sits in the
        // search field.
        suffix: AudioKindFilterPill(
          selected: _kind,
          onChanged: (kind) {
            setState(() => _kind = kind);
            _syncSearch();
          },
        ),
      ),
    );
    // A kind narrows a list the way a search does, so an empty result
    // says nothing matched rather than that there are no sounds at all.
    final isNarrowed = _searchQuery.isNotEmpty || _kind != null;
    final emptyState = isNarrowed ? searchEmptyState : const _EmptyState();
    const loadingState = Center(child: BrandedLoadingIndicator());
    const searchLoadingState = _SearchLoadingState();
    // Ranked search has its own data and covers, so browse readiness only
    // controls the unsearched and as-typed views.
    Widget searchOrBrowse({
      required AudioCategory tab,
      required AsyncValue<PagedSounds> browse,
      required Widget Function(PagedSounds?, _FoundSounds?) content,
      required VoidCallback retryBrowse,
    }) => switch (searchViewIn(tab)) {
      _SearchView.pending => searchLoadingState,
      _SearchView.found => content(browse.value, foundAnswer),
      _SearchView.none || _SearchView.typed => browse.when(
        data: (list) => content(list, null),
        loading: () => loadingState,
        error: (error, _) => _ErrorState(error: error, onRetry: retryBrowse),
      ),
    };

    // A list loads its next page when scrolled to its end, but not while a
    // search narrows it: a search orders it by fit, which changes with every
    // page, and may match nothing a page brings, so the end would stay in
    // reach and ask on through the whole list. A kind no longer stops it,
    // since the lists of a kind come narrowed to it by the server; neither
    // does Funnelcake's search, which the server ranks and pages itself.
    final loadsMoreOnScroll = _searchQuery.isEmpty;
    final followedPages = [
      for (final page in forYouAsync.value?.pages ?? const <List<AudioEvent>>[])
        page.where((sound) => !_cannotBeReused(sound, forYouLookup)).toList(),
    ];
    // Popular, as it shows in [tab]: For you shows it too while a query is
    // typed, as the accounts the viewer follows have too few sounds to search
    // on their own.
    Widget popularListIn(AudioCategory tab) => searchOrBrowse(
      tab: tab,
      browse: popularAsync,
      retryBrowse: () => ref.invalidate(popularList),
      content: (popular, found) {
        final popularSounds = popular?.sounds ?? const <AudioEvent>[];
        final listed = {for (final sound in popularSounds) sound.id};
        // A search result's video is looked up with the search.
        bool canBeReused(AudioEvent sound) => !_cannotBeReused(
          sound,
          listed.contains(sound.id) ? popularLookup : shownLookup,
        );
        return _PendingAnswerBar(
          isPending: found != null && foundIsStale,
          child: _SoundsContent(
            scrollController: listScrollController,
            selectionCardHeight: _selectionCardHeight,
            sounds: found != null
                ? found.pages.sounds.where(canBeReused).toList()
                : _soundsBySearchFit(
                    _filterAudioEvents(popularSounds)
                        .where(canBeReused)
                        .toList(),
                  ),
            selectedSound: _selectedItem,
            audioService: _audioService,
            onSelect: _selectSound,
            onShowDetails: _showDetails,
            usageCounts: {
              ...?popular?.usageCounts,
              ...?found?.pages.usageCounts,
            },
            coversBySourceVideo: found == null
                ? popularCovers
                : {...?popularCovers, ...?shownCovers},
            paging: found?.pages ?? (loadsMoreOnScroll ? popular : null),
            onLoadMore: found != null
                ? loadMoreFound
                : kind == null
                ? ref.read(popularSoundsProvider.notifier).loadMore
                : ref
                      .read(
                        soundsOfKindProvider(
                          kind,
                          SoundListOfKind.popular,
                        ).notifier,
                      )
                      .loadMore,
            emptyState: emptyState,
            answeredSearch: answeredIn(tab),
          ),
        );
      },
    );

    // For you, led by the sounds that fit the video in [match], once it has
    // found them, as one list; [matchCovers] are their covers.
    Widget forYouContent(
      VideoSoundMatchState? match,
      AsyncValue<Map<String, SoundCover?>>? matchCovers,
    ) {
      final matched = [
        for (final sound in match?.sounds ?? const <AudioEvent>[])
          if (_isOfKind(sound) && !_cannotBeReused(sound, matchCovers)) sound,
      ];
      final matchedIds = {for (final sound in matched) sound.id};
      // A match may be the library's copy of a sound For you lists as
      // shipped, which is tied to it rather than sharing its id.
      bool isMatched(AudioEvent sound) =>
          matchedIds.contains(sound.id) ||
          matchedIds.contains(sound.linkedEventId);
      return _SoundsContent(
        scrollController: listScrollController,
        selectionCardHeight: _selectionCardHeight,
        // Rows that stand in for the matches still being found, so they
        // take their place rather than push the list down when they land.
        leading: match?.status == VideoSoundMatchStatus.loading
            ? const _MatchingRows()
            : null,
        sounds: [
          ...matched,
          for (final sound in _rankedForYou(followedPages, divineSounds))
            if (!isMatched(sound)) sound,
        ],
        selectedSound: _selectedItem,
        audioService: _audioService,
        onSelect: _selectSound,
        onShowDetails: _showDetails,
        usageCounts: {
          ...?match?.usageCounts,
          ...?forYouAsync.value?.usageCounts,
        },
        coversBySourceVideo: matchCovers?.value == null
            ? forYouCovers
            : {...?forYouCovers, ...?matchCovers?.value},
        paging: forYouAsync.value,
        onLoadMore: kind == null
            ? ref.read(forYouSoundsProvider.notifier).loadMore
            : ref
                  .read(
                    soundsOfKindProvider(
                      kind,
                      SoundListOfKind.followed,
                    ).notifier,
                  )
                  .loadMore,
        emptyState: emptyState,
      );
    }

    // Its own Material, so the rows' ink shows over the sheet's background.
    final lists = Material(
      type: MaterialType.transparency,
      child: TabBarView(
        controller: tabController,
        children: [
          if (_searchQuery.isNotEmpty)
            popularListIn(AudioCategory.forYou)
          // Sounds from people the viewer follows, ranked in among Divine's
          // own by how new they are. Divine's are always there, so a failed or
          // empty lookup still leaves a list rather than an error.
          else if (!forYouAsync.hasValue && !forYouAsync.hasError)
            loadingState
          else if (widget.videoSoundMatch != null)
            _VideoMatchBuilder(builder: forYouContent)
          else
            forYouContent(null, null),
          popularListIn(AudioCategory.popular),
          searchOrBrowse(
            tab: AudioCategory.newest,
            browse: nostrSoundsAsync,
            retryBrowse: () => ref.invalidate(newestList),
            content: (newestList, found) {
              final nostrSounds = newestList?.sounds ?? const <AudioEvent>[];
              final newest = {for (final sound in nostrSounds) sound.id};
              // A search result's video is looked up with the search.
              bool canBeReused(AudioEvent sound) => !_cannotBeReused(
                sound,
                newest.contains(sound.id)
                    ? trendingLookup
                    : found != null
                    ? shownLookup
                    : searchLookup,
              );
              return _PendingAnswerBar(
                isPending: found != null && foundIsStale,
                child: _SoundsContent(
                  scrollController: listScrollController,
                  selectionCardHeight: _selectionCardHeight,
                  // Funnelcake ranked its results and narrowed them to the
                  // kind, so they keep its order and skip the tag filter.
                  sounds: found != null
                      ? found.pages.sounds.where(canBeReused).toList()
                      : _soundsBySearchFit(
                          _communitySounds(
                            nostrSounds,
                            _category == AudioCategory.newest
                                ? searchResults
                                : const AsyncLoading<SoundSearchResults>(),
                          ).where(canBeReused).toList(),
                        ),
                  selectedSound: _selectedItem,
                  audioService: _audioService,
                  onSelect: _selectSound,
                  onShowDetails: _showDetails,
                  usageCounts: found == null
                      ? usageCounts
                      : {...?usageCounts, ...found.pages.usageCounts},
                  coversBySourceVideo: found != null
                      ? {...?trendingCovers, ...?shownCovers}
                      : trendingCovers == null
                      ? null
                      : {...trendingCovers, ...?searchCovers},
                  paging:
                      found?.pages ?? (loadsMoreOnScroll ? newestList : null),
                  onLoadMore: found != null
                      ? loadMoreFound
                      : kind == null
                      ? ref.read(trendingSoundsProvider.notifier).loadMore
                      : ref
                            .read(
                              soundsOfKindProvider(
                                kind,
                                SoundListOfKind.newest,
                              ).notifier,
                            )
                            .loadMore,
                  emptyState: emptyState,
                  answeredSearch: answeredIn(AudioCategory.newest),
                ),
              );
            },
          ),
          if (categories.contains(AudioCategory.songs))
            _SongsTab(
              query: songsQuery,
              // Typed but not asked for yet: the field has to stay quiet a
              // moment first.
              isQueryPending:
                  _category == AudioCategory.songs &&
                  _searchQuery != _debouncedQuery,
              kind: _kind,
              scrollController: listScrollController,
              selectionCardHeight: _selectionCardHeight,
              selectedSound: _selectedItem,
              audioService: _audioService,
              onSelect: _selectSound,
              onShowDetails: _showDetails,
            ),
          // My sounds is where the user's own files live, so importing one
          // stays its first row.
          _SoundsContent(
            scrollController: listScrollController,
            selectionCardHeight: _selectionCardHeight,
            leading: _ImportAudioAction(onTap: _importAudio),
            sounds: matchingSavedSounds
                .map((sound) => sound.audio)
                .where((sound) => !_cannotBeReused(sound, savedSourcesLookup))
                .toList(growable: false),
            displayTitles: {
              for (final sound in matchingSavedSounds)
                sound.id: ?sound.personalLabel,
            },
            // The same covers My Sounds in the Library shows.
            covers: {
              for (final sound in matchingSavedSounds)
                sound.id: ?SoundCover.forSavedSound(
                  sound,
                  sourceCovers: savedSourceCovers,
                ),
            },
            selectedSound: _selectedItem,
            audioService: _audioService,
            onSelect: _selectSound,
            onShowDetails: _showDetails,
            // A saved entry whose file is gone stays listed but
            // cannot be chosen: selecting it would attach a source
            // that plays nothing to the draft (#8023).
            unavailableSoundIds: savedSoundsState.missingFileSoundIds,
            emptyState: isNarrowed
                ? _SearchEmptyState(hasQuery: _searchQuery.isNotEmpty)
                : _EmptyState(
                    title: context.l10n.soundsSavedEmptyTitle,
                    subtitle: context.l10n.soundsSavedEmptyDescription,
                  ),
          ),
        ],
      ),
    );

    final picker = Stack(
      children: [
        // The search filters every list, so it sits above their tabs.
        Column(
          crossAxisAlignment: .stretch,
          children: [
            searchInput,
            categoryBar,
            Expanded(child: lists),
          ],
        ),

        Align(
          alignment: .bottomCenter,
          // Picking a sound fades the card up into place from below the
          // bottom edge, its safe-area padding included, and unpicking it runs
          // the same way back. Switching to another sound keeps the card, as
          // both are the same widget.
          child: _HeightReporter(
            height: _selectionCardHeight,
            child: AnimatedSwitcher(
              duration: const Duration(
                milliseconds: 220,
              ).autoReduceMotion(context),
              switchInCurve: Curves.easeOutCubic,
              // An outgoing child runs this curve backwards, so an ease-out
              // here leaves the card slowly and speeds it away. An ease-in
              // would drop half of it in the first few frames.
              switchOutCurve: Curves.easeOutCubic,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween(
                    begin: const Offset(0, 1),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
              child: _selectedItem != null
                  ? AudioEditorSelectionOverlay(
                      audio: _selectedItem!,
                      kind: _selectedItem!.kindIn(bundledSoundsAsync.value),
                      cover: _selectedCover(
                        savedSounds: savedSoundsState.sounds,
                        savedSourceCovers: savedSourceCovers,
                        coversBySourceVideo: [
                          forYouCovers,
                          popularCovers,
                          trendingCovers,
                          shownCovers,
                          searchCovers,
                        ],
                      ),
                      audioService: _audioService,
                      isLoading: _isLoadingAudio,
                      onTapDone: _handleDoneSelection,
                      onTogglePlayState: _togglePlayPause,
                      onShowDetails: switch (_selectedItem!) {
                        // Bound now: the card stays tappable while it fades
                        // out after the sound is unpicked.
                        final selected when _hasDetailsPage(selected) =>
                          () => _showDetails(selected),
                        _ => null,
                      },
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ),
      ],
    );

    Widget providedPicker = _KeyboardClearance(child: picker);
    if (widget.videoSoundMatch case final videoSoundMatch?) {
      // The editor owns it: the matches outlive the picker, so reopening it
      // shows them at once.
      providedPicker = BlocProvider<VideoSoundMatchCubit>.value(
        value: videoSoundMatch,
        child: providedPicker,
      );
    }
    if (songCatalog == null) return providedPicker;
    // Above the lists rather than inside the Songs one, which is built only
    // while it shows: the songs it loaded are still there on coming back.
    return BlocProvider<SongCatalogCubit>(
      key: ValueKey(songCatalog),
      create: (_) => SongCatalogCubit(repository: songCatalog),
      child: providedPicker,
    );
  }
}

/// Builds For you with the sounds [VideoSoundMatchCubit] found for the
/// video, and their covers.
class _VideoMatchBuilder extends ConsumerWidget {
  const _VideoMatchBuilder({required this.builder});

  final Widget Function(
    VideoSoundMatchState match,
    AsyncValue<Map<String, SoundCover?>> covers,
  )
  builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final match = context.select((VideoSoundMatchCubit cubit) => cubit.state);
    final covers = ref.watch(
      savedSoundSourcesProvider(SoundSourceReferences(match.sounds)),
    );
    return builder(match, covers);
  }
}

/// Placeholder rows at the top of For you while the sounds that fit the
/// video are still being found.
class _MatchingRows extends StatelessWidget {
  const _MatchingRows();

  static const _rowCount = 3;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.commonLoading,
      child: ExcludeSemantics(
        child: Skeletonizer(
          effect: vineSkeletonEffectOf(context),
          child: Column(
            children: [
              for (var index = 0; index < _rowCount; index++)
                SoundListTile(
                  title: BoneMock.title,
                  duration: 5,
                  details: [BoneMock.words(2)],
                  colorSeed: 'match$index',
                  onTap: null,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Whether [sound] has a page to open from the picker: not a file imported
/// from the device, which has no credit to show, nor a provider's sound whose
/// terms forbid changes, such as a song preview from the catalog. Its page
/// would call it credit only, with no Use Sound, although the picker
/// attaches it.
bool _hasDetailsPage(AudioEvent sound) =>
    !sound.isLocalImport &&
    sound.externalSource?.license.allowsDerivatives != false;

/// The cover of a song from the catalog: the artwork the catalog lists it
/// with, or `null` for any other sound.
///
/// Not on Divine's media server like a published sound's cover, but it comes
/// from the catalog itself, never from an event anyone can publish.
SoundCover? _songCover(AudioEvent sound) {
  final imageUrl = sound.imageUrl;
  return sound.isExternalProviderSound && imageUrl != null
      ? SoundCover(imageUrl: imageUrl)
      : null;
}

/// The Songs list: the catalog's most played songs, or the ones matching the
/// search once the field has been quiet a moment.
class _SongsTab extends StatefulWidget {
  const _SongsTab({
    required this.query,
    required this.isQueryPending,
    required this.kind,
    required this.scrollController,
    required this.selectionCardHeight,
    required this.selectedSound,
    required this.audioService,
    required this.onSelect,
    required this.onShowDetails,
  });

  /// What to search the catalog for; blank lists the most played songs.
  final String query;

  /// Whether the field holds a search that [query] does not carry yet.
  final bool isQueryPending;

  /// The kind every list is narrowed to, or `null` for all sounds.
  final SoundKind? kind;
  final ScrollController scrollController;
  final ValueListenable<double> selectionCardHeight;
  final AudioEvent? selectedSound;
  final AudioPlaybackService audioService;
  final ValueChanged<AudioEvent> onSelect;

  /// See [_SoundsContent.onShowDetails].
  final ValueChanged<AudioEvent> onShowDetails;

  @override
  State<_SongsTab> createState() => _SongsTabState();
}

class _SongsTabState extends State<_SongsTab> {
  @override
  void initState() {
    super.initState();
    _showSongs();
  }

  @override
  void didUpdateWidget(_SongsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.query != oldWidget.query) _showSongs();
  }

  void _showSongs() => runDetached(
    context.read<SongCatalogCubit>().showSongsFor(widget.query),
    'load songs',
    logName: 'AudioSelectionBottomSheet',
    category: LogCategory.ui,
  );

  @override
  Widget build(BuildContext context) {
    // Every song is music, so narrowing to effects leaves none.
    if (widget.kind == SoundKind.effect) {
      return const _SearchEmptyState(hasQuery: false);
    }
    return BlocBuilder<SongCatalogCubit, SongCatalogState>(
      builder: (context, state) {
        final isLoading =
            widget.isQueryPending ||
            state.query != widget.query ||
            state.status == SongCatalogStatus.initial ||
            state.status == SongCatalogStatus.loading;
        if (isLoading) return const Center(child: BrandedLoadingIndicator());
        if (state.status == SongCatalogStatus.failure) {
          return _ErrorState(
            onRetry: () => runDetached(
              context.read<SongCatalogCubit>().retry(),
              'reload songs',
              logName: 'AudioSelectionBottomSheet',
              category: LogCategory.ui,
            ),
          );
        }
        final songs = state.songs;
        return _SoundsContent(
          scrollController: widget.scrollController,
          selectionCardHeight: widget.selectionCardHeight,
          sounds: songs,
          covers: {for (final song in songs) song.id: ?_songCover(song)},
          selectedSound: widget.selectedSound,
          audioService: widget.audioService,
          onSelect: widget.onSelect,
          onShowDetails: widget.onShowDetails,
          emptyState: _SearchEmptyState(hasQuery: state.query.isNotEmpty),
        );
      },
    );
  }
}

/// A search a community tab sends: the words, the kind it is narrowed to and
/// the order of its equally good matches.
typedef _SoundSearch = ({String query, SoundKind? kind, SoundListSort? sort});

/// What Funnelcake found for [search].
typedef _FoundSounds = ({_SoundSearch search, PagedSounds pages});

/// What a community tab shows while a query is typed.
enum _SearchView {
  /// No query: the tab's own list.
  none,

  /// The tab's own list narrowed to the words as typed, with what the relays
  /// found appended on New: how a search shows when Funnelcake does not
  /// answer it, or when nothing could be sent.
  typed,

  /// Rows standing in for what Funnelcake has not answered yet.
  pending,

  /// What Funnelcake found, in its order.
  found,
}

/// A sound the user picked, where they picked it, and whether its failure
/// has been reported.
class _Pick {
  _Pick({required this.soundId, required this.source, required this.searched});

  final String soundId;
  final SoundPickSource source;

  /// Whether a search narrowed the list the sound was picked from.
  final bool searched;

  bool failureReported = false;
}

/// Keeps [child] clear of the software keyboard by padding its bottom with
/// the part of the keyboard that covers it.
///
/// None of the picker's hosts resize for the keyboard, so without this the
/// last rows, the empty state and the Done bar sit behind it while the user
/// searches. Only the keyboard above the picker's own bottom edge is taken
/// off, for a host that ends above the bottom of the screen.
class _KeyboardClearance extends StatefulWidget {
  const _KeyboardClearance({required this.child});

  final Widget child;

  @override
  State<_KeyboardClearance> createState() => _KeyboardClearanceState();
}

class _KeyboardClearanceState extends State<_KeyboardClearance> {
  /// How far this widget's bottom edge sat above the bottom of the screen
  /// at its last measurement.
  double _spaceBelow = 0;
  bool _isMeasureScheduled = false;

  @override
  Widget build(BuildContext context) {
    final keyboardHeight = MediaQuery.viewInsetsOf(context).bottom;
    // The space below only matters while the keyboard is up, and it can
    // change as it rises: what sits below gives up its safe-area padding.
    if (keyboardHeight > 0) {
      _scheduleMeasure(screenHeight: MediaQuery.sizeOf(context).height);
    }
    return Padding(
      padding: EdgeInsets.only(
        bottom: math.max(0, keyboardHeight - _spaceBelow),
      ),
      // What the picker lays out below is already clear of the keyboard.
      child: MediaQuery.removeViewInsets(
        context: context,
        removeBottom: true,
        child: widget.child,
      ),
    );
  }

  void _scheduleMeasure({required double screenHeight}) {
    if (_isMeasureScheduled) return;
    _isMeasureScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _isMeasureScheduled = false;
      if (!mounted) return;
      final box = context.findRenderObject();
      if (box is! RenderBox || !box.hasSize) return;
      final bottom = box.localToGlobal(Offset(0, box.size.height)).dy;
      final spaceBelow = math.max(0.0, screenHeight - bottom);
      if (spaceBelow == _spaceBelow) return;
      setState(() => _spaceBelow = spaceBelow);
    });
  }
}

/// My sounds' first row: imports an audio file from the device. Shaped like
/// the sound rows below it, with a tile where their cover sits.
class _ImportAudioAction extends StatelessWidget {
  const _ImportAudioAction({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SoundListActionTile(
      key: const Key('audio_import_action'),
      icon: DivineIconName.folderOpen,
      title: context.l10n.videoEditorAudioImportAudio,
      subtitle: context.l10n.soundUploadSupportedFormats,
      onTap: onTap,
    );
  }
}

class _PickerSearchInput extends StatelessWidget {
  const _PickerSearchInput({
    required this.controller,
    required this.onChanged,
    required this.suffix,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  /// Sits at the field's end, inside it, after the button that clears the
  /// search.
  final Widget suffix;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: context.vineColors.surface,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            identifier: SemanticIds.audioSearchField,
            textField: true,
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.search,
              style: TextStyle(color: context.vineColors.primaryText),
              decoration: InputDecoration(
                hintText: context.l10n.soundsSearchHint,
                hintStyle: TextStyle(
                  color: context.vineColors.onSurfaceMuted,
                ),
                prefixIconConstraints: const BoxConstraints(),
                suffixIconConstraints: const BoxConstraints(),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SearchClearButton(
                      controller: controller,
                      onCleared: () => onChanged(''),
                    ),
                    suffix,
                  ],
                ),
                prefixIcon: Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: 12,
                    end: 8,
                  ),
                  child: DivineIcon(
                    icon: DivineIconName.search,
                    color: context.vineColors.onSurfaceMuted,
                  ),
                ),
                filled: true,
                fillColor: context.vineColors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),
          ),
          ValueListenableBuilder(
            valueListenable: controller,
            builder: (context, value, _) => PrivateKeySearchWarning(
              query: value.text,
              padding: const EdgeInsets.only(top: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _SoundsContent extends ConsumerWidget {
  const _SoundsContent({
    required this.scrollController,
    required this.selectionCardHeight,
    required this.sounds,
    required this.selectedSound,
    required this.audioService,
    required this.onSelect,
    required this.onShowDetails,
    this.displayTitles = const {},
    this.covers = const {},
    this.coversBySourceVideo = const {},
    this.unavailableSoundIds = const {},
    this.usageCounts,
    this.paging,
    this.onLoadMore,
    this.emptyState = const _EmptyState(),
    this.leading,
    this.answeredSearch,
  });

  /// Drives the list, or `null` to use the primary scroll controller, as
  /// inside a [NestedScrollView].
  final ScrollController? scrollController;

  /// How tall the card of the picked sound over the list's end is.
  final ValueListenable<double> selectionCardHeight;
  final List<AudioEvent> sounds;
  final AudioEvent? selectedSound;
  final AudioPlaybackService audioService;
  final ValueChanged<AudioEvent> onSelect;

  /// Opens a sound's page, on a long press of its row.
  final ValueChanged<AudioEvent> onShowDetails;

  /// Row titles that override the sound's own, keyed by `AudioEvent.id`.
  ///
  /// The saved tab passes the private labels, so a row reads the way its
  /// owner filed it.
  final Map<String, String> displayTitles;

  /// Row covers keyed by `AudioEvent.id`.
  final Map<String, SoundCover> covers;

  /// Row covers keyed by `AudioEvent.sourceVideoReference`, for sounds whose
  /// cover is the video they came from: `null` for a video looked up and not
  /// found, absent for one not looked up. The map is `null` while the first
  /// lookup runs.
  final Map<String, SoundCover?>? coversBySourceVideo;

  /// Sounds listed here but not selectable, because their device-local audio
  /// file is gone.
  final Set<String> unavailableSoundIds;

  /// Reuse counts keyed by `AudioEvent.attributionEventId`, or `null` when this
  /// list has no counts to show (bundled and saved tabs, or the community list
  /// before its batched query resolves).
  final Map<String, int>? usageCounts;

  /// How far the list has loaded, when it loads its next page on reaching
  /// its end through [onLoadMore]; `null` for a list that shows all it has.
  final PagedSounds? paging;

  /// Loads the next page of [paging].
  final VoidCallback? onLoadMore;

  final Widget emptyState;

  /// Scrolls with the list above its first row, and stays above [emptyState].
  final Widget? leading;

  /// The search whose answer this list shows, or `null` while it shows none.
  /// Each time it changes, a screen reader hears how many sounds it found.
  final Object? answeredSearch;

  int? _videoCountFor(AudioEvent audio) {
    final id = audio.attributionEventId;
    return id == null ? null : usageCounts?[id];
  }

  SoundCover? _coverFor(AudioEvent audio) {
    // A cover the uploader chose wins over the frame of a source video.
    if (SoundCover.publishedWith(audio) case final cover?) return cover;
    if (covers[audio.id] case final cover?) return cover;
    final reference = audio.sourceVideoReference;
    return reference == null ? null : coversBySourceVideo?[reference];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isBlocked = ref.watch(soundAuthorFilterProvider);
    final library = ref.watch(soundLibraryServiceProvider).value;
    final sounds = this.sounds
        .where((sound) => !isBlocked(sound.pubkey))
        .toList(growable: false);
    final leading = this.leading;
    final paging = this.paging;
    final onLoadMore = this.onLoadMore;
    final loadsMore = paging != null && onLoadMore != null && paging.hasMore;
    // Nothing to show yet may only mean the pages so far held nothing that
    // fits, so a list with more to load goes on loading.
    final Widget content;
    if (sounds.isEmpty && !loadsMore) {
      content = _LeadingAbove(leading: leading, child: emptyState);
    } else {
      content = _LoadsAhead(
        paging: paging,
        onLoadMore: loadsMore ? onLoadMore : null,
        child: CustomScrollView(
          controller: scrollController,
          slivers: [
            if (leading != null) SliverToBoxAdapter(child: leading),
            SliverList.builder(
              // While more can load, one row after the sounds spins while the
              // next page loads.
              itemCount: sounds.length + (loadsMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == sounds.length) {
                  return _LoadMoreRow(isLoading: paging!.isLoadingMore);
                }
                final audio = sounds[index];
                final isUnavailable = unavailableSoundIds.contains(audio.id);
                final isSelected =
                    !isUnavailable && audio.id == selectedSound?.id;
                // Use selectedSound for the selected entry so any duration
                // backfilled after loading the preview shows up in the
                // subtitle.
                final displayAudio = isSelected
                    ? selectedSound ?? audio
                    : audio;
                return _PrefetchedRow(
                  sound: audio,
                  audioService: audioService,
                  child: isSelected
                      ? StreamBuilder<bool>(
                          stream: audioService.playingStream,
                          initialData: audioService.isPlaying,
                          builder: (context, snapshot) {
                            return AudioListTile(
                              audio: displayAudio,
                              displayTitle: displayTitles[displayAudio.id],
                              cover: _coverFor(displayAudio),
                              kind: displayAudio.kindIn(library),
                              isSelected: true,
                              isPlaying: snapshot.data ?? false,
                              videoCount: _videoCountFor(displayAudio),
                              semanticIdentifier: SemanticIds.audioSoundTile(
                                index,
                              ),
                              onTap: () => onSelect(displayAudio),
                              onShowDetails: _hasDetailsPage(displayAudio)
                                  ? () => onShowDetails(displayAudio)
                                  : null,
                            );
                          },
                        )
                      : AudioListTile(
                          audio: audio,
                          displayTitle: displayTitles[audio.id],
                          cover: _coverFor(audio),
                          kind: audio.kindIn(library),
                          isSelected: false,
                          isUnavailable: isUnavailable,
                          videoCount: _videoCountFor(audio),
                          semanticIdentifier: SemanticIds.audioSoundTile(index),
                          onTap: () => onSelect(audio),
                          onShowDetails: _hasDetailsPage(audio)
                              ? () => onShowDetails(audio)
                              : null,
                        ),
                );
              },
            ),
            SliverToBoxAdapter(
              child: _ListEndSpace(selectionCardHeight: selectionCardHeight),
            ),
            const SliverBottomSafeArea(),
          ],
        ),
      );
    }
    return _SearchAnswerAnnouncer(
      search: answeredSearch,
      count: sounds.length,
      child: content,
    );
  }
}

/// A sound's row that readies the sound for its preview when the list first
/// builds it, which it does as the row nears the screen, so a tap on it
/// plays without waiting for the network.
class _PrefetchedRow extends StatefulWidget {
  const _PrefetchedRow({
    required this.sound,
    required this.audioService,
    required this.child,
  });

  final AudioEvent sound;
  final AudioPlaybackService audioService;
  final Widget child;

  @override
  State<_PrefetchedRow> createState() => _PrefetchedRowState();
}

class _PrefetchedRowState extends State<_PrefetchedRow> {
  @override
  void initState() {
    super.initState();
    _prefetch();
  }

  @override
  void didUpdateWidget(covariant _PrefetchedRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sound.url != widget.sound.url) _prefetch();
  }

  void _prefetch() {
    final sound = widget.sound;
    final url = sound.url;
    if (url == null || sound.isLocalImport) return;
    // Like a cover, a sound is fetched before a tap only from Divine's
    // servers or the song catalog: another host would learn who scrolled
    // past it.
    if (!SoundCover.isScreenedHost(url) && !sound.isExternalProviderSound) {
      return;
    }
    widget.audioService.prefetch(url, sizeBytes: sound.fileSize);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The space after a list's last row, so it scrolls clear of the card of the
/// picked sound.
class _ListEndSpace extends StatelessWidget {
  const _ListEndSpace({required this.selectionCardHeight});

  final ValueListenable<double> selectionCardHeight;

  /// The space when the card fits in it, as it does at the normal text size.
  static const _minHeight = 120.0;

  /// Left between the last row and the card.
  static const _gap = 16.0;

  @override
  Widget build(BuildContext context) {
    // The card pads its bottom for the safe area, which the list adds after
    // this space too.
    final safeArea = MediaQuery.paddingOf(context).bottom;
    return ValueListenableBuilder<double>(
      valueListenable: selectionCardHeight,
      builder: (context, cardHeight, _) => SizedBox(
        height: math.max(_minHeight, cardHeight - safeArea + _gap),
      ),
    );
  }
}

/// Writes how tall [child] is laid out into [height], after each frame it
/// changes in.
class _HeightReporter extends SingleChildRenderObjectWidget {
  const _HeightReporter({required this.height, super.child});

  final ValueNotifier<double> height;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderHeightReporter(height);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderHeightReporter renderObject,
  ) {
    renderObject.height = height;
  }
}

class _RenderHeightReporter extends RenderProxyBox {
  _RenderHeightReporter(this.height);

  ValueNotifier<double> height;

  @override
  void performLayout() {
    super.performLayout();
    if (size.height == height.value) return;
    // Listeners rebuild, which cannot happen while the tree lays out.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (attached && hasSize) height.value = size.height;
    });
  }
}

/// The row after a list's last sound while more can load, spinning while a
/// page loads. [_LoadsAhead] asks for the pages.
class _LoadMoreRow extends StatelessWidget {
  const _LoadMoreRow({required this.isLoading});

  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      child: isLoading
          ? Center(
              child: DivineCircularProgressIndicator(
                color: context.vineColors.accentPositive,
                semanticsLabel: context.l10n.commonLoading,
              ),
            )
          : null,
    );
  }
}

/// Asks for a list's next page through [onLoadMore] while less than
/// [_screensAhead] screens of it are left below what shows, so the next
/// sounds have landed before they are scrolled to.
///
/// It checks when the list first lays out, as it scrolls and grows, and after
/// each page lands. So a first page that does not fill the screen, or leaves
/// little to scroll, asks for the next one at once.
class _LoadsAhead extends StatefulWidget {
  const _LoadsAhead({
    required this.paging,
    required this.onLoadMore,
    required this.child,
  });

  /// How far the list has loaded, or `null` for a list that shows all it
  /// has.
  final PagedSounds? paging;

  /// Loads the next page, or `null` while the list has no more to load.
  final VoidCallback? onLoadMore;

  /// The list, a vertical scroll view.
  final Widget child;

  /// How far ahead of the screen the list loads, in screen heights. A fling
  /// covers a screen in less time than a page takes to arrive.
  static const _screensAhead = 2;

  @override
  State<_LoadsAhead> createState() => _LoadsAheadState();
}

class _LoadsAheadState extends State<_LoadsAhead> {
  /// The list's scroll metrics as last laid out.
  ScrollMetrics? _metrics;

  @override
  void didUpdateWidget(_LoadsAhead oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A page whose sounds were all left out leaves the list as long as it
    // was, and so can another list taking its place, a search's answer in
    // place of a tab's sounds: no new metrics arrive to ask for the next
    // page. Checked after the frame's own metrics notification, which a
    // list that changed length sends first.
    if (widget.paging != oldWidget.paging ||
        widget.onLoadMore != oldWidget.onLoadMore) {
      SchedulerBinding.instance.addPostFrameCallback(
        (_) => scheduleMicrotask(_loadIfNearEnd),
      );
    }
  }

  bool _onMetrics(ScrollMetricsNotification notification) {
    if (notification.depth == 0) {
      _metrics = notification.metrics;
      _loadIfNearEnd();
    }
    return false;
  }

  void _loadIfNearEnd() {
    final metrics = _metrics;
    final onLoadMore = widget.onLoadMore;
    if (!mounted || metrics == null || onLoadMore == null) return;
    if (metrics.extentAfter <
        metrics.viewportDimension * _LoadsAhead._screensAhead) {
      onLoadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: _onMetrics,
      child: widget.child,
    );
  }
}

/// Rows standing in for the sounds a search has not found yet, shaped like
/// the rows that will take their place.
class _SearchLoadingState extends StatelessWidget {
  const _SearchLoadingState();

  /// About a screen of rows.
  static const _rowCount = 8;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.commonLoading,
      child: ExcludeSemantics(
        child: Skeletonizer(
          effect: vineSkeletonEffectOf(context),
          child: ListView.builder(
            primary: false,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _rowCount,
            itemBuilder: (context, index) => SoundListTile(
              title: BoneMock.title,
              duration: 5,
              details: [BoneMock.words(2)],
              colorSeed: '$index',
              onTap: null,
            ),
          ),
        ),
      ),
    );
  }
}

/// [child] with a thin bar along its top while [isPending]: the list shows
/// the answer to a search typed earlier while the answer to the one typed
/// since is on its way.
///
/// Laid over the list rather than above it, so its rows stay where they are
/// when the bar comes and goes.
class _PendingAnswerBar extends StatelessWidget {
  const _PendingAnswerBar({required this.isPending, required this.child});

  final bool isPending;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        if (isPending)
          PositionedDirectional(
            top: 0,
            start: 0,
            end: 0,
            child: DivineLinearProgressIndicator(
              minHeight: 2,
              semanticsLabel: context.l10n.commonLoading,
            ),
          ),
      ],
    );
  }
}

/// Tells a screen reader how many sounds a search found as its answer lands
/// in [child], which changes the list while focus stays in the search field.
class _SearchAnswerAnnouncer extends StatefulWidget {
  const _SearchAnswerAnnouncer({
    required this.search,
    required this.count,
    required this.child,
  });

  /// The search whose answer [child] shows, or `null` while it shows none.
  final Object? search;

  /// How many sounds [child] lists.
  final int count;

  final Widget child;

  @override
  State<_SearchAnswerAnnouncer> createState() => _SearchAnswerAnnouncerState();
}

class _SearchAnswerAnnouncerState extends State<_SearchAnswerAnnouncer> {
  @override
  void initState() {
    super.initState();
    if (widget.search != null) _announce();
  }

  @override
  void didUpdateWidget(_SearchAnswerAnnouncer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.search != null && widget.search != oldWidget.search) {
      _announce();
    }
  }

  /// Announces once the frame showing the answer is drawn.
  void _announce() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      announceDetached(
        context,
        context.l10n.soundsSearchResultCount(widget.count),
        description: 'announce sound search results',
        logName: 'AudioSelectionBottomSheet',
      );
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({this.title, this.subtitle});

  final String? title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return _CenteredScrollable(
      padding: _emptyStatePadding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.music_off,
            size: 64,
            color: context.vineColors.secondaryText,
          ),
          const SizedBox(height: 16),
          Text(
            title ?? context.l10n.videoEditorAudioNoSoundsAvailableTitle,
            textAlign: TextAlign.center,
            style: VineTheme.bodyLargeFont(
              color: context.vineColors.primaryText,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle ?? context.l10n.videoEditorAudioNoSoundsAvailableSubtitle,
            style: VineTheme.bodyMediumFont(
              color: context.vineColors.secondaryText,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _SearchEmptyState extends StatelessWidget {
  const _SearchEmptyState({required this.hasQuery, this.onImport});

  /// Whether a search, rather than only the kind filter, narrowed the list;
  /// only then does trying another term help.
  final bool hasQuery;

  /// Offers importing a file instead, or `null` where the list already does.
  final VoidCallback? onImport;

  @override
  Widget build(BuildContext context) {
    return _CenteredScrollable(
      padding: _emptyStatePadding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.search_off,
            size: 64,
            color: context.vineColors.secondaryText,
          ),
          const SizedBox(height: 16),
          Text(
            context.l10n.soundsNoSoundsFound,
            textAlign: TextAlign.center,
            style: VineTheme.bodyLargeFont(
              color: context.vineColors.primaryText,
            ),
          ),
          if (hasQuery) ...[
            const SizedBox(height: 8),
            Text(
              context.l10n.soundsNoSoundsFoundDescription,
              style: VineTheme.bodyMediumFont(
                color: context.vineColors.secondaryText,
              ),
              textAlign: TextAlign.center,
            ),
          ],
          if (onImport case final onImport?) ...[
            const SizedBox(height: 24),
            DivineButton(
              key: const Key('audio_search_import'),
              label: context.l10n.videoEditorAudioImportAudio,
              leadingIcon: DivineIconName.folderOpen,
              type: DivineButtonType.secondary,
              size: DivineButtonSize.small,
              onPressed: onImport,
            ),
          ],
        ],
      ),
    );
  }
}

/// Keeps an empty state's lines off the screen's edges when they wrap.
const _emptyStatePadding = EdgeInsets.symmetric(horizontal: 24);

/// Centres [child] in the space it is given, and lets it scroll once that
/// space is shorter than it, as above a raised keyboard on a small phone.
class _CenteredScrollable extends StatelessWidget {
  const _CenteredScrollable({required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: padding,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(child: child),
        ),
      ),
    );
  }
}

/// [leading] above [child], which fills the rest, or just [child] without
/// one.
class _LeadingAbove extends StatelessWidget {
  const _LeadingAbove({required this.leading, required this.child});

  final Widget? leading;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final leading = this.leading;
    if (leading == null) return child;
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        leading,
        Expanded(child: child),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry, this.error});

  /// Printed under the title, or `null` to show the title alone.
  final Object? error;

  /// Loads the list that failed again.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return _CenteredScrollable(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const DivineIcon(
              icon: DivineIconName.warningCircle,
              size: 64,
              color: VineTheme.likeRed,
            ),
            const SizedBox(height: 16),
            Text(
              context.l10n.videoEditorAudioFailedToLoadTitle,
              style: VineTheme.bodyLargeFont(
                color: context.vineColors.primaryText,
              ),
            ),
            if (error case final error?) ...[
              const SizedBox(height: 8),
              Text(
                error.toString(),
                style: VineTheme.bodySmallFont(
                  color: context.vineColors.secondaryText,
                ),
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: DivineIcon(
                icon: DivineIconName.arrowClockwise,
                color: context.vineColors.background,
              ),
              label: Text(context.l10n.commonRetry),
              style: ElevatedButton.styleFrom(
                backgroundColor: VineTheme.vineGreen,
                foregroundColor: context.vineColors.background,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
