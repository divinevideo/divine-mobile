// ABOUTME: Exercises adding a published video from its owner's fullscreen menu.
// ABOUTME: Covers the real series picker, move confirmation and publication.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_volume/video_volume_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/list_providers.dart';
import 'package:openvine/providers/series_publish_providers.dart';
import 'package:openvine/screens/feed/feed_settings_menu.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/services/video_publish/video_series_tag_publisher.dart';
import 'package:openvine/widgets/video_feed_item/feed_playback_toggles_pill.dart';
import 'package:openvine/widgets/video_metadata/series_picker/new_video_series_form.dart';

import '../../helpers/scroll.dart';
import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _Lists extends Mock implements CuratedListService {}

class _Publisher extends Mock implements VideoSeriesTagPublisher {}

class _Volume extends MockCubit<VideoVolumeState> implements VideoVolumeCubit {}

class _LoadedLists extends CuratedListsState {
  _LoadedLists(this.service, this.ready);

  final Future<void>? ready;

  @override
  final CuratedListService service;

  @override
  Future<List<CuratedList>> build() async {
    await ready;
    return service.lists;
  }
}

void main() {
  final owner = testPubkeyFromSeed(1);
  final video = VideoEvent(
    id: 'a' * 64,
    pubkey: owner,
    eventKind: 34236,
    addressableDTag: 'clip',
    content: '',
    createdAt: 1704067200,
    timestamp: DateTime.utc(2024),
  );
  final episode = video.addressableId!;
  final l10n = lookupAppLocalizations(const Locale('en'));

  CuratedList series(String name, {bool containsVideo = false}) => CuratedList(
    id: name,
    name: name,
    pubkey: owner,
    videoEventIds: [if (containsVideo) episode],
    createdAt: DateTime.utc(2024),
    updatedAt: DateTime.utc(2024),
    preservedTags: const [
      ['series', 'true'],
    ],
  );

  group('Add to series', () {
    late MockAuthService auth;
    late _Lists service;
    late _Publisher publisher;
    final destination = series('Travel');
    final target = destination.authorScopedId;
    final source = series('Summer', containsVideo: true);
    late List<CuratedList> lists;

    setUp(() {
      auth = createMockAuthService(currentPublicKeyHex: owner);
      service = _Lists();
      publisher = _Publisher();
      lists = [destination];
      when(() => service.isCurrentSession).thenReturn(true);
      when(() => service.myLists).thenAnswer((_) => lists);
      when(() => service.lists).thenAnswer((_) => lists);
      when(() => service.getListById(target)).thenReturn(destination);
      when(() => service.isOwnedList(target)).thenReturn(true);
      when(() => service.refreshSeriesForEpisodes(target)).thenAnswer(
        (_) async => true,
      );
      when(
        () => publisher.publish(
          video,
          '30005:$target',
          allowMove: any(named: 'allowMove'),
        ),
      ).thenAnswer((_) async => true);
      when(() => service.appendAllToSeries(target, [episode])).thenAnswer(
        (_) async => SeriesEpisodeAppended(destination),
      );
    });

    Future<void> openMenu(
      WidgetTester tester, {
      VideoEvent? showing,
      bool enabled = true,
      Future<void>? ready,
      ValueNotifier<VideoEvent>? current,
      ValueChanged<bool>? onOpenChanged,
    }) async {
      await tester.binding.setSurfaceSize(const Size(375, 812));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final volume = _Volume();
      when(() => volume.state).thenReturn(const VideoVolumeState());
      await tester.pumpWidget(
        testMaterialApp(
          mockAuthService: auth,
          additionalOverrides: [
            canPostIntoSeriesProvider.overrideWithValue(enabled),
            curatedListsStateProvider.overrideWith(
              () => _LoadedLists(service, ready),
            ),
            myListsWithThumbnailsProvider.overrideWith((ref) async => const []),
            videoSeriesTagPublisherProvider.overrideWithValue(publisher),
          ],
          home: BlocProvider<VideoVolumeCubit>.value(
            value: volume,
            child: Scaffold(
              body: Align(
                alignment: Alignment.topRight,
                child: current == null
                    ? FeedSettingsMenu(
                        video: showing ?? video,
                        onOpenChanged: onOpenChanged,
                      )
                    : ValueListenableBuilder<VideoEvent>(
                        valueListenable: current,
                        builder: (_, value, _) => FeedSettingsMenu(
                          video: value,
                          onOpenChanged: onOpenChanged,
                        ),
                      ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.bySemanticsLabel(l10n.videoSettingsMenuOpen));
      await tester.pumpAndSettle();
    }

    Future<void> openPicker(WidgetTester tester) async {
      await openMenu(tester);
      await tester.tap(find.text(l10n.videoSeriesPickerTitle));
      await tester.pumpAndSettle();
      expect(find.text(l10n.shareMenuEditVideo), findsNothing);
      expect(find.text(l10n.videoSeriesPickerNoSeries), findsNothing);
    }

    Future<void> choose(WidgetTester tester) async {
      await tester.tap(find.text(destination.name));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel(l10n.listDone));
      await tester.pumpAndSettle();
    }

    for (final (reason, showing, enabled) in [
      (
        'someone else’s video',
        video.copyWith(pubkey: testPubkeyFromSeed(2)),
        true,
      ),
      ('series disabled', video, false),
      ('a regular video', video.copyWith(eventKind: 22), true),
      (
        'a reply',
        video.copyWith(
          nostrEventTags: [
            ['E', 'b' * 64, '', owner],
            ['K', '34236'],
            ['e', 'b' * 64, '', owner],
            ['k', '34236'],
          ],
        ),
        true,
      ),
    ]) {
      testWidgets('hidden for $reason', (tester) async {
        await openMenu(tester, showing: showing, enabled: enabled);
        expect(find.text(l10n.videoSeriesPickerTitle), findsNothing);
      });
    }

    for (final navigate in [false, true]) {
      testWidgets(
        'discards a slow picker after ${navigate ? 'navigation' : 'a swipe'}',
        (tester) async {
          final ready = Completer<void>();
          final current = ValueNotifier(video);
          addTearDown(current.dispose);
          await openMenu(tester, current: current, ready: ready.future);
          await tester.tap(find.text(l10n.videoSeriesPickerTitle));
          await tester.pumpAndSettle();
          expect(find.text(destination.name), findsNothing);
          if (navigate) {
            final context = tester.element(find.byType(FeedSettingsMenu));
            Navigator.of(context).push<void>(
              MaterialPageRoute<void>(builder: (_) => const Scaffold()),
            );
          } else {
            current.value = video.copyWith(
              id: 'b' * 64,
              addressableDTag: 'other',
            );
          }
          await tester.pumpAndSettle();
          ready.complete();
          await tester.pumpAndSettle();
          expect(find.text(destination.name), findsNothing);
          verifyZeroInteractions(publisher);
        },
      );
    }

    testWidgets('closes the owner menu when its video is replaced', (
      tester,
    ) async {
      final current = ValueNotifier(video);
      addTearDown(current.dispose);
      final changes = <bool>[];
      await openMenu(
        tester,
        current: current,
        onOpenChanged: changes.add,
      );
      expect(find.text(l10n.shareMenuDeleteVideo), findsOneWidget);
      current.value = video.copyWith(id: 'b' * 64);
      await tester.pumpAndSettle();
      expect(find.text(l10n.shareMenuDeleteVideo), findsNothing);
      expect(changes, [true, false]);
    });

    testWidgets('keeps the menu in place while it closes for a replaced '
        'video', (tester) async {
      final current = ValueNotifier(video);
      addTearDown(current.dispose);
      await openMenu(tester, current: current);
      final toggles = find.byType(FeedPlaybackTogglesPill);
      final delete = find.text(l10n.shareMenuDeleteVideo);
      final open = tester.getRect(toggles);
      expect(delete.hitTestable(), findsOneWidget);

      current.value = video.copyWith(id: 'b' * 64);
      await tester.pump();

      expect(delete, findsOneWidget);
      expect(tester.getRect(toggles), equals(open));

      // Apply the post-frame close without advancing the reverse animation.
      await tester.pump();
      expect(delete, findsOneWidget);
      expect(delete.hitTestable(), findsNothing);
      expect(tester.getRect(toggles), equals(open));
    });

    testWidgets('clears the open hold when the menu unmounts', (
      tester,
    ) async {
      final changes = <bool>[];
      await openMenu(tester, onOpenChanged: changes.add);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(changes, [true, false]);
    });

    testWidgets('adds the current video by address', (tester) async {
      await openPicker(tester);
      await choose(tester);
      verify(() => service.appendAllToSeries(target, [episode])).called(1);
      expect(find.text(l10n.seriesAddEpisodesSuccess(1)), findsOneWidget);
    });

    testWidgets('a single current series cannot be picked again', (
      tester,
    ) async {
      lists.add(source);
      await openPicker(tester);
      await tester.tap(find.text(source.name));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel(l10n.listDone));
      await tester.pumpAndSettle();
      expect(find.text(source.name), findsOneWidget);
      verifyZeroInteractions(publisher);
    });

    testWidgets('an account switch discards the open pick', (tester) async {
      await openPicker(tester);
      when(() => auth.currentPublicKeyHex).thenReturn(testPubkeyFromSeed(2));
      await choose(tester);
      verifyZeroInteractions(publisher);
      verifyNever(() => service.appendAllToSeries(any(), any()));
    });

    testWidgets('a failed tag publish does not append an episode', (
      tester,
    ) async {
      when(
        () => publisher.publish(
          video,
          '30005:$target',
          allowMove: any(named: 'allowMove'),
        ),
      ).thenAnswer((_) async => false);
      await openPicker(tester);
      await choose(tester);
      verifyNever(() => service.appendAllToSeries(any(), any()));
      expect(find.text(l10n.seriesAddEpisodesFailure(1)), findsOneWidget);
    });

    testWidgets('only moves an episode after confirmation', (tester) async {
      lists.add(source);
      when(
        () => service.removeEpisodeFromSeries(source.authorScopedId, episode),
      ).thenAnswer((_) async => true);
      await openPicker(tester);
      await choose(tester);
      expect(find.text(l10n.seriesMoveEpisodesTitle), findsOneWidget);
      verifyZeroInteractions(publisher);
      await tester.tap(find.text(l10n.seriesMoveEpisodesAction));
      await tester.pumpAndSettle();
      verifyInOrder([
        () => service.appendAllToSeries(target, [episode]),
        () => service.removeEpisodeFromSeries(source.authorScopedId, episode),
      ]);
      expect(find.text(l10n.seriesAddEpisodesSuccess(1)), findsOneWidget);
    });

    testWidgets('finishes a move already saved in the destination', (
      tester,
    ) async {
      final held = series(destination.name, containsVideo: true);
      lists = [source, held];
      when(() => service.getListById(target)).thenReturn(held);
      when(() => service.appendAllToSeries(target, [episode]))
          .thenAnswer((_) async => SeriesEpisodeAlreadyInSeries(held));
      when(
        () => service.removeEpisodeFromSeries(source.authorScopedId, episode),
      ).thenAnswer((_) async => true);
      await openPicker(tester);
      await choose(tester);
      await tester.tap(find.text(l10n.seriesMoveEpisodesAction));
      await tester.pumpAndSettle();
      verify(
        () => service.removeEpisodeFromSeries(source.authorScopedId, episode),
      ).called(1);
      expect(find.text(l10n.seriesAddEpisodesSuccess(1)), findsOneWidget);
    });

    Future<void> nameSeries(WidgetTester tester) async {
      await openPicker(tester);
      await tester.tap(find.text(l10n.videoSeriesNewSeries));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, destination.name);
      // The episode tags push the rest of the form below the sheet. The first
      // scrollable is the form's own list; its text fields scroll too.
      final form = find
          .descendant(
            of: find.byType(NewVideoSeriesForm),
            matching: find.byType(Scrollable),
          )
          .first;
      await scrollUntilTappable(
        tester,
        find.text(l10n.librarySeriesVisibility),
        100,
        scrollable: form,
      );
      expect(find.text(l10n.librarySeriesVisibility), findsOneWidget);
      await tester.pump();
      await tester.tap(find.bySemanticsLabel(l10n.listDone));
      await tester.pumpAndSettle();
    }

    testWidgets('creates a public series then adds the first episode', (
      tester,
    ) async {
      lists.clear();
      when(() => service.createSeries(destination.name))
          .thenAnswer((_) async => SeriesCreated(destination));
      await nameSeries(tester);
      verifyInOrder([
        () => service.createSeries(destination.name),
        () => service.appendAllToSeries(target, [episode]),
      ]);
      expect(find.text(l10n.seriesAddEpisodesSuccess(1)), findsOneWidget);
    });

    testWidgets('a failed series creation leaves the video unchanged', (
      tester,
    ) async {
      lists.clear();
      when(() => service.createSeries(destination.name))
          .thenAnswer((_) async => const SeriesCreationFailed());
      await nameSeries(tester);
      verifyZeroInteractions(publisher);
      expect(find.text(l10n.videoSeriesNotCreated), findsOneWidget);
    });

    testWidgets('an account switch while creating the series adds nothing', (
      tester,
    ) async {
      lists.clear();
      when(() => service.createSeries(destination.name)).thenAnswer((_) async {
        when(() => auth.currentPublicKeyHex).thenReturn(testPubkeyFromSeed(2));
        return SeriesCreated(destination);
      });
      await nameSeries(tester);
      verify(() => service.createSeries(destination.name)).called(1);
      verifyZeroInteractions(publisher);
      verifyNever(() => service.appendAllToSeries(any(), any()));
    });

    testWidgets('refuses a destination the account does not own', (
      tester,
    ) async {
      when(() => service.isOwnedList(target)).thenReturn(false);
      await openPicker(tester);
      await choose(tester);
      verifyZeroInteractions(publisher);
      verifyNever(() => service.appendAllToSeries(any(), any()));
      expect(find.text(l10n.seriesAddEpisodesFailure(1)), findsOneWidget);
    });

    testWidgets('cancelling a move to a new series publishes nothing', (
      tester,
    ) async {
      lists.add(source);
      await nameSeries(tester);
      await tester.tap(find.text(l10n.commonCancel));
      await tester.pumpAndSettle();
      verifyZeroInteractions(publisher);
      verifyNever(
        () =>
            service.createSeries(any(), description: any(named: 'description')),
      );
    });
  });
}
