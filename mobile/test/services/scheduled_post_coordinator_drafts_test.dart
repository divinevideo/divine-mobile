// ABOUTME: Checks with the real storage that the draft of a scheduled post
// ABOUTME: stays on a screen when the post is cancelled or its row is lost.

import 'dart:async';
import 'dart:io';

import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_sdk/event.dart';
import 'package:openvine/blocs/background_publish/background_publish_bloc.dart';
import 'package:openvine/blocs/drafts_library/drafts_library_bloc.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_publish/publish_result.dart';
import 'package:openvine/repositories/scheduled_posts_repository.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/schedule_api_client.dart';
import 'package:openvine/services/scheduled_post_coordinator.dart';
import 'package:openvine/services/video_publish/publish_error_kind.dart';
import 'package:openvine/services/video_publish/signed_event_relay_publisher.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

import '../helpers/test_pubkeys.dart';
import '../mocks/mock_path_provider_platform.dart';

class _MockScheduleApiClient extends Mock implements ScheduleApiClient {}

class _FakeEvent extends Fake implements Event {}

void main() {
  final owner = testPubkeyFromSeed(1);
  final now = DateTime.utc(2026, 9, 22, 12);
  final publishAt = DateTime.utc(2026, 9, 24, 9);

  late Directory documents;
  late PathProviderPlatform originalPathProvider;
  late AppDatabase database;
  late _MockScheduleApiClient relay;
  late DraftStorageService drafts;
  late ScheduledPostsRepository repository;
  late ScheduledPostCoordinator coordinator;

  setUpAll(() => registerFallbackValue(_FakeEvent()));

  setUp(() {
    documents = Directory.systemTemp.createTempSync('scheduled_drafts_');
    File('${documents.path}/clip.mp4').writeAsBytesSync([0]);
    originalPathProvider = PathProviderPlatform.instance;
    PathProviderPlatform.instance = MockPathProviderPlatform()
      ..setApplicationDocumentsPath(documents.path);

    database = AppDatabase.test(NativeDatabase.memory());
    relay = _MockScheduleApiClient();
    drafts = DraftStorageService(
      draftsDao: database.draftsDao,
      clipsDao: database.clipsDao,
      ownerPubkey: owner,
    );
    repository = ScheduledPostsRepository(
      dao: database.scheduledPostsDao,
      client: relay,
      ownerPubkey: owner,
      now: () => now,
    );
    coordinator = ScheduledPostCoordinator(
      repository: repository,
      broadcast: (event, {isRetry = false}) async =>
          EventPublishOutcome.published,
      recordPublish: (event, {uploadId}) async {},
      sign: ({required kind, required content, tags, createdAt}) async => null,
      draftService: drafts,
      appForegroundStream: const Stream<bool>.empty(),
      currentPubkey: () => owner,
      now: () => now,
    );
  });

  tearDown(() async {
    await coordinator.dispose();
    repository.dispose();
    await database.close();
    PathProviderPlatform.instance = originalPathProvider;
    documents.deleteSync(recursive: true);
  });

  Future<DivineVideoDraft> saveDraft(
    String id, {
    PublishStatus status = PublishStatus.publishing,
    String? sourceDraftId,
  }) async {
    final draft =
        DivineVideoDraft.create(
          id: id,
          clips: [
            DivineVideoClip(
              id: 'clip-$id',
              video: EditorVideo.file('${documents.path}/clip.mp4'),
              duration: const Duration(seconds: 6),
              recordedAt: now,
              originalAspectRatio: 1,
              targetAspectRatio: .square,
            ),
          ],
          title: 'Plants',
          description: '',
          hashtags: const {},
          selectedApproach: 'video',
        ).copyWith(
          publishStatus: status,
          scheduledAt: publishAt,
          sourceDraftId: sourceDraftId,
        );
    await drafts.saveDraft(draft);
    return draft;
  }

  /// Schedules a post for [draftId], as a publish does once its media is up.
  Future<PublishScheduled> schedulePost(String draftId) async {
    final event = Event(
      owner,
      34236,
      [
        ['d', draftId],
      ],
      '',
      createdAt: publishAt.millisecondsSinceEpoch ~/ 1000,
    );
    await repository.enqueue(event: event, draftId: draftId);
    await repository.submit(event.id);
    return PublishScheduled(
      eventId: event.id,
      publishAt: publishAt,
      submitted: true,
    );
  }

  /// The ids the Drafts list shows.
  Future<List<String>> listedDrafts() async {
    final library = DraftsLibraryBloc(draftStorageService: drafts)
      ..add(const DraftsLibraryLoadRequested());
    addTearDown(library.close);
    final loaded = await library.stream.firstWhere(
      (state) => state is DraftsLibraryLoaded,
    );
    return [
      for (final draft in (loaded as DraftsLibraryLoaded).listedDrafts!)
        draft.id,
    ];
  }

  group('a post scheduled while another upload runs', () {
    late BackgroundPublishBloc publishes;
    late Completer<PublishResult> otherUpload;

    setUp(() async {
      when(() => relay.schedule(any())).thenAnswer(
        (invocation) async => ScheduleSubmitAccepted(
          eventId: (invocation.positionalArguments.first as Event).id,
          publishAt: publishAt.millisecondsSinceEpoch ~/ 1000,
        ),
      );
      when(
        () => relay.cancel(any()),
      ).thenAnswer((_) async => const ScheduleCancelled());
      publishes = BackgroundPublishBloc(
        videoPublishServiceFactory: ({required onProgress}) =>
            throw UnimplementedError(),
        draftStorageService: drafts,
      );
      addTearDown(publishes.close);
      otherUpload = Completer<PublishResult>();
      publishes.add(
        BackgroundPublishRequested(
          draft: await saveDraft('other'),
          publishmentProcess: otherUpload.future,
        ),
      );
    });

    /// Publishes a copy of the draft `source` and hands it to the queue.
    Future<PublishScheduled> publishCopy() async {
      await saveDraft('source', status: PublishStatus.draft);
      final copy = await saveDraft('copy', sourceDraftId: 'source');
      final scheduled = await schedulePost('copy');
      publishes.add(
        BackgroundPublishRequested(
          draft: copy,
          publishmentProcess: Future.value(scheduled),
        ),
      );
      return scheduled;
    }

    Future<void> finishOtherUpload() async {
      final settled = publishes.stream.firstWhere(
        (state) => state.uploads.every((upload) => upload.draft.id != 'copy'),
      );
      otherUpload.complete(const PublishError(PublishErrorKind.interrupted));
      await settled;
    }

    test('stays out of the drafts until its time', () async {
      await publishCopy();

      await finishOtherUpload();

      expect(await listedDrafts(), isNot(contains('copy')));
      expect(
        (await drafts.getDraftById('copy'))?.publishStatus,
        equals(PublishStatus.scheduled),
      );
    });

    test('is a draft again after a cancel, whatever finishes later', () async {
      final scheduled = await publishCopy();
      expect(
        await coordinator.cancel(scheduled.eventId),
        equals(ScheduledPostActionOutcome.done),
      );

      await finishOtherUpload();

      expect(await listedDrafts(), contains('copy'));
      expect(await drafts.getDraftById('source'), isNull);
    });
  });
}
