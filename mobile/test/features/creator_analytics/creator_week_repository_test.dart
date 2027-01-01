// ABOUTME: Synthetic creator report examples, including private account changes.
// ABOUTME: Pins distinct remixer counts to visible current revisions.

import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/creator_week/creator_week_cubit.dart';
import 'package:openvine/features/creator_analytics/creator_week_repository.dart';
import 'package:openvine/repositories/remix_consent_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_responses_repository/video_responses_repository.dart';

class _Consent extends Mock implements RemixConsentRepository {}

class _Client extends Mock implements FunnelcakeApiClient {}

class _Responses extends Mock implements VideoResponsesRepository {}

String _hex(int value) => value.toRadixString(16).padLeft(64, '0');

void main() {
  final now = DateTime.utc(2026, 12, 30);
  final owner = _hex(1);
  final address = '34236:$owner:source';
  final week = CreatorWeek(
    start: DateTime.utc(2026, 12, 21),
    views: 77,
    viewers: 24,
    loops: 100,
    reactors: 8,
    reposters: 1,
    commenters: 4,
  );

  VideoStats row(int id, int author, {bool credit = true}) => VideoStats(
    id: _hex(id),
    pubkey: _hex(author),
    createdAt: now,
    kind: 34236,
    dTag: id == 11 ? 'source' : 'video-$id',
    title: '',
    thumbnail: '',
    videoUrl: 'https://example.com/$id.mp4',
    reactions: 0,
    comments: 0,
    reposts: 0,
    engagementScore: 0,
    eventTags: [
      if (id != 11 && credit) ['a', address, '', 'clip-source'],
    ],
  );

  final source = row(11, 1);
  final catalog = [
    source.toVideoEvent().copyWith(rawTags: const {'unique_viewers': '10'}),
  ];
  final remixes = [
    row(12, 2),
    row(13, 2),
    row(14, 3),
    row(15, 4),
    row(16, 1),
    row(17, 5),
  ];
  late List<VideoStats> visible;
  late _Client client;
  late _Responses responses;
  late CreatorWeekRepository repository;
  late CreatorWeekCubit cubit;
  late bool active;

  late _Consent consent;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    consent = _Consent();
    registerFallbackValue(source.toVideoEvent());
    when(() => consent.consentForVideo(any()))
        .thenAnswer((_) async => RemixConsent.allowed);
    client = _Client();
    responses = _Responses();
    active = true;
    visible = [source, ...remixes];
    List<VideoEvent> filter(List<VideoEvent> videos) =>
        videos.where((v) => v.pubkey != _hex(4)).toList();
    when(() => client.getCreatorWeek(pubkey: owner, now: now))
        .thenAnswer((_) async => week);
    when(() => client.getVideosByIds([source.id]))
        .thenAnswer((_) async => [source]);
    when(() => client.getVideosByCoordinates(any()))
        .thenAnswer((_) async => visible);
    when(
      () => responses.fetchRemixesOf(
        address,
        requireComplete: true,
        limit: FunnelcakeApiClient.maxVideosPerBulkRequest - 1,
        filter: filter,
      ),
    ).thenAnswer(
      (_) async => remixes.map((row) => row.toVideoEvent()).toList(),
    );
    repository = CreatorWeekRepository(
      client: client,
      consentForVideo: consent.consentForVideo,
      preferences: await SharedPreferences.getInstance(),
      fetchRemixesOf: responses.fetchRemixesOf,
      filter: filter,
    );
    cubit = CreatorWeekCubit(
      repository: repository,
      owner: owner,
      isOwner: () => active,
      loadedAt: now,
      catalog: catalog,
      complete: true,
    );
    addTearDown(cubit.close);
  });

  group('load', () {
    test(
      'suppresses duplicate badges on a later visit by this account',
      () async {
        await cubit.load();
        final next = await repository.claimMilestones(owner, cubit.state);
        expect(next.achievements, isEmpty);
        expect(next.week, week);
        expect(
          repository.preferences.getStringList(
            CreatorWeekRepository.milestoneKey(owner),
          ),
          ['tenViewers', 'hundredLoops'],
        );
      },
    );

    test(
      'revoked remix permission removes the count and prevents opening',
      () async {
        await cubit.load();
        when(() => consent.consentForVideo(any()))
            .thenAnswer((_) async => RemixConsent.blocked);
        expect(await cubit.verifyLatestRemix(), isNull);
        expect(cubit.state.remixers, 0);
      },
    );
    test(
      'refreshing the same thresholds shows each achievement once',
      () async {
        await cubit.load();
        await cubit.load();
        expect(cubit.state.week?.viewers, 24);
        expect(cubit.state.achievements, {
          CreatorAchievement.tenViewers,
          CreatorAchievement.hundredLoops,
        });
        expect(cubit.state.remixers, 3);
        expect(cubit.state.remixes.map((v) => v.id), [
          _hex(12),
          _hex(13),
          _hex(14),
          _hex(17),
        ]);
        expect((await cubit.verifyLatestRemix())?.id, _hex(12));
      },
    );

    test(
      'withholds withdrawn, blocked, self and uncredited remixes on open',
      () async {
        await cubit.load();
        visible = [
          source,
          row(14, 3),
          row(15, 4),
          row(16, 1),
          row(17, 5, credit: false),
        ];
        expect(await cubit.verifyLatestRemix(), isNull);
        expect(cubit.state.remixers, 1);
        visible.remove(source);
        expect(await cubit.verifyLatestRemix(), isNull);
        expect(cubit.state.remixers, 0);
        expect(cubit.state.tenViewers, isFalse);
        expect(cubit.state.week, week);
      },
    );

    test('discards pending facts after an account change', () async {
      final pending = cubit.load();
      active = false;
      await pending;
      expect(cubit.state.isEmpty, isTrue);
      expect(await cubit.verifyLatestRemix(), isNull);
    });

    test(
      'hides partial catalogs and missing activity without estimating',
      () async {
        when(() => client.getCreatorWeek(pubkey: owner, now: now))
            .thenAnswer((_) async => null);
        final report = await repository.load(
          owner: owner,
          now: now,
          catalog: catalog,
          complete: false,
        );
        expect(report.isEmpty, isTrue);
        final empty = await repository.load(
          owner: owner,
          now: now,
          catalog: [],
          complete: true,
        );
        expect(empty.isEmpty, isTrue);
        verifyNever(() => client.getVideosByIds(any()));
      },
    );

    test('keeps the week if current visibility is unavailable', () async {
      when(() => client.getVideosByCoordinates(any())).thenThrow(Exception());
      await cubit.load();
      expect(cubit.state.week, week);
      expect(cubit.state.remixes, isEmpty);
      expect(cubit.state.tenViewers, isFalse);
    });
  });
}
