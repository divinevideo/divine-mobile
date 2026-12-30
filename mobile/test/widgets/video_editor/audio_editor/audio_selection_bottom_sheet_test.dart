// ABOUTME: Tests for AudioSelectionBottomSheet widget
// ABOUTME: Validates rendering of category bar, sounds, loading and
// ABOUTME: error states with mocked sound providers.

import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:content_policy/content_policy.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart'
    show SoundListSort;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/saved_sounds/saved_sounds_bloc.dart';
import 'package:openvine/config/official_accounts.dart' show kHqPubkeyHex;
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/features/video_sound_match/video_sound_match_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/paged_sounds.dart';
import 'package:openvine/models/saved_sound.dart';
import 'package:openvine/models/sound_cover.dart';
import 'package:openvine/observability/sound_picker_telemetry.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/saved_sounds_provider.dart';
import 'package:openvine/providers/song_catalog_providers.dart';
import 'package:openvine/providers/sound_library_service_provider.dart';
import 'package:openvine/providers/sounds_providers.dart';
import 'package:openvine/screens/sound_detail_screen.dart';
import 'package:openvine/services/audio_file_picker_service.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/local_audio_import_service.dart';
import 'package:openvine/services/sound_library_service.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/video_editor/audio_editor/audio_category_bar.dart';
import 'package:openvine/widgets/video_editor/audio_editor/audio_editor_selection_overlay.dart';
import 'package:openvine/widgets/video_editor/audio_editor/audio_kind_filter_pill.dart';
import 'package:openvine/widgets/video_editor/audio_editor/audio_list_tile.dart';
import 'package:openvine/widgets/video_editor/audio_editor/audio_selection_bottom_sheet.dart';
import 'package:openvine/widgets/vine_cached_image.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:sound_service/sound_service.dart';
import 'package:sounds_repository/sounds_repository.dart'
    show
        AppleMusicApiException,
        SongCatalogRepository,
        SoundSearchRelays,
        SoundSearchSource,
        SoundsRepository;

import '../../../helpers/recording_analytics_event_sink.dart';
import '../../../helpers/recording_performance_monitor.dart';
import '../../../helpers/scroll.dart';

AudioEvent _createTestAudioEvent({
  String id = 'test-sound-id',
  String pubkey = 'test-pubkey',
  int createdAt = 1704067200,
  String? url,
  String? title,
  String? source,
  double? duration,
  List<String> publicTags = const [],
}) {
  return AudioEvent(
    id: id,
    pubkey: pubkey,
    createdAt: createdAt,
    url: url ?? 'https://example.com/audio/$id.mp3',
    title: title,
    source: source,
    duration: duration ?? 5.0,
    publicTags: publicTags,
  );
}

/// A song as the song catalog lists it: a provider sound that plays its
/// preview and carries the catalog's artwork.
AudioEvent _createTestSong({
  required String id,
  required String title,
  String artist = 'The Example Band',
}) {
  final previewUrl = 'https://example.com/previews/$id.m4a';
  return AudioEvent(
    id: 'apple_music_$id',
    pubkey: AudioEvent.externalProviderMarker,
    createdAt: 0,
    url: previewUrl,
    title: title,
    source: artist,
    imageUrl: 'https://example.com/artwork/$id.jpg',
    publicTags: const ['music'],
    externalSource: AudioExternalSource(
      provider: SongCatalogRepository.provider,
      providerSoundId: id,
      providerName: SongCatalogRepository.providerName,
      creatorName: artist,
      sourceUrl: 'https://example.com/songs/$id',
      previewUrl: previewUrl,
      license: SongCatalogRepository.previewTerms,
    ),
  );
}

/// [createdAt] for a sound published [age] ago.
int _publishedAgo(Duration age) =>
    DateTime.now().subtract(age).millisecondsSinceEpoch ~/ 1000;

Finder _divineIcon(DivineIconName name) =>
    find.byWidgetPredicate((w) => w is DivineIcon && w.icon == name);

class _MockAudioPlaybackService extends Mock implements AudioPlaybackService {}

class _MockSoundsRepository extends Mock implements SoundsRepository {}

class _MockVideoSoundMatchCubit extends MockCubit<VideoSoundMatchState>
    implements VideoSoundMatchCubit {}

