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

/// The real draft storage, with writes that can fail as on a full disk.
class _DraftStorage extends DraftStorageService {
  _DraftStorage({
    required super.draftsDao,
    required super.clipsDao,
    required super.ownerPubkey,
  });

  bool failsToDelete = false;
  bool failsToClearTime = false;

  @override
  Future<void> deleteDraft(String id) async {
    if (failsToDelete) throw const FileSystemException('disk full');
    await super.deleteDraft(id);
  }

  @override
  Future<void> updateScheduledAt({
    required String draftId,
    DateTime? scheduledAt,
  }) async {
    if (failsToClearTime) throw const FileSystemException('disk full');
    await super.updateScheduledAt(draftId: draftId, scheduledAt: scheduledAt);
  }
}

void main() {
  final owner = testPubkeyFromSeed(1);
  final now = DateTime.utc(2026, 9, 22, 12);
  final publishAt = DateTime.utc(2026, 9, 24, 9);

  late Directory documents;
  late PathProviderPlatform originalPathProvider;
  late AppDatabase database;
  late _MockScheduleApiClient relay;
  late _DraftStorage drafts;
  late ScheduledPostsRepository repository;
  late ScheduledPostCoordinator coordinator;
  late StreamController<bool> foreground;
  late StreamController<void> reconnect;

  setUpAll(() => registerFallbackValue(_FakeEvent()));

  setUp(() {
    documents = Directory.systemTemp.createTempSync('scheduled_drafts_');
    File('${documents.path}/clip.mp4').writeAsBytesSync([0]);
    originalPathProvider = PathProviderPlatform.instance;
    PathProviderPlatform.instance = MockPathProviderPlatform()
      ..setApplicationDocumentsPath(documents.path);

    database = AppDatabase.test(NativeDatabase.memory());
    relay = _MockScheduleApiClient();
    drafts = _DraftStorage(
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
    foreground = StreamController<bool>.broadcast();
    reconnect = StreamController<void>.broadcast();
    coordinator = ScheduledPostCoordinator(
      repository: repository,
      broadcast: (event, {isRetry = false}) async =>
          EventPublishOutcome.published,
      recordPublish: (event, {uploadId}) async {},
      sign: ({required kind, required content, tags, createdAt}) async => null,
      draftService: drafts,
      appForegroundStream: foreground.stream,
      retryTriggerStream: reconnect.stream,
      currentPubkey: () => owner,
      now: () => now,
    );
  });

  tearDown(() async {
    await coordinator.dispose();
    await foreground.close();
    await reconnect.close();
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

  void acceptSchedules() => when(() => relay.schedule(any())).thenAnswer(
    (invocation) async => ScheduleSubmitAccepted(
      eventId: (invocation.positionalArguments.first as Event).id,
      publishAt: publishAt.millisecondsSinceEpoch ~/ 1000,
    ),
  );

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
      acceptSchedules();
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

  group('a scheduled draft that lost its post', () {
    void answerWith(ScheduledPostServerState state, {String? eventId}) =>
        when(() => relay.list()).thenAnswer(
          (_) async => ScheduleListLoaded([
            ScheduledPostServerEntry(
              eventId: eventId ?? 'e' * 64,
              kind: 34236,
              publishAt: publishAt.millisecondsSinceEpoch ~/ 1000,
              state: state,
              failureReason: '',
            ),
          ]),
        );

    /// Waits for a check that runs in the background to give the draft back.
    Future<void> untilDraftIsBack() => database.draftsDao
        .watchDraftById('lost')
        .firstWhere((row) => row!.publishStatus == PublishStatus.draft.name);

    setUp(() => saveDraft('lost', status: PublishStatus.scheduled));

    test('is a normal draft after the next launch', () async {
      when(
        () => relay.list(),
      ).thenAnswer((_) async => const ScheduleListLoaded([]));

      await coordinator.initialize();
      await untilDraftIsBack();

      expect(await listedDrafts(), equals(['lost']));
    });

    for (final (event, trigger) in [
      (
        'returning to the app',
        () => foreground
          ..add(false)
          ..add(true),
      ),
      ('a reconnect', () => reconnect.add(null)),
    ]) {
      test('is a normal draft after an offline launch and $event', () async {
        final launched = Completer<void>();
        when(() => relay.list()).thenAnswer((_) async {
          if (launched.isCompleted) return const ScheduleListLoaded([]);
          launched.complete();
          return const ScheduleListFailure('offline');
        });
        await coordinator.initialize();
        await launched.future;

        trigger();
        await untilDraftIsBack();

        expect(await listedDrafts(), equals(['lost']));
      });
    }

    test('stays scheduled until the relay lets go of its post', () async {
      answerWith(ScheduledPostServerState.schedule);
      await coordinator.sweep(force: true);
      expect(await listedDrafts(), isEmpty);
      expect(coordinator.serverOnlyPosts, hasLength(1));

      answerWith(ScheduledPostServerState.cancel);
      await coordinator.sweep(force: true);

      expect(await listedDrafts(), equals(['lost']));
      expect((await drafts.getDraftById('lost'))?.scheduledAt, isNull);
    });

    test('stays hidden if its post went live but deleting it failed', () async {
      acceptSchedules();
      final post = await schedulePost('lost');
      answerWith(ScheduledPostServerState.published, eventId: post.eventId);
      drafts.failsToDelete = true;

      await coordinator.sweep(force: true);

      expect(await repository.list(), isEmpty);
      expect(await listedDrafts(), isEmpty);
    });

    test('loses its time at the next check if this one is cut short', () async {
      when(
        () => relay.list(),
      ).thenAnswer((_) async => const ScheduleListLoaded([]));
      drafts.failsToClearTime = true;
      await coordinator.sweep(force: true);
      drafts.failsToClearTime = false;

      await coordinator.sweep(force: true);

      expect(await listedDrafts(), equals(['lost']));
      expect((await drafts.getDraftById('lost'))?.scheduledAt, isNull);
    });

    test('is not mistaken for a post scheduled during the check', () async {
      acceptSchedules();
      when(() => relay.list()).thenAnswer((_) async {
        await saveDraft('new');
        await schedulePost('new');
        await drafts.updatePublishStatus(
          draftId: 'new',
          status: PublishStatus.scheduled,
          requireScheduledPost: true,
        );
        return const ScheduleListLoaded([]);
      });

      await coordinator.sweep(force: true);

      expect(await listedDrafts(), equals(['lost']));
      expect(
        (await drafts.getDraftById('new'))?.publishStatus,
        equals(PublishStatus.scheduled),
      );
    });
  });
}
