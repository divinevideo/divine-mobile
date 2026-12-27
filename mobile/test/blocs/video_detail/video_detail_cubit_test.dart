// ABOUTME: Tests VideoDetailCubit's load telemetry: a link's lookup is timed
// ABOUTME: until the video, its hidden notice or the load error shows.

import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_detail/video_detail_cubit.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/video_visibility.dart';
import 'package:openvine/observability/screen_load_telemetry.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../helpers/screen_load_recorder.dart';
import '../../helpers/test_pubkeys.dart';

class _MockVideosRepository extends Mock implements VideosRepository {}

const _routeId =
    'f1e2d3c4b5a6f1e2d3c4b5a6f1e2d3c4b5a6f1e2d3c4b5a6f1e2d3c4b5a6f1e2';

final _video = VideoEvent(
  id: _routeId,
  pubkey: testPubkeyFromSeed(1),
  createdAt: 1700000000,
  content: '',
  timestamp: DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000),
  videoUrl: 'https://example.com/video.mp4',
);

void main() {
  group(VideoDetailCubit, () {
    group('load telemetry', () {
      late _MockVideosRepository repository;
      late ScreenLoadRecorder recorder;
      late VideoVisibility visibility;

      setUp(() {
        visibility = const VideoVisibility(
          hiddenReason: HiddenVideoReason.otherContentFilter,
        );
        repository = _MockVideosRepository();
        recorder = ScreenLoadRecorder();
      });

      VideoDetailCubit createCubit() => VideoDetailCubit(
        videosRepository: () => repository,
        isRelayReady: () => true,
        relayReadyStream: () => const Stream<bool>.empty(),
        visibilityOf: (_) => visibility,
        loadTelemetry: recorder.telemetry(AnalyticsSurface.videoDetail),
      );

      void stubLookup(Future<VideoRouteLookupResult> Function() answer) {
        when(
          () => repository.lookupVideoForRouteId(
            any(),
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
            expectedAuthor: any(named: 'expectedAuthor'),
            onPlayable: any(named: 'onPlayable'),
          ),
        ).thenAnswer((_) => answer());
      }

      Future<VideoDetailCubit> openLink() async {
        final cubit = createCubit()..search(routeId: _routeId);
        addTearDown(cubit.close);
        await pumpEventQueue();
        return cubit;
      }

      test('completes when the linked video is found', () async {
        stubLookup(() async => VideoRouteFound(_video));

        final cubit = await openLink();

        expect(cubit.state.status, VideoDetailStatus.ready);
        expect(recorder.results, [SurfaceLoadResult.success]);
        expect(
          recorder.loads.single,
          containsPair(AnalyticsParam.entryPoint, ScreenLoadEntryPoint.link),
        );
      });

      test('reports empty when the viewer settings hide the video', () async {
        stubLookup(() async => VideoRouteHiddenByFilter(_video));

        final cubit = await openLink();

        expect(cubit.state.status, VideoDetailStatus.hiddenBySettings);
        expect(recorder.results, [SurfaceLoadResult.empty]);
      });

      test('does not time the lookup a settings change leads to', () async {
        stubLookup(() async => VideoRouteHiddenByFilter(_video));
        final cubit = await openLink();

        stubLookup(() async => VideoRouteFound(_video));
        cubit.searchAgainIfHidden();
        await pumpEventQueue();

        expect(cubit.state.status, VideoDetailStatus.ready);
        expect(recorder.results, [SurfaceLoadResult.empty]);
      });

      test('times the second lookup of an unexplained hide as part of the '
          'load', () async {
        visibility = const VideoVisibility();
        final answers = [
          VideoRouteHiddenByFilter(_video),
          VideoRouteFound(_video),
        ];
        stubLookup(() async => answers.removeAt(0));

        final cubit = await openLink();

        expect(cubit.state.status, VideoDetailStatus.ready);
        expect(recorder.results, [SurfaceLoadResult.success]);
      });

      test('reports failure when the lookup fails, and times the retry as '
          'retry', () async {
        stubLookup(() async => throw Exception('malformed link'));

        final cubit = await openLink();
        expect(cubit.state.status, VideoDetailStatus.loadFailed);

        stubLookup(() async => VideoRouteFound(_video));
        cubit.retry();
        await pumpEventQueue();

        expect(recorder.results, [
          SurfaceLoadResult.failure,
          SurfaceLoadResult.success,
        ]);
        expect(
          recorder.loads.last,
          containsPair(AnalyticsParam.entryPoint, ScreenLoadEntryPoint.retry),
        );
      });

      test('reports dismissed when closed during the lookup', () async {
        final lookup = Completer<VideoRouteLookupResult>();
        addTearDown(() {
          if (!lookup.isCompleted) lookup.complete(const VideoRouteMissing());
        });
        stubLookup(() => lookup.future);
        final cubit = createCubit()..search(routeId: _routeId);
        await pumpEventQueue();

        await cubit.close();
        await pumpEventQueue();

        expect(recorder.results, [SurfaceLoadResult.dismissed]);
      });

      test('does not time a video handed over by the opening screen', () async {
        final cubit = createCubit()
          ..search(routeId: _routeId, initialVideo: _video);
        addTearDown(cubit.close);
        await pumpEventQueue();

        expect(cubit.state.status, VideoDetailStatus.ready);
        expect(recorder.loads, isEmpty);
      });
    });

    group('showHiddenVideoAnyway', () {
      late _MockVideosRepository repository;

      setUp(() {
        repository = _MockVideosRepository();
        when(
          () => repository.lookupVideoForRouteId(
            any(),
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
            expectedAuthor: any(named: 'expectedAuthor'),
            onPlayable: any(named: 'onPlayable'),
          ),
        ).thenAnswer((_) async => VideoRouteHiddenByFilter(_video));
      });

      const ownChoice = VideoVisibility(
        hiddenReason: HiddenVideoReason.otherContentFilter,
        hiddenLabels: {ContentLabel.alcohol},
      );

      Future<VideoDetailCubit> openHidden(
        VideoVisibility Function(VideoEvent video) visibilityOf,
      ) async {
        final cubit = VideoDetailCubit(
          videosRepository: () => repository,
          isRelayReady: () => true,
          relayReadyStream: () => const Stream<bool>.empty(),
          visibilityOf: visibilityOf,
        )..search(routeId: _routeId);
        addTearDown(cubit.close);
        await pumpEventQueue();
        expect(cubit.state.status, VideoDetailStatus.hiddenBySettings);
        return cubit;
      }

      for (final reason in [
        HiddenVideoReason.divineHostedOnly,
        HiddenVideoReason.verifiedOnly,
        HiddenVideoReason.otherContentFilter,
      ]) {
        test('plays a video hidden by ${reason.name}', () async {
          final cubit = await openHidden(
            (_) => VideoVisibility(hiddenReason: reason),
          );

          cubit.showHiddenVideoAnyway();

          expect(cubit.state.status, VideoDetailStatus.ready);
          expect(cubit.state.video, _video);
        });
      }

      for (final reason in [
        HiddenVideoReason.adultPreferenceOnWebsite,
        HiddenVideoReason.ageVerificationRequired,
        HiddenVideoReason.protectedMinor,
        HiddenVideoReason.alwaysFiltered,
        null,
      ]) {
        test('keeps a video hidden by ${reason?.name ?? 'an unknown reason'} '
            'hidden', () async {
          final cubit = await openHidden(
            (_) => VideoVisibility(hiddenReason: reason),
          );

          cubit.showHiddenVideoAnyway();

          expect(cubit.state.status, VideoDetailStatus.hiddenBySettings);
          expect(cubit.state.filterOverridden, isFalse);
        });
      }

      test('asks about the hidden video at the time of the request', () async {
        var visibility = const VideoVisibility(
          hiddenReason: HiddenVideoReason.ageVerificationRequired,
        );
        final asked = <VideoEvent>[];
        final cubit = await openHidden((video) {
          asked.add(video);
          return visibility;
        });

        cubit.showHiddenVideoAnyway();
        expect(cubit.state.status, VideoDetailStatus.hiddenBySettings);

        visibility = ownChoice;
        asked.clear();
        cubit.showHiddenVideoAnyway();

        expect(cubit.state.status, VideoDetailStatus.ready);
        expect(asked, [_video]);
      });

      test('an override covers only what hid the video', () async {
        final cubit = await openHidden((_) => ownChoice);
        expect(
          cubit.state.hiddenReasonIn(ownChoice),
          HiddenVideoReason.otherContentFilter,
        );

        cubit.showHiddenVideoAnyway();

        expect(cubit.state.hiddenReasonIn(ownChoice), isNull);
        expect(cubit.state.hiddenReasonIn(const VideoVisibility()), isNull);
        expect(
          cubit.state.hiddenReasonIn(
            const VideoVisibility(
              hiddenReason: HiddenVideoReason.otherContentFilter,
              hiddenLabels: {ContentLabel.alcohol, ContentLabel.nudity},
            ),
          ),
          HiddenVideoReason.otherContentFilter,
        );
        expect(
          cubit.state.hiddenReasonIn(
            const VideoVisibility(
              hiddenReason: HiddenVideoReason.ageVerificationRequired,
              hiddenLabels: {ContentLabel.alcohol},
            ),
          ),
          HiddenVideoReason.ageVerificationRequired,
        );
      });

      test('an override names the hosting or camera-verified choice made '
          'after it, not the category it covers', () async {
        final cubit = await openHidden((_) => ownChoice);
        cubit.showHiddenVideoAnyway();

        expect(
          cubit.state.hiddenReasonIn(
            const VideoVisibility(
              hiddenReason: HiddenVideoReason.otherContentFilter,
              hiddenLabels: {ContentLabel.alcohol},
              hiddenSources: {HiddenVideoReason.verifiedOnly},
            ),
          ),
          HiddenVideoReason.verifiedOnly,
        );
      });

      test('an override covers every choice that hid the video then', () async {
        const both = VideoVisibility(
          hiddenReason: HiddenVideoReason.otherContentFilter,
          hiddenLabels: {ContentLabel.alcohol},
          hiddenSources: {HiddenVideoReason.divineHostedOnly},
        );
        final cubit = await openHidden((_) => both);

        cubit.showHiddenVideoAnyway();

        expect(cubit.state.hiddenReasonIn(both), isNull);
      });

      test('a new search starts without the earlier override', () async {
        final cubit = await openHidden((_) => ownChoice);
        cubit.showHiddenVideoAnyway();
        expect(cubit.state.filterOverridden, isTrue);

        cubit.search(routeId: _routeId);
        expect(cubit.state.filterOverridden, isFalse);
        expect(
          cubit.state.hiddenReasonIn(ownChoice),
          HiddenVideoReason.otherContentFilter,
        );
      });
    });

    group('searchAgainIfHidden', () {
      Future<(VideoDetailCubit, _MockVideosRepository)> open(
        VideoRouteLookupResult first,
      ) async {
        final repository = _MockVideosRepository();
        final results = [first, VideoRouteFound(_video)];
        when(
          () => repository.lookupVideoForRouteId(
            any(),
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
            expectedAuthor: any(named: 'expectedAuthor'),
            onPlayable: any(named: 'onPlayable'),
          ),
        ).thenAnswer((_) async => results.removeAt(0));
        final cubit = VideoDetailCubit(
          videosRepository: () => repository,
          isRelayReady: () => true,
          relayReadyStream: () => const Stream<bool>.empty(),
          visibilityOf: (_) => const VideoVisibility(
            hiddenReason: HiddenVideoReason.otherContentFilter,
          ),
        )..search(routeId: _routeId);
        addTearDown(cubit.close);
        await pumpEventQueue();
        return (cubit, repository);
      }

      int lookups(_MockVideosRepository repository) => verify(
        () => repository.lookupVideoForRouteId(
          _routeId,
          fallbackRouteIds: any(named: 'fallbackRouteIds'),
          expectedAuthor: any(named: 'expectedAuthor'),
          onPlayable: any(named: 'onPlayable'),
        ),
      ).callCount;

      test('looks a hidden video up again', () async {
        final (cubit, repository) = await open(
          VideoRouteHiddenByFilter(_video),
        );

        cubit.searchAgainIfHidden();
        await pumpEventQueue();

        expect(cubit.state.status, VideoDetailStatus.ready);
        expect(lookups(repository), 2);
      });

      test('leaves a playing video alone', () async {
        final (cubit, repository) = await open(VideoRouteFound(_video));

        cubit.searchAgainIfHidden();
        await pumpEventQueue();

        expect(cubit.state.status, VideoDetailStatus.ready);
        expect(lookups(repository), 1);
      });
    });

    group('verifyAge', () {
      late bool awaitingAccountStatus;
      late HiddenVideoReason? hiddenReason;
      late int asks;
      late Future<void> Function() answer;
      late bool screenGone;

      setUp(() {
        screenGone = false;
        awaitingAccountStatus = true;
        hiddenReason = HiddenVideoReason.ageVerificationRequired;
        asks = 0;
        answer = () async {};
      });

      Future<VideoDetailCubit> openHidden() async {
        final repository = _MockVideosRepository();
        when(
          () => repository.lookupVideoForRouteId(
            any(),
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
            expectedAuthor: any(named: 'expectedAuthor'),
            onPlayable: any(named: 'onPlayable'),
          ),
        ).thenAnswer(
          (_) async => hiddenReason == null
              ? VideoRouteFound(_video)
              : VideoRouteHiddenByFilter(_video),
        );
        final cubit = VideoDetailCubit(
          videosRepository: () => repository,
          isRelayReady: () => true,
          relayReadyStream: () => const Stream<bool>.empty(),
          visibilityOf: (_) {
            // As WidgetRef.read does once the screen has unmounted.
            if (screenGone) throw StateError('read after unmount');
            return VideoVisibility(hiddenReason: hiddenReason);
          },
          isAwaitingAccountStatus: () {
            if (screenGone) throw StateError('read after unmount');
            return awaitingAccountStatus;
          },
          askForAccountStatus: () {
            asks++;
            return answer();
          },
        )..search(routeId: _routeId);
        addTearDown(cubit.close);
        await pumpEventQueue();
        expect(cubit.state.status, VideoDetailStatus.hiddenBySettings);
        return cubit;
      }

      test('opens settings without asking when the account status is '
          'known', () async {
        awaitingAccountStatus = false;
        final cubit = await openHidden();
        final states = <VideoDetailState>[];
        final subscription = cubit.stream.listen(states.add);
        addTearDown(subscription.cancel);

        expect(await cubit.verifyAge(), VerifyAgeOutcome.openSettings);
        await pumpEventQueue();

        expect(asks, 0);
        expect(states.where((state) => state.isVerifyingAge), isEmpty);
      });

      test('shows as verifying until the answer is in', () async {
        final reply = Completer<void>();
        answer = () => reply.future;
        final cubit = await openHidden();

        final outcome = cubit.verifyAge();
        expect(asks, 1);
        expect(cubit.state.isVerifyingAge, isTrue);

        awaitingAccountStatus = false;
        hiddenReason = null;
        reply.complete();
        await outcome;

        expect(cubit.state.isVerifyingAge, isFalse);
      });

      test('offers to try again when there is still no answer', () async {
        final cubit = await openHidden();

        expect(await cubit.verifyAge(), VerifyAgeOutcome.noAnswer);
        expect(asks, 1);
        expect(cubit.state.isVerifyingAge, isFalse);
      });

      test('leaves it to the notice when the answer lets the video '
          'play', () async {
        answer = () async {
          awaitingAccountStatus = false;
          hiddenReason = null;
        };
        final cubit = await openHidden();

        expect(await cubit.verifyAge(), VerifyAgeOutcome.answered);
      });

      test('leaves it to the notice when the answer is a protected '
          'minor', () async {
        answer = () async {
          awaitingAccountStatus = false;
          hiddenReason = HiddenVideoReason.protectedMinor;
        };
        final cubit = await openHidden();

        expect(await cubit.verifyAge(), VerifyAgeOutcome.answered);
      });

      test('goes on to settings when the viewer still has to confirm '
          '18+', () async {
        answer = () async => awaitingAccountStatus = false;
        final cubit = await openHidden();

        expect(await cubit.verifyAge(), VerifyAgeOutcome.openSettings);
      });

      test('keeps showing as verifying across a new search', () async {
        final reply = Completer<void>();
        answer = () => reply.future;
        final cubit = await openHidden();

        final outcome = cubit.verifyAge();
        cubit.searchAgainIfHidden();
        expect(cubit.state.status, VideoDetailStatus.searching);
        expect(cubit.state.isVerifyingAge, isTrue);

        reply.complete();
        await outcome;
        expect(cubit.state.isVerifyingAge, isFalse);
      });

      test('stays quiet when closed before the answer', () async {
        final reply = Completer<void>();
        answer = () => reply.future;
        final cubit = await openHidden();

        final outcome = cubit.verifyAge();
        await cubit.close();
        screenGone = true;
        reply.complete();

        await expectLater(outcome, completes);
      });

      test('ignores a second tap while already checking the account '
          'status', () async {
        final reply = Completer<void>();
        answer = () => reply.future;
        final cubit = await openHidden();

        final first = cubit.verifyAge();
        final second = await cubit.verifyAge();

        expect(second, VerifyAgeOutcome.answered);
        expect(asks, 1);
        expect(cubit.state.isVerifyingAge, isTrue);

        awaitingAccountStatus = false;
        reply.complete();
        expect(await first, VerifyAgeOutcome.openSettings);
        expect(cubit.state.isVerifyingAge, isFalse);
      });

      test('does not open settings when status already resolved to a '
          'protected minor or unlocked video', () async {
        final cubit = await openHidden();
        awaitingAccountStatus = false;
        hiddenReason = HiddenVideoReason.protectedMinor;

        expect(await cubit.verifyAge(), VerifyAgeOutcome.answered);
        expect(asks, 0);

        hiddenReason = null;
        expect(await cubit.verifyAge(), VerifyAgeOutcome.answered);
        expect(asks, 0);
      });

      test('returns answered without reading the screen when already '
          'closed', () async {
        final cubit = await openHidden();
        await cubit.close();
        screenGone = true;

        expect(await cubit.verifyAge(), VerifyAgeOutcome.answered);
        expect(asks, 0);
      });
    });

    group('progressive hydration', () {
      test('renders cached video immediately via onPlayable and updates state '
          'when late stats hydration resolves (>3s)', () async {
        final repository = _MockVideosRepository();
        final lookupCompleter = Completer<VideoRouteLookupResult>();
        final lateHydration = Completer<VideoRouteLookupResult?>();
        final cachedVideo = _video.copyWith(
          rawTags: const {'views': '0'},
          nostrLikeCount: 0,
          nostrCommentCount: 0,
          nostrRepostCount: 0,
        );
        final hydratedVideo = _video.copyWith(
          rawTags: const {'views': '24'},
          liveLoops: 24,
          nostrLikeCount: 9,
          nostrCommentCount: 3,
          nostrRepostCount: 2,
        );

        when(
          () => repository.lookupVideoForRouteId(
            any(),
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
            expectedAuthor: any(named: 'expectedAuthor'),
            onPlayable: any(named: 'onPlayable'),
          ),
        ).thenAnswer((invocation) {
          final onPlayable =
              invocation.namedArguments[#onPlayable]
                  as void Function(VideoEvent)?;
          onPlayable?.call(cachedVideo);
          return lookupCompleter.future;
        });

        final cubit = VideoDetailCubit(
          videosRepository: () => repository,
          isRelayReady: () => true,
          relayReadyStream: () => const Stream<bool>.empty(),
          visibilityOf: (_) => const VideoVisibility(),
        );
        addTearDown(cubit.close);

        final emitted = <VideoDetailState>[];
        final sub = cubit.stream.listen(emitted.add);
        addTearDown(sub.cancel);

        cubit.search(routeId: _routeId);
        await pumpEventQueue();

        // Cached video is immediately ready before lookup/stats settle.
        expect(cubit.state.status, VideoDetailStatus.ready);
        expect(cubit.state.video?.nostrLikeCount, equals(0));
        expect(cubit.state.video?.rawTags['views'], equals('0'));

        // Lookup hits 3s timeout and returns with background hydration.
        lookupCompleter.complete(
          VideoRouteFound(cachedVideo, hydration: lateHydration.future),
        );
        await pumpEventQueue();

        // Background bulk-stats completes later with live counts.
        lateHydration.complete(VideoRouteFound(hydratedVideo));
        await pumpEventQueue();

        expect(cubit.state.status, VideoDetailStatus.ready);
        expect(cubit.state.video?.nostrLikeCount, equals(9));
        expect(cubit.state.video?.nostrCommentCount, equals(3));
        expect(cubit.state.video?.nostrRepostCount, equals(2));
        expect(cubit.state.video?.rawTags['views'], equals('24'));
        expect(cubit.state.video?.totalLoops, equals(24));
        // VideoDetailState must emit a distinct state even though
        // VideoEvent.== compares only by id.
        expect(
          emitted.where((s) => s.status == VideoDetailStatus.ready).length,
          greaterThanOrEqualTo(2),
        );
      });

      test('ignores stale late hydration after cancelSearch', () async {
        final repository = _MockVideosRepository();
        final lateHydration = Completer<VideoRouteLookupResult?>();
        final cachedVideo = _video.copyWith(nostrLikeCount: 0);
        final hydratedVideo = _video.copyWith(nostrLikeCount: 15);

        when(
          () => repository.lookupVideoForRouteId(
            any(),
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
            expectedAuthor: any(named: 'expectedAuthor'),
            onPlayable: any(named: 'onPlayable'),
          ),
        ).thenAnswer(
          (_) async =>
              VideoRouteFound(cachedVideo, hydration: lateHydration.future),
        );

        final cubit = VideoDetailCubit(
          videosRepository: () => repository,
          isRelayReady: () => true,
          relayReadyStream: () => const Stream<bool>.empty(),
          visibilityOf: (_) => const VideoVisibility(),
        )..search(routeId: _routeId);
        addTearDown(cubit.close);
        await pumpEventQueue();

        cubit.cancelSearch();
        lateHydration.complete(VideoRouteFound(hydratedVideo));
        await pumpEventQueue();

        expect(cubit.state.video?.nostrLikeCount, equals(0));
      });

      group('when the late stats hide the video', () {
        const hidden = VideoVisibility(
          hiddenReason: HiddenVideoReason.otherContentFilter,
        );
        late Completer<VideoRouteLookupResult?> lateHydration;
        late VideoVisibility visibility;

        Future<VideoDetailCubit> openPlayingVideo() async {
          final repository = _MockVideosRepository();
          lateHydration = Completer<VideoRouteLookupResult?>();
          visibility = const VideoVisibility();
          when(
            () => repository.lookupVideoForRouteId(
              any(),
              fallbackRouteIds: any(named: 'fallbackRouteIds'),
              expectedAuthor: any(named: 'expectedAuthor'),
              onPlayable: any(named: 'onPlayable'),
            ),
          ).thenAnswer(
            (_) async =>
                VideoRouteFound(_video, hydration: lateHydration.future),
          );
          final cubit = VideoDetailCubit(
            videosRepository: () => repository,
            isRelayReady: () => true,
            relayReadyStream: () => const Stream<bool>.empty(),
            visibilityOf: (_) => visibility,
          )..search(routeId: _routeId);
          addTearDown(cubit.close);
          await pumpEventQueue();
          expect(cubit.state.status, VideoDetailStatus.ready);
          return cubit;
        }

        Future<void> rejectVideo() async {
          visibility = hidden;
          lateHydration.complete(VideoRouteHiddenByFilter(_video));
          await pumpEventQueue();
        }

        test('replaces the playing video with the hidden notice', () async {
          final cubit = await openPlayingVideo();

          await rejectVideo();

          expect(cubit.state.status, VideoDetailStatus.hiddenBySettings);
        });

        test(
          'keeps playing a video the viewer chose to watch anyway',
          () async {
            final cubit = await openPlayingVideo();
            visibility = hidden;
            cubit.showHiddenVideoAnyway();
            expect(cubit.state.filterOverridden, isTrue);

            await rejectVideo();

            expect(cubit.state.status, VideoDetailStatus.ready);
          },
        );
      });
    });
  });
}