class _MockSongCatalogRepository extends Mock
    implements SongCatalogRepository {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

class _MockAudioFilePickerService extends Mock
    implements AudioFilePickerService {}

class _MockLocalAudioImportService extends Mock
    implements LocalAudioImportService {}

/// A playback service that answers every call the selection overlay makes,
/// so a test can assert on selection rather than on playback plumbing.
_MockAudioPlaybackService _stubbedAudioService() {
  final service = _MockAudioPlaybackService();
  when(
    () => service.positionStream,
  ).thenAnswer((_) => const Stream<Duration>.empty());
  when(
    () => service.durationStream,
  ).thenAnswer((_) => const Stream<Duration?>.empty());
  when(
    () => service.headphonesConnectedStream,
  ).thenAnswer((_) => const Stream<bool>.empty());
  when(() => service.duration).thenReturn(null);
  when(() => service.isPlaying).thenReturn(false);
  when(
    () => service.playingStream,
  ).thenAnswer((_) => const Stream<bool>.empty());
  when(
    () => service.loadAudio(
      any(),
      streamUnlessCached: any(named: 'streamUnlessCached'),
    ),
  ).thenAnswer((_) async => const Duration(seconds: 5));
  when(() => service.position).thenReturn(Duration.zero);
  when(() => service.seek(Duration.zero)).thenAnswer((_) async {});
  when(service.play).thenAnswer((_) async {});
  when(service.pause).thenAnswer((_) async {});
  when(service.stop).thenAnswer((_) async {});
  when(service.dispose).thenAnswer((_) async {});
  return service;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(AudioSelectionBottomSheet, () {
    late ScrollController scrollController;

    setUp(() {
      scrollController = ScrollController();
    });

    tearDown(() {
      scrollController.dispose();
    });

    Widget buildWidget({
      AsyncValue<List<AudioEvent>>? trendingSoundsAsync,
      List<List<AudioEvent>> newestPagesToLoad = const [],
      List<String>? loadedPages,
      List<AudioEvent> savedSounds = const [],
      List<SavedSound> savedSoundRecords = const [],
      Set<String> missingFileSoundIds = const {},
      List<VineSound> bundledSounds = const [],
      AudioPlaybackService? audioService,
      String? viewerPubkey,
      Map<String, int>? usageCounts,
      Map<String, SoundCover?>? covers,
      Map<String, SoundCover?> savedSources = const {},
      bool coversPending = false,
      bool coversFail = false,
      Completer<Map<String, SoundCover?>>? forYouCovers,
      List<String>? loadedLists,
      List<AudioEvent> forYouSounds = const [],
      Completer<PagedSounds>? pendingForYou,
      Map<String, int> forYouUsageCounts = const {},
      List<List<AudioEvent>> laterForYouPages = const [],
      List<AudioEvent> divineSounds = const [],
      ({List<AudioEvent> sounds, Map<String, int> usageCounts}) popularSounds =
          (
            sounds: const <AudioEvent>[],
            usageCounts: const <String, int>{},
          ),
      Map<String, List<AudioEvent>> searchResults = const {},
      Map<(SoundKind, SoundListOfKind), List<AudioEvent>> kindLists = const {},
      SoundSearchSource searchSource = SoundSearchSource.relays,
      SoundSearchRelays searchRelays = SoundSearchRelays.answered,
      Map<String, String> searchCursors = const {},
      SoundsRepository? soundsRepository,
      List<String>? relaySearches,
      List<SoundKind?>? searchedKinds,
      List<SoundListSort?>? searchedSorts,
      AudioEvent? consentSound,
      bool? consentResult,
      Completer<bool>? pendingConsent,
      AudioFilePickerService? audioFilePicker,
      Future<XFile?> Function()? pickAudioFile,
      LocalAudioImportService? localAudioImportService,
      Set<String> blockedSoundAuthors = const {},
      double spaceBelow = 0,
      Locale? locale,
      SoundPickerTelemetry? telemetry,
      Completer<List<AudioEvent>>? pendingSearch,
      Map<String, Completer<List<AudioEvent>>> pendingSearches = const {},
      Map<SoundListOfKind, Completer<PagedSounds>> pendingKindLists = const {},
      bool routed = false,
      ValueSetter<AudioEvent?>? onPicked,
      List<GoRouterState>? openedSoundPages,
      SongCatalogRepository? songCatalog,
      VideoSoundMatchCubit? videoSoundMatch,
    }) {
      final blocklist = _MockContentBlocklistRepository();
      when(() => blocklist.currentState).thenAnswer(
        (_) => ContentPolicyState(
          currentUserPubkey: viewerPubkey ?? 'viewer',
          blockedPubkeys: blockedSoundAuthors,
          mutedPubkeys: const {},
          pubkeysBlockingUs: const {},
          pubkeysMutingUs: const {},
        ),
      );
      final savedSoundsBloc = _MockSavedSoundsBloc();
      when(() => savedSoundsBloc.state).thenReturn(
        SavedSoundsState(
          status: SavedSoundsStatus.loaded,
          sounds: [
            ...savedSounds.map(
              (sound) => SavedSound(
                audio: sound,
                personalHashtags: const [],
                catalogTags: const [],
                waveformSamples: const [],
              ),
            ),
            ...savedSoundRecords,
          ],
          missingFileSoundIds: missingFileSoundIds,
        ),
      );
      final picker = Scaffold(
        // Like every host of the picker, so the keyboard overlaps it rather
        // than shrinking it.
        resizeToAvoidBottomInset: false,
        body: Column(
          children: [
            Expanded(
              child: AudioSelectionBottomSheet(
                scrollController: scrollController,
                audioService: audioService,
                pickAudioFile: pickAudioFile,
                localAudioImportService: localAudioImportService,
                telemetry: telemetry,
                videoSoundMatch: videoSoundMatch,
              ),
            ),
            // What a host lays out below the picker, as the recorder does its
            // mode wheel.
            SizedBox(height: spaceBelow),
          ],
        ),
      );
      return BlocProvider<SavedSoundsBloc>.value(
        value: savedSoundsBloc,
        child: ProviderScope(
          overrides: [
            contentBlocklistRepositoryProvider.overrideWithValue(blocklist),
            // Always overridden: the real one reads the feature flags, and
            // with them the stored preferences. Absent unless a test lists
            // songs, as it is for everyone outside the experiment.
            songCatalogRepositoryProvider.overrideWithValue(songCatalog),
            // `audioReuseConsentProvider` reads the viewer so it can grant a
            // creator consent for their own sound.
            authServiceProvider.overrideWithValue(
              _StubAuthService(viewerPubkey),
            ),
            audioReuseConsentProvider.overrideWith(
              (ref, sound) async {
                if (pendingConsent != null) return pendingConsent.future;
                if (sound.hasExplicitReuseConsent && !sound.allowsReuse) {
                  return false;
                }
                return sound.id != consentSound?.id || (consentResult ?? true);
              },
            ),
            if (audioFilePicker != null)
              audioFilePickerServiceProvider.overrideWithValue(audioFilePicker),
            soundLibraryServiceProvider.overrideWith(
              (_) async => _FakeSoundLibraryService(bundledSounds),
            ),
            if (trendingSoundsAsync != null)
              trendingSoundsProvider.overrideWith(
                () => _FakeTrendingSounds(
                  trendingSoundsAsync,
                  pagesToLoad: newestPagesToLoad,
                  loadedPages: loadedPages,
                  usageCounts: usageCounts ?? const {},
                ),
              ),
            if (covers != null)
              trendingSoundCoversProvider.overrideWith((_) async => covers),
            if (coversPending)
              trendingSoundCoversProvider.overrideWith(
                (_) => Completer<Map<String, SoundCover?>>().future,
              ),
            if (coversFail)
              trendingSoundCoversProvider.overrideWith(
                (_) async => throw Exception('relay down'),
              ),
            // Always overridden: the real ones read the follow list and
            // Funnelcake, neither of which a widget test should reach.
            forYouSoundsProvider.overrideWithBuild(
              (_, _) async => pendingForYou != null
                  ? await pendingForYou.future
                  : PagedSounds(
                      pages: [forYouSounds, ...laterForYouPages],
                      usageCounts: forYouUsageCounts,
                    ),
            ),
            divineSoundsProvider.overrideWith((_) async => divineSounds),
            popularSoundsProvider.overrideWithBuild((_, _) async {
              loadedLists?.add('popular');
              return PagedSounds(
                pages: [popularSounds.sounds],
                usageCounts: popularSounds.usageCounts,
              );
            }),
            if (forYouCovers != null)
              forYouSoundCoversProvider.overrideWith(
                (_) => forYouCovers.future,
              ),
            // Always overridden: the real one looks the saved sounds' videos
            // up through the real repository.
            savedSoundSourcesProvider.overrideWith(
              (ref, sources) async => savedSources,
            ),
            // Always overridden: without it a keystroke would build the real
            // repository, and with it a Nostr client, inside a widget test.
            soundSearchResultsProvider.overrideWith((ref, search) async {
              final (query, :kind, :sort) = search;
              if (query.isNotEmpty) {
                relaySearches?.add(query);
                searchedKinds?.add(kind);
                searchedSorts?.add(sort);
              }
              final pending = query.isEmpty
                  ? null
                  : pendingSearches[query] ?? pendingSearch;
              final sounds = pending != null
                  ? await pending.future
                  : searchResults[query] ?? const <AudioEvent>[];
              return (
                sounds: sounds,
                source: searchSource,
                relays: searchSource == SoundSearchSource.funnelcake
                    ? SoundSearchRelays.notAsked
                    : searchRelays,
                usageCounts: const <String, int>{},
                nextCursor: searchCursors[query],
              );
            }),
            // Always overridden: the real ones ask Funnelcake and the relays.
            soundsOfKindProvider.overrideWithBuild(
              (_, notifier) async {
                final pending = pendingKindLists[notifier.list];
                if (pending != null) return pending.future;
                return PagedSounds(
                  pages: [
                    kindLists[(notifier.kind, notifier.list)] ??
                        const <AudioEvent>[],
                  ],
                );
              },
            ),
            soundsOfKindCoversProvider.overrideWith(
              (_, _) async => const <String, SoundCover?>{},
            ),
            // Only a later page of a search reads it.
            if (soundsRepository != null)
              soundsRepositoryProvider.overrideWithValue(soundsRepository),
          ],
          child: routed
              // Above a page to return to, as in the app, so Done can pop.
              ? MaterialApp.router(
                  locale: locale,
                  localizationsDelegates: appLocalizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  routerConfig: GoRouter(
                    // Pushed, as the editor opens it, when a test reads what
                    // the picker closes with.
                    initialLocation: onPicked == null ? '/picker' : '/',
                    routes: [
                      GoRoute(
                        path: '/',
                        builder: (_, _) => onPicked == null
                            ? const SizedBox()
                            : _PickerLauncher(onPicked: onPicked),
                        routes: [
                          GoRoute(path: 'picker', builder: (_, _) => picker),
                        ],
                      ),
                      // Stands in for the sound's page: Use Sound closes it
                      // with `true`, as the real one does.
                      GoRoute(
                        path: SoundDetailScreen.path,
                        builder: (context, state) {
                          openedSoundPages?.add(state);
                          return Scaffold(
                            body: Column(
                              children: [
                                TextButton(
                                  onPressed: () => context.pop(true),
                                  child: const Text('Use on sound page'),
                                ),
                                TextButton(
                                  onPressed: () => context.pop(),
                                  child: const Text('Back from sound page'),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                )
              : MaterialApp(
                  locale: locale,
                  localizationsDelegates: appLocalizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  home: picker,
                ),
        ),
      );
    }

    final testSounds = [
      _createTestAudioEvent(id: 'sound-1', title: 'Alpha Track'),
      _createTestAudioEvent(id: 'sound-2', title: 'Beta Song'),
      _createTestAudioEvent(id: 'sound-3', title: 'Gamma Beat'),
    ];

    group('preload', () {
      testWidgets("loads For you, its covers and Divine's sounds before the "
          'picker opens', (tester) async {
        final followed = _createTestAudioEvent(id: 'followed', title: 'Song');
        final divine = _createTestAudioEvent(id: 'divine', title: 'Boom');
        final sounds = _MockSoundsRepository();
        when(sounds.fetchDivineSounds).thenAnswer((_) async => [divine]);
        late WidgetRef preloadRef;
        late ProviderContainer container;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              forYouSoundsProvider.overrideWithBuild(
                (_, _) async => PagedSounds(
                  pages: [
                    [followed],
                  ],
                ),
              ),
              soundsRepositoryProvider.overrideWithValue(sounds),
            ],
            child: Consumer(
              builder: (context, ref, _) {
                preloadRef = ref;
                container = ProviderScope.containerOf(context);
                return const SizedBox();
              },
            ),
          ),
        );

        AudioSelectionBottomSheet.preload(preloadRef);
        await tester.pump();

        expect(container.read(forYouSoundsProvider).value?.sounds, [followed]);
        expect(container.read(forYouSoundCoversProvider).hasValue, isTrue);
        expect(container.read(divineSoundsProvider).value, [divine]);
      });
    });

    group('Rendering', () {
      testWidgets('renders $AudioSelectionBottomSheet', (tester) async {
        await tester.pumpWidget(
          buildWidget(trendingSoundsAsync: AsyncValue.data(testSounds)),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AudioSelectionBottomSheet), findsOneWidget);
      });

      testWidgets('leads My Sounds with the import action', (tester) async {
        await tester.pumpWidget(
          buildWidget(trendingSoundsAsync: const AsyncValue.data([])),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.videoEditorAudioImportAudio), findsNothing);

        await tester.tap(find.text(l10n.videoEditorAudioCategoryMySounds));
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoEditorAudioImportAudio), findsOneWidget);
      });

      testWidgets('offers importing when a search finds nothing', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(trendingSoundsAsync: AsyncValue.data(testSounds)),
        );
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField).first, 'nothing like it');
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('audio_search_import')), findsOneWidget);
      });

      testWidgets('drops the search once it is cleared', (tester) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.pumpWidget(
          buildWidget(trendingSoundsAsync: AsyncValue.data(testSounds)),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, 'nothing like it');
        await tester.pumpAndSettle();
        final tryAnotherTerm = find.text(l10n.soundsNoSoundsFoundDescription);
        expect(tryAnotherTerm, findsWidgets);

        await tester.tap(find.byKey(const Key('search_clear_button')));
        await tester.pumpAndSettle();

        expect(
          tester
              .widget<TextField>(find.byType(TextField).first)
              .controller!
              .text,
          isEmpty,
        );
        expect(tryAnotherTerm, findsNothing);
      });

      testWidgets('places the search above the list tabs', (tester) async {
        await tester.pumpWidget(
          buildWidget(trendingSoundsAsync: const AsyncValue.data([])),
        );
        await tester.pumpAndSettle();

        expect(
          tester.getTopLeft(find.byType(TextField).first).dy,
          lessThan(tester.getTopLeft(find.byType(AudioCategoryBar)).dy),
        );
      });

      testWidgets('imports through the app audio picker', (tester) async {
        final picker = _MockAudioFilePickerService();
        when(
          () => picker.pickAudioFile(
            typeGroupLabel: any(named: 'typeGroupLabel'),
          ),
        ).thenAnswer((_) async => null);
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: const AsyncValue.data([]),
            audioFilePicker: picker,
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.videoEditorAudioCategoryMySounds));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorAudioImportAudio));
        await tester.pumpAndSettle();

        verify(
          () => picker.pickAudioFile(
            typeGroupLabel: any(named: 'typeGroupLabel'),
          ),
        ).called(1);
      });

      testWidgets('renders $AudioCategoryBar with all category chips', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(trendingSoundsAsync: AsyncValue.data(testSounds)),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.byType(AudioCategoryBar), findsOneWidget);
        expect(find.text(l10n.exploreTabForYou), findsWidgets);
        expect(find.text(l10n.exploreTabPopular), findsWidgets);
        expect(find.text(l10n.exploreTabNew), findsWidgets);
        expect(find.text(l10n.videoEditorAudioCategoryMySounds), findsWidgets);
      });
    });

    group('Import', () {
      Future<void> importRefused(
        WidgetTester tester,
        LocalAudioImportFailureReason reason,
      ) async {
        final importService = _MockLocalAudioImportService();
        when(
          () => importService.importAudioFile(
            sourcePath: any(named: 'sourcePath'),
            displayName: any(named: 'displayName'),
          ),
        ).thenAnswer(
          (_) async => throw LocalAudioImportException(
            'English service message',
            reason: reason,
          ),
        );
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: const AsyncValue.data([]),
            pickAudioFile: () async => XFile('/picked/song.ogg'),
            localAudioImportService: importService,
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.videoEditorAudioCategoryMySounds));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorAudioImportAudio));
        await tester.pump();
      }

      testWidgets('names the supported formats when the type is refused', (
        tester,
      ) async {
        await importRefused(
          tester,
          LocalAudioImportFailureReason.unsupportedType,
        );

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.soundsImportUnsupportedFormat), findsOneWidget);
        expect(find.text('English service message'), findsNothing);
      });

      testWidgets('says the file could not be read when decoding fails', (
        tester,
      ) async {
        await importRefused(tester, LocalAudioImportFailureReason.decodeFailed);

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.soundsImportUnreadable), findsOneWidget);
        expect(find.text('English service message'), findsNothing);
      });
    });

    group('Keyboard', () {
      const keyboardHeight = 300.0;

      /// Raises a keyboard [keyboardHeight] tall and returns where its top
      /// edge sits.
      Future<double> raiseKeyboard(WidgetTester tester) async {
        final view = tester.view;
        view.viewInsets = FakeViewPadding(
          bottom: keyboardHeight * view.devicePixelRatio,
        );
        addTearDown(view.resetViewInsets);
        await tester.pumpAndSettle();
        return view.physicalSize.height / view.devicePixelRatio -
            keyboardHeight;
      }

      testWidgets('scrolls the last sound above the keyboard', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: const AsyncValue.data([]),
            forYouSounds: [
              for (var i = 0; i < 30; i++)
                _createTestAudioEvent(id: 'sound-$i', title: 'Sound $i'),
            ],
          ),
        );
        await tester.pumpAndSettle();
        final keyboardTop = await raiseKeyboard(tester);

        await tester.drag(
          find.byType(AudioListTile).first,
          const Offset(0, -4000),
        );
        await tester.pumpAndSettle();

        expect(
          tester.getBottomLeft(find.byType(AudioListTile).last).dy,
          lessThanOrEqualTo(keyboardTop),
        );
      });

      testWidgets('keeps what a fruitless search offers reachable above the '
          'keyboard', (tester) async {
        await tester.pumpWidget(
          buildWidget(trendingSoundsAsync: AsyncValue.data(testSounds)),
        );
        await tester.pumpAndSettle();
        final keyboardTop = await raiseKeyboard(tester);

        await tester.enterText(find.byType(TextField).first, 'nothing like it');
        await tester.pumpAndSettle();
        final import = find.byKey(const Key('audio_search_import'));
        await scrollUntilTappable(
          tester,
          import,
          50,
          scrollable: find
              .ancestor(of: import, matching: find.byType(Scrollable))
              .first,
        );

        expect(tester.getBottomLeft(import).dy, lessThanOrEqualTo(keyboardTop));
      });

      testWidgets('clears only the keyboard above a host that ends higher', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            spaceBelow: 100,
          ),
        );
        await tester.pumpAndSettle();
        final keyboardTop = await raiseKeyboard(tester);

        expect(tester.getBottomLeft(find.byType(TabBarView)).dy, keyboardTop);
      });

      group('closing', () {
        final l10n = lookupAppLocalizations(const Locale('en'));

        /// Opens the picker, searches for Beta Song and picks it, which
        /// leaves the keyboard up.
        Future<void> pickSearchedSound(
          WidgetTester tester, {
          AudioPlaybackService? audioService,
          ValueSetter<AudioEvent?>? onPicked,
        }) async {
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: AsyncValue.data(testSounds),
              audioService: audioService ?? _stubbedAudioService(),
              routed: true,
              onPicked: onPicked ?? (_) {},
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.exploreTabNew));
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField).first, 'beta');
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          await tester.tap(find.text('Beta Song'));
          await tester.pumpAndSettle();
          expect(tester.testTextInput.isVisible, isTrue);
        }

        /// Leaves the keyboard up with no field behind it, as iOS can after
        /// an app switch: it reports the connection closed, so Flutter stops
        /// managing a keyboard that is still on screen.
        Future<void> strandKeyboard(WidgetTester tester) async {
          tester.testTextInput.closeConnection();
          await tester.pump();
          expect(tester.testTextInput.isVisible, isTrue);
        }

        Finder useButton() => find.bySemanticsIdentifier(
          SemanticIds.audioSelectionDoneButton,
        );

        testWidgets('takes the keyboard down as soon as a sound is used', (
          tester,
        ) async {
          // Still stopping the preview, so nothing has closed the picker.
          final audioService = _stubbedAudioService();
          when(
            audioService.stop,
          ).thenAnswer((_) => Completer<void>().future);
          await pickSearchedSound(tester, audioService: audioService);

          await tester.tap(useButton());
          await tester.pumpAndSettle();

          expect(find.byType(AudioSelectionBottomSheet), findsOneWidget);
          expect(tester.testTextInput.isVisible, isFalse);
          // Else coming back from the segment screen would raise it again.
          expect(
            tester
                .widget<EditableText>(find.byType(EditableText).first)
                .focusNode
                .hasFocus,
            isFalse,
          );
        });

        testWidgets('takes a stranded keyboard down when a sound is used', (
          tester,
        ) async {
          final picked = <AudioEvent?>[];
          await pickSearchedSound(tester, onPicked: picked.add);
          await strandKeyboard(tester);

          await tester.tap(useButton());
          await tester.pumpAndSettle();

          expect(picked.map((sound) => sound?.id), ['sound-2']);
          expect(tester.testTextInput.isVisible, isFalse);
        });

        testWidgets('takes a stranded keyboard down when the picker is left '
            'without a sound', (tester) async {
          final picked = <AudioEvent?>[];
          await pickSearchedSound(tester, onPicked: picked.add);
          await strandKeyboard(tester);

          tester.element(find.byType(AudioSelectionBottomSheet)).pop();
          await tester.pumpAndSettle();

          expect(picked, [null]);
          expect(tester.testTextInput.isVisible, isFalse);
        });

        testWidgets("takes a stranded keyboard down when a sound's page "
            'opens', (tester) async {
          await pickSearchedSound(tester);
          await strandKeyboard(tester);

          await tester.tap(
            find.descendant(
              of: find.byType(AudioEditorSelectionOverlay),
              matching: find.text('Beta Song'),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Use on sound page'), findsOneWidget);
          expect(tester.testTextInput.isVisible, isFalse);
        });
      });
    });

    group('Reuse counts', () {
      // A picker row's count comes with the list's page, as Funnelcake hands
      // it out; a per-row provider watch would fan out one relay COUNT per
      // row.
      const communitySoundId =
          'a1b2c3d4e5f6789012345678901234567890abcdef1234567890123456789012';

      testWidgets('shows the batched count on a community sound', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data([
              _createTestAudioEvent(id: communitySoundId, title: 'Alpha Track'),
            ]),
            usageCounts: const {communitySoundId: 9},
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();

        expect(find.text('Alpha Track'), findsOneWidget);
        expect(find.textContaining(l10n.soundVideoCount(9)), findsOneWidget);
      });

      testWidgets("shows the count on a followed account's sound", (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            forYouSounds: [
              _createTestAudioEvent(id: communitySoundId, title: 'Alpha Track'),
            ],
            forYouUsageCounts: const {communitySoundId: 4},
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text('Alpha Track'), findsOneWidget);
        expect(find.textContaining(l10n.soundVideoCount(4)), findsOneWidget);
      });

      testWidgets('lists community sounds before any count resolves', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data([
              _createTestAudioEvent(id: communitySoundId, title: 'Alpha Track'),
            ]),
            usageCounts: const {},
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();

        expect(find.text('Alpha Track'), findsOneWidget);
        expect(find.textContaining(l10n.soundVideoCount(9)), findsNothing);
      });
    });

    group('Covers', () {
      const sourceVideo =
          '34236:a1b2c3d4e5f6789012345678901234567890abcdef1234567890123456789012:clip';
      const coverUrl = 'https://example.com/clip.jpg';

      Iterable<String?> shownCoverUrls(WidgetTester tester) => tester
          .widgetList<VineCachedImage>(find.byType(VineCachedImage))
          .map((image) => image.imageUrl);

      testWidgets('leads a community sound with the video it came from', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data([
              _createTestAudioEvent(
                id: 'community-sound',
                title: 'Original sound',
              ).copyWith(sourceVideoReference: sourceVideo),
            ]),
            covers: const {sourceVideo: SoundCover(imageUrl: coverUrl)},
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();

        expect(shownCoverUrls(tester), [coverUrl]);
      });

      testWidgets('leaves out a sound whose video is gone', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data([
              _createTestAudioEvent(
                id: 'alive',
                title: 'Video still there',
              ).copyWith(sourceVideoReference: sourceVideo),
              _createTestAudioEvent(
                id: 'gone',
                title: 'Video deleted',
              ).copyWith(sourceVideoReference: '$sourceVideo-deleted'),
              _createTestAudioEvent(id: 'standalone', title: 'Standalone'),
            ]),
            covers: const {
              sourceVideo: SoundCover(imageUrl: coverUrl),
              '$sourceVideo-deleted': null,
            },
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();

        expect(find.text('Video still there'), findsOneWidget);
        expect(find.text('Standalone'), findsOneWidget);
        expect(find.text('Video deleted'), findsNothing);
      });

      testWidgets('keeps every sound when the video lookup fails', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data([
              _createTestAudioEvent(
                id: 'gone',
                title: 'Video deleted',
              ).copyWith(sourceVideoReference: '$sourceVideo-deleted'),
            ]),
            coversFail: true,
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();

        expect(find.text('Video deleted'), findsOneWidget);
      });

      // A row waiting on its cover used to show a blank grey tile.
      testWidgets('shows the colour tile while a cover is looked up', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data([
              _createTestAudioEvent(
                id: 'from-video',
                title: 'From a video',
              ).copyWith(sourceVideoReference: sourceVideo),
            ]),
            coversPending: true,
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.ancestor(
              of: find.text('From a video'),
              matching: find.byType(AudioListTile),
            ),
            matching: find.byKey(const Key('sound_cover_fallback')),
          ),
          findsOneWidget,
        );
      });

      Future<void> pumpPublishedCover(WidgetTester tester, String url) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data([
              _createTestAudioEvent(
                id: 'community-sound',
                title: 'Kitchen beat',
              ).copyWith(sourceVideoReference: sourceVideo, imageUrl: url),
            ]),
            covers: const {sourceVideo: SoundCover(imageUrl: coverUrl)},
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();
      }

      testWidgets('prefers the cover a sound was published with', (
        tester,
      ) async {
        const ownCover = 'https://media.divine.video/own-cover';
        await pumpPublishedCover(tester, ownCover);

        expect(shownCoverUrls(tester), [ownCover]);
      });

      testWidgets('shows the video instead of a cover stored elsewhere', (
        tester,
      ) async {
        await pumpPublishedCover(tester, 'https://example.com/own-cover.jpg');

        expect(shownCoverUrls(tester), [coverUrl]);
      });

      testWidgets('leads a saved sound with the video it was saved from', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: const AsyncValue.data([]),
            savedSoundRecords: [
              SavedSound(
                audio: _createTestAudioEvent(
                  id: 'saved-sound',
                  title: 'Saved Track',
                ),
                personalHashtags: const [],
                catalogTags: const [],
                waveformSamples: const [],
                sourceContext: const SavedSoundSourceContext(
                  thumbnailUrl: coverUrl,
                ),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.videoEditorAudioCategoryMySounds));
        await tester.pumpAndSettle();

        expect(find.text('Saved Track'), findsOneWidget);
        expect(shownCoverUrls(tester), [coverUrl]);
      });

      Future<void> pumpSavedFromVideo(
        WidgetTester tester, {
        required SoundCover? lookedUp,
      }) async {
        const viewer =
            'b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2';
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: const AsyncValue.data([]),
            // The viewer's own, so a gone video leaves it listed.
            viewerPubkey: viewer,
            savedSoundRecords: [
              SavedSound(
                audio: _createTestAudioEvent(
                  id: 'saved-sound',
                  pubkey: viewer,
                  title: 'Saved Track',
                ).copyWith(sourceVideoReference: sourceVideo),
                personalHashtags: const [],
                catalogTags: const [],
                waveformSamples: const [],
                sourceContext: const SavedSoundSourceContext(
                  thumbnailUrl: 'https://example.com/stored-frame.jpg',
                ),
              ),
            ],
            savedSources: {sourceVideo: lookedUp},
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.videoEditorAudioCategoryMySounds));
        await tester.pumpAndSettle();
      }

      testWidgets('shows what a saved sound video shows now', (tester) async {
        await pumpSavedFromVideo(
          tester,
          lookedUp: const SoundCover(imageUrl: coverUrl),
        );

        expect(shownCoverUrls(tester), [coverUrl]);
      });

      testWidgets('shows no frame once a saved sound video is gone', (
        tester,
      ) async {
        await pumpSavedFromVideo(tester, lookedUp: null);

        expect(find.text('Saved Track'), findsOneWidget);
        expect(shownCoverUrls(tester), isEmpty);
      });
    });

    group('For you', () {
      testWidgets('ranks a sound a followed person shared today above '
          'Divine sounds, and an old one below them', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: const AsyncValue.data([]),
            forYouSounds: [
              _createTestAudioEvent(
                id: 'old',
                title: 'Old beat',
                createdAt: _publishedAgo(const Duration(days: 60)),
              ),
              _createTestAudioEvent(
                id: 'fresh',
                title: 'Fresh beat',
                createdAt: _publishedAgo(const Duration(hours: 1)),
              ),
            ],
            bundledSounds: [
              VineSound(
                id: 'wednesday',
                title: 'Wednesday My Dudes',
                assetPath: 'assets/sounds/wednesday.mp3',
                duration: const Duration(milliseconds: 6269),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        double top(String title) => tester.getTopLeft(find.text(title)).dy;
        expect(top('Fresh beat'), lessThan(top('Wednesday My Dudes')));
        expect(top('Wednesday My Dudes'), lessThan(top('Old beat')));
      });

      testWidgets('shows a shipped sound once though Divine published it, '
          'and a published one the app does not ship, neither badged', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: const AsyncValue.data([]),
            bundledSounds: [
              VineSound(
                id: 'wednesday',
                title: 'Wednesday My Dudes',
                assetPath: 'assets/sounds/wednesday.mp3',
                duration: const Duration(milliseconds: 6269),
              ),
            ],
            divineSounds: [
              AudioEvent(
                id: 'a' * 64,
                pubkey: kHqPubkeyHex,
                createdAt: 1704067200,
                url: 'https://example.com/wednesday.mp3',
                title: 'Wednesday My Dudes',
                divineSoundId: 'wednesday',
              ),
              AudioEvent(
                id: 'b' * 64,
                pubkey: kHqPubkeyHex,
                createdAt: 1704067200,
                url: 'https://example.com/fresh.mp3',
                title: 'Fresh from Divine',
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Wednesday My Dudes'), findsOneWidget);
        expect(find.text('Fresh from Divine'), findsOneWidget);
        expect(find.byKey(const Key('audio_community_badge')), findsNothing);
        final shipped = tester.widget<AudioListTile>(
          find.ancestor(
            of: find.text('Wednesday My Dudes'),
            matching: find.byType(AudioListTile),
          ),
        );
        expect(shipped.audio.isBundled, isTrue);
        expect(shipped.audio.attributionEventId, 'a' * 64);
      });

      testWidgets('plays a sound the app moved from its published copy, '
          'tied to the event', (tester) async {
        final moved = movedBundledSounds['freesound_yay']!;
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: const AsyncValue.data([]),
            bundledSounds: [
              VineSound(
                id: 'freesound_yay',
                title: 'YAY!',
                duration: const Duration(milliseconds: 4754),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        final shipped = tester.widget<AudioListTile>(
          find.ancestor(
            of: find.text('YAY!'),
            matching: find.byType(AudioListTile),
          ),
        );
        expect(shipped.audio.isBundled, isTrue);
        expect(shipped.audio.url, moved.url);
        expect(shipped.audio.attributionEventId, moved.eventId);
        expect(find.byKey(const Key('audio_community_badge')), findsNothing);
      });

      testWidgets('badges community sounds but not Divine sounds', (
        tester,
      ) async {
        const communityId =
            'a1b2c3d4e5f6789012345678901234567890abcdef1234567890123456789012';
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: const AsyncValue.data([]),
            forYouSounds: [
              _createTestAudioEvent(id: communityId, title: 'Followed beat'),
            ],
            bundledSounds: [
              VineSound(
                id: 'wednesday',
                title: 'Wednesday My Dudes',
                assetPath: 'assets/sounds/wednesday.mp3',
                duration: const Duration(milliseconds: 6269),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        final badge = find.byKey(const Key('audio_community_badge'));
        expect(badge, findsOneWidget);
        expect(
          find.descendant(
            of: find.ancestor(
              of: find.text('Followed beat'),
              matching: find.byType(AudioListTile),
            ),
            matching: badge,
          ),
          findsOneWidget,
        );
      });
    });

    group('Sounds that fit the video', () {
      Widget buildMatching(VideoSoundMatchState match) {
        final cubit = _MockVideoSoundMatchCubit();
        whenListen(
          cubit,
          const Stream<VideoSoundMatchState>.empty(),
          initialState: match,
        );
        return buildWidget(
          trendingSoundsAsync: const AsyncValue.data([]),
          forYouSounds: [
            _createTestAudioEvent(id: 'followed', title: 'Followed beat'),
            _createTestAudioEvent(id: 'match-2', title: 'Wagging tail'),
          ],
          videoSoundMatch: cubit,
        );
      }

      double top(WidgetTester tester, Finder finder) =>
          tester.getTopLeft(finder).dy;

      testWidgets('lead For you, as part of its list', (tester) async {
        await tester.pumpWidget(
          buildMatching(
            VideoSoundMatchState(
              status: VideoSoundMatchStatus.success,
              sounds: [
                _createTestAudioEvent(id: 'match-1', title: 'Puppy bounce'),
                _createTestAudioEvent(id: 'match-2', title: 'Wagging tail'),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        final puppy = find.text('Puppy bounce');
        final wagging = find.text('Wagging tail');
        expect(top(tester, puppy), lessThan(top(tester, wagging)));
        expect(
          top(tester, wagging),
          lessThan(top(tester, find.text('Followed beat'))),
        );
        // A followed sound that also fits is listed once, with the matches.
        expect(wagging, findsOneWidget);
      });

      testWidgets('list a sound the app moved once when its copy fits', (
        tester,
      ) async {
        final cubit = _MockVideoSoundMatchCubit();
        whenListen(
          cubit,
          const Stream<VideoSoundMatchState>.empty(),
          initialState: VideoSoundMatchState(
            status: VideoSoundMatchStatus.success,
            sounds: [
              _createTestAudioEvent(
                id: movedBundledSounds['freesound_yay']!.eventId,
                title: 'YAY!',
              ),
            ],
          ),
        );
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: const AsyncValue.data([]),
            bundledSounds: [
              VineSound(
                id: 'freesound_yay',
                title: 'YAY!',
                duration: const Duration(milliseconds: 4754),
              ),
            ],
            videoSoundMatch: cubit,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('YAY!'), findsOneWidget);
      });

      testWidgets('are held a place while they are still being found', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildMatching(
            const VideoSoundMatchState(status: VideoSoundMatchStatus.loading),
          ),
        );
        // For you loads first; the placeholders shimmer, so nothing settles.
        await tester.pump();
        await tester.pump();

        final placeholders = find.bySubtype<Skeletonizer>();
        expect(placeholders, findsOneWidget);
        expect(
          top(tester, placeholders),
          lessThan(top(tester, find.text('Followed beat'))),
        );
      });

      testWidgets('leave For you as it is when none fit', (tester) async {
        await tester.pumpWidget(
          buildMatching(
            const VideoSoundMatchState(status: VideoSoundMatchStatus.none),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.bySubtype<Skeletonizer>(), findsNothing);
        expect(find.byType(AudioListTile), findsNWidgets(2));
      });
    });

    group('Kind filter', () {
      final l10n = lookupAppLocalizations(const Locale('en'));

      /// Picks [label] from the filter pill's menu; the pill itself shows the
      /// current kind's label, so the menu's is the last one.
      Future<void> pickKind(WidgetTester tester, String label) async {
        await tester.tap(find.byKey(const Key('audio_kind_filter')));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
      }

      final forYouSounds = [
        _createTestAudioEvent(
          id: 'song',
          title: 'Tagged song',
          publicTags: const ['Music'],
        ),
        _createTestAudioEvent(
          id: 'boom',
          title: 'Tagged boom',
          publicTags: const ['sfx'],
        ),
        _createTestAudioEvent(id: 'untagged', title: 'Untagged clip'),
      ];
      final bundledSounds = [
        VineSound(
          id: 'theme',
          title: 'Divine theme',
          assetPath: 'assets/sounds/theme.mp3',
          duration: const Duration(seconds: 6),
          tags: const ['music'],
        ),
        VineSound(
          id: 'wednesday',
          title: 'Wednesday My Dudes',
          assetPath: 'assets/sounds/wednesday.mp3',
          duration: const Duration(milliseconds: 6269),
        ),
      ];

      testWidgets('shows every sound until a kind is picked', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: const AsyncValue.data([]),
            forYouSounds: forYouSounds,
            bundledSounds: bundledSounds,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.libraryFilterAll), findsOneWidget);
        expect(find.byType(AudioListTile), findsNWidgets(5));
      });

      testWidgets('Effects lists the followed effects Funnelcake classified, '
          'beside the bundled ones, though no tag names them', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: const AsyncValue.data([]),
            forYouSounds: forYouSounds,
            bundledSounds: bundledSounds,
            kindLists: {
              (SoundKind.effect, SoundListOfKind.followed): [
                _createTestAudioEvent(id: 'classified', title: 'Followed boom'),
              ],
            },
          ),
        );
        await tester.pumpAndSettle();

        await pickKind(tester, l10n.videoEditorAudioFilterEffects);

        expect(find.text('Followed boom'), findsOneWidget);
        expect(find.text('Wednesday My Dudes'), findsOneWidget);
        expect(find.text('Tagged song'), findsNothing);
        expect(find.text('Divine theme'), findsNothing);
        expect(find.text('Untagged clip'), findsNothing);
      });

      testWidgets('Music keeps only music, and All brings the rest back', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: const AsyncValue.data([]),
            forYouSounds: forYouSounds,
            bundledSounds: bundledSounds,
            kindLists: {
              (SoundKind.music, SoundListOfKind.followed): [
                _createTestAudioEvent(
                  id: 'classified',
                  title: 'Classified song',
                ),
              ],
            },
          ),
        );
        await tester.pumpAndSettle();

        await pickKind(tester, l10n.categoryMusic);

        expect(find.text('Classified song'), findsOneWidget);
        expect(find.text('Divine theme'), findsOneWidget);
        expect(find.byType(AudioListTile), findsNWidgets(2));

        await pickKind(tester, l10n.libraryFilterAll);

        expect(find.byType(AudioListTile), findsNWidgets(5));
      });

      testWidgets('narrows My Sounds as well', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: const AsyncValue.data([]),
            savedSounds: [
              _createTestAudioEvent(
                id: 'saved-song',
                title: 'Saved song',
                publicTags: const ['music'],
              ),
              _createTestAudioEvent(
                id: 'saved-boom',
                title: 'Saved boom',
                publicTags: const ['effect'],
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        await pickKind(tester, l10n.videoEditorAudioFilterEffects);
        await tester.tap(find.text(l10n.videoEditorAudioCategoryMySounds));
        await tester.pumpAndSettle();

        expect(find.text('Saved boom'), findsOneWidget);
        expect(find.text('Saved song'), findsNothing);
      });

      testWidgets('New lists the newest music Funnelcake classified', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data([
              _createTestAudioEvent(
                id: 'new-song',
                title: 'Tagged new song',
                publicTags: const ['music'],
              ),
              _createTestAudioEvent(id: 'new-clip', title: 'New clip'),
            ]),
            kindLists: {
              (SoundKind.music, SoundListOfKind.newest): [
                _createTestAudioEvent(id: 'classified', title: 'Newest beat'),
              ],
            },
          ),
        );
        await tester.pumpAndSettle();

        await pickKind(tester, l10n.categoryMusic);
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();

        expect(find.text('Newest beat'), findsOneWidget);
        expect(find.text('Tagged new song'), findsNothing);
        expect(find.text('New clip'), findsNothing);
      });

      testWidgets('Popular lists the popular effects Funnelcake classified', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: const AsyncValue.data([]),
            popularSounds: (
              sounds: [
                _createTestAudioEvent(
                  id: 'popular-boom',
                  title: 'Tagged popular boom',
                  publicTags: const ['sfx'],
                ),
              ],
              usageCounts: const <String, int>{},
            ),
            kindLists: {
              (SoundKind.effect, SoundListOfKind.popular): [
                _createTestAudioEvent(
                  id: 'classified',
                  title: 'Trending laugh',
                ),
              ],
            },
          ),
        );
        await tester.pumpAndSettle();

        await pickKind(tester, l10n.videoEditorAudioFilterEffects);
        await tester.tap(find.text(l10n.exploreTabPopular));
        await tester.pumpAndSettle();

        expect(find.text('Trending laugh'), findsOneWidget);
        expect(find.text('Tagged popular boom'), findsNothing);
      });

      testWidgets('says nothing matched, without a search hint, when a kind '
          'empties a list', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: const AsyncValue.data([]),
            forYouSounds: [forYouSounds.first],
          ),
        );
        await tester.pumpAndSettle();

        await pickKind(tester, l10n.videoEditorAudioFilterEffects);

        expect(find.byType(AudioListTile), findsNothing);
        expect(find.text(l10n.soundsNoSoundsFound), findsOneWidget);
        expect(find.text(l10n.soundsNoSoundsFoundDescription), findsNothing);
      });
    });

    group('Loading order', () {
      testWidgets('loads the other lists once the open list has its covers', (
        tester,
      ) async {
        final forYouCovers = Completer<Map<String, SoundCover?>>();
        final loadedLists = <String>[];
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: const AsyncValue.data([]),
            forYouCovers: forYouCovers,
            loadedLists: loadedLists,
          ),
        );
        await tester.pump();

        expect(loadedLists, isEmpty);

        forYouCovers.complete(const {});
        await tester.pumpAndSettle();

        expect(loadedLists, ['popular']);
      });
    });

    group('Popular', () {
      testWidgets('lists popular sounds with their reuse counts', (
        tester,
      ) async {
        const popularId =
            'b2c3d4e5f6789012345678901234567890abcdef1234567890123456789012a1';
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: const AsyncValue.data([]),
            popularSounds: (
              sounds: [_createTestAudioEvent(id: popularId, title: 'Hit')],
              usageCounts: const {popularId: 28},
            ),
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.exploreTabPopular));
        await tester.pumpAndSettle();

        expect(find.text('Hit'), findsOneWidget);
        expect(find.textContaining(l10n.soundVideoCount(28)), findsOneWidget);
      });
    });

    group('Preview', () {
      testWidgets('plays once and goes back to its start', (tester) async {
        final audioService = _stubbedAudioService();
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            audioService: audioService,
          ),
        );
        await tester.pumpAndSettle();

        verify(() => audioService.setRewindsAtEnd(rewinds: true)).called(1);
      });

      testWidgets('readies the sounds its list shows before they are tapped', (
        tester,
      ) async {
        final audioService = _stubbedAudioService();
        final kick = _createTestAudioEvent(
          id: 'kick',
          title: 'Big Kick',
          url: 'https://media.divine.video/kick',
        ).copyWith(fileSize: 4523);
        final elsewhere = _createTestAudioEvent(
          id: 'elsewhere',
          title: 'Hosted Elsewhere',
        ).copyWith(fileSize: 4523);
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data([kick, elsewhere]),
            audioService: audioService,
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();

        expect(find.text('Big Kick'), findsOneWidget);
        expect(find.text('Hosted Elsewhere'), findsOneWidget);
        verify(
          () => audioService.prefetch(kick.url!, sizeBytes: 4523),
        ).called(greaterThanOrEqualTo(1));
        verifyNever(
          () => audioService.prefetch(
            elsewhere.url!,
            sizeBytes: any(named: 'sizeBytes'),
          ),
        );
        verifyNever(
          () => audioService.loadAudio(
            any(),
            streamUnlessCached: any(named: 'streamUnlessCached'),
          ),
        );
      });
    });

    group('Sound details', () {
      final l10n = lookupAppLocalizations(const Locale('en'));

      Finder cardTitle(String title) => find.descendant(
        of: find.byType(AudioEditorSelectionOverlay),
        matching: find.text(title),
      );

      testWidgets("opens the picked sound's page from its card with the "
          'preview paused, and attaches the sound from there', (tester) async {
        final audioService = _stubbedAudioService();
        final opened = <GoRouterState>[];
        final picked = <AudioEvent?>[];
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            audioService: audioService,
            routed: true,
            onPicked: picked.add,
            openedSoundPages: opened,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Beta Song'));
        await tester.pumpAndSettle();
        clearInteractions(audioService);

        await tester.tap(cardTitle('Beta Song'));
        await tester.pumpAndSettle();

        verify(audioService.pause).called(greaterThanOrEqualTo(1));
        expect(opened, hasLength(1));
        expect(opened.single.uri.toString(), '/sound/sound-2?for=video');
        expect(
          opened.single.extra,
          isA<AudioEvent>().having((sound) => sound.id, 'id', 'sound-2'),
        );

        await tester.tap(find.text('Use on sound page'));
        await tester.pumpAndSettle();

        expect(find.byType(AudioSelectionBottomSheet), findsNothing);
        expect(picked.map((sound) => sound?.id), ['sound-2']);
      });

      testWidgets('keeps the tab, search and pick, with the keyboard down, on '
          "coming back from a sound's page", (tester) async {
        final picked = <AudioEvent?>[];
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            audioService: _stubbedAudioService(),
            routed: true,
            onPicked: picked.add,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, 'beta');
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tap(find.text('Beta Song'));
        await tester.pumpAndSettle();

        await tester.tap(cardTitle('Beta Song'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Back from sound page'));
        await tester.pumpAndSettle();

        expect(find.byType(AudioSelectionBottomSheet), findsOneWidget);
        expect(
          tester
              .widget<TextField>(find.byType(TextField).first)
              .controller!
              .text,
          'beta',
        );
        // New, narrowed to the search: For you lists none of these.
        expect(
          find.descendant(
            of: find.byType(AudioListTile),
            matching: find.text('Beta Song'),
          ),
          findsOneWidget,
        );
        expect(find.text('Alpha Track'), findsNothing);
        expect(cardTitle('Beta Song'), findsOneWidget);
        expect(picked, isEmpty);
        // The keyboard stays down instead of covering the list again.
        expect(
          tester
              .widget<EditableText>(find.byType(EditableText).first)
              .focusNode
              .hasFocus,
          isFalse,
        );
      });

      testWidgets('attaches a sound whose page a long press on its row '
          'opened', (tester) async {
        final opened = <GoRouterState>[];
        final picked = <AudioEvent?>[];
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            audioService: _stubbedAudioService(),
            routed: true,
            onPicked: picked.add,
            openedSoundPages: opened,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Beta Song'));
        await tester.pumpAndSettle();

        await tester.longPress(find.text('Gamma Beat'));
        await tester.pumpAndSettle();
        expect(opened.single.pathParameters['id'], 'sound-3');

        await tester.tap(find.text('Use on sound page'));
        await tester.pumpAndSettle();

        expect(picked.map((sound) => sound?.id), ['sound-3']);
      });

      // Its preview terms forbid changes, so its page would call it credit
      // only, with no Use Sound, although the picker attaches it.
      testWidgets('opens no page for a song from the catalog', (tester) async {
        final songCatalog = _MockSongCatalogRepository();
        when(songCatalog.fetchTrendingSongs).thenAnswer(
          (_) async => [_createTestSong(id: 'top-1', title: 'Night Drive')],
        );
        final opened = <GoRouterState>[];
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            audioService: _stubbedAudioService(),
            songCatalog: songCatalog,
            routed: true,
            openedSoundPages: opened,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorAudioCategorySongs));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Night Drive'));
        await tester.pumpAndSettle();

        await tester.tap(cardTitle('Night Drive'));
        await tester.pumpAndSettle();

        expect(opened, isEmpty);
        expect(_divineIcon(DivineIconName.caretRight), findsNothing);
        expect(
          tester
              .widget<AudioListTile>(find.byType(AudioListTile))
              .onShowDetails,
          isNull,
        );
      });

      // The page plays its own preview, so one here that finishes loading
      // meanwhile would play under it.
      testWidgets("starts no preview while a sound's page is open", (
        tester,
      ) async {
        final audioService = _stubbedAudioService();
        final consent = Completer<bool>();
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            audioService: audioService,
            pendingConsent: consent,
            routed: true,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Beta Song'));
        // The card slides in, and its loading ring spins until the check
        // answers, so nothing settles.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.tap(cardTitle('Beta Song'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Back from sound page'), findsOneWidget);

        consent.complete(true);
        await tester.pump();
        await tester.pump();

        verify(
          () => audioService.loadAudio(any(), streamUnlessCached: true),
        ).called(1);
        verifyNever(audioService.play);
      });

      testWidgets('previews another sound after coming back from a page', (
        tester,
      ) async {
        final audioService = _stubbedAudioService();
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            audioService: audioService,
            routed: true,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Beta Song'));
        await tester.pumpAndSettle();
        await tester.tap(cardTitle('Beta Song'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Back from sound page'));
        await tester.pumpAndSettle();
        clearInteractions(audioService);

        await tester.tap(find.text('Gamma Beat'));
        await tester.pumpAndSettle();

        verify(audioService.play).called(1);
      });
    });

    group('Loading more', () {
      final lateSound = _createTestAudioEvent(
        id: 'late',
        title: 'Late arrival',
      );

      testWidgets('loads the next page once the list is scrolled to its end', (
        tester,
      ) async {
        final loadedPages = <String>[];
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data([
              for (var i = 0; i < 30; i++)
                _createTestAudioEvent(id: 'sound-$i', title: 'Sound $i'),
            ]),
            newestPagesToLoad: [
              [lateSound],
            ],
            loadedPages: loadedPages,
          ),
        );
        await tester.pumpAndSettle();
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();
        expect(loadedPages, isEmpty);

        await tester.drag(find.text('Sound 3'), const Offset(0, -4000));
        await tester.pumpAndSettle();

        expect(loadedPages, ['Late arrival']);
        expect(find.text('Late arrival'), findsOneWidget);
      });

      testWidgets('loads the next page before the end of the list shows', (
        tester,
      ) async {
        final loadedPages = <String>[];
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data([
              for (var i = 0; i < 40; i++)
                _createTestAudioEvent(id: 'sound-$i', title: 'Sound $i'),
            ]),
            newestPagesToLoad: [
              [lateSound],
            ],
            loadedPages: loadedPages,
          ),
        );
        await tester.pumpAndSettle();
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();
        final position = tester
            .state<ScrollableState>(
              find
                  .descendant(
                    of: find.byType(CustomScrollView),
                    matching: find.byType(Scrollable),
                  )
                  .first,
            )
            .position;
        expect(position.extentAfter, greaterThan(position.viewportDimension));
        expect(loadedPages, isEmpty);

        position.jumpTo(
          position.maxScrollExtent - position.viewportDimension * 1.5,
        );
        await tester.pumpAndSettle();

        expect(position.extentAfter, greaterThan(position.viewportDimension));
        expect(find.text('Sound 39'), findsNothing);
        expect(loadedPages, ['Late arrival']);
      });

      testWidgets('keeps asking while a page adds nothing to show', (
        tester,
      ) async {
        final loadedPages = <String>[];
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            newestPagesToLoad: [
              const [],
              [lateSound],
            ],
            loadedPages: loadedPages,
          ),
        );
        await tester.pumpAndSettle();
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();

        expect(loadedPages, ['', 'Late arrival']);
        expect(find.text('Late arrival'), findsOneWidget);
      });

      testWidgets('waits while a search orders the list by fit', (
        tester,
      ) async {
        final loadedPages = <String>[];
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            newestPagesToLoad: [
              [lateSound],
            ],
            loadedPages: loadedPages,
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, 'beta');
        await tester.pumpAndSettle();
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();

        expect(find.text('Beta Song'), findsOneWidget);
        expect(loadedPages, isEmpty);

        await tester.enterText(find.byType(TextField).first, '');
        await tester.pumpAndSettle();

        expect(loadedPages, ['Late arrival']);
      });

      testWidgets('leaves the unnarrowed list unpaged while a kind is picked', (
        tester,
      ) async {
        final loadedPages = <String>[];
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            newestPagesToLoad: [
              [lateSound],
            ],
            loadedPages: loadedPages,
          ),
        );
        await tester.pumpAndSettle();
        final l10n = lookupAppLocalizations(const Locale('en'));
        Future<void> pickKind(String label) async {
          await tester.tap(find.byKey(const Key('audio_kind_filter')));
          await tester.pumpAndSettle();
          await tester.tap(find.text(label).last);
          await tester.pumpAndSettle();
        }

        // Picked before New's list is built, so it never asks unnarrowed.
        await pickKind(l10n.videoEditorAudioFilterEffects);
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();

        expect(loadedPages, isEmpty);

        await pickKind(l10n.libraryFilterAll);

        expect(loadedPages, ['Late arrival']);
      });

      testWidgets('ranks a later For you page after the rows above it', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: const AsyncValue.data([]),
            forYouSounds: [
              _createTestAudioEvent(
                id: 'fresh',
                title: 'Fresh beat',
                createdAt: _publishedAgo(const Duration(hours: 1)),
              ),
            ],
            // Ranked in with the first page, a day-old sound would come
            // before the second Divine sound.
            laterForYouPages: [
              [
                _createTestAudioEvent(
                  id: 'yesterday',
                  title: 'Yesterday beat',
                  createdAt: _publishedAgo(const Duration(days: 1)),
                ),
              ],
            ],
            bundledSounds: [
              for (final title in ['Wednesday My Dudes', 'Thursday Thing'])
                VineSound(
                  id: title,
                  title: title,
                  assetPath: 'assets/sounds/$title.mp3',
                  duration: const Duration(seconds: 6),
                ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        double top(String title) => tester.getTopLeft(find.text(title)).dy;
        expect(top('Fresh beat'), lessThan(top('Wednesday My Dudes')));
        expect(top('Fresh beat'), lessThan(top('Thursday Thing')));
        expect(top('Yesterday beat'), greaterThan(top('Wednesday My Dudes')));
        expect(top('Yesterday beat'), greaterThan(top('Thursday Thing')));
      });
    });

    group('Search', () {
      testWidgets('exposes the E2E identifier on the search field', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          buildWidget(trendingSoundsAsync: AsyncValue.data(testSounds)),
        );
        await tester.pumpAndSettle();

        final node = tester.getSemantics(
          find.bySemanticsIdentifier(SemanticIds.audioSearchField),
        );
        expect(node.flagsCollection.isTextField, isTrue);

        handle.dispose();
      });

      testWidgets("finds Popular's sounds on For you while For you's covers "
          'are still loading', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            forYouCovers: Completer(),
            popularSounds: (
              sounds: [
                _createTestAudioEvent(id: 'popular-1', title: 'Wednesday beat'),
              ],
              usageCounts: const <String, int>{},
            ),
          ),
        );
        await tester.pump();

        await tester.enterText(find.byType(TextField).first, 'wednes');
        // Not settled: For you's list waits on the covers, and its loading
        // indicator keeps animating.
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump();

        expect(find.text('Wednesday beat'), findsOneWidget);
      });

      testWidgets("filters Popular's sounds on For you, not its own", (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            forYouSounds: [
              _createTestAudioEvent(id: 'followed-1', title: 'Wednesday clip'),
            ],
            popularSounds: (
              sounds: [
                _createTestAudioEvent(id: 'popular-1', title: 'Wednesday beat'),
                _createTestAudioEvent(id: 'popular-2', title: 'Monday blues'),
              ],
              usageCounts: const <String, int>{},
            ),
            bundledSounds: [
              VineSound(
                id: 'wednesday',
                title: 'Wednesday My Dudes',
                assetPath: 'assets/sounds/wednesday.mp3',
                duration: const Duration(milliseconds: 6269),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Wednesday clip'), findsOneWidget);
        expect(find.text('Wednesday My Dudes'), findsOneWidget);

        await tester.enterText(find.byType(TextField).first, 'wednes');
        await tester.pumpAndSettle();

        expect(find.text('Wednesday beat'), findsOneWidget);
        expect(find.text('Monday blues'), findsNothing);
        expect(find.text('Wednesday clip'), findsNothing);
        expect(find.text('Wednesday My Dudes'), findsNothing);
      });

      testWidgets('filters community sounds on community tab', (tester) async {
        await tester.pumpWidget(
          buildWidget(trendingSoundsAsync: AsyncValue.data(testSounds)),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.enterText(find.byType(TextField).first, 'beta');
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();

        expect(find.text('Beta Song'), findsOneWidget);
        expect(find.text('Alpha Track'), findsNothing);
      });

      testWidgets('filters saved sounds on My Sounds tab', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            savedSounds: [
              _createTestAudioEvent(id: 'saved-1', title: 'Uh Oh'),
              _createTestAudioEvent(id: 'saved-2', title: 'Victory Lap'),
            ],
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.enterText(find.byType(TextField).first, 'uh oh');
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorAudioCategoryMySounds));
        await tester.pumpAndSettle();

        expect(find.text('Uh Oh'), findsOneWidget);
        expect(find.text('Victory Lap'), findsNothing);
      });

      testWidgets('orders My Sounds by the label the owner gave', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            savedSoundRecords: [
              SavedSound(
                audio: _createTestAudioEvent(id: 'saved-1', title: 'Clip'),
                personalLabel: 'My drum loop',
                personalHashtags: const [],
                catalogTags: const [],
                waveformSamples: const [],
              ),
              SavedSound(
                audio: _createTestAudioEvent(id: 'saved-2', title: 'Clip 2'),
                personalLabel: 'Drum',
                personalHashtags: const [],
                catalogTags: const [],
                waveformSamples: const [],
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.enterText(find.byType(TextField).first, 'drum');
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorAudioCategoryMySounds));
        await tester.pumpAndSettle();

        double top(String title) => tester.getTopLeft(find.text(title)).dy;
        expect(top('Drum'), lessThan(top('My drum loop')));
      });

      testWidgets('finds a community sound by a tag its title omits', (
        tester,
      ) async {
        final tagged = _createTestAudioEvent(
          id: 'sound-4',
          title: 'Field recording 04',
        ).copyWith(publicTags: const ['horses', 'hooves']);

        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data([...testSounds, tagged]),
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.enterText(find.byType(TextField).first, 'hooves');
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();

        expect(find.text('Field recording 04'), findsOneWidget);
        expect(find.text('Alpha Track'), findsNothing);
      });

      testWidgets('reaches past the loaded page once the query settles', (
        tester,
      ) async {
        final offPage = _createTestAudioEvent(
          id: 'sound-off-page',
          title: 'Crowd ambience',
        );

        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            searchResults: {
              'crowd': [offPage],
            },
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, 'crowd');
        await tester.pump();

        expect(
          find.text('Crowd ambience'),
          findsNothing,
          reason:
              'nothing on the loaded page matches, and the relay has not '
              'been asked yet',
        );

        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();

        expect(find.text('Crowd ambience'), findsOneWidget);
      });

      group('answered by Funnelcake', () {
        testWidgets('waits for the typed query and reuses a settled answer '
            'if the query is edited back', (tester) async {
          final beta = Completer<List<AudioEvent>>();
          final sentQueries = <String>[];
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: AsyncValue.data(testSounds),
              searchSource: SoundSearchSource.funnelcake,
              searchResults: {
                'alpha': [
                  _createTestAudioEvent(id: 'answer-a', title: 'Answer A'),
                ],
              },
              pendingSearches: {'beta': beta},
              relaySearches: sentQueries,
            ),
          );
          await tester.pumpAndSettle();
          final l10n = lookupAppLocalizations(const Locale('en'));
          await tester.tap(find.text(l10n.exploreTabNew));
          await tester.pumpAndSettle();
          final field = find.byType(TextField).first;
          await tester.enterText(field, 'alpha');
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pumpAndSettle();
          expect(find.text('Answer A'), findsOneWidget);
          tester.takeAnnouncements();

          await tester.enterText(field, 'beta');
          await tester.pump(const Duration(milliseconds: 400));
          await tester.enterText(field, 'gamma');
          await tester.pump();
          beta.complete([
            _createTestAudioEvent(id: 'answer-b', title: 'Answer B'),
          ]);
          await tester.pump();
          await tester.pump();

          expect(find.text('Answer B'), findsNothing);
          expect(find.text('Answer A'), findsOneWidget);
          expect(tester.takeAnnouncements(), isEmpty);

          await tester.enterText(field, 'beta');
          await tester.pumpAndSettle();

          expect(find.text('Answer B'), findsOneWidget);
          expect(find.text('Answer A'), findsNothing);
          expect(sentQueries, ['alpha', 'beta']);
          expect(
            tester.takeAnnouncements().map(
              (announcement) => announcement.message,
            ),
            [l10n.soundsSearchResultCount(1)],
          );
        });

        final l10n = lookupAppLocalizations(const Locale('en'));
        for (final (list, label) in [
          (SoundListOfKind.followed, l10n.exploreTabForYou),
          (SoundListOfKind.popular, l10n.exploreTabPopular),
          (SoundListOfKind.newest, l10n.exploreTabNew),
        ]) {
          testWidgets('keeps ranked results on ${list.name} while the kind '
              'browse list loads', (tester) async {
            final browse = Completer<PagedSounds>();
            final filtered = Completer<List<AudioEvent>>();
            final searches = <String, Completer<List<AudioEvent>>>{};
            final ranked = {
              'rain': [
                _createTestAudioEvent(id: 'ranked-rain', title: 'Ranked rain'),
              ],
            };
            await tester.pumpWidget(
              buildWidget(
                trendingSoundsAsync: AsyncValue.data(testSounds),
                searchSource: SoundSearchSource.funnelcake,
                searchResults: ranked,
                pendingSearches: searches,
                pendingKindLists: {list: browse},
              ),
            );
            await tester.pumpAndSettle();
            await tester.tap(find.text(label));
            await tester.pumpAndSettle();
            await tester.enterText(find.byType(TextField).first, 'rain');
            await tester.pump(const Duration(milliseconds: 400));
            await tester.pumpAndSettle();
            expect(find.text('Ranked rain'), findsOneWidget);

            searches['rain'] = filtered;
            tester
                .widget<AudioKindFilterPill>(find.byType(AudioKindFilterPill))
                .onChanged(SoundKind.effect);
            await tester.pump();

            expect(find.text('Ranked rain'), findsOneWidget);
            expect(find.byType(DivineLinearProgressIndicator), findsOneWidget);

            filtered.complete([
              _createTestAudioEvent(id: 'rain-hit', title: 'Rain hit'),
            ]);
            await tester.pumpAndSettle();

            expect(find.text('Rain hit'), findsOneWidget);
            expect(find.text('Ranked rain'), findsNothing);
            expect(find.byType(DivineLinearProgressIndicator), findsNothing);
            browse.complete(const PagedSounds(pages: []));
            await tester.pumpAndSettle();
          });
        }

        testWidgets('shows rows loading, not the loaded rows that match as '
            'typed, until it first answers', (tester) async {
          final answer = Completer<List<AudioEvent>>();
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: AsyncValue.data(testSounds),
              searchSource: SoundSearchSource.funnelcake,
              pendingSearches: {'beta': answer},
            ),
          );
          await tester.pumpAndSettle();
          final l10n = lookupAppLocalizations(const Locale('en'));
          await tester.tap(find.text(l10n.exploreTabNew));
          await tester.pumpAndSettle();

          await tester.enterText(find.byType(TextField).first, 'beta');
          await tester.pump();

          expect(find.bySubtype<Skeletonizer>(), findsOneWidget);
          expect(find.text('Beta Song'), findsNothing);

          await tester.pump(const Duration(milliseconds: 400));

          expect(
            find.bySubtype<Skeletonizer>(),
            findsOneWidget,
            reason: 'the search is sent, but not answered yet',
          );
          expect(find.text('Beta Song'), findsNothing);

          answer.complete([
            _createTestAudioEvent(id: 'betta', title: 'Betta fish'),
          ]);
          await tester.pumpAndSettle();

          expect(find.bySubtype<Skeletonizer>(), findsNothing);
          expect(find.text('Betta fish'), findsOneWidget);
          expect(
            find.text('Beta Song'),
            findsNothing,
            reason: 'Funnelcake did not find it',
          );
        });

        testWidgets('keeps its last answer, under a loading bar, until the '
            'next one lands, then swaps once', (tester) async {
          final next = Completer<List<AudioEvent>>();
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: AsyncValue.data(testSounds),
              searchSource: SoundSearchSource.funnelcake,
              searchResults: {
                'gam': [_createTestAudioEvent(id: 'gamut', title: 'Gamut')],
              },
              pendingSearches: {'gamma': next},
            ),
          );
          await tester.pumpAndSettle();
          final l10n = lookupAppLocalizations(const Locale('en'));
          await tester.tap(find.text(l10n.exploreTabNew));
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField).first, 'gam');
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pumpAndSettle();
          expect(find.text('Gamut'), findsOneWidget);
          expect(find.byType(DivineLinearProgressIndicator), findsNothing);

          await tester.enterText(find.byType(TextField).first, 'gamma');
          await tester.pump();

          expect(find.text('Gamut'), findsOneWidget);
          expect(find.byType(DivineLinearProgressIndicator), findsOneWidget);

          await tester.pump(const Duration(milliseconds: 400));

          expect(
            find.text('Gamut'),
            findsOneWidget,
            reason: 'the last answer stays while the next is in flight',
          );
          expect(
            find.text('Gamma Beat'),
            findsNothing,
            reason: 'no loaded row matching as typed shows in between',
          );
          expect(find.byType(DivineLinearProgressIndicator), findsOneWidget);

          next.complete([
            _createTestAudioEvent(id: 'gamma-ray', title: 'Gamma ray'),
          ]);
          await tester.pumpAndSettle();

          expect(find.text('Gamma ray'), findsOneWidget);
          expect(find.text('Gamut'), findsNothing);
          expect(find.byType(DivineLinearProgressIndicator), findsNothing);
        });

        testWidgets('tells a screen reader how many sounds it found', (
          tester,
        ) async {
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: AsyncValue.data(testSounds),
              searchSource: SoundSearchSource.funnelcake,
              searchResults: {
                'coalness': [
                  _createTestAudioEvent(id: 'typo', title: 'Coolness lol'),
                  _createTestAudioEvent(id: 'exact', title: 'Coalness'),
                ],
              },
            ),
          );
          await tester.pumpAndSettle();
          final l10n = lookupAppLocalizations(const Locale('en'));
          await tester.tap(find.text(l10n.exploreTabNew));
          await tester.pumpAndSettle();
          tester.takeAnnouncements();

          await tester.enterText(find.byType(TextField).first, 'coalness');
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pumpAndSettle();

          expect(
            tester.takeAnnouncements().map((a) => a.message),
            [l10n.soundsSearchResultCount(2)],
          );
        });

        testWidgets('shows what it found despite a typo, in its order', (
          tester,
        ) async {
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: AsyncValue.data(testSounds),
              searchSource: SoundSearchSource.funnelcake,
              searchResults: {
                'coalness': [
                  _createTestAudioEvent(id: 'typo', title: 'Coolness lol'),
                  // Ranked second by Funnelcake, though its title is what
                  // was typed: ordered by fit, it would lead.
                  _createTestAudioEvent(id: 'exact', title: 'Coalness'),
                ],
              },
            ),
          );
          await tester.pumpAndSettle();
          final l10n = lookupAppLocalizations(const Locale('en'));
          await tester.tap(find.text(l10n.exploreTabNew));
          await tester.pumpAndSettle();

          await tester.enterText(find.byType(TextField).first, 'coalness');
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pumpAndSettle();

          expect(find.text('Coolness lol'), findsOneWidget);
          expect(
            tester.getTopLeft(find.text('Coolness lol')).dy,
            lessThan(tester.getTopLeft(find.text('Coalness')).dy),
          );
        });

        testWidgets('asks for the kind picked and keeps what it found, '
            'though no tag names the kind', (tester) async {
          final searchedKinds = <SoundKind?>[];
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: AsyncValue.data(testSounds),
              searchSource: SoundSearchSource.funnelcake,
              searchResults: {
                'rain': [
                  // Funnelcake classified it by its audio; it has no tags.
                  _createTestAudioEvent(id: 'thunder', title: 'Rain thunder'),
                ],
              },
              searchedKinds: searchedKinds,
            ),
          );
          await tester.pumpAndSettle();
          final l10n = lookupAppLocalizations(const Locale('en'));
          await tester.tap(find.text(l10n.exploreTabNew));
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField).first, 'rain');
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pumpAndSettle();

          await tester.tap(find.byKey(const Key('audio_kind_filter')));
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.videoEditorAudioFilterEffects).last);
          await tester.pumpAndSettle();

          expect(searchedKinds, [null, SoundKind.effect]);
          expect(find.text('Rain thunder'), findsOneWidget);
        });

        testWidgets('lists what it found on Popular too', (tester) async {
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: AsyncValue.data(testSounds),
              searchSource: SoundSearchSource.funnelcake,
              searchResults: {
                'coalness': [
                  _createTestAudioEvent(id: 'typo', title: 'Coolness lol'),
                ],
              },
            ),
          );
          await tester.pumpAndSettle();
          final l10n = lookupAppLocalizations(const Locale('en'));
          await tester.tap(find.text(l10n.exploreTabPopular));
          await tester.pumpAndSettle();

          await tester.enterText(find.byType(TextField).first, 'coalness');
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pumpAndSettle();

          expect(find.text('Coolness lol'), findsOneWidget);
        });

        testWidgets('lists on For you what it found among every sound, as on '
            'Popular', (tester) async {
          final searches = <String>[];
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: AsyncValue.data(testSounds),
              searchSource: SoundSearchSource.funnelcake,
              searchResults: {
                'boom': [
                  _createTestAudioEvent(id: 'stranger', title: 'Stranger bomm'),
                ],
              },
              forYouSounds: [
                _createTestAudioEvent(id: 'followed', title: 'Followed boom'),
              ],
              relaySearches: searches,
            ),
          );
          await tester.pumpAndSettle();

          await tester.enterText(find.byType(TextField).first, 'boom');
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pumpAndSettle();

          expect(searches, ['boom']);
          expect(find.text('Stranger bomm'), findsOneWidget);
          expect(find.text('Followed boom'), findsNothing);

          final l10n = lookupAppLocalizations(const Locale('en'));
          await tester.tap(find.text(l10n.exploreTabPopular));
          await tester.pumpAndSettle();

          expect(searches, ['boom'], reason: 'Popular shows the same answer');
          expect(find.text('Stranger bomm'), findsOneWidget);
        });

        testWidgets("searches For you and Popular in Funnelcake's order, New "
            'newest first', (tester) async {
          final sorts = <SoundListSort?>[];
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: AsyncValue.data(testSounds),
              searchSource: SoundSearchSource.funnelcake,
              searchedSorts: sorts,
            ),
          );
          await tester.pumpAndSettle();
          final l10n = lookupAppLocalizations(const Locale('en'));

          await tester.enterText(find.byType(TextField).first, 'rain');
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.exploreTabPopular));
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.exploreTabNew));
          await tester.pumpAndSettle();

          expect(sorts, [null, SoundListSort.recent]);
        });

        testWidgets('waits on New for its own answer rather than showing '
            "Popular's", (tester) async {
          final newest = Completer<List<AudioEvent>>();
          final pending = <String, Completer<List<AudioEvent>>>{};
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: AsyncValue.data(testSounds),
              searchSource: SoundSearchSource.funnelcake,
              searchResults: {
                'rain': [
                  _createTestAudioEvent(id: 'trending', title: 'Rain hit'),
                ],
              },
              pendingSearches: pending,
            ),
          );
          await tester.pumpAndSettle();
          final l10n = lookupAppLocalizations(const Locale('en'));
          await tester.tap(find.text(l10n.exploreTabPopular));
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField).first, 'rain');
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pumpAndSettle();
          expect(find.text('Rain hit'), findsOneWidget);

          pending['rain'] = newest;
          await tester.tap(find.text(l10n.exploreTabNew));
          // Not settled: the rows standing in for the answer shimmer.
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));

          expect(find.text('Rain hit'), findsNothing);
          expect(find.bySubtype<Skeletonizer>(), findsOneWidget);

          newest.complete([
            _createTestAudioEvent(id: 'newest', title: 'Rain today'),
          ]);
          await tester.pumpAndSettle();

          expect(find.text('Rain today'), findsOneWidget);
        });

        testWidgets('loads the next page of what it found', (tester) async {
          final repository = _MockSoundsRepository();
          final onNextPage = _createTestAudioEvent(
            id: 'next',
            title: 'Cool late',
          );
          when(
            () => repository.searchSounds(
              'cool',
              sort: SoundListSort.recent,
              cursor: '25',
            ),
          ).thenAnswer(
            (_) async => (
              sounds: [onNextPage],
              source: SoundSearchSource.funnelcake,
              relays: SoundSearchRelays.notAsked,
              usageCounts: const <String, int>{},
              nextCursor: null,
            ),
          );
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: AsyncValue.data(testSounds),
              searchSource: SoundSearchSource.funnelcake,
              searchResults: {
                'cool': [
                  _createTestAudioEvent(id: 'first', title: 'Cool beat'),
                ],
              },
              searchCursors: const {'cool': '25'},
              soundsRepository: repository,
            ),
          );
          await tester.pumpAndSettle();
          final l10n = lookupAppLocalizations(const Locale('en'));
          await tester.tap(find.text(l10n.exploreTabNew));
          await tester.pumpAndSettle();

          await tester.enterText(find.byType(TextField).first, 'cool');
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pumpAndSettle();

          expect(find.text('Cool beat'), findsOneWidget);
          expect(find.text('Cool late'), findsOneWidget);
          verify(
            () => repository.searchSounds(
              'cool',
              sort: SoundListSort.recent,
              cursor: '25',
            ),
          ).called(1);
        });
      });

      testWidgets('once the relays answered for Funnelcake, narrows the loaded '
          'rows as typed while the next query settles', (tester) async {
        await tester.pumpWidget(
          buildWidget(trendingSoundsAsync: AsyncValue.data(testSounds)),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, 'alpha');
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
        expect(find.text('Alpha Track'), findsOneWidget);

        await tester.enterText(find.byType(TextField).first, 'beta');
        await tester.pump();

        expect(
          find.text('Beta Song'),
          findsOneWidget,
          reason:
              'what the relays find is appended to the rows that match as '
              'typed, so those show at once and nothing swaps them out',
        );
        expect(find.text('Alpha Track'), findsNothing);
        expect(find.bySubtype<Skeletonizer>(), findsNothing);
        expect(find.byType(DivineLinearProgressIndicator), findsNothing);
      });

      testWidgets('finds a saved sound by the label its owner gave it', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            savedSoundRecords: [
              SavedSound(
                audio: _createTestAudioEvent(
                  id: 'saved-1',
                  title: 'Original sound',
                ),
                personalLabel: 'Horses hooves',
                personalHashtags: const ['foley'],
                catalogTags: const [],
                waveformSamples: const [],
              ),
              SavedSound(
                audio: _createTestAudioEvent(
                  id: 'saved-2',
                  title: 'Victory Lap',
                ),
                personalHashtags: const [],
                catalogTags: const [],
                waveformSamples: const [],
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.enterText(find.byType(TextField).first, 'hooves');
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorAudioCategoryMySounds));
        await tester.pumpAndSettle();

        expect(find.text('Horses hooves'), findsOneWidget);
        expect(find.text('Victory Lap'), findsNothing);
      });

      testWidgets('warns when the search text holds a private key', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(trendingSoundsAsync: AsyncValue.data(testSounds)),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextField).first,
          'nsec1vl029mgpspedva04g90vltkh6fvh240zqtv9k0t9af8935ke9laqsnlfe5',
        );
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.searchPrivateKeyWarning), findsOneWidget);
      });

      testWidgets('keeps a saved-sounds search off the relays', (tester) async {
        // Private labels are the words a user reaches for on this tab, and
        // only the Community tab shows relay results, so a query typed here
        // must not go out as a `#t` filter.
        final relaySearches = <String>[];
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            relaySearches: relaySearches,
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.videoEditorAudioCategoryMySounds));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, 'hooves');
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();

        expect(relaySearches, isEmpty);

        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();

        expect(relaySearches, equals(['hooves']));
      });

      testWidgets('titles a saved row with its label, not the published name', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            savedSoundRecords: [
              SavedSound(
                audio: _createTestAudioEvent(
                  id: 'saved-1',
                  title: 'Original sound',
                ),
                personalLabel: 'Horses hooves',
                personalHashtags: const [],
                catalogTags: const [],
                waveformSamples: const [],
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.videoEditorAudioCategoryMySounds));
        await tester.pumpAndSettle();

        expect(find.text('Horses hooves'), findsOneWidget);
        expect(find.text('Original sound'), findsNothing);
      });

      testWidgets('does not select a sound that forbids reuse', (tester) async {
        final forbiddenSound = _createTestAudioEvent(
          id: 'forbidden-sound',
          title: 'Credit only',
        );
        final explicitForbidden = forbiddenSound.copyWith(
          allowsReuse: false,
          hasExplicitReuseConsent: true,
        );

        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data([explicitForbidden]),
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Credit only'));
        await tester.pumpAndSettle();

        expect(find.byType(AudioEditorSelectionOverlay), findsNothing);
      });

      testWidgets('unpicks the picked sound when it is tapped again', (
        tester,
      ) async {
        final audioService = _stubbedAudioService();
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            audioService: audioService,
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();
        final row = find.ancestor(
          of: find.text('Beta Song'),
          matching: find.byType(AudioListTile),
        );
        await tester.tap(row);
        await tester.pumpAndSettle();
        expect(tester.widget<AudioListTile>(row).isSelected, isTrue);
        clearInteractions(audioService);

        await tester.tap(row);
        await tester.pumpAndSettle();

        expect(tester.widget<AudioListTile>(row).isSelected, isFalse);
        expect(find.byType(AudioEditorSelectionOverlay), findsNothing);
        verify(audioService.pause).called(1);
        verifyNever(audioService.play);
      });

      group('selection card', () {
        final card = find.byType(AudioEditorSelectionOverlay);

        double opacityOf(WidgetTester tester) => tester
            .widget<FadeTransition>(
              find
                  .ancestor(of: card, matching: find.byType(FadeTransition))
                  .first,
            )
            .opacity
            .value;

        Future<Finder> pumpNewTab(WidgetTester tester) async {
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: AsyncValue.data(testSounds),
              audioService: _stubbedAudioService(),
            ),
          );
          await tester.pumpAndSettle();
          final l10n = lookupAppLocalizations(const Locale('en'));
          await tester.tap(find.text(l10n.exploreTabNew));
          await tester.pumpAndSettle();
          return find.ancestor(
            of: find.text('Beta Song'),
            matching: find.byType(AudioListTile),
          );
        }

        testWidgets('fades up from below the bottom edge on a pick, its safe '
            'area included, and back down on an unpick', (tester) async {
          tester.view.padding = FakeViewPadding(
            bottom: 34 * tester.view.devicePixelRatio,
          );
          addTearDown(tester.view.resetPadding);
          final row = await pumpNewTab(tester);
          final bottomEdge = tester
              .getBottomLeft(find.byType(AudioSelectionBottomSheet))
              .dy;

          await tester.tap(row);
          await tester.pump();
          expect(tester.getTopLeft(card).dy, bottomEdge);
          expect(opacityOf(tester), 0);
          await tester.pumpAndSettle();
          final restingTop = tester.getTopLeft(card).dy;
          expect(restingTop, lessThan(bottomEdge));
          expect(opacityOf(tester), 1);

          await tester.tap(row);
          await tester.pump();
          // A third of the way out it is still on its way, and clearly seen.
          await tester.pump(const Duration(milliseconds: 70));
          expect(
            tester.getTopLeft(card).dy,
            inExclusiveRange(restingTop, bottomEdge),
          );
          expect(opacityOf(tester), inExclusiveRange(0.5, 1));
          await tester.pumpAndSettle();
          expect(card, findsNothing);
        });

        testWidgets('leaves the last row room to scroll clear of it at a '
            'large text size', (tester) async {
          tester.view
            ..physicalSize = const Size(375, 667)
            ..devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = 3.12;
          addTearDown(() {
            tester.view.reset();
            tester.platformDispatcher.clearAllTestValues();
          });
          await tester.pumpWidget(
            buildWidget(
              forYouSounds: testSounds,
              audioService: _stubbedAudioService(),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byType(AudioListTile).first);
          await tester.pumpAndSettle();

          final list = tester.state<ScrollableState>(
            find
                .descendant(
                  of: find.byType(CustomScrollView),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          list.position.jumpTo(list.position.maxScrollExtent);
          await tester.pumpAndSettle();

          expect(card, findsOneWidget);
          expect(
            tester.getRect(find.byType(AudioListTile).last).bottom,
            lessThanOrEqualTo(tester.getRect(card).top),
          );
        });

        testWidgets('appears in place at once when motion is reduced', (
          tester,
        ) async {
          tester.platformDispatcher.accessibilityFeaturesTestValue =
              const FakeAccessibilityFeatures(disableAnimations: true);
          addTearDown(
            tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
          );
          final row = await pumpNewTab(tester);

          await tester.tap(row);
          await tester.pump();

          expect(opacityOf(tester), 1);
        });
      });

      testWidgets('marks a tapped sound while its reuse check runs, and '
          'unmarks it without playing it when the check refuses', (
        tester,
      ) async {
        final consent = Completer<bool>();
        final audioService = _stubbedAudioService();
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            pendingConsent: consent,
            audioService: audioService,
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Beta Song'));
        await tester.pump();

        AudioListTile tile(String title) => tester.widget<AudioListTile>(
          find.ancestor(
            of: find.text(title),
            matching: find.byType(AudioListTile),
          ),
        );
        expect(tile('Beta Song').isSelected, isTrue);
        expect(
          tester
              .widget<AudioEditorSelectionOverlay>(
                find.byType(AudioEditorSelectionOverlay),
              )
              .isLoading,
          isTrue,
        );

        consent.complete(false);
        await tester.pumpAndSettle();

        expect(tile('Beta Song').isSelected, isFalse);
        expect(find.byType(AudioEditorSelectionOverlay), findsNothing);
        verifyNever(audioService.play);
      });

      testWidgets('loads the sound while its reuse check runs', (tester) async {
        final consent = Completer<bool>();
        final audioService = _stubbedAudioService();
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            pendingConsent: consent,
            audioService: audioService,
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Beta Song'));
        await tester.pump();

        verify(
          () => audioService.loadAudio(
            'https://example.com/audio/sound-2.mp3',
            streamUnlessCached: true,
          ),
        ).called(1);
        verifyNever(audioService.play);

        consent.complete(true);
        await tester.pumpAndSettle();

        verify(audioService.play).called(1);
        verifyNever(
          () => audioService.loadAudio(any(), streamUnlessCached: true),
        );
      });

      testWidgets('keeps the later pick when an earlier check answers last', (
        tester,
      ) async {
        final consent = Completer<bool>();
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            pendingConsent: consent,
            audioService: _stubbedAudioService(),
            bundledSounds: [
              VineSound(
                id: 'wednesday',
                title: 'Wednesday My Dudes',
                assetPath: 'assets/sounds/wednesday.mp3',
                duration: const Duration(milliseconds: 6269),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Beta Song'));
        await tester.pump();
        // The overlay spins while the check is open, so nothing settles.
        await tester.tap(find.text(l10n.exploreTabForYou));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.tap(find.text('Wednesday My Dudes'));
        await tester.pumpAndSettle();

        consent.complete(true);
        await tester.pumpAndSettle();

        final overlay = tester.widget<AudioEditorSelectionOverlay>(
          find.byType(AudioEditorSelectionOverlay),
        );
        expect(overlay.audio.title, 'Wednesday My Dudes');
      });

      group('picking again while a sound loads', () {
        final wednesday = VineSound(
          id: 'wednesday',
          title: 'Wednesday My Dudes',
          assetPath: 'assets/sounds/wednesday.mp3',
          duration: const Duration(milliseconds: 6269),
        );
        const wednesdayUrl = 'asset://assets/sounds/wednesday.mp3';
        const betaUrl = 'https://example.com/audio/sound-2.mp3';

        AudioEditorSelectionOverlay overlay(WidgetTester tester) =>
            tester.widget<AudioEditorSelectionOverlay>(
              find.byType(AudioEditorSelectionOverlay),
            );

        testWidgets('loads a sound played before anew, without the spinner '
            'of the one picked meanwhile', (tester) async {
          final consent = Completer<bool>();
          final audioService = _stubbedAudioService();
          // Beta Song's file is still on its way when Wednesday is picked back.
          when(
            () => audioService.loadAudio(betaUrl, streamUnlessCached: true),
          ).thenAnswer((_) => Completer<Duration?>().future);
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: AsyncValue.data(testSounds),
              pendingConsent: consent,
              audioService: audioService,
              bundledSounds: [wednesday],
            ),
          );
          await tester.pumpAndSettle();
          final l10n = lookupAppLocalizations(const Locale('en'));
          await tester.tap(find.text('Wednesday My Dudes'));
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.exploreTabNew));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Beta Song'));
          await tester.pump();
          await tester.tap(find.text(l10n.exploreTabForYou));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));

          await tester.tap(find.text('Wednesday My Dudes'));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));

          expect(overlay(tester).audio.title, 'Wednesday My Dudes');
          expect(overlay(tester).isLoading, isFalse);
          verify(
            () =>
                audioService.loadAudio(wednesdayUrl, streamUnlessCached: true),
          ).called(2);
          consent.complete(true);
          await tester.pumpAndSettle();
        });

        testWidgets('holds Done for the later pick when the earlier one '
            'finishes loading', (tester) async {
          final consent = Completer<bool>();
          final wednesdayLoad = Completer<Duration?>();
          final audioService = _stubbedAudioService();
          when(
            () =>
                audioService.loadAudio(wednesdayUrl, streamUnlessCached: true),
          ).thenAnswer((_) => wednesdayLoad.future);
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: AsyncValue.data(testSounds),
              pendingConsent: consent,
              audioService: audioService,
              bundledSounds: [wednesday],
            ),
          );
          await tester.pumpAndSettle();
          final l10n = lookupAppLocalizations(const Locale('en'));
          await tester.tap(find.text('Wednesday My Dudes'));
          await tester.pump();
          await tester.tap(find.text(l10n.exploreTabNew));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          await tester.tap(find.text('Beta Song'));
          await tester.pump();

          wednesdayLoad.complete(const Duration(seconds: 6));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));

          // Beta Song's reuse check is still open.
          expect(overlay(tester).audio.title, 'Beta Song');
          expect(overlay(tester).isLoading, isTrue);
          consent.complete(true);
          await tester.pumpAndSettle();
          expect(overlay(tester).isLoading, isFalse);
        });
      });

      testWidgets('selects a legacy-policy verified archive original sound', (
        tester,
      ) async {
        final classicVideo = VideoEvent(
          id: 'a' * 64,
          pubkey: 'b' * 64,
          createdAt: 1704067200,
          content: '',
          timestamp: DateTime.fromMillisecondsSinceEpoch(1704067200 * 1000),
          videoUrl: 'https://example.com/classic.mp4',
          isVerifiedArchive: true,
          archiveAudioReuseEnabled: true,
        );
        final classicSound = AudioEvent.fromVideoOriginalSound(
          classicVideo,
          creatorName: 'Classic Creator',
        );

        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data([classicSound]),
            consentSound: classicSound,
            consentResult: true,
            audioService: _stubbedAudioService(),
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Original sound - Classic Creator'));
        await tester.pumpAndSettle();

        expect(find.byType(AudioEditorSelectionOverlay), findsOneWidget);
      });

      testWidgets('collapses repeated reuse-blocked toasts into one', (
        tester,
      ) async {
        // Regression (#6769): each blocked tap used to enqueue its own
        // snackbar, so a burst of taps left ~20s of backlog that trailed the
        // user out of the sheet and misattributed itself to whatever sound
        // they picked next.
        final explicitForbidden = _createTestAudioEvent(
          id: 'forbidden-sound',
          title: 'Credit only',
        ).copyWith(allowsReuse: false, hasExplicitReuseConsent: true);

        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data([explicitForbidden]),
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();

        for (var i = 0; i < 3; i++) {
          await tester.tap(find.text('Credit only'));
          await tester.pump();
        }
        await tester.pumpAndSettle();
        expect(find.text(l10n.soundReuseUnavailable), findsOneWidget);

        // One toast's lifetime clears the whole burst rather than the first
        // of three.
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        expect(find.text(l10n.soundReuseUnavailable), findsNothing);
      });

      testWidgets("selects the creator's own legacy sound", (tester) async {
        const ownerPubkey = 'owner-pubkey-hex';
        final audioService = _MockAudioPlaybackService();
        final ownLegacySound = _createTestAudioEvent(
          id: 'own-legacy-sound',
          title: 'Own Legacy Sound',
          pubkey: ownerPubkey,
        ).copyWith(allowsReuse: false, hasExplicitReuseConsent: false);

        when(() => audioService.isPlaying).thenReturn(false);
        when(
          () => audioService.playingStream,
        ).thenAnswer((_) => const Stream<bool>.empty());
        when(
          () => audioService.durationStream,
        ).thenAnswer((_) => const Stream<Duration?>.empty());
        when(
          () => audioService.positionStream,
        ).thenAnswer((_) => const Stream<Duration>.empty());
        when(() => audioService.duration).thenReturn(null);
        when(() => audioService.position).thenReturn(Duration.zero);
        when(
          () => audioService.seek(Duration.zero),
        ).thenAnswer((_) => Future<void>.value());
        when(audioService.stop).thenAnswer((_) => Future<void>.value());
        when(
          () => audioService.loadAudio(
            ownLegacySound.url!,
            streamUnlessCached: true,
          ),
        ).thenAnswer((_) => Future.value(const Duration(seconds: 5)));
        when(audioService.play).thenAnswer((_) => Future<void>.value());
        when(audioService.pause).thenAnswer((_) => Future<void>.value());
        when(audioService.dispose).thenAnswer((_) => Future<void>.value());

        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data([ownLegacySound]),
            audioService: audioService,
            viewerPubkey: ownerPubkey,
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Own Legacy Sound'));
        await tester.pumpAndSettle();

        expect(find.byType(AudioEditorSelectionOverlay), findsOneWidget);
      });

      testWidgets('renders search empty state when no tab matches', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            savedSounds: [
              _createTestAudioEvent(id: 'saved-sound', title: 'Saved Sound'),
            ],
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.enterText(find.byType(TextField).first, 'not a match');
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorAudioCategoryMySounds));
        await tester.pumpAndSettle();

        expect(find.text(l10n.soundsNoSoundsFound), findsOneWidget);
        expect(find.text(l10n.soundsNoSoundsFoundDescription), findsOneWidget);
      });
    });

    group('Songs', () {
      final l10n = lookupAppLocalizations(const Locale('en'));
      final topSongs = [
        _createTestSong(id: 'top-1', title: 'Night Drive'),
        _createTestSong(
          id: 'top-2',
          title: 'Slow Morning',
          artist: 'Second Artist',
        ),
      ];

      late _MockSongCatalogRepository songCatalog;

      setUp(() {
        songCatalog = _MockSongCatalogRepository();
      });

      void stubTopSongs() => when(
        songCatalog.fetchTrendingSongs,
      ).thenAnswer((_) async => topSongs);

      Future<void> openSongs(WidgetTester tester) async {
        await tester.tap(find.text(l10n.videoEditorAudioCategorySongs));
        await tester.pumpAndSettle();
      }

      /// Types [query] and waits out the pause the picker searches after.
      Future<void> search(WidgetTester tester, String query) async {
        await tester.enterText(find.byType(TextField).first, query);
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
      }

      testWidgets('has no tab without the song catalog', (tester) async {
        await tester.pumpWidget(
          buildWidget(trendingSoundsAsync: AsyncValue.data(testSounds)),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoEditorAudioCategoryMySounds), findsWidgets);
        expect(find.text(l10n.videoEditorAudioCategorySongs), findsNothing);
      });

      testWidgets('sits before My Sounds when the song catalog is there', (
        tester,
      ) async {
        stubTopSongs();
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            songCatalog: songCatalog,
          ),
        );
        await tester.pumpAndSettle();

        final songs = tester.getTopLeft(
          find.text(l10n.videoEditorAudioCategorySongs),
        );
        expect(
          songs.dx,
          greaterThan(tester.getTopLeft(find.text(l10n.exploreTabNew)).dx),
        );
        expect(
          songs.dx,
          lessThan(
            tester
                .getTopLeft(find.text(l10n.videoEditorAudioCategoryMySounds))
                .dx,
          ),
        );
      });

      testWidgets('lists the most played songs once its tab opens', (
        tester,
      ) async {
        stubTopSongs();
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            songCatalog: songCatalog,
          ),
        );
        await tester.pumpAndSettle();

        // Not asked for until someone looks.
        verifyNever(songCatalog.fetchTrendingSongs);
        expect(find.text('Night Drive'), findsNothing);

        await openSongs(tester);

        expect(find.text('Night Drive'), findsOneWidget);
        expect(find.text('Slow Morning'), findsOneWidget);
        expect(find.textContaining('Second Artist'), findsOneWidget);
        verify(songCatalog.fetchTrendingSongs).called(1);
      });

      testWidgets("leads a song with the catalog's artwork", (tester) async {
        stubTopSongs();
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            songCatalog: songCatalog,
          ),
        );
        await tester.pumpAndSettle();
        await openSongs(tester);

        expect(
          tester
              .widgetList<VineCachedImage>(find.byType(VineCachedImage))
              .map((image) => image.imageUrl),
          equals([
            'https://example.com/artwork/top-1.jpg',
            'https://example.com/artwork/top-2.jpg',
          ]),
        );
      });

      testWidgets('keeps the songs it loaded when its tab is opened again', (
        tester,
      ) async {
        stubTopSongs();
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            songCatalog: songCatalog,
          ),
        );
        await tester.pumpAndSettle();
        await openSongs(tester);

        await tester.tap(find.text(l10n.exploreTabForYou));
        await tester.pumpAndSettle();
        expect(find.text('Night Drive'), findsNothing);
        await openSongs(tester);

        expect(find.text('Night Drive'), findsOneWidget);
        verify(songCatalog.fetchTrendingSongs).called(1);
      });

      testWidgets('searches the catalog for what is typed', (tester) async {
        stubTopSongs();
        when(() => songCatalog.searchSongs('paper')).thenAnswer(
          (_) async => [_createTestSong(id: 'match', title: 'Paper Planes')],
        );
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            songCatalog: songCatalog,
          ),
        );
        await tester.pumpAndSettle();
        await openSongs(tester);

        await search(tester, 'Paper');

        expect(find.text('Paper Planes'), findsOneWidget);
        expect(find.text('Night Drive'), findsNothing);
        verify(() => songCatalog.searchSongs('paper')).called(1);
      });

      testWidgets('brings the most played songs back when the search is '
          'cleared', (tester) async {
        stubTopSongs();
        when(() => songCatalog.searchSongs('paper')).thenAnswer(
          (_) async => [_createTestSong(id: 'match', title: 'Paper Planes')],
        );
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            songCatalog: songCatalog,
          ),
        );
        await tester.pumpAndSettle();
        await openSongs(tester);
        await search(tester, 'paper');
        expect(find.text('Night Drive'), findsNothing);

        await search(tester, '');

        expect(find.text('Night Drive'), findsOneWidget);
        expect(find.text('Paper Planes'), findsNothing);
      });

      testWidgets('says so when a search matches no song', (tester) async {
        stubTopSongs();
        when(
          () => songCatalog.searchSongs('zzzz'),
        ).thenAnswer((_) async => const []);
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            songCatalog: songCatalog,
          ),
        );
        await tester.pumpAndSettle();
        await openSongs(tester);

        await search(tester, 'zzzz');

        expect(find.text(l10n.soundsNoSoundsFound), findsOneWidget);
        expect(find.text('Night Drive'), findsNothing);
      });

      testWidgets('keeps what is searched on Songs from the sound search', (
        tester,
      ) async {
        stubTopSongs();
        when(
          () => songCatalog.searchSongs('paper'),
        ).thenAnswer((_) async => const []);
        final soundSearches = <String>[];
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            songCatalog: songCatalog,
            relaySearches: soundSearches,
          ),
        );
        await tester.pumpAndSettle();
        await openSongs(tester);

        await search(tester, 'paper');

        verify(() => songCatalog.searchSongs('paper')).called(1);
        expect(soundSearches, isEmpty);

        // The same words do go out once a list of sounds is open.
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();

        expect(soundSearches, equals(['paper']));
      });

      testWidgets('keeps a search made on another tab from the catalog while '
          'its list only peeks in', (tester) async {
        stubTopSongs();
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            songCatalog: songCatalog,
            savedSounds: [
              _createTestAudioEvent(id: 'saved', title: 'My private label'),
            ],
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorAudioCategoryMySounds));
        await tester.pumpAndSettle();
        await search(tester, 'private');
        expect(find.text('My private label'), findsOneWidget);

        // Dragging My Sounds aside builds the Songs list beside it.
        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(TabBarView)),
        );
        await gesture.moveBy(const Offset(40, 0));
        await gesture.moveBy(const Offset(120, 0));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        verify(songCatalog.fetchTrendingSongs).called(1);
        verifyNever(() => songCatalog.searchSongs(any()));

        await gesture.moveBy(const Offset(-160, 0));
        await gesture.up();
        await tester.pumpAndSettle();
      });

      testWidgets('offers a retry when the catalog cannot be reached', (
        tester,
      ) async {
        var attempts = 0;
        when(songCatalog.fetchTrendingSongs).thenAnswer((_) async {
          if (attempts++ == 0) {
            throw const AppleMusicApiException('Apple Music request failed');
          }
          return topSongs;
        });
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            songCatalog: songCatalog,
          ),
        );
        await tester.pumpAndSettle();
        await openSongs(tester);

        expect(
          find.text(l10n.videoEditorAudioFailedToLoadTitle),
          findsOneWidget,
        );
        expect(find.text('Night Drive'), findsNothing);

        await tester.tap(find.text(l10n.commonRetry));
        await tester.pumpAndSettle();

        expect(find.text('Night Drive'), findsOneWidget);
      });

      testWidgets('lists no song once the picker is narrowed to effects', (
        tester,
      ) async {
        stubTopSongs();
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            songCatalog: songCatalog,
          ),
        );
        await tester.pumpAndSettle();
        await openSongs(tester);
        expect(find.text('Night Drive'), findsOneWidget);

        await tester.tap(find.byKey(const Key('audio_kind_filter')));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorAudioFilterEffects).last);
        await tester.pumpAndSettle();

        expect(find.text('Night Drive'), findsNothing);
        expect(find.text(l10n.soundsNoSoundsFound), findsOneWidget);
      });

      testWidgets('picks a song and plays its preview without a reuse check', (
        tester,
      ) async {
        stubTopSongs();
        final audioService = _stubbedAudioService();
        // A reuse check would refuse it: its terms forbid derivatives.
        final refusedCheck = Completer<bool>();
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            songCatalog: songCatalog,
            audioService: audioService,
            pendingConsent: refusedCheck,
          ),
        );
        await tester.pumpAndSettle();
        await openSongs(tester);

        await tester.tap(find.text('Night Drive'));
        await tester.pumpAndSettle();

        expect(find.byType(AudioEditorSelectionOverlay), findsOneWidget);
        verify(
          () => audioService.loadAudio(
            'https://example.com/previews/top-1.m4a',
            streamUnlessCached: true,
          ),
        ).called(1);
        verify(audioService.play).called(1);
      });
    });

    group('Loading state', () {
      final l10n = lookupAppLocalizations(const Locale('en'));

      testWidgets('opens on placeholder rows until For you has loaded', (
        tester,
      ) async {
        final forYou = Completer<PagedSounds>();
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            pendingForYou: forYou,
          ),
        );
        // The placeholders shimmer, so nothing settles.
        await tester.pump();

        expect(find.bySubtype<Skeletonizer>(), findsOneWidget);
        expect(find.byType(BrandedLoadingIndicator), findsNothing);

        forYou.complete(
          PagedSounds(
            pages: [
              [_createTestAudioEvent(id: 'followed', title: 'Followed beat')],
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.bySubtype<Skeletonizer>(), findsNothing);
        expect(find.text('Followed beat'), findsOneWidget);
      });

      testWidgets('shows placeholder rows while New loads', (tester) async {
        await tester.pumpWidget(
          buildWidget(trendingSoundsAsync: const AsyncValue.loading()),
        );
        await tester.pumpAndSettle();
        expect(find.bySubtype<Skeletonizer>(), findsNothing);

        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.bySubtype<Skeletonizer>(), findsOneWidget);
        expect(find.byType(BrandedLoadingIndicator), findsNothing);
      });

      testWidgets('shows placeholder rows until the songs have loaded', (
        tester,
      ) async {
        final songs = Completer<List<AudioEvent>>();
        final songCatalog = _MockSongCatalogRepository();
        when(
          songCatalog.fetchTrendingSongs,
        ).thenAnswer((_) => songs.future);
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            songCatalog: songCatalog,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text(l10n.videoEditorAudioCategorySongs));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.bySubtype<Skeletonizer>(), findsOneWidget);
        expect(find.byType(BrandedLoadingIndicator), findsNothing);

        songs.complete([_createTestSong(id: 'top-1', title: 'Night Drive')]);
        await tester.pumpAndSettle();

        expect(find.bySubtype<Skeletonizer>(), findsNothing);
        expect(find.text('Night Drive'), findsOneWidget);
      });

      testWidgets(
        'shows selected-audio loading before the old preview pauses',
        (
          tester,
        ) async {
          final audioService = _MockAudioPlaybackService();
          final pauseCompleter = Completer<void>();
          final sound = _createTestAudioEvent(title: 'Slow Load');
          Future<void> completeImmediately(Invocation _) =>
              Future<void>.value();
          Future<Duration> loadDuration(Invocation _) =>
              Future.value(const Duration(seconds: 5));
          Future<void> waitForPause(Invocation _) => pauseCompleter.future;

          when(() => audioService.isPlaying).thenReturn(false);
          when(
            () => audioService.playingStream,
          ).thenAnswer((_) => const Stream<bool>.empty());
          when(
            () => audioService.durationStream,
          ).thenAnswer((_) => const Stream<Duration?>.empty());
          when(
            () => audioService.positionStream,
          ).thenAnswer((_) => const Stream<Duration>.empty());
          when(() => audioService.duration).thenReturn(null);
          when(() => audioService.position).thenReturn(Duration.zero);
          when(
            () => audioService.seek(Duration.zero),
          ).thenAnswer(completeImmediately);
          when(audioService.stop).thenAnswer(completeImmediately);
          when(
            () => audioService.loadAudio(sound.url!, streamUnlessCached: true),
          ).thenAnswer(loadDuration);
          when(audioService.play).thenAnswer(completeImmediately);
          when(audioService.pause).thenAnswer(waitForPause);
          when(audioService.dispose).thenAnswer(completeImmediately);

          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: AsyncValue.data([sound]),
              audioService: audioService,
            ),
          );
          await tester.pumpAndSettle();

          final l10n = lookupAppLocalizations(const Locale('en'));
          await tester.tap(find.text(l10n.exploreTabNew));
          await tester.pumpAndSettle();

          await tester.tap(find.text('Slow Load'));
          await tester.pump();

          expect(
            tester
                .widget<AudioEditorSelectionOverlay>(
                  find.byType(AudioEditorSelectionOverlay),
                )
                .isLoading,
            isTrue,
          );
          verifyNever(
            () => audioService.loadAudio(sound.url!, streamUnlessCached: true),
          );

          pauseCompleter.complete();
          await tester.pumpAndSettle();

          verify(
            () => audioService.loadAudio(sound.url!, streamUnlessCached: true),
          ).called(1);
        },
      );
    });

    group('Lifecycle', () {
      testWidgets('does not setState after the sheet is disposed mid-preview', (
        tester,
      ) async {
        final audioService = _MockAudioPlaybackService();
        final playCompleter = Completer<void>();
        final sound = _createTestAudioEvent(title: 'Pending Preview');
        Future<void> immediate(Invocation _) => Future<void>.value();
        Future<Duration> loadDuration(Invocation _) =>
            Future.value(const Duration(seconds: 5));
        Future<void> blockOnPlay(Invocation _) => playCompleter.future;

        when(() => audioService.isPlaying).thenReturn(false);
        when(
          () => audioService.playingStream,
        ).thenAnswer((_) => const Stream<bool>.empty());
        when(
          () => audioService.durationStream,
        ).thenAnswer((_) => const Stream<Duration?>.empty());
        when(
          () => audioService.positionStream,
        ).thenAnswer((_) => const Stream<Duration>.empty());
        when(() => audioService.duration).thenReturn(null);
        when(() => audioService.position).thenReturn(Duration.zero);
        when(() => audioService.seek(Duration.zero)).thenAnswer(immediate);
        when(audioService.stop).thenAnswer(immediate);
        when(() => audioService.loadAudio(sound.url!, streamUnlessCached: true))
            .thenAnswer(loadDuration);
        // Blocks for the whole "playback" so the preview future is still
        // pending when the sheet is torn down.
        when(audioService.play).thenAnswer(blockOnPlay);
        when(audioService.pause).thenAnswer(immediate);
        when(audioService.dispose).thenAnswer(immediate);

        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data([sound]),
            audioService: audioService,
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();

        // Start the preview; the handler now sits awaiting play().
        await tester.tap(find.text('Pending Preview'));
        await tester.pumpAndSettle();

        // Tear the sheet down while play() is still pending.
        await tester.pumpWidget(const SizedBox.shrink());

        // Resolve the preview after disposal: the finally path awaits
        // pause() then a mounted-guarded setState that must be skipped.
        playCompleter.complete();
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      });
    });

    group('Empty state', () {
      testWidgets('renders empty state when no bundled sounds available', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(trendingSoundsAsync: const AsyncValue.data([])),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(
          find.text(l10n.videoEditorAudioNoSoundsAvailableTitle),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.music_off), findsOneWidget);
      });

      testWidgets('centres a wrapped title clear of the screen edges', (
        tester,
      ) async {
        tester.view
          ..physicalSize = const Size(360, 640)
          ..devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(() {
          tester.view.reset();
          tester.platformDispatcher.clearAllTestValues();
        });
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: const AsyncValue.data([]),
            locale: const Locale('de'),
          ),
        );
        await tester.pumpAndSettle();

        final title = find.text(
          lookupAppLocalizations(
            const Locale('de'),
          ).videoEditorAudioNoSoundsAvailableTitle,
        );
        final paragraph = tester.renderObject<RenderParagraph>(title);
        final lines = paragraph.getBoxesForSelection(
          TextSelection(
            baseOffset: 0,
            extentOffset: paragraph.text.toPlainText().length,
          ),
        );
        expect(lines.length, greaterThan(1));
        final lastLine = lines.last;
        expect(
          (lastLine.left + lastLine.right) / 2,
          moreOrLessEquals(paragraph.size.width / 2, epsilon: 1),
        );
        expect(tester.getRect(title).left, greaterThanOrEqualTo(24));
      });

      testWidgets('renders bundled Wednesday clip on For you', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            bundledSounds: [
              VineSound(
                id: 'wednesday',
                title: 'Wednesday My Dudes',
                assetPath: 'assets/sounds/wednesday.mp3',
                duration: const Duration(milliseconds: 6269),
                tags: ['meme', 'classic', 'frog'],
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Wednesday My Dudes'), findsOneWidget);
      });

      testWidgets('renders saved sounds empty state on My Sounds tab', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(trendingSoundsAsync: AsyncValue.data(testSounds)),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.videoEditorAudioCategoryMySounds));
        await tester.pumpAndSettle();

        expect(find.text(l10n.soundsSavedEmptyTitle), findsOneWidget);
        expect(find.text(l10n.soundsSavedEmptyDescription), findsOneWidget);
      });
    });

    group('Error state', () {
      testWidgets('renders error state when community fails', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.error(
              Exception('network error'),
              StackTrace.current,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.videoEditorAudioFailedToLoadTitle),
          findsOneWidget,
        );
        expect(_divineIcon(DivineIconName.warningCircle), findsOneWidget);
      });

      testWidgets('renders retry button on error state', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.error(
              Exception('network error'),
              StackTrace.current,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();

        expect(find.text(l10n.commonRetry), findsOneWidget);
        expect(find.byType(ElevatedButton), findsOneWidget);
      });
    });

    group('Initial state', () {
      testWidgets('keeps the viewer own saved sound after its video is gone', (
        tester,
      ) async {
        final reference = '34236:${'a' * 64}:deleted';
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: const AsyncValue.data([]),
            viewerPubkey: 'a' * 64,
            savedSounds: [
              _createTestAudioEvent(
                id: 'own-sound',
                pubkey: 'a' * 64,
                title: 'My own sound',
              ).copyWith(sourceVideoReference: reference),
            ],
            savedSources: {reference: null},
          ),
        );
        await tester.pumpAndSettle();
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.videoEditorAudioCategoryMySounds));
        await tester.pumpAndSettle();

        expect(find.text('My own sound'), findsOneWidget);
      });

      testWidgets('hides blocked standalone sounds in My Sounds', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: const AsyncValue.data([]),
            blockedSoundAuthors: const {'blocked'},
            savedSounds: [
              _createTestAudioEvent(
                id: 'blocked-sound',
                pubkey: 'blocked',
                title: 'Blocked sound',
              ),
              _createTestAudioEvent(id: 'kept-sound', title: 'Kept sound'),
            ],
          ),
        );
        await tester.pumpAndSettle();
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.videoEditorAudioCategoryMySounds));
        await tester.pumpAndSettle();

        expect(find.text('Kept sound'), findsOneWidget);
        expect(find.text('Blocked sound'), findsNothing);
      });

      testWidgets('drops a newly blocked search result without a new search', (
        tester,
      ) async {
        final blocked = <String>{};
        final searches = <String>[];
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: const AsyncValue.data([]),
            blockedSoundAuthors: blocked,
            relaySearches: searches,
            searchResults: {
              'drum': [
                _createTestAudioEvent(
                  id: 'remote-sound',
                  pubkey: 'blocked-later',
                  title: 'Remote drum',
                ),
              ],
            },
          ),
        );
        await tester.pumpAndSettle();
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.exploreTabNew));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'drum');
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(find.text('Remote drum'), findsOneWidget);
        expect(searches, ['drum']);

        blocked.add('blocked-later');
        final container = ProviderScope.containerOf(
          tester.element(find.byType(AudioSelectionBottomSheet)),
        );
        container.read(blocklistVersionProvider.notifier).increment();
        await tester.pumpAndSettle();

        expect(find.text('Remote drum'), findsNothing);
        expect(searches, ['drum']);
      });

      testWidgets('renders no $AudioListTile while no sounds are loaded', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(trendingSoundsAsync: const AsyncValue.data([])),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AudioListTile), findsNothing);
      });

      testWidgets('says a saved sound whose file is gone cannot be used', (
        tester,
      ) async {
        final audioService = _stubbedAudioService();
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            audioService: audioService,
            savedSounds: [
              _createTestAudioEvent(
                id: 'local_import_gone',
                title: 'Gone Sound',
                url: '/imports/gone.m4a',
              ),
              _createTestAudioEvent(
                id: 'local_import_here',
                title: 'Here Sound',
                url: '/imports/here.m4a',
              ),
            ],
            missingFileSoundIds: const {'local_import_gone'},
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.videoEditorAudioCategoryMySounds));
        await tester.pumpAndSettle();

        expect(
          find.text('Gone Sound'),
          findsOneWidget,
          reason:
              'Dropping the row would hide a sound the user knows they '
              'saved; the picker says why instead (#8023).',
        );
        expect(find.text(l10n.videoEditorAudioFileMissing), findsOneWidget);

        await tester.tap(find.text('Gone Sound'));
        await tester.pumpAndSettle();
        expect(
          find.byType(AudioEditorSelectionOverlay),
          findsNothing,
          reason:
              'Attaching it would put a source that plays nothing on the '
              'draft.',
        );

        // Positive control: the sibling with a file still selects, so the
        // assertion above is about the missing file and not about taps
        // never landing in this harness.
        await tester.tap(find.text('Here Sound'));
        await tester.pumpAndSettle();
        expect(find.byType(AudioEditorSelectionOverlay), findsOneWidget);
      });

      testWidgets('renders saved sounds on My Sounds tab', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            savedSounds: [
              _createTestAudioEvent(id: 'saved-sound', title: 'Saved Sound'),
            ],
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.videoEditorAudioCategoryMySounds));
        await tester.pumpAndSettle();

        expect(find.text('Saved Sound'), findsOneWidget);
      });

      testWidgets('leaves out a saved sound that can no longer be reused', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            trendingSoundsAsync: AsyncValue.data(testSounds),
            savedSounds: [
              _createTestAudioEvent(
                id: 'reusable',
                title: 'Reusable',
              ).copyWith(sourceVideoReference: '34236:${'a' * 64}:kept'),
              _createTestAudioEvent(
                id: 'refused',
                title: 'Refused',
              ).copyWith(sourceVideoReference: '34236:${'b' * 64}:refused'),
            ],
            savedSources: {
              '34236:${'a' * 64}:kept': const SoundCover(),
              '34236:${'b' * 64}:refused': null,
            },
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.videoEditorAudioCategoryMySounds));
        await tester.pumpAndSettle();

        expect(find.text('Reusable'), findsOneWidget);
        expect(find.text('Refused'), findsNothing);
      });
    });

    group('telemetry', () {
      late RecordingAnalyticsEventSink sink;
      late RecordingPerformanceMonitor monitor;
      late SoundPickerTelemetry telemetry;
      final l10n = lookupAppLocalizations(const Locale('en'));

      setUp(() {
        sink = RecordingAnalyticsEventSink();
        monitor = RecordingPerformanceMonitor();
        telemetry = SoundPickerTelemetry(
          surfaceTracker: SurfacePerformanceTracker(
            history: PageLoadHistory(),
            sink: sink,
          ),
          analytics: sink,
          performanceMonitor: monitor,
        );
      });

      List<Map<String, Object>> surfaceLoads() =>
          sink.parametersOf('surface_load');
      List<Map<String, Object>> picks() => sink.parametersOf('sound_selected');

      Matcher tabLoad(String tab, String result) => allOf(
        containsPair(AnalyticsParam.tab, tab),
        containsPair(AnalyticsParam.result, result),
      );

      group('tab loads', () {
        testWidgets('reports For you showing its list when the picker opens', (
          tester,
        ) async {
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: AsyncValue.data(testSounds),
              forYouSounds: testSounds,
              telemetry: telemetry,
            ),
          );
          await tester.pumpAndSettle();

          expect(surfaceLoads(), [tabLoad('for_you', 'success')]);
          expect(
            surfaceLoads().single,
            containsPair(AnalyticsParam.entryPoint, 'sheet_open'),
          );
          expect(
            surfaceLoads().single,
            containsPair(AnalyticsParam.itemCount, testSounds.length),
          );
        });

        testWidgets('reports a tab switched to while it loads, once', (
          tester,
        ) async {
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: AsyncValue.data(testSounds),
              popularSounds: (sounds: testSounds, usageCounts: const {}),
              // Holds the lists behind the open one, so Popular loads when
              // it opens.
              forYouCovers: Completer(),
              telemetry: telemetry,
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.text(l10n.exploreTabPopular));
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.exploreTabForYou));
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.exploreTabPopular));
          await tester.pumpAndSettle();

          expect(surfaceLoads(), [
            tabLoad('for_you', SurfaceLoadResult.empty),
            tabLoad('popular', SurfaceLoadResult.success),
          ]);
          final popular = surfaceLoads().last;
          expect(
            popular,
            containsPair(AnalyticsParam.entryPoint, 'tab_switch'),
          );
          expect(popular, containsPair(AnalyticsParam.initialCount, 0));
        });

        testWidgets('reports a tab loaded behind the open one as loaded when '
            'it opens', (tester) async {
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: AsyncValue.data(testSounds),
              popularSounds: (sounds: testSounds, usageCounts: const {}),
              telemetry: telemetry,
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.text(l10n.exploreTabPopular));
          await tester.pumpAndSettle();

          expect(
            surfaceLoads().last,
            containsPair(AnalyticsParam.initialCount, testSounds.length),
          );
        });

        testWidgets('reports a tab left before its list showed as dismissed', (
          tester,
        ) async {
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: const AsyncLoading(),
              telemetry: telemetry,
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.text(l10n.exploreTabNew));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          await tester.tap(find.text(l10n.exploreTabPopular));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));

          expect(
            surfaceLoads(),
            contains(tabLoad('newest', SurfaceLoadResult.dismissed)),
          );
        });

        testWidgets('reports a tab left for Songs, which is not timed, as '
            'dismissed', (tester) async {
          final songCatalog = _MockSongCatalogRepository();
          when(
            songCatalog.fetchTrendingSongs,
          ).thenAnswer((_) async => const []);
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: const AsyncLoading(),
              songCatalog: songCatalog,
              telemetry: telemetry,
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.text(l10n.exploreTabNew));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          await tester.tap(find.text(l10n.videoEditorAudioCategorySongs));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));

          expect(
            surfaceLoads(),
            contains(tabLoad('newest', SurfaceLoadResult.dismissed)),
          );
          expect(
            surfaceLoads().map((load) => load[AnalyticsParam.tab]),
            isNot(contains('songs')),
          );
        });

        testWidgets('reports a list that failed to load', (tester) async {
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: AsyncError(
                Exception('relay down'),
                StackTrace.empty,
              ),
              telemetry: telemetry,
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.text(l10n.exploreTabNew));
          await tester.pumpAndSettle();

          expect(
            surfaceLoads().last,
            tabLoad('newest', SurfaceLoadResult.failure),
          );
        });

        testWidgets('reports the open tab dismissed when the picker closes '
            'before its list shows', (tester) async {
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: const AsyncLoading(),
              telemetry: telemetry,
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.exploreTabNew));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expect(surfaceLoads(), hasLength(1));

          await tester.pumpWidget(const SizedBox());
          await tester.pump();

          expect(
            surfaceLoads().last,
            tabLoad('newest', SurfaceLoadResult.dismissed),
          );
        });
      });

      group('search', () {
        testWidgets('times the search Newest sends for the debounced query', (
          tester,
        ) async {
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: AsyncValue.data(testSounds),
              searchResults: {
                'rain': [_createTestAudioEvent(id: 'rain', title: 'Rain')],
              },
              telemetry: telemetry,
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.exploreTabNew));
          await tester.pumpAndSettle();

          // Typed faster than the debounce, so only the last query is sent.
          await tester.enterText(find.byType(TextField).first, 'ra');
          await tester.pump(const Duration(milliseconds: 100));
          await tester.enterText(find.byType(TextField).first, 'Rain');
          await tester.pumpAndSettle(const Duration(milliseconds: 400));

          final trace = monitor.traces.single;
          expect(trace.name, SoundPickerTelemetry.searchTraceName);
          expect(trace.attributes, {
            'outcome': 'results',
            'source': 'relays',
            'result_bucket': '1_10',
          });
          expect(trace.metrics, {'result_count': 1});
          expect(trace.stops, 1);
        });

        testWidgets(
          'reports cached matches shown for a timed-out search as a fallback',
          (tester) async {
            await tester.pumpWidget(
              buildWidget(
                trendingSoundsAsync: AsyncValue.data(testSounds),
                searchResults: {
                  'rain': [
                    _createTestAudioEvent(
                      id: 'rain',
                      title: 'Rain on a tin roof',
                    ),
                  ],
                },
                searchRelays: SoundSearchRelays.timedOut,
                telemetry: telemetry,
              ),
            );
            await tester.pumpAndSettle();
            await tester.tap(find.text(l10n.exploreTabNew));
            await tester.pumpAndSettle();

            await tester.enterText(find.byType(TextField).first, 'rain');
            await tester.pumpAndSettle(const Duration(milliseconds: 400));

            // The picker still lists what it has; only the trace says so.
            expect(find.text('Rain on a tin roof'), findsOneWidget);
            expect(monitor.traces.single.attributes, {
              'outcome': 'fallback',
              'source': 'relays',
              'reason': 'timed_out',
              'result_bucket': '1_10',
            });
          },
        );

        testWidgets('does not time the local search of My sounds', (
          tester,
        ) async {
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: AsyncValue.data(testSounds),
              telemetry: telemetry,
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.videoEditorAudioCategoryMySounds));
          await tester.pumpAndSettle();

          await tester.enterText(find.byType(TextField).first, 'rain');
          await tester.pumpAndSettle(const Duration(milliseconds: 400));

          expect(monitor.traces, isEmpty);
        });

        testWidgets('reports a search left for another tab as abandoned', (
          tester,
        ) async {
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: AsyncValue.data(testSounds),
              pendingSearch: Completer(),
              telemetry: telemetry,
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.exploreTabNew));
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField).first, 'rain');
          await tester.pump(const Duration(seconds: 1));
          expect(monitor.traces.single.stops, 0);

          await tester.tap(find.text(l10n.videoEditorAudioCategoryMySounds));
          await tester.pumpAndSettle();

          expect(monitor.traces.single.attributes, {'outcome': 'abandoned'});
          expect(monitor.traces.single.stops, 1);
        });

        testWidgets('times the search again on a tab with another order, and '
            'only then', (tester) async {
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: AsyncValue.data(testSounds),
              searchSource: SoundSearchSource.funnelcake,
              pendingSearch: Completer(),
              telemetry: telemetry,
            ),
          );
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField).first, 'rain');
          await tester.pump(const Duration(seconds: 1));

          // For you and Popular send the same search, so only New's order and
          // the way back from it start a new one.
          for (final tab in [
            l10n.exploreTabPopular,
            l10n.exploreTabNew,
            l10n.exploreTabPopular,
          ]) {
            await tester.tap(find.text(tab));
            await tester.pump();
            await tester.pump(const Duration(seconds: 1));
          }

          expect(monitor.traces, hasLength(3));
          expect(monitor.traces[0].attributes, {'outcome': 'abandoned'});
          expect(monitor.traces[1].attributes, {'outcome': 'abandoned'});
          expect(monitor.traces[2].stops, 0);
        });
      });

      group('picks', () {
        testWidgets('reports a sound the reuse check refuses', (tester) async {
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: AsyncValue.data(testSounds),
              consentSound: testSounds[1],
              consentResult: false,
              audioService: _stubbedAudioService(),
              telemetry: telemetry,
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.exploreTabNew));
          await tester.pumpAndSettle();

          await tester.tap(find.text('Beta Song'));
          await tester.pumpAndSettle();

          expect(picks(), [
            {'source': 'newest', 'outcome': 'reuse_blocked', 'searched': 0},
          ]);
        });

        testWidgets('reports a sound whose file fails to download, once', (
          tester,
        ) async {
          final audioService = _stubbedAudioService();
          const betaUrl = 'https://example.com/audio/sound-2.mp3';
          when(() => audioService.loadAudio(betaUrl, streamUnlessCached: true))
              .thenAnswer(
                (_) async => throw RemoteAudioDownloadException(
                  Uri.parse(betaUrl),
                  statusCode: 503,
                ),
              );
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: AsyncValue.data(testSounds),
              audioService: audioService,
              telemetry: telemetry,
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.exploreTabNew));
          await tester.pumpAndSettle();

          await tester.tap(find.text('Beta Song'));
          await tester.pumpAndSettle();
          // Playing it again tries the download again.
          tester
              .widget<AudioEditorSelectionOverlay>(
                find.byType(AudioEditorSelectionOverlay),
              )
              .onTogglePlayState();
          await tester.pumpAndSettle();

          verify(
            () => audioService.loadAudio(betaUrl, streamUnlessCached: true),
          ).called(3);
          expect(picks(), [
            {'source': 'newest', 'outcome': 'download_failed', 'searched': 0},
          ]);
        });

        testWidgets('reports a file the import refuses', (tester) async {
          final importService = _MockLocalAudioImportService();
          when(
            () => importService.importAudioFile(
              sourcePath: any(named: 'sourcePath'),
              displayName: any(named: 'displayName'),
            ),
          ).thenAnswer(
            (_) async => throw const LocalAudioImportException(
              'unsupported',
              reason: LocalAudioImportFailureReason.unsupportedType,
            ),
          );
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: const AsyncValue.data([]),
              pickAudioFile: () async => XFile('/picked/song.ogg'),
              localAudioImportService: importService,
              telemetry: telemetry,
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.videoEditorAudioCategoryMySounds));
          await tester.pumpAndSettle();

          await tester.tap(find.text(l10n.videoEditorAudioImportAudio));
          await tester.pumpAndSettle();

          expect(picks(), [
            {'source': 'import', 'outcome': 'failed', 'searched': 0},
          ]);
        });

        testWidgets('reports a sound attached with the tab it was picked from '
            'and whether a search found it', (tester) async {
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: AsyncValue.data(testSounds),
              audioService: _stubbedAudioService(),
              telemetry: telemetry,
              routed: true,
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.exploreTabNew));
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField).first, 'beta');
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          await tester.tap(find.text('Beta Song'));
          await tester.pumpAndSettle();
          expect(picks(), isEmpty);

          // The tab open when Done is tapped does not matter.
          await tester.tap(find.text(l10n.exploreTabForYou));
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.videoEditorAudioUseSound));
          await tester.pumpAndSettle();

          expect(find.byType(AudioSelectionBottomSheet), findsNothing);
          expect(picks(), [
            {'source': 'newest', 'outcome': 'attached', 'searched': 1},
          ]);
        });

        testWidgets('reports a song attached as picked from Songs', (
          tester,
        ) async {
          final songCatalog = _MockSongCatalogRepository();
          when(songCatalog.fetchTrendingSongs).thenAnswer(
            (_) async => [_createTestSong(id: 'top-1', title: 'Night Drive')],
          );
          await tester.pumpWidget(
            buildWidget(
              trendingSoundsAsync: AsyncValue.data(testSounds),
              audioService: _stubbedAudioService(),
              songCatalog: songCatalog,
              telemetry: telemetry,
              routed: true,
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.videoEditorAudioCategorySongs));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Night Drive'));
          await tester.pumpAndSettle();

          await tester.tap(find.text(l10n.videoEditorAudioUseSound));
          await tester.pumpAndSettle();

          expect(picks(), [
            {'source': 'songs', 'outcome': 'attached', 'searched': 0},
          ]);
        });
      });
    });
  });
}

