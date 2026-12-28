// ABOUTME: Widget tests for the metadata sheet's stats row.
// ABOUTME: Pins loops trailing the interaction stats rather than leading them.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_interactions/video_interactions_bloc.dart';
import 'package:openvine/blocs/video_loops/video_loops_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/preferences_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/services/stats_visibility_preferences.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_stats_row.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:videos_repository/videos_repository.dart';

class _MockVideoInteractionsBloc
    extends MockBloc<VideoInteractionsEvent, VideoInteractionsState>
    implements VideoInteractionsBloc {}

class _MockVideosRepository extends Mock implements VideosRepository {}

const _vineEraCreatedAt = 1398124800; // 2014-04-22

VideoEvent _video({
  int? originalLoops,
  Map<String, String> rawTags = const {},
  int createdAt = _vineEraCreatedAt,
}) {
  return VideoEvent(
    id: 'a' * 64,
    pubkey: 'b' * 64,
    createdAt: createdAt,
    content: 'caption',
    timestamp: DateTime.fromMillisecondsSinceEpoch(
      createdAt * 1000,
      isUtc: true,
    ),
    originalLoops: originalLoops,
    rawTags: rawTags,
  );
}

Future<void> _pump(
  WidgetTester tester, {
  required VideoEvent video,
  required VideoInteractionsBloc bloc,
  // Null leaves the preference unset, so the row runs on its production
  // default.
  bool? showVideoLoops = true,
}) async {
  SharedPreferences.setMockInitialValues({
    StatsVisibilityPreferences.showVideoLoopsKey: ?showVideoLoops,
  });
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BlocProvider<VideoInteractionsBloc>.value(
            value: bloc,
            child: MetadataStatsRow(video: video),
          ),
        ),
      ),
    ),
  );
}

/// Horizontal position of the stat column whose label is [label].
double _labelX(WidgetTester tester, String label) =>
    tester.getTopLeft(find.text(label)).dx;