/// Opens the picker the way the editor does, by pushing it, and hands on
/// what it closed with.
class _PickerLauncher extends StatefulWidget {
  const _PickerLauncher({required this.onPicked});

  final ValueSetter<AudioEvent?> onPicked;

  @override
  State<_PickerLauncher> createState() => _PickerLauncherState();
}

class _PickerLauncherState extends State<_PickerLauncher> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(context.push<AudioEvent>('/picker').then(widget.onPicked));
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox();
}

/// Fake TrendingSounds notifier for testing: its first page is
/// [_initialValue], and each [loadMore] adds the next of [pagesToLoad].
class _FakeTrendingSounds extends TrendingSounds {
  _FakeTrendingSounds(
    this._initialValue, {
    this.pagesToLoad = const [],
    this.loadedPages,
    this.usageCounts = const {},
  });

  final AsyncValue<List<AudioEvent>> _initialValue;
  final List<List<AudioEvent>> pagesToLoad;

  /// The usage counts the first page came with.
  final Map<String, int> usageCounts;

  /// Records the titles of each page [loadMore] added.
  final List<String>? loadedPages;

  @override
  Future<PagedSounds> build() {
    return _initialValue.when(
      data: (sounds) => Future.value(
        PagedSounds(
          pages: [sounds],
          usageCounts: usageCounts,
          hasMore: pagesToLoad.isNotEmpty,
        ),
      ),
      loading: () => Completer<PagedSounds>().future,
      error: Future.error,
    );
  }

  @override
  Future<void> loadMore() async {
    final current = state.requireValue;
    if (!current.canLoadMore) return;
    state = AsyncData(current.copyWith(isLoadingMore: true));
    await pumpEventQueue();
    final page = pagesToLoad[current.pages.length - 1];
    loadedPages?.add(page.map((sound) => sound.title).join(', '));
    state = AsyncData(
      current.withPage((
        sounds: page,
        usageCounts: const {},
        hasMore: current.pages.length < pagesToLoad.length,
      )),
    );
  }
}

class _MockSavedSoundsBloc extends MockBloc<SavedSoundsEvent, SavedSoundsState>
    implements SavedSoundsBloc {}

class _FakeSoundLibraryService extends SoundLibraryService {
  _FakeSoundLibraryService(this._bundledSounds);

  final List<VineSound> _bundledSounds;

  @override
  List<VineSound> get sounds => List.unmodifiable(_bundledSounds);

  @override
  List<VineSound> get customSounds => const [];

  @override
  bool get isLoaded => true;

  @override
  Future<void> loadSounds() async {}

  @override
  Future<void> loadCustomSounds() async {}
}

class _StubAuthService extends Mock implements AuthService {
  _StubAuthService([this._pubkey]);

  final String? _pubkey;

  @override
  String? get currentPublicKeyHex => _pubkey;

  @override
  Stream<AuthState> get authStateStream => const Stream<AuthState>.empty();

  @override
  AuthState get authState =>
      _pubkey == null ? AuthState.unauthenticated : AuthState.authenticated;
}