void main() {
  group(MetadataStatsRow, () {
    late VideoInteractionsBloc bloc;

    setUp(() {
      bloc = _MockVideoInteractionsBloc();
      whenListen(
        bloc,
        const Stream<VideoInteractionsState>.empty(),
        initialState: const VideoInteractionsState(
          status: VideoInteractionsStatus.success,
          likeCount: 847,
          commentCount: 23,
          repostCount: 12,
        ),
      );
    });

    testWidgets('renders loops to the right of every interaction stat', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      await _pump(tester, video: _video(originalLoops: 2100000), bloc: bloc);

      final loopsX = _labelX(tester, l10n.metadataLoopsLabel(2100000));

      expect(loopsX, greaterThan(_labelX(tester, l10n.metadataLikesLabel)));
      expect(loopsX, greaterThan(_labelX(tester, l10n.metadataCommentsLabel)));
      expect(loopsX, greaterThan(_labelX(tester, l10n.metadataRepostsLabel)));
    });

    testWidgets('leads with likes', (tester) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      await _pump(tester, video: _video(originalLoops: 2100000), bloc: bloc);

      final likesX = _labelX(tester, l10n.metadataLikesLabel);

      expect(likesX, lessThan(_labelX(tester, l10n.metadataCommentsLabel)));
      expect(likesX, lessThan(_labelX(tester, l10n.metadataRepostsLabel)));
    });

    testWidgets('renders the loop count when the viewer shows video loops', (
      tester,
    ) async {
      await _pump(tester, video: _video(originalLoops: 2100000), bloc: bloc);

      expect(find.text('2.1M'), findsOneWidget);
    });

    testWidgets('shows unknown interaction counts without fabricating zero', (
      tester,
    ) async {
      whenListen(
        bloc,
        const Stream<VideoInteractionsState>.empty(),
        initialState: const VideoInteractionsState(
          status: VideoInteractionsStatus.success,
        ),
      );

      await _pump(tester, video: _video(), bloc: bloc);

      expect(find.text('—'), findsNWidgets(4));
      expect(find.text('0'), findsNothing);
    });

    testWidgets('keeps a genuine zero loop count visible', (tester) async {
      await _pump(
        tester,
        video: _video(rawTags: {'views': '0'}),
        bloc: bloc,
      );

      expect(find.text('0'), findsOneWidget);
    });

    testWidgets('leaves loops out until the viewer opts in', (tester) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      await _pump(
        tester,
        video: _video(originalLoops: 2100000),
        bloc: bloc,
        showVideoLoops: null,
      );

      expect(find.text(l10n.metadataLoopsLabel(2100000)), findsNothing);
      expect(find.text('847'), findsOneWidget);
    });

    testWidgets('follows the video-loops setting while mounted', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      await _pump(
        tester,
        video: _video(originalLoops: 2100000),
        bloc: bloc,
        showVideoLoops: false,
      );
      final settings = ProviderScope.containerOf(
        tester.element(find.byType(MetadataStatsRow)),
      ).read(statsVisibilityPreferencesProvider);
      expect(find.text(l10n.metadataLoopsLabel(2100000)), findsNothing);

      await tester.runAsync(() => settings.setShowVideoLoops(true));
      await tester.pump();

      expect(find.text(l10n.metadataLoopsLabel(2100000)), findsOneWidget);
      expect(find.text('2.1M'), findsOneWidget);
    });

    testWidgets('hides loops when the viewer turns video loops off', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      await _pump(
        tester,
        video: _video(originalLoops: 2100000),
        bloc: bloc,
        showVideoLoops: false,
      );

      expect(find.text(l10n.metadataLoopsLabel(2100000)), findsNothing);
      expect(find.text('2.1M'), findsNothing);
      // The interaction stats are unaffected.
      expect(find.text('847'), findsOneWidget);
    });

    testWidgets('shows the Vine and diVine breakdown for a classic Vine', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      await _pump(
        tester,
        video: _video(
          originalLoops: 2100000,
          rawTags: {'platform': 'vine', 'views': '340'},
        ),
        bloc: bloc,
      );

      expect(find.text(l10n.metadataVineStatsLabel), findsOneWidget);
      expect(find.text(l10n.metadataDivineStatsLabel), findsOneWidget);
      expect(
        find.text(l10n.metadataVineStatsLine('2.1M', '0', '0', '0')),
        findsOneWidget,
      );
      expect(
        find.text(l10n.metadataDivineStatsLine('340', '847', '23', '12')),
        findsOneWidget,
      );
    });

    testWidgets('hides loop totals in the classic Vine breakdown when off', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      await _pump(
        tester,
        video: _video(
          originalLoops: 2100000,
          rawTags: {'platform': 'vine', 'views': '340'},
        ),
        bloc: bloc,
        showVideoLoops: false,
      );

      expect(find.text(l10n.metadataVineStatsLabel), findsOneWidget);
      expect(find.text(l10n.metadataDivineStatsLabel), findsOneWidget);
      expect(
        find.text(l10n.metadataStatsLineWithoutVideoLoops('0', '0', '0')),
        findsOneWidget,
      );
      expect(
        find.text(l10n.metadataStatsLineWithoutVideoLoops('847', '23', '12')),
        findsOneWidget,
      );
      expect(find.textContaining('2.1M'), findsNothing);
      expect(find.textContaining('340'), findsNothing);
      expect(find.textContaining('— loops'), findsNothing);
      expect(find.textContaining('— views'), findsNothing);
    });

    testWidgets('omits the breakdown for a diVine-native post', (tester) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      await _pump(
        tester,
        video: _video(rawTags: {'views': '340'}),
        bloc: bloc,
      );

      expect(find.text(l10n.metadataVineStatsLabel), findsNothing);
    });

    testWidgets(
      'reflects updated server loops and likes when hydrated stats arrive '
      'after mount',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          StatsVisibilityPreferences.showVideoLoopsKey: true,
        });
        final prefs = await SharedPreferences.getInstance();
        final staleVideo = _video(rawTags: const {'views': '0'});
        final videosRepo = _MockVideosRepository();
        final loopsCubit = VideoLoopsCubit(
          video: staleVideo,
          videosRepository: videosRepo,
        );
        addTearDown(loopsCubit.close);

        final interactionsController =
            StreamController<VideoInteractionsState>.broadcast();
        addTearDown(interactionsController.close);
        whenListen(
          bloc,
          interactionsController.stream,
          initialState: const VideoInteractionsState(
            status: VideoInteractionsStatus.success,
            likeCount: 0,
            commentCount: 0,
            repostCount: 0,
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: MultiBlocProvider(
                  providers: [
                    BlocProvider<VideoInteractionsBloc>.value(value: bloc),
                    BlocProvider<VideoLoopsCubit>.value(value: loopsCubit),
                  ],
                  child: MetadataStatsRow(video: staleVideo),
                ),
              ),
            ),
          ),
        );

        expect(find.text('0'), findsNWidgets(4));

        // Hydrated stats arrive after mount.
        loopsCubit.syncVideo(
          staleVideo.copyWith(rawTags: const {'views': '42'}, liveLoops: 42),
        );
        interactionsController.add(
          const VideoInteractionsState(
            status: VideoInteractionsStatus.success,
            likeCount: 9,
            commentCount: 2,
            repostCount: 1,
          ),
        );
        await tester.pump();

        expect(find.text('42'), findsOneWidget);
        expect(find.text('9'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);
        expect(find.text('1'), findsOneWidget);
      },
    );
  });
}
