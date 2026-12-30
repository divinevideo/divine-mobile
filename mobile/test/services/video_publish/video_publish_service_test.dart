// ABOUTME: Tests for VideoPublishService
// ABOUTME: Uses mocked dependencies to test publish flow without real uploads

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:db_client/db_client.dart' show ScheduledPost;
import 'package:flash_detector/flash_detector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart'
    show AspectRatio, AudioEvent, VideoStickerKind, VideoStickerRegion;
import 'package:nostr_sdk/event.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/exceptions/video_exceptions.dart';
import 'package:openvine/models/caption_mention.dart';
import 'package:openvine/models/challenge_recording_context.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/held_post_event.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/models/video_editor/caption_track.dart';
import 'package:openvine/models/video_editor/clip_flash_check.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/models/video_reply_context.dart';
import 'package:openvine/models/video_series_part.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/repositories/private_videos_repository.dart';
import 'package:openvine/repositories/scheduled_posts_repository.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/collaborator_invite_service.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/language_preference_service.dart';
import 'package:openvine/services/mention_resolution_service.dart';
import 'package:openvine/services/performance_monitoring_service.dart';
import 'package:openvine/services/schedule_api_client.dart';
import 'package:openvine/services/subtitle_service.dart';
import 'package:openvine/services/upload_manager.dart';
import 'package:openvine/services/video_event_publisher.dart';
import 'package:openvine/services/video_publish/draft_upload_materializer.dart';
import 'package:openvine/services/video_publish/publish_error_kind.dart';
import 'package:openvine/services/video_publish/publish_timeline.dart';
import 'package:openvine/services/video_publish/published_series_episode.dart'
    show AppendSeriesEpisode, SeriesEpisodeOutcome;
import 'package:openvine/services/video_publish/video_publish_service.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_pubkeys.dart';

// Mock classes
class MockUploadManager extends Mock implements UploadManager {}

class MockAuthService extends Mock implements AuthService {}

class MockVideoEventPublisher extends Mock implements VideoEventPublisher {}

class MockBlossomUploadService extends Mock implements BlossomUploadService {}

class MockDraftStorageService extends Mock implements DraftStorageService {}

class MockCollaboratorInviteService extends Mock
    implements CollaboratorInviteService {}

class MockMentionResolutionService extends Mock
    implements MentionResolutionService {}

class _MockPrivateVideosRepository extends Mock
    implements PrivateVideosRepository {}

class _MockScheduledPostsRepository extends Mock
    implements ScheduledPostsRepository {}

class _FakeEvent extends Fake implements Event {}

class _FakeChallenge extends Fake implements ChallengeRecordingContext {}

/// Captures what a publish would report to Firebase, without any Firebase.
class _MockDraftUploadMaterializer extends Mock
    implements DraftUploadMaterializer {}

class _FakePerformanceTrace implements PerformanceTrace {
  final Map<String, int> metrics = {};
  final Map<String, String> attributes = {};
  int stopCount = 0;

  @override
  void putAttribute(String attribute, String value) =>
      attributes[attribute] = value;

  @override
  void setMetric(String metric, int value) => metrics[metric] = value;

  @override
  Future<void> stop() async => stopCount++;
}

class _FakePerformanceMonitor implements PerformanceTraceMonitor {
  final List<String> startedOperations = [];
  final _FakePerformanceTrace trace = _FakePerformanceTrace();

  @override
  PerformanceTrace startOperationTrace(String traceName) {
    startedOperations.add(traceName);
    return trace;
  }
}

void main() {
  const descriptionMentionPubkey =
      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
  const overlayMentionPubkey = syntheticTestPubkey;
  const collaboratorPubkey = syntheticOtherTestPubkey;

  late MockUploadManager mockUploadManager;
  late _MockDraftUploadMaterializer mockDraftMaterializer;
  late MockAuthService mockAuthService;
  late MockVideoEventPublisher mockVideoEventPublisher;
  late MockBlossomUploadService mockBlossomService;
  late MockDraftStorageService mockDraftService;
  late MockCollaboratorInviteService mockCollaboratorInviteService;
  late MockMentionResolutionService mockMentionResolutionService;
  late _FakePerformanceMonitor fakePerformanceMonitor;
  late VideoPublishService service;
  // Whether the account may message only Divine, a protected minor.
  var dmRestricted = false;

  late List<double> progressChanges;

  setUpAll(() {
    registerFallbackValue(UploadStatus.pending);
    // Register fallback values for mocktail
    registerFallbackValue(Uint8List(0));
    registerFallbackValue(File(''));
    registerFallbackValue(
      DivineVideoDraft.create(
        clips: [_createTestClip()],
        title: 'Test',
        description: 'Test',
        hashtags: {},
        selectedApproach: 'test',
      ),
    );
    registerFallbackValue(_createPendingUpload(status: UploadStatus.pending));
    registerFallbackValue(_FakeEvent());
    registerFallbackValue(Duration.zero);
    registerFallbackValue(<VideoStickerRegion>[]);
    registerFallbackValue(<AudioEvent>[]);
  });

  setUp(() {
    dmRestricted = false;
    mockUploadManager = MockUploadManager();
    mockDraftMaterializer = _MockDraftUploadMaterializer();
    mockAuthService = MockAuthService();
    mockVideoEventPublisher = MockVideoEventPublisher();
    mockBlossomService = MockBlossomUploadService();
    mockDraftService = MockDraftStorageService();
    mockCollaboratorInviteService = MockCollaboratorInviteService();
    mockMentionResolutionService = MockMentionResolutionService();
    fakePerformanceMonitor = _FakePerformanceMonitor();

    progressChanges = [];

    // Default: the draft belongs to the signed-in account. The ownership guard
    // is exercised explicitly in the "account switch" group.
    when(
      () => mockDraftService.isDraftOwnedByAnotherAccount(any()),
    ).thenAnswer((_) async => false);

    // The materializer turns a draft into an uploadable file; its own
    // behaviour is covered by draft_upload_materializer_test.dart.
    when(
      () => mockDraftMaterializer.materialize(
        draft: any(named: 'draft'),
        unfinishedUploads: any(named: 'unfinishedUploads'),
        videoDuration: any(named: 'videoDuration'),
      ),
    ).thenAnswer(
      (_) async => (
        videoFile: File('/test/video.mp4'),
        videoWidth: 640,
        videoHeight: 480,
        videoDuration: const Duration(seconds: 6),
        transientRenderPaths: <String>{},
      ),
    );

    service = VideoPublishService(
      isDmRestricted: () => dmRestricted,
      draftMaterializer: mockDraftMaterializer,
      uploadManager: mockUploadManager,
      authService: mockAuthService,
      videoEventPublisher: mockVideoEventPublisher,
      blossomService: mockBlossomService,
      draftService: mockDraftService,
      collaboratorInviteService: mockCollaboratorInviteService,
      mentionResolutionService: mockMentionResolutionService,
      performanceMonitor: fakePerformanceMonitor,
      onProgressChanged: ({
        required double progress,
        required String draftId,
      }) => progressChanges.add(progress),
    );
  });

  group('device-only recordings', () {
    test(
      'rejects delivery before authentication, upload or publication',
      () async {
        final draft = _createTestDraft().copyWith(
          publishStatus: PublishStatus.localOnly,
        );
        expect(
          await service.publishVideo(draft: draft),
          const PublishError(PublishErrorKind.localOnly),
        );
        verifyZeroInteractions(mockUploadManager);
        verifyZeroInteractions(mockAuthService);
        verifyZeroInteractions(mockVideoEventPublisher);
        verifyZeroInteractions(mockBlossomService);
      },
    );
  });

  group('published draft recovery', () {
    test(
      'published recovery returns its exact event without uploading or signing',
      () async {
        final event = Event('a' * 64, 34236, [
          ['d', 'synthetic-video'],
        ], 'Already published');
        final body = jsonEncode(event.toJson());
        final draft = _createTestDraft().copyWith(
          publishStatus: PublishStatus.published,
          publishedVideoEvent: body,
        );
        final result = await service.publishVideo(draft: draft);
        expect(
          result,
          isA<PublishSuccess>().having(
            (result) => result.signedEventBody,
            'exact signed recovery',
            body,
          ),
        );
        verifyZeroInteractions(mockUploadManager);
        verifyZeroInteractions(mockAuthService);
        verifyZeroInteractions(mockVideoEventPublisher);
        verifyZeroInteractions(mockBlossomService);
      },
    );

    test(
      'retries a room notification without publishing the video again',
      () async {
        final pubkey = 'a' * 64;
        final event = Event(pubkey, 34236, [
          ['d', 'synthetic-video'],
        ], 'Already published');
        final draft =
            DivineVideoDraft.create(
              clips: _createTestDraft().clips,
              title: '',
              description: '',
              hashtags: const {},
              selectedApproach: 'video',
              collabRoomId: '0123456789abcdef0123456789abcdef',
            ).copyWith(
              publishStatus: PublishStatus.published,
              publishedVideoEvent: jsonEncode(event.toJson()),
            );
        when(() => mockAuthService.currentPublicKeyHex).thenReturn(pubkey);
        final notifications = <(String, String)>[];
        final recovery = VideoPublishService(
          uploadManager: mockUploadManager,
          authService: mockAuthService,
          videoEventPublisher: mockVideoEventPublisher,
          blossomService: mockBlossomService,
          draftService: mockDraftService,
          onProgressChanged: ({required draftId, required progress}) {},
          isDmRestricted: () => false,
          onCollabVideoPublished: (roomId, address) async {
            notifications.add((roomId, address));
            if (notifications.length == 1) {
              throw const FileSystemException('Busy');
            }
          },
        );

        final pending =
            await recovery.publishVideo(draft: draft) as PublishSuccess;
        expect(pending.collabRoomNotificationPending, isTrue);

        final delivered =
            await recovery.publishVideo(draft: draft) as PublishSuccess;
        expect(delivered.collabRoomNotificationPending, isFalse);
        expect(
          notifications,
          List.filled(2, (draft.collabRoomId, '34236:$pubkey:synthetic-video')),
        );
        verifyZeroInteractions(mockUploadManager);
        verifyZeroInteractions(mockVideoEventPublisher);
      },
    );
  });

  VideoPublishService retryService(
    Future<DivineVideoDraft> Function(DivineVideoDraft) render,
  ) => VideoPublishService(
    isDmRestricted: () => dmRestricted,
    draftMaterializer: mockDraftMaterializer,
    uploadManager: mockUploadManager,
    authService: mockAuthService,
    videoEventPublisher: mockVideoEventPublisher,
    blossomService: mockBlossomService,
    draftService: mockDraftService,
    rerenderDraft: render,
    onProgressChanged: ({required draftId, required progress}) {},
  );
  group('VideoPublishService', () {
    group('publishVideo', () {
      group('a question sticker', () {
        const question = VideoStickerRegion(
          kind: VideoStickerKind.question,
          target: '',
          centerX: 0.5,
          centerY: 0.5,
          width: 0.8,
          height: 0.3,
          label: 'Ask me anything',
        );
        DivineVideoDraft asking() => _createTestDraft().copyWith(
          finalRenderedClip: _createTestClip().copyWith(
            stickerRegions: const [question],
          ),
        );

        setUp(
          () => _setupSuccessfulPublish(
            mockAuthService: mockAuthService,
            mockUploadManager: mockUploadManager,
            mockDraftService: mockDraftService,
            mockVideoEventPublisher: mockVideoEventPublisher,
          ),
        );

        test('is refused for a protected minor, before anything is '
            'uploaded', () async {
          dmRestricted = true;

          final result = await service.publishVideo(draft: asking());

          expect(
            result,
            isA<PublishError>().having(
              (error) => error.kind,
              'kind',
              PublishErrorKind.questionStickerRestricted,
            ),
          );
          verifyZeroInteractions(mockUploadManager);
          verifyZeroInteractions(mockVideoEventPublisher);
        });

        test('posts for an account that is not restricted', () async {
          expect(
            await service.publishVideo(draft: asking()),
            isA<PublishSuccess>(),
          );
        });

        test('leaves a protected minor free to post without one', () async {
          dmRestricted = true;

          expect(
            await service.publishVideo(draft: _createTestDraft()),
            isA<PublishSuccess>(),
          );
        });
      });

      group('an RSVP sticker', () {
        const rsvp = VideoStickerRegion(
          kind: VideoStickerKind.rsvp,
          target: '',
          centerX: 0.5,
          centerY: 0.5,
          width: 0.8,
          height: 0.5,
          label: 'Skate session\n4084005600',
        );
        DivineVideoDraft planning() => _createTestDraft().copyWith(
          finalRenderedClip: _createTestClip().copyWith(
            stickerRegions: const [rsvp],
          ),
        );

        setUp(
          () => _setupSuccessfulPublish(
            mockAuthService: mockAuthService,
            mockUploadManager: mockUploadManager,
            mockDraftService: mockDraftService,
            mockVideoEventPublisher: mockVideoEventPublisher,
          ),
        );

        test('is refused for a protected minor, before anything is '
            'uploaded', () async {
          dmRestricted = true;

          final result = await service.publishVideo(draft: planning());

          expect(
            result,
            isA<PublishError>().having(
              (error) => error.kind,
              'kind',
              PublishErrorKind.rsvpStickerRestricted,
            ),
          );
          verifyZeroInteractions(mockUploadManager);
          verifyZeroInteractions(mockVideoEventPublisher);
        });

        test('posts for an account that is not restricted', () async {
          expect(
            await service.publishVideo(draft: planning()),
            isA<PublishSuccess>(),
          );
        });
      });

      test('never uploads source media after a legacy render is invalidated', () async {
        _setupSuccessfulPublish(
          mockAuthService: mockAuthService,
          mockUploadManager: mockUploadManager,
          mockDraftService: mockDraftService,
          mockVideoEventPublisher: mockVideoEventPublisher,
        );
        // getDraftsByPublishStatuses clears the old render before the startup
        // retry reaches this service, retaining its version and authored edits.
        final resumed = _createTestDraft(
          editorEditingParameters: {'blur': 2.0},
        ).copyWith(finalRenderVersion: 0, clearFinalRenderedClip: true);

        final result = await service.publishVideo(draft: resumed);

        expect(result, isA<PublishError>());
        verifyNever(() => mockUploadManager.findReusableUpload(any()));
        verifyNever(
          () => mockDraftMaterializer.materialize(
            draft: any(named: 'draft'),
            unfinishedUploads: any(named: 'unfinishedUploads'),
            videoDuration: any(named: 'videoDuration'),
          ),
        );
      });

      test('re-renders resumed drafts before reusing uploaded bytes', () async {
        _setupSuccessfulPublish(
          mockAuthService: mockAuthService,
          mockUploadManager: mockUploadManager,
          mockDraftService: mockDraftService,
          mockVideoEventPublisher: mockVideoEventPublisher,
        );
        final oldUpload = _createPendingUpload(
          status: UploadStatus.readyToPublish,
        );
        when(() => mockUploadManager.findReusableUpload('/test/video.mp4'))
            .thenReturn(oldUpload);
        final tempDir = Directory.systemTemp.createTempSync('retry_render_');
        addTearDown(() => tempDir.deleteSync(recursive: true));
        final freshFile = File('${tempDir.path}/fresh.mp4')
          ..writeAsBytesSync([0]);
        final freshClip = _createTestClip().copyWith(
          video: EditorVideo.file(freshFile.path),
        );
        final resumed = _createTestDraft().copyWith(finalRenderVersion: 0);
        var renders = 0;
        final retry = retryService((draft) async {
          renders++;
          expect(draft, same(resumed));
          return draft.copyWith(finalRenderedClip: freshClip);
        });

        // Seed the same service with a completed upload. Invalidating the
        // next draft must discard both this in-memory ID and the old path.
        expect(
          await retry.publishVideo(draft: _createTestDraft()),
          isA<PublishSuccess>(),
        );
        clearInteractions(mockUploadManager);
        clearInteractions(mockDraftService);

        final result = await retry.publishVideo(draft: resumed);

        expect(result, isA<PublishSuccess>());
        expect(renders, 1);
        verifyNever(
          () => mockUploadManager.findReusableUpload('/test/video.mp4'),
        );
        verify(() => mockUploadManager.findReusableUpload(freshFile.path))
            .called(1);
        final materialized =
            verify(
                  () => mockDraftMaterializer.materialize(
                    draft: captureAny(named: 'draft'),
                    unfinishedUploads: any(named: 'unfinishedUploads'),
                    videoDuration: any(named: 'videoDuration'),
                  ),
                ).captured.single
                as DivineVideoDraft;
        expect(materialized.finalRenderedClip, same(freshClip));
        expect(
          materialized.finalRenderVersion,
          DivineVideoDraft.currentFinalRenderVersion,
        );
        final saved =
            verify(() => mockDraftService.saveDraft(captureAny()))
                    .captured
                    .first
                as DivineVideoDraft;
        expect(saved.finalRenderedClip, same(freshClip));
      });

      test(
        'a failed retry render never reaches upload reuse or materialization',
        () async {
          _setupSuccessfulPublish(
            mockAuthService: mockAuthService,
            mockUploadManager: mockUploadManager,
            mockDraftService: mockDraftService,
            mockVideoEventPublisher: mockVideoEventPublisher,
          );
          final retry = retryService((draft) async {
            throw StateError('render failed');
          });

          final result = await retry.publishVideo(
            draft: _createTestDraft().copyWith(finalRenderVersion: 0),
          );

          expect(result, isA<PublishError>());
          verifyNever(() => mockUploadManager.findReusableUpload(any()));
          verifyNever(
            () => mockDraftMaterializer.materialize(
              draft: any(named: 'draft'),
              unfinishedUploads: any(named: 'unfinishedUploads'),
              videoDuration: any(named: 'videoDuration'),
            ),
          );
          final saved =
              verify(() => mockDraftService.saveDraft(captureAny()))
                      .captured
                      .single
                  as DivineVideoDraft;
          expect(saved.publishStatus, PublishStatus.failed);
          expect(saved.finalRenderVersion, 0);
        },
      );

      for (final renderFails in [false, true]) {
        test(
          'rejects an account switch during retry render (fails: $renderFails)',
          () async {
            _setupSuccessfulPublish(
              mockAuthService: mockAuthService,
              mockUploadManager: mockUploadManager,
              mockDraftService: mockDraftService,
              mockVideoEventPublisher: mockVideoEventPublisher,
            );
            var currentPubkey =
                'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
            when(() => mockAuthService.currentPublicKeyHex)
                .thenAnswer((_) => currentPubkey);
            final renderStarted = Completer<void>();
            final renderCompleted = Completer<DivineVideoDraft>();
            final retry = retryService((draft) {
              renderStarted.complete();
              return renderCompleted.future;
            });
            final legacyDraft = _createTestDraft().copyWith(
              finalRenderVersion: 0,
            );

            final publishing = retry.publishVideo(draft: legacyDraft);
            await renderStarted.future;
            currentPubkey = 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
            if (renderFails) {
              renderCompleted.completeError(StateError('render failed'));
            } else {
              renderCompleted.complete(
                legacyDraft.copyWith(finalRenderedClip: _createTestClip()),
              );
            }
            final result = await publishing;

            expect(result, const PublishError(PublishErrorKind.accountChanged));
            verifyNever(() => mockDraftService.saveDraft(any()));
            verifyZeroInteractions(mockUploadManager);
            verifyZeroInteractions(mockVideoEventPublisher);
          },
        );
      }

      test('returns error when user is not authenticated', () async {
        // Arrange
        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(() => mockDraftService.saveDraft(any())).thenAnswer((_) async {});

        final draft = _createTestDraft();

        // Act
        final result = await service.publishVideo(draft: draft);

        // Assert
        expect(result, isA<PublishError>());
        expect((result as PublishError).kind, PublishErrorKind.notSignedIn);
      });

      test('reports the publish breakdown as one performance trace', () async {
        _setupSuccessfulPublish(
          mockAuthService: mockAuthService,
          mockUploadManager: mockUploadManager,
          mockDraftService: mockDraftService,
          mockVideoEventPublisher: mockVideoEventPublisher,
        );

        await service.publishVideo(draft: _createTestDraft());

        expect(
          fakePerformanceMonitor.startedOperations,
          equals([publishTraceName]),
        );
        expect(
          fakePerformanceMonitor.trace.attributes['outcome'],
          equals('success'),
        );
        expect(
          fakePerformanceMonitor.trace.metrics,
          contains(publishTotalMetric),
        );
        expect(fakePerformanceMonitor.trace.stopCount, equals(1));
      });

      test('tags a failed publish with the error it ended on', () async {
        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(() => mockDraftService.saveDraft(any())).thenAnswer((_) async {});

        await service.publishVideo(draft: _createTestDraft());

        expect(
          fakePerformanceMonitor.trace.attributes['outcome'],
          equals('error:notSignedIn'),
        );
      });

      test('still reports a publish that threw its way out', () async {
        when(() => mockAuthService.isAuthenticated).thenReturn(true);
        when(
          () => mockDraftService.isDraftOwnedByAnotherAccount(any()),
        ).thenThrow(StateError('storage gone'));

        await expectLater(
          service.publishVideo(draft: _createTestDraft()),
          throwsStateError,
        );

        // A publish that escapes by exception is the one most worth seeing in
        // the console, and it must not land in the success distribution.
        expect(
          fakePerformanceMonitor.trace.attributes['outcome'],
          equals('threw'),
        );
        expect(fakePerformanceMonitor.trace.stopCount, equals(1));
      });

      test(
        'returns success and leaves the draft for the bloc to reclaim',
        () async {
          // Draft deletion and its file cleanup are BackgroundPublishBloc's job
          // and run after the success state is emitted — the video is already
          // live, so the caller must not wait on garbage collection (#6548).
          _setupSuccessfulPublish(
            mockAuthService: mockAuthService,
            mockUploadManager: mockUploadManager,
            mockDraftService: mockDraftService,
            mockVideoEventPublisher: mockVideoEventPublisher,
          );

          final draft = _createTestDraft();

          final result = await service.publishVideo(draft: draft);

          expect(result, isA<PublishSuccess>());
          verifyNever(() => mockDraftService.deleteDraft(any()));
        },
      );

      test(
        'leaves no room update pending when the published copy was not kept',
        () async {
          // No signed event came back, so nothing could be kept to retry the
          // room's update from. Reporting it pending would keep the copy,
          // still saved as publishing, and offer the live video again.
          _setupSuccessfulPublish(
            mockAuthService: mockAuthService,
            mockUploadManager: mockUploadManager,
            mockDraftService: mockDraftService,
            mockVideoEventPublisher: mockVideoEventPublisher,
            readyUpload: _createPendingUpload(
              status: UploadStatus.readyToPublish,
              videoId: 'room-video',
            ),
          );
          final notifications = <String>[];
          final roomService = VideoPublishService(
            uploadManager: mockUploadManager,
            authService: mockAuthService,
            videoEventPublisher: mockVideoEventPublisher,
            blossomService: mockBlossomService,
            draftService: mockDraftService,
            onProgressChanged: ({required draftId, required progress}) {},
            isDmRestricted: () => false,
            onCollabVideoPublished: (roomId, address) async {
              notifications.add(address);
              throw const FileSystemException('Busy');
            },
          );
          final draft = DivineVideoDraft.create(
            clips: _createTestDraft().clips,
            title: 'Together',
            description: '',
            hashtags: const {},
            selectedApproach: 'video',
            collabRoomId: '0123456789abcdef0123456789abcdef',
          );

          final result = await roomService.publishVideo(draft: draft);

          expect(notifications, hasLength(1));
          expect(
            result,
            isA<PublishSuccess>().having(
              (r) => r.collabRoomNotificationPending,
              'collabRoomNotificationPending',
              isFalse,
            ),
          );
        },
      );

      test('reports the published video d tag on success', () async {
        // The post-publish confirmation links to /video/<stableId> and
        // builds its share URL from this. Without it the success result
        // says a video exists but not which one.
        _setupSuccessfulPublish(
          mockAuthService: mockAuthService,
          mockUploadManager: mockUploadManager,
          mockDraftService: mockDraftService,
          mockVideoEventPublisher: mockVideoEventPublisher,
          readyUpload: _createPendingUpload(
            status: UploadStatus.readyToPublish,
            videoId: 'published-d-tag',
          ),
        );

        final result = await service.publishVideo(draft: _createTestDraft());

        expect(
          result,
          isA<PublishSuccess>().having(
            (r) => r.stableId,
            'stableId',
            equals('published-d-tag'),
          ),
        );
      });

      test('reports the confirmed event id on success', () async {
        // The post-publish crosspost suggestion addresses the exact event,
        // which the publisher records on the upload once relays confirm it.
        final eventId = 'e' * 64;
        _setupSuccessfulPublish(
          mockAuthService: mockAuthService,
          mockUploadManager: mockUploadManager,
          mockDraftService: mockDraftService,
          mockVideoEventPublisher: mockVideoEventPublisher,
        );
        var published = false;
        when(
          () => mockVideoEventPublisher.publishVideoEvent(
            allowVideoReuse: any(named: 'allowVideoReuse'),
            upload: any(named: 'upload'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            expirationTimestamp: any(named: 'expirationTimestamp'),
            allowAudioReuse: any(named: 'allowAudioReuse'),
            collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
            mentionedPubkeys: any(named: 'mentionedPubkeys'),
            inspiredByAddressableId: any(named: 'inspiredByAddressableId'),
            inspiredByRelayUrl: any(named: 'inspiredByRelayUrl'),
            inspiredByNpubs: any(named: 'inspiredByNpubs'),
            clipSourceCredits: any(named: 'clipSourceCredits'),
            selectedAudio: any(named: 'selectedAudio'),
            audioShareAttribution: any(named: 'audioShareAttribution'),
            selectedAudioEventId: any(named: 'selectedAudioEventId'),
            selectedAudioRelay: any(named: 'selectedAudioRelay'),
            language: any(named: 'language'),
            contentWarning: any(named: 'contentWarning'),
            thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
            replyContext: any(named: 'replyContext'),
            addReplyToFeed: any(named: 'addReplyToFeed'),
            textTrackRefs: any(named: 'textTrackRefs'),
            textTrackLang: any(named: 'textTrackLang'),
            onEventSigned: any(named: 'onEventSigned'),
            onPublishedEvent: any(named: 'onPublishedEvent'),
            onAudioReuseDegraded: any(named: 'onAudioReuseDegraded'),
          ),
        ).thenAnswer((_) async {
          published = true;
          return true;
        });
        final upload = _createPendingUpload(
          status: UploadStatus.readyToPublish,
        );
        when(() => mockUploadManager.getUpload(any())).thenAnswer(
          (_) => published ? upload.copyWith(nostrEventId: eventId) : upload,
        );

        final result = await service.publishVideo(draft: _createTestDraft());

        expect(
          result,
          isA<PublishSuccess>().having((r) => r.eventId, 'eventId', eventId),
        );
      });

      test('reports no d tag when the upload carried an empty one', () async {
        // An empty videoId is as unusable as a missing one — it would route
        // to `/video/` and share `divine.video/video/`. Reporting it as null
        // is what makes the confirmation fall back to the snackbar.
        _setupSuccessfulPublish(
          mockAuthService: mockAuthService,
          mockUploadManager: mockUploadManager,
          mockDraftService: mockDraftService,
          mockVideoEventPublisher: mockVideoEventPublisher,
          readyUpload: _createPendingUpload(
            status: UploadStatus.readyToPublish,
            videoId: '',
          ),
        );

        final result = await service.publishVideo(draft: _createTestDraft());

        expect(
          result,
          isA<PublishSuccess>().having((r) => r.stableId, 'stableId', isNull),
        );
      });

      test('holds the bar below 100% until the event lands', () async {
        // Arrange
        _setupSuccessfulPublish(
          mockAuthService: mockAuthService,
          mockUploadManager: mockUploadManager,
          mockDraftService: mockDraftService,
          mockVideoEventPublisher: mockVideoEventPublisher,
        );

        // Snapshot the bar at the moment the Nostr publish begins — signing
        // and broadcasting took ~2s on device, and the bar used to sit at
        // 100% for all of it.
        late List<double> beforeEvent;
        when(
          () => mockVideoEventPublisher.publishVideoEvent(
            allowVideoReuse: any(named: 'allowVideoReuse'),
            upload: any(named: 'upload'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            expirationTimestamp: any(named: 'expirationTimestamp'),
            allowAudioReuse: any(named: 'allowAudioReuse'),
            collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
            mentionedPubkeys: any(named: 'mentionedPubkeys'),
            inspiredByAddressableId: any(named: 'inspiredByAddressableId'),
            inspiredByRelayUrl: any(named: 'inspiredByRelayUrl'),
            inspiredByNpubs: any(named: 'inspiredByNpubs'),
            clipSourceCredits: any(named: 'clipSourceCredits'),
            selectedAudio: any(named: 'selectedAudio'),
            selectedAudioEventId: any(named: 'selectedAudioEventId'),
            selectedAudioRelay: any(named: 'selectedAudioRelay'),
            language: any(named: 'language'),
            contentWarning: any(named: 'contentWarning'),
            thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
            replyContext: any(named: 'replyContext'),
            addReplyToFeed: any(named: 'addReplyToFeed'),
            textTrackRefs: any(named: 'textTrackRefs'),
            textTrackLang: any(named: 'textTrackLang'),
            onEventSigned: any(named: 'onEventSigned'),
            onPublishedEvent: any(named: 'onPublishedEvent'),
            onAudioReuseDegraded: any(named: 'onAudioReuseDegraded'),
          ),
        ).thenAnswer((invocation) async {
          beforeEvent = List<double>.of(progressChanges);
          // Standing in for the publisher: it reports back once the event is
          // signed, part-way through a phase that measured ~1.5s on device.
          // This pins the service's end of the contract — that it passes a
          // callback which moves the bar to the signing step. The publisher's
          // own forwarding is mocked out here.
          (invocation.namedArguments[#onEventSigned] as void Function()?)
              ?.call();
          return true;
        });

        // Act
        final result = await service.publishVideo(draft: _createTestDraft());

        // Assert
        expect(result, isA<PublishSuccess>());
        expect(beforeEvent, isNotEmpty);
        for (final value in beforeEvent) {
          expect(
            value,
            lessThan(1.0),
            reason: 'bar reported done while the event was still unpublished',
          );
        }
        expect(progressChanges.last, equals(1.0));
        expect(
          progressChanges,
          contains(0.92),
          reason: 'the signing step never reached the bar',
        );
        for (var i = 1; i < progressChanges.length; i++) {
          expect(
            progressChanges[i],
            greaterThanOrEqualTo(progressChanges[i - 1]),
            reason: 'progress went backwards: $progressChanges',
          );
        }
      });

      // The media is already uploaded when the sound's terms block the post, so
      // the user used to be told to check their relay settings for a problem no
      // relay setting can fix.
      //
      // The id is deliberately one that collides with the substring matcher
      // (`404` is valid hex): classifying by message instead of by type would
      // yield `serverNotFound`, so this also pins the type-first ordering in
      // `_classifyError`.
      test('reports a withheld sound as its own kind, not a relay '
          'failure', () async {
        _setupSuccessfulPublish(
          mockAuthService: mockAuthService,
          mockUploadManager: mockUploadManager,
          mockDraftService: mockDraftService,
          mockVideoEventPublisher: mockVideoEventPublisher,
        );
        _stubPublishVideoEventThrows(
          mockVideoEventPublisher,
          AudioReuseNotPermittedException('404${'b' * 61}'),
        );

        final result = await service.publishVideo(draft: _createTestDraft());

        expect(
          result,
          isA<PublishError>()
              .having(
                (error) => error.kind,
                'kind',
                PublishErrorKind.audioReuseNotPermitted,
              )
              .having((error) => error.rawFallback, 'rawFallback', isNull),
        );
      });

      test(
        'reports an account restriction as terminal publish failure',
        () async {
          _setupSuccessfulPublish(
            mockAuthService: mockAuthService,
            mockUploadManager: mockUploadManager,
            mockDraftService: mockDraftService,
            mockVideoEventPublisher: mockVideoEventPublisher,
          );
          _stubPublishVideoEventThrows(
            mockVideoEventPublisher,
            const AccountRestrictedPublishException(
              reason: 'blocked: pubkey is suspended',
              source: AccountRestrictionSource.rest,
            ),
          );

          final result = await service.publishVideo(draft: _createTestDraft());

          expect(
            result,
            isA<PublishError>().having(
              (error) => error.kind,
              'kind',
              PublishErrorKind.accountRestricted,
            ),
          );
        },
      );

      group('caption publishing', () {
        const overlayTrack = CaptionTrack(
          presetId: 'classic',
          languageTag: 'de-CH',
          cues: [
            CaptionCue(
              id: 'cue-0',
              text: 'Hallo.',
              start: Duration.zero,
              end: Duration(seconds: 1),
            ),
          ],
        );

        Map<String, dynamic> editingParamsFor(CaptionTrack track) => {
          'meta': {'captions': track.toJson()},
        };

        test(
          'uploads VTT, publishes 39307, and passes text-track refs',
          () async {
            _setupSuccessfulPublish(
              mockAuthService: mockAuthService,
              mockUploadManager: mockUploadManager,
              mockDraftService: mockDraftService,
              mockVideoEventPublisher: mockVideoEventPublisher,
            );
            when(
              () => mockBlossomService.uploadSubtitleVtt(
                bytes: any(named: 'bytes'),
              ),
            ).thenAnswer(
              (_) async => const BlossomUploadResult(
                success: true,
                url: 'https://media.divine.video/vtt123',
              ),
            );
            when(
              () => mockVideoEventPublisher.publishSubtitleTrack(
                vineId: any(named: 'vineId'),
                vttContent: any(named: 'vttContent'),
                blossomUrl: any(named: 'blossomUrl'),
                lang: any(named: 'lang'),
              ),
            ).thenAnswer((_) async => '39307:pk:subtitles:test_video_id');

            final result = await service.publishVideo(
              draft: _createTestDraft(
                editorEditingParameters: editingParamsFor(overlayTrack),
              ),
            );

            expect(result, isA<PublishSuccess>());
            // The 39307 targets the upload's vineId with the bare language.
            final vtt = verify(
              () => mockVideoEventPublisher.publishSubtitleTrack(
                vineId: 'test_video_id',
                vttContent: captureAny(named: 'vttContent'),
                blossomUrl: 'https://media.divine.video/vtt123',
                lang: 'de',
              ),
            ).captured.single;
            // The feed hides a marked track, and these are in no picture.
            expect(SubtitleService.isBurnedIn(vtt as String), isFalse);
            final captured = verify(
              () => _verifyPublishVideoEvent(
                mockVideoEventPublisher,
                textTrackRefs: captureAny(named: 'textTrackRefs'),
                textTrackLang: captureAny(named: 'textTrackLang'),
              ),
            ).captured;
            expect(
              captured.first,
              equals([
                'https://media.divine.video/vtt123',
                '39307:pk:subtitles:test_video_id',
              ]),
            );
            expect(captured.last, equals('de'));
          },
        );

        test(
          'publishes the video without refs when the VTT upload fails',
          () async {
            _setupSuccessfulPublish(
              mockAuthService: mockAuthService,
              mockUploadManager: mockUploadManager,
              mockDraftService: mockDraftService,
              mockVideoEventPublisher: mockVideoEventPublisher,
            );
            when(
              () => mockBlossomService.uploadSubtitleVtt(
                bytes: any(named: 'bytes'),
              ),
            ).thenAnswer(
              (_) async => const BlossomUploadResult(
                success: false,
                errorMessage: 'boom',
              ),
            );

            final result = await service.publishVideo(
              draft: _createTestDraft(
                editorEditingParameters: editingParamsFor(overlayTrack),
              ),
            );

            expect(result, isA<PublishSuccess>());
            verifyNever(
              () => mockVideoEventPublisher.publishSubtitleTrack(
                vineId: any(named: 'vineId'),
                vttContent: any(named: 'vttContent'),
                blossomUrl: any(named: 'blossomUrl'),
                lang: any(named: 'lang'),
              ),
            );
            final captured = verify(
              () => _verifyPublishVideoEvent(
                mockVideoEventPublisher,
                textTrackRefs: captureAny(named: 'textTrackRefs'),
                textTrackLang: any(named: 'textTrackLang'),
              ),
            ).captured;
            expect(captured.single, isEmpty);
          },
        );

        test(
          'publishes without refs when the VTT upload never completes',
          () async {
            _setupSuccessfulPublish(
              mockAuthService: mockAuthService,
              mockUploadManager: mockUploadManager,
              mockDraftService: mockDraftService,
              mockVideoEventPublisher: mockVideoEventPublisher,
            );
            // A stalled Dio upload never resolves; the bounded deadline must
            // still let the primary video publish proceed without caption refs.
            when(
              () => mockBlossomService.uploadSubtitleVtt(
                bytes: any(named: 'bytes'),
              ),
            ).thenAnswer((_) => Completer<BlossomUploadResult>().future);

            final boundedService = VideoPublishService(
              isDmRestricted: () => dmRestricted,
              draftMaterializer: mockDraftMaterializer,
              uploadManager: mockUploadManager,
              authService: mockAuthService,
              videoEventPublisher: mockVideoEventPublisher,
              blossomService: mockBlossomService,
              draftService: mockDraftService,
              collaboratorInviteService: mockCollaboratorInviteService,
              mentionResolutionService: mockMentionResolutionService,
              subtitlePublishTimeout: const Duration(milliseconds: 20),
              onProgressChanged: ({
                required double progress,
                required String draftId,
              }) => progressChanges.add(progress),
            );

            final result = await boundedService.publishVideo(
              draft: _createTestDraft(
                editorEditingParameters: editingParamsFor(overlayTrack),
              ),
            );

            expect(result, isA<PublishSuccess>());
            verifyNever(
              () => mockVideoEventPublisher.publishSubtitleTrack(
                vineId: any(named: 'vineId'),
                vttContent: any(named: 'vttContent'),
                blossomUrl: any(named: 'blossomUrl'),
                lang: any(named: 'lang'),
              ),
            );
            final captured = verify(
              () => _verifyPublishVideoEvent(
                mockVideoEventPublisher,
                textTrackRefs: captureAny(named: 'textTrackRefs'),
                textTrackLang: any(named: 'textTrackLang'),
              ),
            ).captured;
            expect(captured.single, isEmpty);
          },
        );

        test(
          'passes the uploaded VTT URL when subtitle event publish times out',
          () async {
            _setupSuccessfulPublish(
              mockAuthService: mockAuthService,
              mockUploadManager: mockUploadManager,
              mockDraftService: mockDraftService,
              mockVideoEventPublisher: mockVideoEventPublisher,
            );
            when(
              () => mockBlossomService.uploadSubtitleVtt(
                bytes: any(named: 'bytes'),
              ),
            ).thenAnswer(
              (_) async => const BlossomUploadResult(
                success: true,
                url: 'https://media.divine.video/vtt123',
              ),
            );
            when(
              () => mockVideoEventPublisher.publishSubtitleTrack(
                vineId: any(named: 'vineId'),
                vttContent: any(named: 'vttContent'),
                blossomUrl: any(named: 'blossomUrl'),
                lang: any(named: 'lang'),
              ),
            ).thenAnswer((_) => Completer<String?>().future);

            final boundedService = VideoPublishService(
              isDmRestricted: () => dmRestricted,
              draftMaterializer: mockDraftMaterializer,
              uploadManager: mockUploadManager,
              authService: mockAuthService,
              videoEventPublisher: mockVideoEventPublisher,
              blossomService: mockBlossomService,
              draftService: mockDraftService,
              collaboratorInviteService: mockCollaboratorInviteService,
              mentionResolutionService: mockMentionResolutionService,
              subtitlePublishTimeout: const Duration(milliseconds: 20),
              onProgressChanged: ({
                required double progress,
                required String draftId,
              }) => progressChanges.add(progress),
            );

            final result = await boundedService.publishVideo(
              draft: _createTestDraft(
                editorEditingParameters: editingParamsFor(overlayTrack),
              ),
            );

            expect(result, isA<PublishSuccess>());
            final captured = verify(
              () => _verifyPublishVideoEvent(
                mockVideoEventPublisher,
                textTrackRefs: captureAny(named: 'textTrackRefs'),
                textTrackLang: any(named: 'textTrackLang'),
              ),
            ).captured;
            expect(
              captured.single,
              equals(['https://media.divine.video/vtt123']),
            );
          },
        );

        test(
          'passes the uploaded VTT URL when subtitle event publish throws',
          () async {
            _setupSuccessfulPublish(
              mockAuthService: mockAuthService,
              mockUploadManager: mockUploadManager,
              mockDraftService: mockDraftService,
              mockVideoEventPublisher: mockVideoEventPublisher,
            );
            when(
              () => mockBlossomService.uploadSubtitleVtt(
                bytes: any(named: 'bytes'),
              ),
            ).thenAnswer(
              (_) async => const BlossomUploadResult(
                success: true,
                url: 'https://media.divine.video/vtt123',
              ),
            );
            when(
              () => mockVideoEventPublisher.publishSubtitleTrack(
                vineId: any(named: 'vineId'),
                vttContent: any(named: 'vttContent'),
                blossomUrl: any(named: 'blossomUrl'),
                lang: any(named: 'lang'),
              ),
            ).thenThrow(StateError('relay unavailable'));

            final result = await service.publishVideo(
              draft: _createTestDraft(
                editorEditingParameters: editingParamsFor(overlayTrack),
              ),
            );

            expect(result, isA<PublishSuccess>());
            final captured = verify(
              () => _verifyPublishVideoEvent(
                mockVideoEventPublisher,
                textTrackRefs: captureAny(named: 'textTrackRefs'),
                textTrackLang: any(named: 'textTrackLang'),
              ),
            ).captured;
            expect(
              captured.single,
              equals(['https://media.divine.video/vtt123']),
            );
          },
        );

        test('publishes CC for burned-in caption tracks too', () async {
          _setupSuccessfulPublish(
            mockAuthService: mockAuthService,
            mockUploadManager: mockUploadManager,
            mockDraftService: mockDraftService,
            mockVideoEventPublisher: mockVideoEventPublisher,
          );
          when(
            () => mockBlossomService.uploadSubtitleVtt(
              bytes: any(named: 'bytes'),
            ),
          ).thenAnswer(
            (_) async => const BlossomUploadResult(
              success: true,
              url: 'https://media.divine.video/vtt123',
            ),
          );
          when(
            () => mockVideoEventPublisher.publishSubtitleTrack(
              vineId: any(named: 'vineId'),
              vttContent: any(named: 'vttContent'),
              blossomUrl: any(named: 'blossomUrl'),
              lang: any(named: 'lang'),
            ),
          ).thenAnswer((_) async => '39307:pk:subtitles:test_video_id');

          final result = await service.publishVideo(
            draft: _createTestDraft(
              editorEditingParameters: editingParamsFor(
                overlayTrack.copyWith(burnIn: true),
              ),
            ),
          );

          expect(result, isA<PublishSuccess>());
          final uploaded = verify(
            () => mockBlossomService.uploadSubtitleVtt(
              bytes: captureAny(named: 'bytes'),
            ),
          ).captured.single;
          // Marked, so the feed does not show them over the ones in the video.
          expect(
            SubtitleService.isBurnedIn(utf8.decode(uploaded as Uint8List)),
            isTrue,
          );
        });

        test('publishes no CC when there are no cues', () async {
          _setupSuccessfulPublish(
            mockAuthService: mockAuthService,
            mockUploadManager: mockUploadManager,
            mockDraftService: mockDraftService,
            mockVideoEventPublisher: mockVideoEventPublisher,
          );

          final result = await service.publishVideo(
            draft: _createTestDraft(
              editorEditingParameters: editingParamsFor(
                const CaptionTrack(
                  burnIn: true,
                  presetId: 'pop',
                  languageTag: 'en-US',
                ),
              ),
            ),
          );

          expect(result, isA<PublishSuccess>());
          verifyNever(
            () => mockBlossomService.uploadSubtitleVtt(
              bytes: any(named: 'bytes'),
            ),
          );
        });
      });

      test(
        'publishes a stop-motion draft whose clips.first has no rendered mp4',
        () async {
          // Regression: the publish flow used to read clips.first.requireVideo
          // for a log line, which threw StateError for a frames-only
          // stop-motion clip and aborted the whole publish. The rendered mp4
          // lives in finalRenderedClip, and the upload path already prefers it.
          _setupSuccessfulPublish(
            mockAuthService: mockAuthService,
            mockUploadManager: mockUploadManager,
            mockDraftService: mockDraftService,
            mockVideoEventPublisher: mockVideoEventPublisher,
          );

          final draft = DivineVideoDraft.create(
            clips: [_createStopMotionClip()],
            title: 'Stop Motion',
            description: 'Test',
            hashtags: {'test'},
            selectedApproach: 'test',
            id: 'stop_motion_draft_id',
            finalRenderedClip: _createTestClip(),
          );

          final result = await service.publishVideo(draft: draft);

          expect(result, isA<PublishSuccess>());
        },
      );

      test(
        'returns error and does not publish when upload has no CDN thumbnail',
        () async {
          // Arrange
          _setupSuccessfulPublish(
            mockAuthService: mockAuthService,
            mockUploadManager: mockUploadManager,
            mockDraftService: mockDraftService,
            mockVideoEventPublisher: mockVideoEventPublisher,
            readyUpload: _createPendingUpload(
              status: UploadStatus.readyToPublish,
              thumbnailPath: null,
            ),
          );

          final draft = _createTestDraft();

          // Act
          final result = await service.publishVideo(draft: draft);

          // Assert
          expect(result, isA<PublishError>());
          expect(
            (result as PublishError).kind,
            PublishErrorKind.thumbnailFailed,
          );
          verifyNever(
            () => mockVideoEventPublisher.publishVideoEvent(
              allowVideoReuse: any(named: 'allowVideoReuse'),
              upload: any(named: 'upload'),
              title: any(named: 'title'),
              description: any(named: 'description'),
              hashtags: any(named: 'hashtags'),
              expirationTimestamp: any(named: 'expirationTimestamp'),
              allowAudioReuse: any(named: 'allowAudioReuse'),
              collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
              mentionedPubkeys: any(named: 'mentionedPubkeys'),
              inspiredByAddressableId: any(named: 'inspiredByAddressableId'),
              inspiredByRelayUrl: any(named: 'inspiredByRelayUrl'),
              inspiredByNpubs: any(named: 'inspiredByNpubs'),
              clipSourceCredits: any(named: 'clipSourceCredits'),
              selectedAudio: any(named: 'selectedAudio'),
              selectedAudioEventId: any(named: 'selectedAudioEventId'),
              selectedAudioRelay: any(named: 'selectedAudioRelay'),
              language: any(named: 'language'),
              contentWarning: any(named: 'contentWarning'),
              thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
              replyContext: any(named: 'replyContext'),
              addReplyToFeed: any(named: 'addReplyToFeed'),
              onEventSigned: any(named: 'onEventSigned'),
              onPublishedEvent: any(named: 'onPublishedEvent'),
              onAudioReuseDegraded: any(named: 'onAudioReuseDegraded'),
            ),
          );
        },
      );

      test(
        'passes picked caption mentions through as selected bindings',
        () async {
          // The picker exists to disambiguate: without the binding reaching
          // the resolver, an ambiguous display name produces no p tag at all.
          _setupSuccessfulPublish(
            mockAuthService: mockAuthService,
            mockUploadManager: mockUploadManager,
            mockDraftService: mockDraftService,
            mockVideoEventPublisher: mockVideoEventPublisher,
          );
          when(
            () => mockMentionResolutionService.resolveTextMentions(
              rawText: any(named: 'rawText'),
              selectedMentions: any(named: 'selectedMentions'),
              currentUserPubkey: any(named: 'currentUserPubkey'),
            ),
          ).thenAnswer(
            (_) async => const MentionResolutionResult(
              canonicalText: '',
              resolvedPubkeys: [descriptionMentionPubkey],
              unresolvedTokens: [],
            ),
          );

          final draft = _createTestDraft(
            description: 'dedicated to @OG-AB',
            captionMentions: const [
              CaptionMention(
                display: 'OG-AB',
                pubkey: descriptionMentionPubkey,
                start: 14,
                end: 20,
              ),
            ],
          );

          final result = await service.publishVideo(draft: draft);
          expect(result, isA<PublishSuccess>());

          final captured =
              verify(
                    () => mockMentionResolutionService.resolveTextMentions(
                      rawText: any(named: 'rawText'),
                      selectedMentions: captureAny(named: 'selectedMentions'),
                      currentUserPubkey: any(named: 'currentUserPubkey'),
                    ),
                  ).captured.single
                  as List<MentionBinding>;

          expect(
            captured,
            equals(const [
              MentionBinding(
                display: 'OG-AB',
                pubkey: descriptionMentionPubkey,
                start: 14,
                end: 20,
              ),
            ]),
          );
        },
      );

      test(
        'resolves mentions from description and text overlays before publishing',
        () async {
          _setupSuccessfulPublish(
            mockAuthService: mockAuthService,
            mockUploadManager: mockUploadManager,
            mockDraftService: mockDraftService,
            mockVideoEventPublisher: mockVideoEventPublisher,
          );
          when(
            () => mockMentionResolutionService.resolveTextMentions(
              rawText: any(named: 'rawText'),
              currentUserPubkey: any(named: 'currentUserPubkey'),
            ),
          ).thenAnswer((invocation) async {
            final rawText = invocation.namedArguments[#rawText] as String;
            expect(rawText, contains('caption from @alice'));
            expect(rawText, contains('overlay by @bob'));

            return const MentionResolutionResult(
              canonicalText: '',
              resolvedPubkeys: [
                descriptionMentionPubkey,
                overlayMentionPubkey,
                collaboratorPubkey,
              ],
              unresolvedTokens: [],
            );
          });

          final draft = _createTestDraft(
            description: 'caption from @alice',
            collaboratorPubkeys: {collaboratorPubkey},
            editorStateHistory: {
              'position': 0,
              'references': {
                'text-layer-1': TextLayer(
                  id: 'text-layer-1',
                  text: 'overlay by @bob',
                ).toMap(),
              },
              'history': [
                {
                  'layers': [
                    {'id': 'text-layer-1'},
                  ],
                },
              ],
            },
          );

          final result = await service.publishVideo(draft: draft);

          expect(result, isA<PublishSuccess>());
          verify(
            () => mockVideoEventPublisher.publishVideoEvent(
              allowVideoReuse: any(named: 'allowVideoReuse'),
              upload: any(named: 'upload'),
              title: any(named: 'title'),
              description: 'caption from @alice',
              hashtags: any(named: 'hashtags'),
              expirationTimestamp: any(named: 'expirationTimestamp'),
              allowAudioReuse: any(named: 'allowAudioReuse'),
              collaboratorPubkeys: [collaboratorPubkey],
              mentionedPubkeys: const [
                descriptionMentionPubkey,
                overlayMentionPubkey,
              ],
              inspiredByAddressableId: any(named: 'inspiredByAddressableId'),
              inspiredByRelayUrl: any(named: 'inspiredByRelayUrl'),
              inspiredByNpubs: any(named: 'inspiredByNpubs'),
              clipSourceCredits: any(named: 'clipSourceCredits'),
              selectedAudio: any(named: 'selectedAudio'),
              selectedAudioEventId: any(named: 'selectedAudioEventId'),
              selectedAudioRelay: any(named: 'selectedAudioRelay'),
              language: any(named: 'language'),
              contentWarning: any(named: 'contentWarning'),
              thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
              replyContext: any(named: 'replyContext'),
              addReplyToFeed: any(named: 'addReplyToFeed'),
              onEventSigned: any(named: 'onEventSigned'),
              onPublishedEvent: any(named: 'onPublishedEvent'),
              onAudioReuseDegraded: any(named: 'onAudioReuseDegraded'),
            ),
          ).called(1);
        },
      );

      test(
        'resolves text overlay mentions only from current editor history item',
        () async {
          _setupSuccessfulPublish(
            mockAuthService: mockAuthService,
            mockUploadManager: mockUploadManager,
            mockDraftService: mockDraftService,
            mockVideoEventPublisher: mockVideoEventPublisher,
          );
          when(
            () => mockMentionResolutionService.resolveTextMentions(
              rawText: any(named: 'rawText'),
              currentUserPubkey: any(named: 'currentUserPubkey'),
            ),
          ).thenAnswer((invocation) async {
            final rawText = invocation.namedArguments[#rawText] as String;
            expect(rawText, contains('current @newmention'));
            expect(rawText, isNot(contains('deleted @oldmention')));

            return const MentionResolutionResult(
              canonicalText: '',
              resolvedPubkeys: [overlayMentionPubkey],
              unresolvedTokens: [],
            );
          });

          final draft = _createTestDraft(
            description: '',
            editorStateHistory: {
              'position': 1,
              'references': {
                'deleted-layer': TextLayer(
                  id: 'deleted-layer',
                  text: 'deleted @oldmention',
                ).toMap(),
                'current-layer': TextLayer(
                  id: 'current-layer',
                  text: 'current @newmention',
                ).toMap(),
              },
              'history': [
                {
                  'layers': [
                    {'id': 'deleted-layer'},
                  ],
                },
                {
                  'layers': [
                    {'id': 'current-layer'},
                  ],
                },
              ],
            },
          );

          final result = await service.publishVideo(draft: draft);

          expect(result, isA<PublishSuccess>());
          verify(
            () => mockVideoEventPublisher.publishVideoEvent(
              allowVideoReuse: any(named: 'allowVideoReuse'),
              upload: any(named: 'upload'),
              title: any(named: 'title'),
              description: '',
              hashtags: any(named: 'hashtags'),
              expirationTimestamp: any(named: 'expirationTimestamp'),
              allowAudioReuse: any(named: 'allowAudioReuse'),
              collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
              mentionedPubkeys: const [overlayMentionPubkey],
              inspiredByAddressableId: any(named: 'inspiredByAddressableId'),
              inspiredByRelayUrl: any(named: 'inspiredByRelayUrl'),
              inspiredByNpubs: any(named: 'inspiredByNpubs'),
              clipSourceCredits: any(named: 'clipSourceCredits'),
              selectedAudio: any(named: 'selectedAudio'),
              selectedAudioEventId: any(named: 'selectedAudioEventId'),
              selectedAudioRelay: any(named: 'selectedAudioRelay'),
              language: any(named: 'language'),
              contentWarning: any(named: 'contentWarning'),
              thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
              replyContext: any(named: 'replyContext'),
              addReplyToFeed: any(named: 'addReplyToFeed'),
              onEventSigned: any(named: 'onEventSigned'),
              onPublishedEvent: any(named: 'onPublishedEvent'),
              onAudioReuseDegraded: any(named: 'onAudioReuseDegraded'),
            ),
          ).called(1);
        },
      );

      test('adds the flashing lights warning for a flashing effect, also for '
          'a draft posted straight from the library', () async {
        _setupSuccessfulPublish(
          mockAuthService: mockAuthService,
          mockUploadManager: mockUploadManager,
          mockDraftService: mockDraftService,
          mockVideoEventPublisher: mockVideoEventPublisher,
        );

        final result = await service.publishVideo(
          draft: _createTestDraft(
            editorEditingParameters: {
              'meta': {
                VideoEditorConstants.effectsStateHistoryKey: [
                  const VideoEffect.strobe().toMap(),
                ],
              },
            },
          ),
        );

        expect(result, isA<PublishSuccess>());
        final captured = verify(
          () => _verifyPublishVideoEvent(
            mockVideoEventPublisher,
            textTrackRefs: any(named: 'textTrackRefs'),
            textTrackLang: any(named: 'textTrackLang'),
            contentWarning: captureAny(named: 'contentWarning'),
          ),
        ).captured;
        expect(captured.single, ContentLabel.flashingLights.value);
      });

      group('flash check', () {
        setUp(() {
          _setupSuccessfulPublish(
            mockAuthService: mockAuthService,
            mockUploadManager: mockUploadManager,
            mockDraftService: mockDraftService,
            mockVideoEventPublisher: mockVideoEventPublisher,
          );
        });

        test('posts the draft the check returns, with the flashing lights '
            'warning and the check kept on the draft', () async {
          const flagged = ClipFlashCheck(kind: FlashKind.general);
          final measured = <DivineVideoDraft>[];
          final measuring = VideoPublishService(
            isDmRestricted: () => dmRestricted,
            draftMaterializer: mockDraftMaterializer,
            uploadManager: mockUploadManager,
            authService: mockAuthService,
            videoEventPublisher: mockVideoEventPublisher,
            blossomService: mockBlossomService,
            draftService: mockDraftService,
            checkFlashes: (draft) async {
              measured.add(draft);
              return draft.copyWith(
                finalRenderedClip: draft.finalRenderedClip!.copyWith(
                  flashCheck: flagged,
                ),
              );
            },
            onProgressChanged: ({required draftId, required progress}) {},
          );
          final draft = _createTestDraft().copyWith(
            finalRenderedClip: _createTestClip(),
          );

          final result = await measuring.publishVideo(draft: draft);

          expect(result, isA<PublishSuccess>());
          expect(measured.map((d) => d.id), [draft.id]);
          final warning = verify(
            () => _verifyPublishVideoEvent(
              mockVideoEventPublisher,
              textTrackRefs: any(named: 'textTrackRefs'),
              textTrackLang: any(named: 'textTrackLang'),
              contentWarning: captureAny(named: 'contentWarning'),
            ),
          ).captured.single;
          expect(warning, ContentLabel.flashingLights.value);
          final saved = verify(
            () => mockDraftService.saveDraft(captureAny()),
          ).captured.cast<DivineVideoDraft>();
          expect(
            saved.map((draft) => draft.finalRenderedClip?.flashCheck),
            everyElement(flagged),
          );
        });

        test('rejects an account switch while it runs', () async {
          var currentPubkey = 'a' * 64;
          when(
            () => mockAuthService.currentPublicKeyHex,
          ).thenAnswer((_) => currentPubkey);
          final measuring = VideoPublishService(
            isDmRestricted: () => dmRestricted,
            draftMaterializer: mockDraftMaterializer,
            uploadManager: mockUploadManager,
            authService: mockAuthService,
            videoEventPublisher: mockVideoEventPublisher,
            blossomService: mockBlossomService,
            draftService: mockDraftService,
            checkFlashes: (draft) async {
              currentPubkey = 'b' * 64;
              return draft;
            },
            onProgressChanged: ({required draftId, required progress}) {},
          );

          final result = await measuring.publishVideo(
            draft: _createTestDraft().copyWith(
              finalRenderedClip: _createTestClip(),
            ),
          );

          expect(result, const PublishError(PublishErrorKind.accountChanged));
          verifyNever(() => mockDraftService.saveDraft(any()));
          verifyZeroInteractions(mockVideoEventPublisher);
        });
      });

      test('hands the music added in the editor to the credit', () async {
        // A shipped sound added through the editor's music picker never
        // becomes the selected sound, so its credit comes from the tracks.
        _setupSuccessfulPublish(
          mockAuthService: mockAuthService,
          mockUploadManager: mockUploadManager,
          mockDraftService: mockDraftService,
          mockVideoEventPublisher: mockVideoEventPublisher,
        );
        final track = AudioEvent(
          id: 'bundled_freesound_elevator_music',
          pubkey: AudioEvent.bundledMarker,
          createdAt: 0,
          title: 'Elevator Music',
          licenseName: 'CC BY 4.0',
          licenseUrl: 'https://creativecommons.org/licenses/by/4.0/',
        );

        final result = await service.publishVideo(
          draft: _createTestDraft(
            editorEditingParameters: {
              'meta': {
                VideoEditorConstants.audioStateHistoryKey: [track.toJson()],
              },
            },
          ),
        );

        expect(result, isA<PublishSuccess>());
        final captured = verify(
          () => _verifyPublishVideoEvent(
            mockVideoEventPublisher,
            textTrackRefs: any(named: 'textTrackRefs'),
            textTrackLang: any(named: 'textTrackLang'),
            creditedSounds: captureAny(named: 'creditedSounds'),
          ),
        ).captured;
        expect(
          (captured.single as List<AudioEvent>).map((sound) => sound.id),
          equals(['bundled_freesound_elevator_music']),
        );
      });

      test('does not credit a camera song deleted in the editor', () async {
        _setupSuccessfulPublish(
          mockAuthService: mockAuthService,
          mockUploadManager: mockUploadManager,
          mockDraftService: mockDraftService,
          mockVideoEventPublisher: mockVideoEventPublisher,
        );
        final song = AudioEvent(
          id: 'b' * 64,
          pubkey: 'a' * 64,
          createdAt: 0,
          url: 'https://media.divine.video/song',
        );
        Future<List<Object?>> publishedSoundOf(
          Map<String, dynamic> editorStateHistory,
        ) async {
          final result = await service.publishVideo(
            draft: _createTestDraft(
              editorStateHistory: editorStateHistory,
            ).copyWith(selectedSound: song),
          );
          expect(result, isA<PublishSuccess>());
          return verify(
            () => _verifyPublishVideoEvent(
              mockVideoEventPublisher,
              textTrackRefs: any(named: 'textTrackRefs'),
              textTrackLang: any(named: 'textTrackLang'),
              creditedSounds: any(named: 'creditedSounds'),
              selectedAudioEventId: captureAny(named: 'selectedAudioEventId'),
            ),
          ).captured;
        }

        expect(await publishedSoundOf(const {}), [song.id]);
        expect(
          await publishedSoundOf(const {
            'position': 0,
            'history': [
              {
                'meta': {
                  VideoEditorConstants.audioStateHistoryKey: <Object>[],
                },
              },
            ],
          }),
          [null],
        );
      });

      test('publishes without mention tags when resolution fails', () async {
        _setupSuccessfulPublish(
          mockAuthService: mockAuthService,
          mockUploadManager: mockUploadManager,
          mockDraftService: mockDraftService,
          mockVideoEventPublisher: mockVideoEventPublisher,
        );
        when(
          () => mockMentionResolutionService.resolveTextMentions(
            rawText: any(named: 'rawText'),
            currentUserPubkey: any(named: 'currentUserPubkey'),
          ),
        ).thenThrow(Exception('profile search unavailable'));

        final draft = _createTestDraft(description: 'caption from @alice');

        final result = await service.publishVideo(draft: draft);

        expect(result, isA<PublishSuccess>());
        final captured = verify(
          () => mockVideoEventPublisher.publishVideoEvent(
            allowVideoReuse: any(named: 'allowVideoReuse'),
            upload: any(named: 'upload'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            expirationTimestamp: any(named: 'expirationTimestamp'),
            allowAudioReuse: any(named: 'allowAudioReuse'),
            collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
            mentionedPubkeys: captureAny(named: 'mentionedPubkeys'),
            inspiredByAddressableId: any(named: 'inspiredByAddressableId'),
            inspiredByRelayUrl: any(named: 'inspiredByRelayUrl'),
            inspiredByNpubs: any(named: 'inspiredByNpubs'),
            clipSourceCredits: any(named: 'clipSourceCredits'),
            selectedAudio: any(named: 'selectedAudio'),
            selectedAudioEventId: any(named: 'selectedAudioEventId'),
            selectedAudioRelay: any(named: 'selectedAudioRelay'),
            language: any(named: 'language'),
            contentWarning: any(named: 'contentWarning'),
            thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
            replyContext: any(named: 'replyContext'),
            addReplyToFeed: any(named: 'addReplyToFeed'),
            onEventSigned: any(named: 'onEventSigned'),
            onPublishedEvent: any(named: 'onPublishedEvent'),
            onAudioReuseDegraded: any(named: 'onAudioReuseDegraded'),
          ),
        )..called(1);
        expect(captured.captured.single, isEmpty);
      });

      test('adds the hashtags, mentions and links of social stickers', () async {
        _setupSuccessfulPublish(
          mockAuthService: mockAuthService,
          mockUploadManager: mockUploadManager,
          mockDraftService: mockDraftService,
          mockVideoEventPublisher: mockVideoEventPublisher,
        );
        const mentioned =
            'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
        final stickers = {
          'hashtag': const SocialStickerData(
            kind: SocialStickerKind.hashtag,
            hashtag: 'summer',
          ),
          'mention': const SocialStickerData(
            kind: SocialStickerKind.mention,
            pubkey: mentioned,
            name: 'alice',
          ),
          'link': const SocialStickerData(
            kind: SocialStickerKind.link,
            url: 'https://divine.video/',
          ),
        };

        final result = await service.publishVideo(
          draft: _createTestDraft(
            // Stored the way the editor exports its history: each step names
            // its layers, whose full maps sit in `references`.
            editorStateHistory: {
              'version': '6.5.0',
              'position': 0,
              'references': {
                for (final MapEntry(key: id, value: sticker)
                    in stickers.entries)
                  id: {
                    'id': id,
                    'type': 'widget',
                    'exportConfigs': {'id': id, 'meta': sticker.toMeta()},
                  },
              },
              'history': [
                {
                  'layers': [
                    for (final id in stickers.keys) {'id': id},
                  ],
                },
              ],
            },
          ),
        );

        expect(result, isA<PublishSuccess>());
        final captured = verify(
          () => mockVideoEventPublisher.publishVideoEvent(
            allowVideoReuse: any(named: 'allowVideoReuse'),
            upload: any(named: 'upload'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: captureAny(named: 'hashtags'),
            expirationTimestamp: any(named: 'expirationTimestamp'),
            allowAudioReuse: any(named: 'allowAudioReuse'),
            collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
            mentionedPubkeys: captureAny(named: 'mentionedPubkeys'),
            linkUrls: captureAny(named: 'linkUrls'),
            inspiredByAddressableId: any(named: 'inspiredByAddressableId'),
            inspiredByRelayUrl: any(named: 'inspiredByRelayUrl'),
            inspiredByNpubs: any(named: 'inspiredByNpubs'),
            clipSourceCredits: any(named: 'clipSourceCredits'),
            selectedAudio: any(named: 'selectedAudio'),
            selectedAudioEventId: any(named: 'selectedAudioEventId'),
            selectedAudioRelay: any(named: 'selectedAudioRelay'),
            language: any(named: 'language'),
            contentWarning: any(named: 'contentWarning'),
            thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
            replyContext: any(named: 'replyContext'),
            addReplyToFeed: any(named: 'addReplyToFeed'),
            onEventSigned: any(named: 'onEventSigned'),
            onPublishedEvent: any(named: 'onPublishedEvent'),
            onAudioReuseDegraded: any(named: 'onAudioReuseDegraded'),
          ),
        ).captured;
        // Mocktail hands named captures back in its own order, not the
        // order they are written in.
        expect(
          captured,
          unorderedEquals([
            ['summer', 'test', 'video'],
            [mentioned],
            ['https://divine.video/'],
          ]),
        );
      });

      test(
        'fails a draft whose stickers cannot be read back as '
        '${PublishErrorKind.overlaysUnavailable} and publishes nothing',
        () async {
          _setupSuccessfulPublish(
            mockAuthService: mockAuthService,
            mockUploadManager: mockUploadManager,
            mockDraftService: mockDraftService,
            mockVideoEventPublisher: mockVideoEventPublisher,
          );

          final result = await service.publishVideo(
            draft: _createTestDraft(
              editorStateHistory: {
                'version': '6.5.0',
                'position': 0,
                'history': 'not a history',
              },
            ),
          );

          expect(
            result,
            isA<PublishError>().having(
              (error) => error.kind,
              'kind',
              PublishErrorKind.overlaysUnavailable,
            ),
          );
          verifyNever(
            () => mockVideoEventPublisher.publishVideoEvent(
              allowVideoReuse: any(named: 'allowVideoReuse'),
              upload: any(named: 'upload'),
              title: any(named: 'title'),
              description: any(named: 'description'),
              hashtags: any(named: 'hashtags'),
              expirationTimestamp: any(named: 'expirationTimestamp'),
              allowAudioReuse: any(named: 'allowAudioReuse'),
              collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
              mentionedPubkeys: any(named: 'mentionedPubkeys'),
              linkUrls: any(named: 'linkUrls'),
              inspiredByAddressableId: any(named: 'inspiredByAddressableId'),
              inspiredByRelayUrl: any(named: 'inspiredByRelayUrl'),
              inspiredByNpubs: any(named: 'inspiredByNpubs'),
              clipSourceCredits: any(named: 'clipSourceCredits'),
              selectedAudio: any(named: 'selectedAudio'),
              selectedAudioEventId: any(named: 'selectedAudioEventId'),
              selectedAudioRelay: any(named: 'selectedAudioRelay'),
              language: any(named: 'language'),
              contentWarning: any(named: 'contentWarning'),
              thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
              replyContext: any(named: 'replyContext'),
              addReplyToFeed: any(named: 'addReplyToFeed'),
              onEventSigned: any(named: 'onEventSigned'),
              onPublishedEvent: any(named: 'onPublishedEvent'),
              onAudioReuseDegraded: any(named: 'onAudioReuseDegraded'),
            ),
          );
        },
      );

      test(
        'publishes where the final render shows its tappable stickers',
        () async {
          _setupSuccessfulPublish(
            mockAuthService: mockAuthService,
            mockUploadManager: mockUploadManager,
            mockDraftService: mockDraftService,
            mockVideoEventPublisher: mockVideoEventPublisher,
          );
          const region = VideoStickerRegion(
            kind: VideoStickerKind.link,
            target: 'https://divine.video/',
            centerX: 0.5,
            centerY: 0.25,
            width: 0.4,
            height: 0.05,
          );

          final result = await service.publishVideo(
            draft: _createTestDraft().copyWith(
              finalRenderedClip: _createTestClip().copyWith(
                stickerRegions: const [region],
              ),
            ),
          );

          expect(result, isA<PublishSuccess>());
          final captured = verify(
            () => mockVideoEventPublisher.publishVideoEvent(
              allowVideoReuse: any(named: 'allowVideoReuse'),
              upload: any(named: 'upload'),
              title: any(named: 'title'),
              description: any(named: 'description'),
              hashtags: any(named: 'hashtags'),
              expirationTimestamp: any(named: 'expirationTimestamp'),
              allowAudioReuse: any(named: 'allowAudioReuse'),
              collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
              mentionedPubkeys: any(named: 'mentionedPubkeys'),
              linkUrls: any(named: 'linkUrls'),
              stickerRegions: captureAny(named: 'stickerRegions'),
              inspiredByAddressableId: any(named: 'inspiredByAddressableId'),
              inspiredByRelayUrl: any(named: 'inspiredByRelayUrl'),
              inspiredByNpubs: any(named: 'inspiredByNpubs'),
              clipSourceCredits: any(named: 'clipSourceCredits'),
              selectedAudio: any(named: 'selectedAudio'),
              selectedAudioEventId: any(named: 'selectedAudioEventId'),
              selectedAudioRelay: any(named: 'selectedAudioRelay'),
              language: any(named: 'language'),
              contentWarning: any(named: 'contentWarning'),
              thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
              replyContext: any(named: 'replyContext'),
              addReplyToFeed: any(named: 'addReplyToFeed'),
              onEventSigned: any(named: 'onEventSigned'),
              onPublishedEvent: any(named: 'onPublishedEvent'),
              onAudioReuseDegraded: any(named: 'onAudioReuseDegraded'),
            ),
          ).captured;
          expect(captured.single, equals([region]));
        },
      );

      test(
        'publishes a sound sticker only when it can open its sound',
        () async {
          _setupSuccessfulPublish(
            mockAuthService: mockAuthService,
            mockUploadManager: mockUploadManager,
            mockDraftService: mockDraftService,
            mockVideoEventPublisher: mockVideoEventPublisher,
          );
          VideoStickerRegion sound(String label) => VideoStickerRegion(
            kind: VideoStickerKind.sound,
            target: '',
            centerX: 0.5,
            centerY: 0.5,
            width: 0.3,
            height: 0.1,
            label: label,
          );
          final credited = sound('Song\nArtist');
          const library = VideoStickerRegion(
            kind: VideoStickerKind.sound,
            target: 'bundled_potato_flew',
            centerX: 0.5,
            centerY: 0.2,
            width: 0.3,
            height: 0.1,
            label: 'A Potato Flew Around My Room',
          );

          await service.publishVideo(
            draft: _createTestDraft().copyWith(
              selectedSound: AudioEvent(
                id: 'sound',
                pubkey: 'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
                createdAt: 0,
                title: 'Song',
                creatorName: 'Artist',
              ),
              finalRenderedClip: _createTestClip().copyWith(
                stickerRegions: [credited, sound('Another song'), library],
              ),
            ),
          );

          final captured = verify(
            () => mockVideoEventPublisher.publishVideoEvent(
              allowVideoReuse: any(named: 'allowVideoReuse'),
              upload: any(named: 'upload'),
              title: any(named: 'title'),
              description: any(named: 'description'),
              hashtags: any(named: 'hashtags'),
              expirationTimestamp: any(named: 'expirationTimestamp'),
              allowAudioReuse: any(named: 'allowAudioReuse'),
              collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
              mentionedPubkeys: any(named: 'mentionedPubkeys'),
              linkUrls: any(named: 'linkUrls'),
              stickerRegions: captureAny(named: 'stickerRegions'),
              inspiredByAddressableId: any(named: 'inspiredByAddressableId'),
              inspiredByRelayUrl: any(named: 'inspiredByRelayUrl'),
              inspiredByNpubs: any(named: 'inspiredByNpubs'),
              clipSourceCredits: any(named: 'clipSourceCredits'),
              selectedAudio: any(named: 'selectedAudio'),
              selectedAudioEventId: any(named: 'selectedAudioEventId'),
              selectedAudioRelay: any(named: 'selectedAudioRelay'),
              language: any(named: 'language'),
              contentWarning: any(named: 'contentWarning'),
              thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
              replyContext: any(named: 'replyContext'),
              addReplyToFeed: any(named: 'addReplyToFeed'),
              onEventSigned: any(named: 'onEventSigned'),
              onPublishedEvent: any(named: 'onPublishedEvent'),
              onAudioReuseDegraded: any(named: 'onAudioReuseDegraded'),
            ),
          ).captured;
          expect(captured.single, equals([credited, library]));
        },
      );

      test(
        'publishes a reply sticker only on a reply to what it shows',
        () async {
          _setupSuccessfulPublish(
            mockAuthService: mockAuthService,
            mockUploadManager: mockUploadManager,
            mockDraftService: mockDraftService,
            mockVideoEventPublisher: mockVideoEventPublisher,
          );
          VideoStickerRegion reply(String target) => VideoStickerRegion(
            kind: VideoStickerKind.reply,
            target: target,
            centerX: 0.5,
            centerY: 0.5,
            width: 0.5,
            height: 0.1,
          );
          final comment = reply('d' * 64);

          await service.publishVideo(
            draft: _createTestDraft().copyWith(
              videoReplyContext: VideoReplyContext(
                rootEventId: 'b' * 64,
                rootEventKind: 34236,
                rootAuthorPubkey: 'c' * 64,
                parentCommentId: 'd' * 64,
              ),
              finalRenderedClip: _createTestClip().copyWith(
                stickerRegions: [comment, reply('e' * 64)],
              ),
            ),
          );

          final captured = verify(
            () => mockVideoEventPublisher.publishVideoEvent(
              allowVideoReuse: any(named: 'allowVideoReuse'),
              upload: any(named: 'upload'),
              title: any(named: 'title'),
              description: any(named: 'description'),
              hashtags: any(named: 'hashtags'),
              expirationTimestamp: any(named: 'expirationTimestamp'),
              allowAudioReuse: any(named: 'allowAudioReuse'),
              collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
              mentionedPubkeys: any(named: 'mentionedPubkeys'),
              linkUrls: any(named: 'linkUrls'),
              stickerRegions: captureAny(named: 'stickerRegions'),
              inspiredByAddressableId: any(named: 'inspiredByAddressableId'),
              inspiredByRelayUrl: any(named: 'inspiredByRelayUrl'),
              inspiredByNpubs: any(named: 'inspiredByNpubs'),
              clipSourceCredits: any(named: 'clipSourceCredits'),
              selectedAudio: any(named: 'selectedAudio'),
              selectedAudioEventId: any(named: 'selectedAudioEventId'),
              selectedAudioRelay: any(named: 'selectedAudioRelay'),
              language: any(named: 'language'),
              contentWarning: any(named: 'contentWarning'),
              thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
              replyContext: any(named: 'replyContext'),
              addReplyToFeed: any(named: 'addReplyToFeed'),
              onEventSigned: any(named: 'onEventSigned'),
              onPublishedEvent: any(named: 'onPublishedEvent'),
              onAudioReuseDegraded: any(named: 'onAudioReuseDegraded'),
            ),
          ).captured;
          expect(captured.single, equals([comment]));
        },
      );

      test('collaborator invites are sent after successful publish', () async {
        _setupSuccessfulPublish(
          mockAuthService: mockAuthService,
          mockUploadManager: mockUploadManager,
          mockDraftService: mockDraftService,
          mockVideoEventPublisher: mockVideoEventPublisher,
        );
        when(
          () => mockCollaboratorInviteService.sendInvites(
            collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
            creatorPubkey: any(named: 'creatorPubkey'),
            videoAddress: any(named: 'videoAddress'),
            title: any(named: 'title'),
            thumbnailUrl: any(named: 'thumbnailUrl'),
            relayHint: any(named: 'relayHint'),
          ),
        ).thenAnswer(
          (_) async => const CollaboratorInviteBatchResult(results: {}),
        );

        final draft = _createTestDraft(
          collaboratorPubkeys: {
            syntheticTestPubkey,
          },
        );

        final result = await service.publishVideo(draft: draft);

        expect(result, isA<PublishSuccess>());
        verify(
          () => mockCollaboratorInviteService.sendInvites(
            collaboratorPubkeys: draft.collaboratorPubkeys,
            creatorPubkey: 'test_pubkey',
            videoAddress: '34236:test_pubkey:test_video_id',
            title: 'Test Video',
            thumbnailUrl: _defaultThumbnailPath,
            relayHint: 'wss://relay.divine.video',
          ),
        ).called(1);
      });

      test(
        'excludes a restored self-collaborator from publishing and invites',
        () async {
          const creatorPubkey =
              'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
          const collaboratorPubkey = syntheticTestPubkey;
          _setupSuccessfulPublish(
            mockAuthService: mockAuthService,
            mockUploadManager: mockUploadManager,
            mockDraftService: mockDraftService,
            mockVideoEventPublisher: mockVideoEventPublisher,
          );
          when(
            () => mockAuthService.currentPublicKeyHex,
          ).thenReturn(creatorPubkey);
          when(
            () => mockCollaboratorInviteService.sendInvites(
              collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
              creatorPubkey: any(named: 'creatorPubkey'),
              videoAddress: any(named: 'videoAddress'),
              title: any(named: 'title'),
              thumbnailUrl: any(named: 'thumbnailUrl'),
              relayHint: any(named: 'relayHint'),
            ),
          ).thenAnswer(
            (_) async => const CollaboratorInviteBatchResult(results: {}),
          );
          final draft = _createTestDraft(
            collaboratorPubkeys: {
              creatorPubkey.toUpperCase(),
              NostrKeyUtils.encodePubKey(creatorPubkey),
              collaboratorPubkey.toUpperCase(),
              NostrKeyUtils.encodePubKey(collaboratorPubkey),
              'not-a-pubkey',
            },
          );

          final result = await service.publishVideo(draft: draft);

          expect(result, isA<PublishSuccess>());
          final publishedCollaborators =
              verify(
                    () => mockVideoEventPublisher.publishVideoEvent(
                      allowVideoReuse: any(named: 'allowVideoReuse'),
                      upload: any(named: 'upload'),
                      title: any(named: 'title'),
                      description: any(named: 'description'),
                      hashtags: any(named: 'hashtags'),
                      expirationTimestamp: any(named: 'expirationTimestamp'),
                      allowAudioReuse: any(named: 'allowAudioReuse'),
                      collaboratorPubkeys: captureAny(
                        named: 'collaboratorPubkeys',
                      ),
                      mentionedPubkeys: any(named: 'mentionedPubkeys'),
                      inspiredByAddressableId: any(
                        named: 'inspiredByAddressableId',
                      ),
                      inspiredByRelayUrl: any(named: 'inspiredByRelayUrl'),
                      inspiredByNpubs: any(named: 'inspiredByNpubs'),
                      clipSourceCredits: any(named: 'clipSourceCredits'),
                      selectedAudio: any(named: 'selectedAudio'),
                      selectedAudioEventId: any(named: 'selectedAudioEventId'),
                      selectedAudioRelay: any(named: 'selectedAudioRelay'),
                      language: any(named: 'language'),
                      contentWarning: any(named: 'contentWarning'),
                      thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
                      replyContext: any(named: 'replyContext'),
                      addReplyToFeed: any(named: 'addReplyToFeed'),
                      onEventSigned: any(named: 'onEventSigned'),
                      onPublishedEvent: any(named: 'onPublishedEvent'),
                      onAudioReuseDegraded: any(named: 'onAudioReuseDegraded'),
                    ),
                  ).captured.single
                  as List<String>;
          final invitedCollaborators =
              verify(
                    () => mockCollaboratorInviteService.sendInvites(
                      collaboratorPubkeys: captureAny(
                        named: 'collaboratorPubkeys',
                      ),
                      creatorPubkey: creatorPubkey,
                      videoAddress: any(named: 'videoAddress'),
                      title: any(named: 'title'),
                      thumbnailUrl: any(named: 'thumbnailUrl'),
                      relayHint: any(named: 'relayHint'),
                    ),
                  ).captured.single
                  as Iterable<String>;
          expect(publishedCollaborators, [collaboratorPubkey]);
          expect(invitedCollaborators, [collaboratorPubkey]);
        },
      );

      test('collaborator invites include the uploaded thumbnail URL', () async {
        const thumbnailUrl = 'https://cdn.divine.video/thumbs/test_video.jpg';
        final readyUpload = _createPendingUpload(
          status: UploadStatus.readyToPublish,
          thumbnailPath: thumbnailUrl,
        );
        _setupSuccessfulPublish(
          mockAuthService: mockAuthService,
          mockUploadManager: mockUploadManager,
          mockDraftService: mockDraftService,
          mockVideoEventPublisher: mockVideoEventPublisher,
          readyUpload: readyUpload,
        );
        when(
          () => mockCollaboratorInviteService.sendInvites(
            collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
            creatorPubkey: any(named: 'creatorPubkey'),
            videoAddress: any(named: 'videoAddress'),
            title: any(named: 'title'),
            thumbnailUrl: any(named: 'thumbnailUrl'),
            relayHint: any(named: 'relayHint'),
          ),
        ).thenAnswer(
          (_) async => const CollaboratorInviteBatchResult(results: {}),
        );

        final draft = _createTestDraft(
          collaboratorPubkeys: {
            syntheticTestPubkey,
          },
        );

        final result = await service.publishVideo(draft: draft);

        expect(result, isA<PublishSuccess>());
        verify(
          () => mockCollaboratorInviteService.sendInvites(
            collaboratorPubkeys: draft.collaboratorPubkeys,
            creatorPubkey: 'test_pubkey',
            videoAddress: '34236:test_pubkey:test_video_id',
            title: 'Test Video',
            thumbnailUrl: thumbnailUrl,
            relayHint: 'wss://relay.divine.video',
          ),
        ).called(1);
      });

      test(
        'publishes video event before sending collaborator invites',
        () async {
          _setupSuccessfulPublish(
            mockAuthService: mockAuthService,
            mockUploadManager: mockUploadManager,
            mockDraftService: mockDraftService,
            mockVideoEventPublisher: mockVideoEventPublisher,
          );
          when(
            () => mockCollaboratorInviteService.sendInvites(
              collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
              creatorPubkey: any(named: 'creatorPubkey'),
              videoAddress: any(named: 'videoAddress'),
              title: any(named: 'title'),
              thumbnailUrl: any(named: 'thumbnailUrl'),
              relayHint: any(named: 'relayHint'),
            ),
          ).thenAnswer(
            (_) async => const CollaboratorInviteBatchResult(results: {}),
          );

          final draft = _createTestDraft(
            collaboratorPubkeys: {
              syntheticTestPubkey,
            },
          );

          final result = await service.publishVideo(draft: draft);

          expect(result, isA<PublishSuccess>());
          verifyInOrder([
            () => mockVideoEventPublisher.publishVideoEvent(
              allowVideoReuse: any(named: 'allowVideoReuse'),
              upload: any(named: 'upload'),
              title: any(named: 'title'),
              description: any(named: 'description'),
              hashtags: any(named: 'hashtags'),
              expirationTimestamp: any(named: 'expirationTimestamp'),
              allowAudioReuse: any(named: 'allowAudioReuse'),
              collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
              mentionedPubkeys: any(named: 'mentionedPubkeys'),
              inspiredByAddressableId: any(named: 'inspiredByAddressableId'),
              inspiredByRelayUrl: any(named: 'inspiredByRelayUrl'),
              inspiredByNpubs: any(named: 'inspiredByNpubs'),
              clipSourceCredits: any(named: 'clipSourceCredits'),
              selectedAudio: any(named: 'selectedAudio'),
              selectedAudioEventId: any(named: 'selectedAudioEventId'),
              selectedAudioRelay: any(named: 'selectedAudioRelay'),
              language: any(named: 'language'),
              contentWarning: any(named: 'contentWarning'),
              thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
              replyContext: any(named: 'replyContext'),
              addReplyToFeed: any(named: 'addReplyToFeed'),
              onEventSigned: any(named: 'onEventSigned'),
              onPublishedEvent: any(named: 'onPublishedEvent'),
              onAudioReuseDegraded: any(named: 'onAudioReuseDegraded'),
            ),
            () => mockCollaboratorInviteService.sendInvites(
              collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
              creatorPubkey: any(named: 'creatorPubkey'),
              videoAddress: any(named: 'videoAddress'),
              title: any(named: 'title'),
              thumbnailUrl: any(named: 'thumbnailUrl'),
              relayHint: any(named: 'relayHint'),
            ),
          ]);
        },
      );

      test(
        'does not send collaborator invites when event publish fails',
        () async {
          when(() => mockAuthService.isAuthenticated).thenReturn(true);
          when(
            () => mockAuthService.currentPublicKeyHex,
          ).thenReturn('test_pubkey');
          when(
            () => mockDraftService.saveDraft(any()),
          ).thenAnswer((_) async {});
          when(() => mockUploadManager.isInitialized).thenReturn(true);
          when(
            () => mockUploadManager.startUpload(
              videoFile: any(named: 'videoFile'),
              nostrPubkey: any(named: 'nostrPubkey'),
              title: any(named: 'title'),
              description: any(named: 'description'),
              hashtags: any(named: 'hashtags'),
              videoWidth: any(named: 'videoWidth'),
              videoHeight: any(named: 'videoHeight'),
              videoDuration: any(named: 'videoDuration'),
              proofManifestJson: any(named: 'proofManifestJson'),
              thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
              onProgress: any(named: 'onProgress'),
            ),
          ).thenAnswer(
            (_) async =>
                _createPendingUpload(status: UploadStatus.readyToPublish),
          );
          when(() => mockUploadManager.getUpload(any())).thenReturn(
            _createPendingUpload(status: UploadStatus.readyToPublish),
          );
          when(
            () => mockVideoEventPublisher.publishVideoEvent(
              allowVideoReuse: any(named: 'allowVideoReuse'),
              upload: any(named: 'upload'),
              title: any(named: 'title'),
              description: any(named: 'description'),
              hashtags: any(named: 'hashtags'),
              expirationTimestamp: any(named: 'expirationTimestamp'),
              allowAudioReuse: any(named: 'allowAudioReuse'),
              selectedAudio: any(named: 'selectedAudio'),
              onEventSigned: any(named: 'onEventSigned'),
              onPublishedEvent: any(named: 'onPublishedEvent'),
              onAudioReuseDegraded: any(named: 'onAudioReuseDegraded'),
            ),
          ).thenAnswer((_) async => false);
          when(
            () => mockBlossomService.getBlossomServer(),
          ).thenAnswer((_) async => 'https://test.server');

          final draft = _createTestDraft(
            collaboratorPubkeys: {
              syntheticTestPubkey,
            },
          );

          final result = await service.publishVideo(draft: draft);

          expect(result, isA<PublishError>());
          verifyNever(
            () => mockCollaboratorInviteService.sendInvites(
              collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
              creatorPubkey: any(named: 'creatorPubkey'),
              videoAddress: any(named: 'videoAddress'),
              title: any(named: 'title'),
              thumbnailUrl: any(named: 'thumbnailUrl'),
              relayHint: any(named: 'relayHint'),
            ),
          );
        },
      );

      test(
        'collaborator invite failure does not fail successful publish',
        () async {
          _setupSuccessfulPublish(
            mockAuthService: mockAuthService,
            mockUploadManager: mockUploadManager,
            mockDraftService: mockDraftService,
            mockVideoEventPublisher: mockVideoEventPublisher,
          );
          when(
            () => mockCollaboratorInviteService.sendInvites(
              collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
              creatorPubkey: any(named: 'creatorPubkey'),
              videoAddress: any(named: 'videoAddress'),
              title: any(named: 'title'),
              thumbnailUrl: any(named: 'thumbnailUrl'),
              relayHint: any(named: 'relayHint'),
            ),
          ).thenAnswer(
            (_) async => const CollaboratorInviteBatchResult(
              results: {
                syntheticTestPubkey: CollaboratorInviteResult(
                  success: false,
                  error: 'relay unavailable',
                ),
              },
            ),
          );

          final draft = _createTestDraft(
            collaboratorPubkeys: {
              syntheticTestPubkey,
            },
          );

          final result = await service.publishVideo(draft: draft);

          expect(result, isA<PublishSuccess>());
        },
      );

      test(
        'successful publish exposes failed collaborator invite warnings',
        () async {
          const collaboratorPubkey = syntheticTestPubkey;
          const thumbnailUrl = 'https://cdn.divine.video/thumbs/test_video.jpg';
          final readyUpload = _createPendingUpload(
            status: UploadStatus.readyToPublish,
            thumbnailPath: thumbnailUrl,
          );
          _setupSuccessfulPublish(
            mockAuthService: mockAuthService,
            mockUploadManager: mockUploadManager,
            mockDraftService: mockDraftService,
            mockVideoEventPublisher: mockVideoEventPublisher,
            readyUpload: readyUpload,
          );
          when(
            () => mockCollaboratorInviteService.sendInvites(
              collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
              creatorPubkey: any(named: 'creatorPubkey'),
              videoAddress: any(named: 'videoAddress'),
              title: any(named: 'title'),
              thumbnailUrl: any(named: 'thumbnailUrl'),
              relayHint: any(named: 'relayHint'),
            ),
          ).thenAnswer(
            (_) async => const CollaboratorInviteBatchResult(
              results: {
                collaboratorPubkey: CollaboratorInviteResult(
                  success: false,
                  error: 'relay unavailable',
                ),
              },
            ),
          );

          final draft = _createTestDraft(
            collaboratorPubkeys: {collaboratorPubkey},
          );

          final result = await service.publishVideo(draft: draft);

          expect(result, isA<PublishSuccess>());
          final success = result as PublishSuccess;
          expect(success.inviteWarnings, hasLength(1));
          expect(
            success.inviteWarnings.single.collaboratorPubkey,
            collaboratorPubkey,
          );
          expect(success.inviteWarnings.single.creatorPubkey, 'test_pubkey');
          expect(
            success.inviteWarnings.single.videoAddress,
            '34236:test_pubkey:test_video_id',
          );
          expect(success.inviteWarnings.single.title, 'Test Video');
          expect(success.inviteWarnings.single.thumbnailUrl, thumbnailUrl);
          expect(
            success.inviteWarnings.single.relayHint,
            'wss://relay.divine.video',
          );
          expect(success.inviteWarnings.single.error, 'relay unavailable');
        },
      );

      test(
        'successful publish does not warn for a queued collaborator invite',
        () async {
          const collaboratorPubkey = syntheticTestPubkey;
          _setupSuccessfulPublish(
            mockAuthService: mockAuthService,
            mockUploadManager: mockUploadManager,
            mockDraftService: mockDraftService,
            mockVideoEventPublisher: mockVideoEventPublisher,
          );
          when(
            () => mockCollaboratorInviteService.sendInvites(
              collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
              creatorPubkey: any(named: 'creatorPubkey'),
              videoAddress: any(named: 'videoAddress'),
              title: any(named: 'title'),
              thumbnailUrl: any(named: 'thumbnailUrl'),
              relayHint: any(named: 'relayHint'),
            ),
          ).thenAnswer(
            (_) async => const CollaboratorInviteBatchResult(
              results: {
                collaboratorPubkey: CollaboratorInviteResult(
                  success: false,
                  retryablePending: true,
                ),
              },
            ),
          );

          final result = await service.publishVideo(
            draft: _createTestDraft(collaboratorPubkeys: {collaboratorPubkey}),
          );

          expect(result, isA<PublishSuccess>());
          expect((result as PublishSuccess).inviteWarnings, isEmpty);
        },
      );

      test('returns error when video event publishing fails', () async {
        // Arrange
        when(() => mockAuthService.isAuthenticated).thenReturn(true);
        when(
          () => mockAuthService.currentPublicKeyHex,
        ).thenReturn('test_pubkey');
        when(() => mockDraftService.saveDraft(any())).thenAnswer((_) async {});
        when(() => mockUploadManager.isInitialized).thenReturn(true);
        when(
          () => mockUploadManager.startUpload(
            videoFile: any(named: 'videoFile'),
            nostrPubkey: any(named: 'nostrPubkey'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            videoWidth: any(named: 'videoWidth'),
            videoHeight: any(named: 'videoHeight'),
            videoDuration: any(named: 'videoDuration'),
            proofManifestJson: any(named: 'proofManifestJson'),
            thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
            onProgress: any(named: 'onProgress'),
          ),
        ).thenAnswer(
          (_) async =>
              _createPendingUpload(status: UploadStatus.readyToPublish),
        );
        when(
          () => mockUploadManager.getUpload(any()),
        ).thenReturn(_createPendingUpload(status: UploadStatus.readyToPublish));
        when(
          () => mockVideoEventPublisher.publishVideoEvent(
            allowVideoReuse: any(named: 'allowVideoReuse'),
            upload: any(named: 'upload'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            expirationTimestamp: any(named: 'expirationTimestamp'),
            allowAudioReuse: any(named: 'allowAudioReuse'),
            selectedAudio: any(named: 'selectedAudio'),
            onEventSigned: any(named: 'onEventSigned'),
            onPublishedEvent: any(named: 'onPublishedEvent'),
            onAudioReuseDegraded: any(named: 'onAudioReuseDegraded'),
          ),
        ).thenAnswer((_) async => false);
        when(
          () => mockBlossomService.getBlossomServer(),
        ).thenAnswer((_) async => 'https://test.server');

        final draft = _createTestDraft();

        // Act
        final result = await service.publishVideo(draft: draft);

        // Assert
        expect(result, isA<PublishError>());
      });

      test('saves draft with publishing status before starting', () async {
        // Arrange
        _setupSuccessfulPublish(
          mockAuthService: mockAuthService,
          mockUploadManager: mockUploadManager,
          mockDraftService: mockDraftService,
          mockVideoEventPublisher: mockVideoEventPublisher,
        );

        final draft = _createTestDraft();

        // Act
        await service.publishVideo(draft: draft);

        // Assert
        verify(() => mockDraftService.saveDraft(any())).called(greaterThan(0));
      });

      test('initializes upload manager if not initialized', () async {
        // Arrange
        when(() => mockAuthService.isAuthenticated).thenReturn(true);
        when(
          () => mockAuthService.currentPublicKeyHex,
        ).thenReturn('test_pubkey');
        when(() => mockDraftService.saveDraft(any())).thenAnswer((_) async {});
        when(() => mockUploadManager.isInitialized).thenReturn(false);
        when(() => mockUploadManager.initialize()).thenAnswer((_) async {});
        when(
          () => mockUploadManager.startUpload(
            videoFile: any(named: 'videoFile'),
            nostrPubkey: any(named: 'nostrPubkey'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            videoWidth: any(named: 'videoWidth'),
            videoHeight: any(named: 'videoHeight'),
            videoDuration: any(named: 'videoDuration'),
            proofManifestJson: any(named: 'proofManifestJson'),
            thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
            onProgress: any(named: 'onProgress'),
          ),
        ).thenAnswer(
          (_) async =>
              _createPendingUpload(status: UploadStatus.readyToPublish),
        );
        when(
          () => mockUploadManager.getUpload(any()),
        ).thenReturn(_createPendingUpload(status: UploadStatus.readyToPublish));
        when(
          () => mockVideoEventPublisher.publishVideoEvent(
            allowVideoReuse: any(named: 'allowVideoReuse'),
            upload: any(named: 'upload'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            expirationTimestamp: any(named: 'expirationTimestamp'),
            allowAudioReuse: any(named: 'allowAudioReuse'),
            selectedAudio: any(named: 'selectedAudio'),
            onEventSigned: any(named: 'onEventSigned'),
            onPublishedEvent: any(named: 'onPublishedEvent'),
            onAudioReuseDegraded: any(named: 'onAudioReuseDegraded'),
          ),
        ).thenAnswer((_) async => true);

        final draft = _createTestDraft();

        // Act
        await service.publishVideo(draft: draft);

        // Assert
        verify(() => mockUploadManager.initialize()).called(1);
      });

      test('returns error when upload fails', () async {
        // Arrange
        when(() => mockAuthService.isAuthenticated).thenReturn(true);
        when(
          () => mockAuthService.currentPublicKeyHex,
        ).thenReturn('test_pubkey');
        when(() => mockDraftService.saveDraft(any())).thenAnswer((_) async {});
        when(() => mockUploadManager.isInitialized).thenReturn(true);
        when(
          () => mockUploadManager.startUpload(
            videoFile: any(named: 'videoFile'),
            nostrPubkey: any(named: 'nostrPubkey'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            videoWidth: any(named: 'videoWidth'),
            videoHeight: any(named: 'videoHeight'),
            videoDuration: any(named: 'videoDuration'),
            proofManifestJson: any(named: 'proofManifestJson'),
            thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
            onProgress: any(named: 'onProgress'),
          ),
        ).thenAnswer(
          (_) async => _createPendingUpload(
            status: UploadStatus.failed,
            errorMessage: 'Network error',
          ),
        );
        when(() => mockUploadManager.getUpload(any())).thenReturn(
          _createPendingUpload(
            status: UploadStatus.failed,
            errorMessage: 'Network error',
          ),
        );
        when(
          () => mockBlossomService.getBlossomServer(),
        ).thenAnswer((_) async => 'https://test.server');

        final draft = _createTestDraft();

        // Act
        final result = await service.publishVideo(draft: draft);

        // Assert
        expect(result, isA<PublishError>());
      });
    });

    group('publish owner', () {
      final creator = testPubkeyFromSeed(1);
      final other = testPubkeyFromSeed(2);
      late String active;

      setUp(() {
        _setupSuccessfulPublish(
          mockAuthService: mockAuthService,
          mockUploadManager: mockUploadManager,
          mockDraftService: mockDraftService,
          mockVideoEventPublisher: mockVideoEventPublisher,
          readyUpload: _createPendingUpload(
            status: UploadStatus.readyToPublish,
          ).copyWith(nostrPubkey: creator),
        );
        active = creator;
        when(() => mockAuthService.currentPublicKeyHex)
            .thenAnswer((_) => active);
        when(() => mockDraftService.ownerPubkey).thenReturn(creator);
      });

      test(
        'publishes when the storage and active account still match',
        () async {
          final result = await service.publishVideo(draft: _createTestDraft());

          expect(result, isA<PublishSuccess>());
        },
      );

      test(
        'rejects a storage service retained from a previous account',
        () async {
          active = other;

          final result = await service.publishVideo(draft: _createTestDraft());

          expect(result, const PublishError(PublishErrorKind.accountChanged));
          verifyNever(() => mockDraftService.saveDraft(any()));
          verifyZeroInteractions(mockUploadManager);
          verifyZeroInteractions(mockVideoEventPublisher);
        },
      );

      test(
        'stops before saving if the account changes during the ownership read',
        () async {
          when(() => mockDraftService.isDraftOwnedByAnotherAccount(any()))
              .thenAnswer((_) async {
                active = other;
                return false;
              });

          final result = await service.publishVideo(draft: _createTestDraft());

          expect(result, const PublishError(PublishErrorKind.accountChanged));
          verifyNever(() => mockDraftService.saveDraft(any()));
          verifyZeroInteractions(mockUploadManager);
          verifyZeroInteractions(mockVideoEventPublisher);
        },
      );

      test(
        'stops before upload if the account changes during the draft save',
        () async {
          when(() => mockDraftService.saveDraft(any())).thenAnswer((_) async {
            active = other;
          });

          final result = await service.publishVideo(draft: _createTestDraft());

          expect(result, const PublishError(PublishErrorKind.accountChanged));
          verify(() => mockDraftService.saveDraft(any())).called(1);
          verifyZeroInteractions(mockUploadManager);
          verifyZeroInteractions(mockVideoEventPublisher);
        },
      );
    });

    // Switching accounts mid-upload leaves the leaving account's draft
    // reachable from the new session. Publishing it would sign the video with
    // the wrong identity and reassign the draft's owner on the way.
    group('account switched mid-upload', () {
      setUp(() {
        when(
          () => mockDraftService.isDraftOwnedByAnotherAccount(any()),
        ).thenAnswer((_) async => true);
      });

      test('publishVideo refuses a draft owned by another account', () async {
        _setupSuccessfulPublish(
          mockAuthService: mockAuthService,
          mockUploadManager: mockUploadManager,
          mockDraftService: mockDraftService,
          mockVideoEventPublisher: mockVideoEventPublisher,
        );
        final draft = _createTestDraft();

        final result = await service.publishVideo(draft: draft);

        expect(result, isA<PublishError>());
        expect((result as PublishError).kind, PublishErrorKind.accountChanged);
        verifyNever(() => mockDraftService.saveDraft(any()));
        verifyNever(
          () => mockUploadManager.startUpload(
            videoFile: any(named: 'videoFile'),
            nostrPubkey: any(named: 'nostrPubkey'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            videoWidth: any(named: 'videoWidth'),
            videoHeight: any(named: 'videoHeight'),
            videoDuration: any(named: 'videoDuration'),
            proofManifestJson: any(named: 'proofManifestJson'),
            thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
            onProgress: any(named: 'onProgress'),
          ),
        );
        verifyNever(
          () => mockVideoEventPublisher.publishVideoEvent(
            allowVideoReuse: any(named: 'allowVideoReuse'),
            upload: any(named: 'upload'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            onEventSigned: any(named: 'onEventSigned'),
            onPublishedEvent: any(named: 'onPublishedEvent'),
            onAudioReuseDegraded: any(named: 'onAudioReuseDegraded'),
          ),
        );
      });
    });

    group('paused upload polling', () {
      test(
        'terminates instead of polling a paused upload forever',
        () async {
          // UploadStatus.paused is a tombstone (#6935) — no shipped code path
          // writes it. _pollUploadProgress used to treat it as a poll state and
          // recurse with no timeout or iteration cap, so a paused row hung the
          // publish flow at 20 Hz forever. This test times out if that returns.
          when(() => mockAuthService.isAuthenticated).thenReturn(true);
          when(
            () => mockAuthService.currentPublicKeyHex,
          ).thenReturn('test_pubkey');
          when(
            () => mockDraftService.saveDraft(any()),
          ).thenAnswer((_) async {});
          when(() => mockUploadManager.isInitialized).thenReturn(true);

          final pausedUpload = _createPendingUpload(
            status: UploadStatus.paused,
          );
          when(
            () => mockUploadManager.startUpload(
              videoFile: any(named: 'videoFile'),
              nostrPubkey: any(named: 'nostrPubkey'),
              title: any(named: 'title'),
              description: any(named: 'description'),
              hashtags: any(named: 'hashtags'),
              videoWidth: any(named: 'videoWidth'),
              videoHeight: any(named: 'videoHeight'),
              videoDuration: any(named: 'videoDuration'),
              proofManifestJson: any(named: 'proofManifestJson'),
              thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
              onProgress: any(named: 'onProgress'),
            ),
          ).thenAnswer((_) async => pausedUpload);
          when(
            () => mockUploadManager.getUpload(any()),
          ).thenReturn(pausedUpload);

          final result = await service.publishVideo(draft: _createTestDraft());

          expect(result, isA<PublishError>());
        },
        timeout: const Timeout(Duration(seconds: 15)),
      );
    });

    group('draft upload composition', () {
      test("hands the materializer every account's unfinished "
          'uploads', () async {
        _setupSuccessfulPublish(
          mockAuthService: mockAuthService,
          mockUploadManager: mockUploadManager,
          mockDraftService: mockDraftService,
          mockVideoEventPublisher: mockVideoEventPublisher,
        );
        final unfinished = [_createPendingUpload(status: UploadStatus.failed)];
        when(
          () => mockUploadManager.unfinishedUploadsOfAllOwners(),
        ).thenAnswer((_) async => unfinished);

        await service.publishVideo(draft: _createTestDraft());

        final readUploads =
            verify(
                  () => mockDraftMaterializer.materialize(
                    draft: any(named: 'draft'),
                    unfinishedUploads: captureAny(named: 'unfinishedUploads'),
                    videoDuration: any(named: 'videoDuration'),
                  ),
                ).captured.single
                as Future<List<PendingUpload>> Function();
        expect(await readUploads(), same(unfinished));
      });

      test(
        'forwards materialized output and registers transient renders',
        () async {
          _setupSuccessfulPublish(
            mockAuthService: mockAuthService,
            mockUploadManager: mockUploadManager,
            mockDraftService: mockDraftService,
            mockVideoEventPublisher: mockVideoEventPublisher,
          );
          final videoFile = File('/materialized/video.mp4');
          const transientPaths = {'/materialized/stop-motion.mp4'};
          when(
            () => mockDraftMaterializer.materialize(
              draft: any(named: 'draft'),
              unfinishedUploads: any(named: 'unfinishedUploads'),
              videoDuration: any(named: 'videoDuration'),
            ),
          ).thenAnswer(
            (_) async => (
              videoFile: videoFile,
              videoWidth: 1080,
              videoHeight: 1920,
              videoDuration: const Duration(seconds: 5),
              transientRenderPaths: transientPaths,
            ),
          );
          final draft = _createTestDraft(
            proofManifestJson: '{"proof":"manifest"}',
            thumbnailTimestamp: const Duration(seconds: 2),
          );

          final result = await service.publishVideo(draft: draft);

          expect(result, isA<PublishSuccess>());
          verify(
            () => mockUploadManager.startUpload(
              videoFile: videoFile,
              nostrPubkey: 'test_pubkey',
              title: 'Test Video',
              description: 'Test description',
              hashtags: any(
                named: 'hashtags',
                that: unorderedEquals(['test', 'video']),
              ),
              videoWidth: 1080,
              videoHeight: 1920,
              videoDuration: const Duration(seconds: 5),
              proofManifestJson: '{"proof":"manifest"}',
              thumbnailTimestamp: const Duration(seconds: 2),
              onProgress: any(named: 'onProgress'),
            ),
          ).called(1);
          verify(
            () => mockUploadManager.registerTransientRenderPaths(
              'test_upload_id',
              transientPaths,
            ),
          ).called(1);
        },
      );
    });

    group('upload reuse', () {
      for (final missingRender in [false, true]) {
        test(
          'publishes the full multi-clip draft with '
          '${missingRender ? 'a missing render file' : 'no cached render'}',
          () async {
            final first = _createTestClip().copyWith(
              video: EditorVideo.file('/test/first.mp4'),
            );
            final second = _createTestClip().copyWith(
              id: 'second',
              video: EditorVideo.file('/test/second.mp4'),
            );
            final draft = _createTestDraft().copyWith(
              clips: [first, second],
              finalRenderedClip: missingRender
                  ? _createTestClip().copyWith(
                      video: EditorVideo.file('/test/missing.mp4'),
                    )
                  : null,
            );
            _setupSuccessfulPublish(
              mockAuthService: mockAuthService,
              mockUploadManager: mockUploadManager,
              mockDraftService: mockDraftService,
              mockVideoEventPublisher: mockVideoEventPublisher,
              readyUpload: _createPendingUpload(
                status: UploadStatus.readyToPublish,
                videoId: 'merged-video',
              ),
            );
            final firstOnly = _createPendingUpload(
              status: UploadStatus.readyToPublish,
              videoId: 'first-only',
            ).copyWith(id: 'earlier', localVideoPath: '/test/first.mp4');
            when(() => mockUploadManager.findReusableUpload('/test/first.mp4'))
                .thenReturn(firstOnly);

            final result = await service.publishVideo(draft: draft);

            expect(
              result,
              isA<PublishSuccess>().having(
                (success) => success.stableId,
                'published video',
                'merged-video',
              ),
            );
            verifyNever(() => mockUploadManager.findReusableUpload(any()));
            verify(
              () => mockDraftMaterializer.materialize(
                draft: draft,
                unfinishedUploads: any(named: 'unfinishedUploads'),
                videoDuration: any(named: 'videoDuration'),
              ),
            ).called(1);
          },
        );
      }

      test('stops before saving when the account changes during the '
          'active upload check', () async {
        final upload = _createPendingUpload(
          status: UploadStatus.readyToPublish,
        );
        _setupSuccessfulPublish(
          mockAuthService: mockAuthService,
          mockUploadManager: mockUploadManager,
          mockDraftService: mockDraftService,
          mockVideoEventPublisher: mockVideoEventPublisher,
          readyUpload: upload,
        );
        final draft = _createTestDraft();
        expect(await service.publishVideo(draft: draft), isA<PublishSuccess>());
        clearInteractions(mockDraftService);
        clearInteractions(mockVideoEventPublisher);

        var owner = upload.nostrPubkey;
        when(() => mockAuthService.currentPublicKeyHex)
            .thenAnswer((_) => owner);
        when(() => mockUploadManager.getUpload(upload.id)).thenAnswer((_) {
          owner = 'b' * 64;
          return upload;
        });

        final result = await service.publishVideo(draft: draft);

        expect(result, const PublishError(PublishErrorKind.accountChanged));
        verifyNever(() => mockDraftService.saveDraft(any()));
        verifyZeroInteractions(mockVideoEventPublisher);
      });

      test('prefers the complete render over a first clip uploaded in '
          'the same session', () async {
        _setupSuccessfulPublish(
          mockAuthService: mockAuthService,
          mockUploadManager: mockUploadManager,
          mockDraftService: mockDraftService,
          mockVideoEventPublisher: mockVideoEventPublisher,
        );
        final original = _createTestDraft();
        expect(
          await service.publishVideo(draft: original),
          isA<PublishSuccess>(),
        );
        clearInteractions(mockDraftMaterializer);

        final dir = Directory.systemTemp.createTempSync('merged_draft_');
        addTearDown(() => dir.deleteSync(recursive: true));
        final file = File('${dir.path}/render.mp4')..writeAsBytesSync([1]);
        final draft = original.copyWith(
          clips: [
            ...original.clips,
            _createTestClip().copyWith(
              id: 'second',
              video: EditorVideo.file('/test/second.mp4'),
            ),
          ],
          finalRenderedClip: _createTestClip().copyWith(
            id: 'render',
            video: EditorVideo.file(file.path),
          ),
        );
        final rendered = _createPendingUpload(
          status: UploadStatus.readyToPublish,
          videoId: 'full-render',
        ).copyWith(id: 'rendered', localVideoPath: file.path);
        when(() => mockUploadManager.findReusableUpload(file.path))
            .thenReturn(rendered);
        when(() => mockUploadManager.getUpload(rendered.id))
            .thenReturn(rendered);

        final result = await service.publishVideo(draft: draft);

        expect(
          result,
          isA<PublishSuccess>().having(
            (success) => success.stableId,
            'published video',
            'full-render',
          ),
        );
        verifyZeroInteractions(mockDraftMaterializer);
      });

      test('reuses readyToPublish upload matching video path', () async {
        when(() => mockAuthService.isAuthenticated).thenReturn(true);
        when(
          () => mockAuthService.currentPublicKeyHex,
        ).thenReturn('test_pubkey');
        when(() => mockDraftService.saveDraft(any())).thenAnswer((_) async {});
        when(() => mockUploadManager.isInitialized).thenReturn(true);

        final readyUpload = _createPendingUpload(
          status: UploadStatus.readyToPublish,
        );
        when(
          () => mockUploadManager.findReusableUpload(any()),
        ).thenReturn(readyUpload);
        when(() => mockUploadManager.getUpload(any())).thenReturn(readyUpload);
        when(
          () => mockVideoEventPublisher.publishVideoEvent(
            allowVideoReuse: any(named: 'allowVideoReuse'),
            upload: any(named: 'upload'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            expirationTimestamp: any(named: 'expirationTimestamp'),
            allowAudioReuse: any(named: 'allowAudioReuse'),
            selectedAudio: any(named: 'selectedAudio'),
            onEventSigned: any(named: 'onEventSigned'),
            onPublishedEvent: any(named: 'onPublishedEvent'),
            onAudioReuseDegraded: any(named: 'onAudioReuseDegraded'),
          ),
        ).thenAnswer((_) async => true);

        final draft = _createTestDraft();
        final result = await service.publishVideo(draft: draft);

        expect(result, isA<PublishSuccess>());
        // Should NOT have started a new upload.
        verifyNever(
          () => mockUploadManager.startUpload(
            videoFile: any(named: 'videoFile'),
            nostrPubkey: any(named: 'nostrPubkey'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            videoWidth: any(named: 'videoWidth'),
            videoHeight: any(named: 'videoHeight'),
            videoDuration: any(named: 'videoDuration'),
            proofManifestJson: any(named: 'proofManifestJson'),
            thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
            onProgress: any(named: 'onProgress'),
          ),
        );
      });

      test(
        'falls through to new upload when no reusable upload exists',
        () async {
          _setupSuccessfulPublish(
            mockAuthService: mockAuthService,
            mockUploadManager: mockUploadManager,
            mockDraftService: mockDraftService,
            mockVideoEventPublisher: mockVideoEventPublisher,
          );

          // Explicitly return null for path lookup.
          when(
            () => mockUploadManager.findReusableUpload(any()),
          ).thenReturn(null);

          final draft = _createTestDraft();
          final result = await service.publishVideo(draft: draft);

          expect(result, isA<PublishSuccess>());
          verify(
            () => mockUploadManager.startUpload(
              videoFile: any(named: 'videoFile'),
              nostrPubkey: any(named: 'nostrPubkey'),
              title: any(named: 'title'),
              description: any(named: 'description'),
              hashtags: any(named: 'hashtags'),
              videoWidth: any(named: 'videoWidth'),
              videoHeight: any(named: 'videoHeight'),
              videoDuration: any(named: 'videoDuration'),
              proofManifestJson: any(named: 'proofManifestJson'),
              thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
              onProgress: any(named: 'onProgress'),
            ),
          ).called(1);
        },
      );

      test('resumes interrupted upload when reusable upload is in '
          'uploading status', () async {
        when(() => mockAuthService.isAuthenticated).thenReturn(true);
        when(
          () => mockAuthService.currentPublicKeyHex,
        ).thenReturn('test_pubkey');
        when(() => mockDraftService.saveDraft(any())).thenAnswer((_) async {});
        when(() => mockUploadManager.isInitialized).thenReturn(true);

        final uploadingUpload = _createPendingUpload(
          status: UploadStatus.uploading,
        );
        final readyUpload = _createPendingUpload(
          status: UploadStatus.readyToPublish,
        );

        when(
          () => mockUploadManager.findReusableUpload(any()),
        ).thenReturn(uploadingUpload);

        // First call returns uploading (triggers resume),
        // subsequent calls return readyToPublish (poll succeeds).
        var getUploadCalls = 0;
        when(() => mockUploadManager.getUpload(any())).thenAnswer((_) {
          getUploadCalls++;
          return getUploadCalls <= 1 ? uploadingUpload : readyUpload;
        });
        when(
          () => mockUploadManager.resumeInterruptedUpload(any()),
        ).thenAnswer((_) async {});
        when(
          () => mockVideoEventPublisher.publishVideoEvent(
            allowVideoReuse: any(named: 'allowVideoReuse'),
            upload: any(named: 'upload'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            expirationTimestamp: any(named: 'expirationTimestamp'),
            allowAudioReuse: any(named: 'allowAudioReuse'),
            selectedAudio: any(named: 'selectedAudio'),
            onEventSigned: any(named: 'onEventSigned'),
            onPublishedEvent: any(named: 'onPublishedEvent'),
            onAudioReuseDegraded: any(named: 'onAudioReuseDegraded'),
          ),
        ).thenAnswer((_) async => true);

        final draft = _createTestDraft();
        final result = await service.publishVideo(draft: draft);

        expect(result, isA<PublishSuccess>());
        verify(
          () => mockUploadManager.resumeInterruptedUpload(uploadingUpload.id),
        ).called(1);
        verifyNever(
          () => mockUploadManager.startUpload(
            videoFile: any(named: 'videoFile'),
            nostrPubkey: any(named: 'nostrPubkey'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            videoWidth: any(named: 'videoWidth'),
            videoHeight: any(named: 'videoHeight'),
            videoDuration: any(named: 'videoDuration'),
            proofManifestJson: any(named: 'proofManifestJson'),
            thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
            onProgress: any(named: 'onProgress'),
          ),
        );
      });

      group('with another cover (#12746)', () {
        const oldTimestamp = Duration(milliseconds: 210);
        const newTimestamp = Duration(milliseconds: 3400);
        const newCover = 'https://test.cdn/other-cover.jpg';
        final uploaded = _createPendingUpload(
          status: UploadStatus.readyToPublish,
        ).copyWith(thumbnailTimestamp: oldTimestamp);

        setUp(() {
          _setupSuccessfulPublish(
            mockAuthService: mockAuthService,
            mockUploadManager: mockUploadManager,
            mockDraftService: mockDraftService,
            mockVideoEventPublisher: mockVideoEventPublisher,
            readyUpload: uploaded,
          );
          when(
            () => mockUploadManager.findReusableUpload(any()),
          ).thenReturn(uploaded);
          when(
            () => mockUploadManager.replaceCover(uploaded.id, newTimestamp),
          ).thenAnswer(
            (_) async => uploaded.copyWith(
              thumbnailPath: newCover,
              thumbnailTimestamp: newTimestamp,
            ),
          );
        });

        Future<PublishResult> publish(Duration? cover) => service.publishVideo(
          draft: _createTestDraft(thumbnailTimestamp: cover),
        );

        Object? publishedCover() => verify(
          () => mockVideoEventPublisher.publishVideoEvent(
            allowVideoReuse: any(named: 'allowVideoReuse'),
            upload: captureAny(named: 'upload'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            allowAudioReuse: any(named: 'allowAudioReuse'),
            thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
            onEventSigned: any(named: 'onEventSigned'),
            onPublishedEvent: any(named: 'onPublishedEvent'),
            onAudioReuseDegraded: any(named: 'onAudioReuseDegraded'),
          ),
        ).captured.cast<PendingUpload>().single.thumbnailPath;

        test('publishes it without sending the video again', () async {
          expect(await publish(newTimestamp), isA<PublishSuccess>());

          expect(publishedCover(), equals(newCover));
          verifyZeroInteractions(mockDraftMaterializer);
        });

        test('publishes it after resuming an interrupted upload', () async {
          when(
            () => mockUploadManager.findReusableUpload(any()),
          ).thenReturn(uploaded.copyWith(status: UploadStatus.uploading));
          when(
            () => mockUploadManager.resumeInterruptedUpload(uploaded.id),
          ).thenAnswer((_) async {});

          expect(await publish(newTimestamp), isA<PublishSuccess>());

          verify(
            () => mockUploadManager.resumeInterruptedUpload(uploaded.id),
          ).called(1);
          expect(publishedCover(), equals(newCover));
        });

        test('publishes it when posting again in the same session', () async {
          expect(await publish(oldTimestamp), isA<PublishSuccess>());
          clearInteractions(mockVideoEventPublisher);

          expect(await publish(newTimestamp), isA<PublishSuccess>());

          expect(publishedCover(), equals(newCover));
        });

        // Uploads store whole milliseconds, a cover picked in this session
        // can be more exact.
        for (final (name, cover) in [
          ('the same cover', oldTimestamp),
          (
            'the same cover to the microsecond',
            const Duration(microseconds: 210400),
          ),
          ('no cover picked', null),
        ]) {
          test('keeps the uploaded one with $name', () async {
            expect(await publish(cover), isA<PublishSuccess>());

            expect(publishedCover(), equals(_defaultThumbnailPath));
            verifyNever(() => mockUploadManager.replaceCover(any(), any()));
          });
        }

        test('fails instead of publishing the old one when it cannot be '
            'sent', () async {
          when(
            () => mockUploadManager.replaceCover(any(), any()),
          ).thenThrow(Exception('Thumbnail upload failed'));

          expect(
            await publish(newTimestamp),
            isA<PublishError>().having(
              (error) => error.kind,
              'kind',
              PublishErrorKind.thumbnailFailed,
            ),
          );
          verifyZeroInteractions(mockVideoEventPublisher);
        });
      });

      group('of an interrupted upload', () {
        final uploading = _createPendingUpload(status: UploadStatus.uploading);

        setUp(() {
          _setupSuccessfulPublish(
            mockAuthService: mockAuthService,
            mockUploadManager: mockUploadManager,
            mockDraftService: mockDraftService,
            mockVideoEventPublisher: mockVideoEventPublisher,
          );
          when(
            () => mockUploadManager.findReusableUpload(any()),
          ).thenReturn(uploading);
          when(
            () => mockUploadManager.resumeInterruptedUpload(any()),
          ).thenAnswer((_) async {});
        });

        // Without the end these tests wait for, the post waits for good.
        Future<PublishResult> publish() => service
            .publishVideo(draft: _createTestDraft())
            .timeout(const Duration(seconds: 5));

        test('fails when the upload ends without saving a result', () async {
          when(() => mockUploadManager.getUpload(any())).thenReturn(uploading);

          expect(await publish(), isA<PublishError>());
          verify(
            () => mockUploadManager.resumeInterruptedUpload(uploading.id),
          ).called(1);
        });

        test('names full storage when the failure shows before saving it '
            'fails', () async {
          // Hive shows a new status while it is still writing it to disk, and
          // takes it back when that fails.
          final failed = _createPendingUpload(
            status: UploadStatus.failed,
          ).copyWith(errorMessage: 'Server is temporarily unavailable.');
          final run = Completer<void>();
          when(
            () => mockUploadManager.resumeInterruptedUpload(any()),
          ).thenAnswer((_) => run.future);
          var reads = 0;
          when(() => mockUploadManager.getUpload(any())).thenAnswer((_) {
            if (reads++ == 0) return failed;
            if (!run.isCompleted) {
              run.completeError(
                const FileSystemException(
                  'writeFrom failed',
                  'pending_uploads.hive',
                  OSError('No space left on device', 28),
                ),
              );
            }
            return uploading;
          });

          expect(
            await publish(),
            isA<PublishError>().having(
              (error) => error.kind,
              'kind',
              PublishErrorKind.lowStorage,
            ),
          );
        });

        test('fails when the upload is deleted while it still runs', () async {
          // Deleting the account that owns the upload does this.
          when(
            () => mockUploadManager.resumeInterruptedUpload(any()),
          ).thenAnswer((_) => Completer<void>().future);
          var reads = 0;
          when(
            () => mockUploadManager.getUpload(any()),
          ).thenAnswer((_) => reads++ == 0 ? uploading : null);

          expect(await publish(), isA<PublishError>());
          verify(
            () => mockUploadManager.resumeInterruptedUpload(uploading.id),
          ).called(1);
        });

        test('waits on while the server still processes the video', () async {
          final processing = _createPendingUpload(
            status: UploadStatus.processing,
          );
          final ready = _createPendingUpload(
            status: UploadStatus.readyToPublish,
          );
          var reads = 0;
          when(
            () => mockUploadManager.getUpload(any()),
          ).thenAnswer((_) => reads++ < 3 ? processing : ready);

          expect(await publish(), isA<PublishSuccess>());
        });
      });
    });

    group('error messages', () {
      test('returns user-friendly message for 404 error', () async {
        // Arrange
        when(() => mockAuthService.isAuthenticated).thenReturn(true);
        when(
          () => mockAuthService.currentPublicKeyHex,
        ).thenReturn('test_pubkey');
        when(() => mockDraftService.saveDraft(any())).thenAnswer((_) async {});
        when(() => mockUploadManager.isInitialized).thenReturn(true);
        when(
          () => mockUploadManager.startUpload(
            videoFile: any(named: 'videoFile'),
            nostrPubkey: any(named: 'nostrPubkey'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            videoWidth: any(named: 'videoWidth'),
            videoHeight: any(named: 'videoHeight'),
            videoDuration: any(named: 'videoDuration'),
            proofManifestJson: any(named: 'proofManifestJson'),
            thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
            onProgress: any(named: 'onProgress'),
          ),
        ).thenThrow(Exception('404 not_found'));
        when(
          () => mockBlossomService.getBlossomServer(),
        ).thenAnswer((_) async => 'https://media.divine.video');

        final draft = _createTestDraft();

        // Act
        final result = await service.publishVideo(draft: draft);

        // Assert
        expect(result, isA<PublishError>());
        expect((result as PublishError).kind, PublishErrorKind.serverNotFound);
        expect(result.serverName, 'media.divine.video');
      });

      test('returns user-friendly message for network error', () async {
        // Arrange
        when(() => mockAuthService.isAuthenticated).thenReturn(true);
        when(
          () => mockAuthService.currentPublicKeyHex,
        ).thenReturn('test_pubkey');
        when(() => mockDraftService.saveDraft(any())).thenAnswer((_) async {});
        when(() => mockUploadManager.isInitialized).thenReturn(true);
        when(
          () => mockUploadManager.startUpload(
            videoFile: any(named: 'videoFile'),
            nostrPubkey: any(named: 'nostrPubkey'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            videoWidth: any(named: 'videoWidth'),
            videoHeight: any(named: 'videoHeight'),
            videoDuration: any(named: 'videoDuration'),
            proofManifestJson: any(named: 'proofManifestJson'),
            thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
            onProgress: any(named: 'onProgress'),
          ),
        ).thenThrow(Exception('network connection failed'));
        when(
          () => mockBlossomService.getBlossomServer(),
        ).thenAnswer((_) async => 'https://media.divine.video');

        final draft = _createTestDraft();

        // Act
        final result = await service.publishVideo(draft: draft);

        // Assert
        expect(result, isA<PublishError>());
        expect((result as PublishError).kind, PublishErrorKind.generic);
      });

      test('returns user-friendly message for timeout error', () async {
        when(() => mockAuthService.isAuthenticated).thenReturn(true);
        when(
          () => mockAuthService.currentPublicKeyHex,
        ).thenReturn('test_pubkey');
        when(() => mockDraftService.saveDraft(any())).thenAnswer((_) async {});
        when(() => mockUploadManager.isInitialized).thenReturn(true);
        when(
          () => mockUploadManager.startUpload(
            videoFile: any(named: 'videoFile'),
            nostrPubkey: any(named: 'nostrPubkey'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            videoWidth: any(named: 'videoWidth'),
            videoHeight: any(named: 'videoHeight'),
            videoDuration: any(named: 'videoDuration'),
            proofManifestJson: any(named: 'proofManifestJson'),
            thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
            onProgress: any(named: 'onProgress'),
          ),
        ).thenThrow(Exception('Connection timed out'));
        when(
          () => mockBlossomService.getBlossomServer(),
        ).thenAnswer((_) async => 'https://media.divine.video');

        final draft = _createTestDraft();
        final result = await service.publishVideo(draft: draft);

        expect(result, isA<PublishError>());
        expect((result as PublishError).kind, PublishErrorKind.timeout);
      });

      test('returns user-friendly message for TLS/certificate error', () async {
        when(() => mockAuthService.isAuthenticated).thenReturn(true);
        when(
          () => mockAuthService.currentPublicKeyHex,
        ).thenReturn('test_pubkey');
        when(() => mockDraftService.saveDraft(any())).thenAnswer((_) async {});
        when(() => mockUploadManager.isInitialized).thenReturn(true);
        when(
          () => mockUploadManager.startUpload(
            videoFile: any(named: 'videoFile'),
            nostrPubkey: any(named: 'nostrPubkey'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            videoWidth: any(named: 'videoWidth'),
            videoHeight: any(named: 'videoHeight'),
            videoDuration: any(named: 'videoDuration'),
            proofManifestJson: any(named: 'proofManifestJson'),
            thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
            onProgress: any(named: 'onProgress'),
          ),
        ).thenThrow(Exception('HandshakeException: certificate verify failed'));
        when(
          () => mockBlossomService.getBlossomServer(),
        ).thenAnswer((_) async => 'https://media.divine.video');

        final draft = _createTestDraft();
        final result = await service.publishVideo(draft: draft);

        expect(result, isA<PublishError>());
        expect((result as PublishError).kind, PublishErrorKind.tls);
      });

      test('returns user-friendly message for 413 payload too large', () async {
        when(() => mockAuthService.isAuthenticated).thenReturn(true);
        when(
          () => mockAuthService.currentPublicKeyHex,
        ).thenReturn('test_pubkey');
        when(() => mockDraftService.saveDraft(any())).thenAnswer((_) async {});
        when(() => mockUploadManager.isInitialized).thenReturn(true);
        when(
          () => mockUploadManager.startUpload(
            videoFile: any(named: 'videoFile'),
            nostrPubkey: any(named: 'nostrPubkey'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            videoWidth: any(named: 'videoWidth'),
            videoHeight: any(named: 'videoHeight'),
            videoDuration: any(named: 'videoDuration'),
            proofManifestJson: any(named: 'proofManifestJson'),
            thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
            onProgress: any(named: 'onProgress'),
          ),
        ).thenThrow(Exception('413 payload too large'));
        when(
          () => mockBlossomService.getBlossomServer(),
        ).thenAnswer((_) async => 'https://media.divine.video');

        final draft = _createTestDraft();
        final result = await service.publishVideo(draft: draft);

        expect(result, isA<PublishError>());
        expect((result as PublishError).kind, PublishErrorKind.fileTooLarge);
      });

      test(
        'returns user-friendly message for 500 internal server error',
        () async {
          when(() => mockAuthService.isAuthenticated).thenReturn(true);
          when(
            () => mockAuthService.currentPublicKeyHex,
          ).thenReturn('test_pubkey');
          when(
            () => mockDraftService.saveDraft(any()),
          ).thenAnswer((_) async {});
          when(() => mockUploadManager.isInitialized).thenReturn(true);
          when(
            () => mockUploadManager.startUpload(
              videoFile: any(named: 'videoFile'),
              nostrPubkey: any(named: 'nostrPubkey'),
              title: any(named: 'title'),
              description: any(named: 'description'),
              hashtags: any(named: 'hashtags'),
              videoWidth: any(named: 'videoWidth'),
              videoHeight: any(named: 'videoHeight'),
              videoDuration: any(named: 'videoDuration'),
              proofManifestJson: any(named: 'proofManifestJson'),
              thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
              onProgress: any(named: 'onProgress'),
            ),
          ).thenThrow(Exception('500 internal server error'));
          when(
            () => mockBlossomService.getBlossomServer(),
          ).thenAnswer((_) async => 'https://media.divine.video');

          final draft = _createTestDraft();
          final result = await service.publishVideo(draft: draft);

          expect(result, isA<PublishError>());
          final error = result as PublishError;
          expect(error.kind, PublishErrorKind.serverInternalError);
          expect(error.serverName, 'media.divine.video');
        },
      );

      test(
        'returns user-friendly message for 502/503 service unavailable',
        () async {
          when(() => mockAuthService.isAuthenticated).thenReturn(true);
          when(
            () => mockAuthService.currentPublicKeyHex,
          ).thenReturn('test_pubkey');
          when(
            () => mockDraftService.saveDraft(any()),
          ).thenAnswer((_) async {});
          when(() => mockUploadManager.isInitialized).thenReturn(true);
          when(
            () => mockUploadManager.startUpload(
              videoFile: any(named: 'videoFile'),
              nostrPubkey: any(named: 'nostrPubkey'),
              title: any(named: 'title'),
              description: any(named: 'description'),
              hashtags: any(named: 'hashtags'),
              videoWidth: any(named: 'videoWidth'),
              videoHeight: any(named: 'videoHeight'),
              videoDuration: any(named: 'videoDuration'),
              proofManifestJson: any(named: 'proofManifestJson'),
              thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
              onProgress: any(named: 'onProgress'),
            ),
          ).thenThrow(Exception('502 bad gateway'));
          when(
            () => mockBlossomService.getBlossomServer(),
          ).thenAnswer((_) async => 'https://media.divine.video');

          final draft = _createTestDraft();
          final result = await service.publishVideo(draft: draft);

          expect(result, isA<PublishError>());
          final error = result as PublishError;
          expect(error.kind, PublishErrorKind.serverDown);
          expect(error.serverName, 'media.divine.video');
        },
      );

      test('returns user-friendly message for 401 unauthorized', () async {
        when(() => mockAuthService.isAuthenticated).thenReturn(true);
        when(
          () => mockAuthService.currentPublicKeyHex,
        ).thenReturn('test_pubkey');
        when(() => mockDraftService.saveDraft(any())).thenAnswer((_) async {});
        when(() => mockUploadManager.isInitialized).thenReturn(true);
        when(
          () => mockUploadManager.startUpload(
            videoFile: any(named: 'videoFile'),
            nostrPubkey: any(named: 'nostrPubkey'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            videoWidth: any(named: 'videoWidth'),
            videoHeight: any(named: 'videoHeight'),
            videoDuration: any(named: 'videoDuration'),
            proofManifestJson: any(named: 'proofManifestJson'),
            thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
            onProgress: any(named: 'onProgress'),
          ),
        ).thenThrow(Exception('401 unauthorized'));
        when(
          () => mockBlossomService.getBlossomServer(),
        ).thenAnswer((_) async => 'https://media.divine.video');

        final draft = _createTestDraft();
        final result = await service.publishVideo(draft: draft);

        expect(result, isA<PublishError>());
        expect((result as PublishError).kind, PublishErrorKind.notSignedIn);
      });

      test('returns user-friendly message for 403 forbidden', () async {
        when(() => mockAuthService.isAuthenticated).thenReturn(true);
        when(
          () => mockAuthService.currentPublicKeyHex,
        ).thenReturn('test_pubkey');
        when(() => mockDraftService.saveDraft(any())).thenAnswer((_) async {});
        when(() => mockUploadManager.isInitialized).thenReturn(true);
        when(
          () => mockUploadManager.startUpload(
            videoFile: any(named: 'videoFile'),
            nostrPubkey: any(named: 'nostrPubkey'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            videoWidth: any(named: 'videoWidth'),
            videoHeight: any(named: 'videoHeight'),
            videoDuration: any(named: 'videoDuration'),
            proofManifestJson: any(named: 'proofManifestJson'),
            thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
            onProgress: any(named: 'onProgress'),
          ),
        ).thenThrow(Exception('403 forbidden'));
        when(
          () => mockBlossomService.getBlossomServer(),
        ).thenAnswer((_) async => 'https://media.divine.video');

        final draft = _createTestDraft();
        final result = await service.publishVideo(draft: draft);

        expect(result, isA<PublishError>());
        expect((result as PublishError).kind, PublishErrorKind.forbidden);
      });

      test('returns user-friendly message for file not found', () async {
        when(() => mockAuthService.isAuthenticated).thenReturn(true);
        when(
          () => mockAuthService.currentPublicKeyHex,
        ).thenReturn('test_pubkey');
        when(() => mockDraftService.saveDraft(any())).thenAnswer((_) async {});
        when(() => mockUploadManager.isInitialized).thenReturn(true);
        when(
          () => mockUploadManager.startUpload(
            videoFile: any(named: 'videoFile'),
            nostrPubkey: any(named: 'nostrPubkey'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            videoWidth: any(named: 'videoWidth'),
            videoHeight: any(named: 'videoHeight'),
            videoDuration: any(named: 'videoDuration'),
            proofManifestJson: any(named: 'proofManifestJson'),
            thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
            onProgress: any(named: 'onProgress'),
          ),
        ).thenThrow(Exception('No such file or directory'));
        when(
          () => mockBlossomService.getBlossomServer(),
        ).thenAnswer((_) async => 'https://media.divine.video');

        final draft = _createTestDraft();
        final result = await service.publishVideo(draft: draft);

        expect(result, isA<PublishError>());
        expect((result as PublishError).kind, PublishErrorKind.fileNotFound);
      });

      test('returns user-friendly message for storage full', () async {
        when(() => mockAuthService.isAuthenticated).thenReturn(true);
        when(
          () => mockAuthService.currentPublicKeyHex,
        ).thenReturn('test_pubkey');
        when(() => mockDraftService.saveDraft(any())).thenAnswer((_) async {});
        when(() => mockUploadManager.isInitialized).thenReturn(true);
        when(
          () => mockUploadManager.startUpload(
            videoFile: any(named: 'videoFile'),
            nostrPubkey: any(named: 'nostrPubkey'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            videoWidth: any(named: 'videoWidth'),
            videoHeight: any(named: 'videoHeight'),
            videoDuration: any(named: 'videoDuration'),
            proofManifestJson: any(named: 'proofManifestJson'),
            thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
            onProgress: any(named: 'onProgress'),
          ),
        ).thenThrow(Exception('no space left, disk full'));
        when(
          () => mockBlossomService.getBlossomServer(),
        ).thenAnswer((_) async => 'https://media.divine.video');

        final draft = _createTestDraft();
        final result = await service.publishVideo(draft: draft);

        expect(result, isA<PublishError>());
        expect((result as PublishError).kind, PublishErrorKind.lowStorage);
      });

      test('returns user-friendly message for Nostr relay failure', () async {
        when(() => mockAuthService.isAuthenticated).thenReturn(true);
        when(
          () => mockAuthService.currentPublicKeyHex,
        ).thenReturn('test_pubkey');
        when(() => mockDraftService.saveDraft(any())).thenAnswer((_) async {});
        when(() => mockUploadManager.isInitialized).thenReturn(true);
        when(
          () => mockUploadManager.startUpload(
            videoFile: any(named: 'videoFile'),
            nostrPubkey: any(named: 'nostrPubkey'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            videoWidth: any(named: 'videoWidth'),
            videoHeight: any(named: 'videoHeight'),
            videoDuration: any(named: 'videoDuration'),
            proofManifestJson: any(named: 'proofManifestJson'),
            thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
            onProgress: any(named: 'onProgress'),
          ),
        ).thenThrow(Exception('Failed to publish nostr event'));
        when(
          () => mockBlossomService.getBlossomServer(),
        ).thenAnswer((_) async => 'https://media.divine.video');

        final draft = _createTestDraft();
        final result = await service.publishVideo(draft: draft);

        expect(result, isA<PublishError>());
        expect(
          (result as PublishError).kind,
          PublishErrorKind.nostrPublishFailed,
        );
      });

      test('returns user-friendly message for SocketException '
          '(no internet)', () async {
        when(() => mockAuthService.isAuthenticated).thenReturn(true);
        when(
          () => mockAuthService.currentPublicKeyHex,
        ).thenReturn('test_pubkey');
        when(() => mockDraftService.saveDraft(any())).thenAnswer((_) async {});
        when(() => mockUploadManager.isInitialized).thenReturn(true);
        when(
          () => mockUploadManager.startUpload(
            videoFile: any(named: 'videoFile'),
            nostrPubkey: any(named: 'nostrPubkey'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            videoWidth: any(named: 'videoWidth'),
            videoHeight: any(named: 'videoHeight'),
            videoDuration: any(named: 'videoDuration'),
            proofManifestJson: any(named: 'proofManifestJson'),
            thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
            onProgress: any(named: 'onProgress'),
          ),
        ).thenThrow(Exception('SocketException: Network is unreachable'));
        when(
          () => mockBlossomService.getBlossomServer(),
        ).thenAnswer((_) async => 'https://media.divine.video');

        final draft = _createTestDraft();
        final result = await service.publishVideo(draft: draft);

        expect(result, isA<PublishError>());
        expect((result as PublishError).kind, PublishErrorKind.noInternet);
      });

      test('returns user-friendly message for connection refused', () async {
        when(() => mockAuthService.isAuthenticated).thenReturn(true);
        when(
          () => mockAuthService.currentPublicKeyHex,
        ).thenReturn('test_pubkey');
        when(() => mockDraftService.saveDraft(any())).thenAnswer((_) async {});
        when(() => mockUploadManager.isInitialized).thenReturn(true);
        when(
          () => mockUploadManager.startUpload(
            videoFile: any(named: 'videoFile'),
            nostrPubkey: any(named: 'nostrPubkey'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            videoWidth: any(named: 'videoWidth'),
            videoHeight: any(named: 'videoHeight'),
            videoDuration: any(named: 'videoDuration'),
            proofManifestJson: any(named: 'proofManifestJson'),
            thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
            onProgress: any(named: 'onProgress'),
          ),
        ).thenThrow(Exception('Connection refused'));
        when(
          () => mockBlossomService.getBlossomServer(),
        ).thenAnswer((_) async => 'https://media.divine.video');

        final draft = _createTestDraft();
        final result = await service.publishVideo(draft: draft);

        expect(result, isA<PublishError>());
        expect(
          (result as PublishError).kind,
          PublishErrorKind.serverUnreachable,
        );
      });

      test('re-localizes an already-rendered upload-manager message instead of '
          'passing it through as English rawFallback', () async {
        // The upload manager hands the publish service an already-rendered
        // English sentence via PendingUpload.errorMessage. It must map to a
        // kind (so it re-localizes on resume), not survive as rawFallback.
        const message =
            'No internet connection. Check your WiFi or cellular data '
            'and try again.';
        _stubFailedUpload(
          mockAuthService: mockAuthService,
          mockDraftService: mockDraftService,
          mockUploadManager: mockUploadManager,
          mockBlossomService: mockBlossomService,
          errorMessage: message,
        );

        final result = await service.publishVideo(draft: _createTestDraft());

        expect(result, isA<PublishError>());
        final error = result as PublishError;
        expect(error.kind, PublishErrorKind.noInternet);
        expect(error.rawFallback, isNull);
      });

      test('re-localizes an upload-manager file-too-large message', () async {
        const message =
            'Video is too large to upload. Try recording a shorter video.';
        _stubFailedUpload(
          mockAuthService: mockAuthService,
          mockDraftService: mockDraftService,
          mockUploadManager: mockUploadManager,
          mockBlossomService: mockBlossomService,
          errorMessage: message,
        );

        final result = await service.publishVideo(draft: _createTestDraft());

        expect(result, isA<PublishError>());
        final error = result as PublishError;
        expect(error.kind, PublishErrorKind.fileTooLarge);
        expect(error.rawFallback, isNull);
      });

      test(
        'still renders a genuinely unknown upstream sentence via rawFallback',
        () async {
          const message =
              'A brand new upstream failure we do not classify yet. '
              'Please retry.';
          _stubFailedUpload(
            mockAuthService: mockAuthService,
            mockDraftService: mockDraftService,
            mockUploadManager: mockUploadManager,
            mockBlossomService: mockBlossomService,
            errorMessage: message,
          );

          final result = await service.publishVideo(draft: _createTestDraft());

          expect(result, isA<PublishError>());
          final error = result as PublishError;
          expect(error.kind, PublishErrorKind.generic);
          expect(error.rawFallback, message);
        },
      );
    });

    group('posts for their creator alone', () {
      late _MockPrivateVideosRepository privateVideos;
      final signed = Event(
        'a' * 64,
        34236,
        const [
          ['d', 'test_video_id'],
        ],
        'Test description',
      );

      VideoPublishService privateService({
        PrivateVideosRepository? repository,
      }) => VideoPublishService(
        isDmRestricted: () => dmRestricted,
        draftMaterializer: mockDraftMaterializer,
        uploadManager: mockUploadManager,
        authService: mockAuthService,
        videoEventPublisher: mockVideoEventPublisher,
        blossomService: mockBlossomService,
        draftService: mockDraftService,
        collaboratorInviteService: mockCollaboratorInviteService,
        privateVideosRepository: repository,
        onProgressChanged: ({required draftId, required progress}) {},
      );

      DivineVideoDraft privateDraft({
        Map<String, dynamic>? editorEditingParameters,
      }) => _createTestDraft(
        editorEditingParameters: editorEditingParameters,
      ).copyWith(publishStatus: PublishStatus.localOnly).asPrivatePost();

      setUp(() {
        privateVideos = _MockPrivateVideosRepository();
        _setupSuccessfulPublish(
          mockAuthService: mockAuthService,
          mockUploadManager: mockUploadManager,
          mockDraftService: mockDraftService,
          mockVideoEventPublisher: mockVideoEventPublisher,
        );
        when(
          () => mockUploadManager.updateUploadStatus(any(), any()),
        ).thenAnswer((_) async {});
        when(
          () => mockVideoEventPublisher.publishVideoEvent(
            allowVideoReuse: any(named: 'allowVideoReuse'),
            upload: any(named: 'upload'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            expirationTimestamp: any(named: 'expirationTimestamp'),
            allowAudioReuse: any(named: 'allowAudioReuse'),
            collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
            mentionedPubkeys: any(named: 'mentionedPubkeys'),
            linkUrls: any(named: 'linkUrls'),
            stickerRegions: any(named: 'stickerRegions'),
            creditedSounds: any(named: 'creditedSounds'),
            inspiredByAddressableId: any(named: 'inspiredByAddressableId'),
            inspiredByRelayUrl: any(named: 'inspiredByRelayUrl'),
            inspiredByNpubs: any(named: 'inspiredByNpubs'),
            clipSourceCredits: any(named: 'clipSourceCredits'),
            selectedAudio: any(named: 'selectedAudio'),
            audioShareAttribution: any(named: 'audioShareAttribution'),
            selectedAudioEventId: any(named: 'selectedAudioEventId'),
            selectedAudioRelay: any(named: 'selectedAudioRelay'),
            language: any(named: 'language'),
            contentWarning: any(named: 'contentWarning'),
            thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
            replyContext: any(named: 'replyContext'),
            addReplyToFeed: any(named: 'addReplyToFeed'),
            textTrackRefs: any(named: 'textTrackRefs'),
            textTrackLang: any(named: 'textTrackLang'),
            onEventSigned: any(named: 'onEventSigned'),
            onPublishedEvent: any(named: 'onPublishedEvent'),
            onAudioReuseDegraded: any(named: 'onAudioReuseDegraded'),
            onPrivateEventSigned: any(named: 'onPrivateEventSigned'),
            seriesCoordinate: any(named: 'seriesCoordinate'),
            scheduledAt: any(named: 'scheduledAt'),
            onScheduledEventSigned: any(named: 'onScheduledEventSigned'),
          ),
        ).thenAnswer((invocation) async {
          final onSigned =
              invocation.namedArguments[#onPrivateEventSigned]
                  as void Function(Event)?;
          expect(onSigned, isNotNull, reason: 'the video would be posted');
          onSigned!(signed);
          return true;
        });
      });

      for (final (access, linkStillWorks) in [
        (HiddenFilesAccess.ownerOnly, false),
        (HiddenFilesAccess.linkStillWorks, true),
      ]) {
        test('are kept on the server when files are ${access.name}', () async {
          when(
            () => privateVideos.keepUnposted(signed),
          ).thenAnswer((_) async => access);

          final result = await privateService(
            repository: privateVideos,
          ).publishVideo(draft: privateDraft());

          expect(
            result,
            equals(PublishedPrivately(fileLinkStillWorks: linkStillWorks)),
          );
          verify(() => privateVideos.keepUnposted(signed)).called(1);
        });
      }

      for (final (failure, kind) in [
        (
          PrivateVideoFailure.limitReached,
          PublishErrorKind.privateLimitReached,
        ),
        (PrivateVideoFailure.unavailable, PublishErrorKind.nostrPublishFailed),
      ]) {
        test('fail as ${kind.name} on ${failure.name}', () async {
          when(
            () => privateVideos.keepUnposted(signed),
          ).thenThrow(PrivateVideoException(failure));

          expect(
            await privateService(
              repository: privateVideos,
            ).publishVideo(draft: privateDraft()),
            isA<PublishError>().having((e) => e.kind, 'kind', kind),
          );
        });
      }

      for (final (name, addTo)
          in <(String, DivineVideoDraft Function(DivineVideoDraft))>[
            (
              'a reply',
              (draft) => draft.copyWith(
                videoReplyContext: const VideoReplyContext(
                  rootEventId: 'root',
                  rootEventKind: 34236,
                  rootAuthorPubkey: 'author',
                  rootAddressableId: '34236:author:root',
                ),
              ),
            ),
            (
              'a video with a poll',
              (draft) => draft.copyWith(
                editorStateHistory: _historyWith(
                  SocialStickerData.poll(
                    SocialStickerKind.poll,
                  ).copyWith(pollQuestion: 'Sun?', pollOptions: ['Yes', 'No']),
                ),
              ),
            ),
          ]) {
        test('are refused for $name, which others would see', () async {
          expect(
            await privateService(
              repository: privateVideos,
            ).publishVideo(draft: addTo(privateDraft())),
            equals(const PublishError(PublishErrorKind.localOnly)),
          );
          verifyNever(() => privateVideos.keepUnposted(signed));
        });
      }

      test('are refused, not posted, once private videos are off', () async {
        expect(
          await privateService().publishVideo(draft: privateDraft()),
          equals(const PublishError(PublishErrorKind.localOnly)),
        );
        verifyZeroInteractions(mockUploadManager);
        verifyZeroInteractions(mockVideoEventPublisher);
      });

      test('upload their captions without an event for them', () async {
        when(
          () => privateVideos.keepUnposted(signed),
        ).thenAnswer((_) async => HiddenFilesAccess.ownerOnly);
        when(
          () => mockBlossomService.uploadSubtitleVtt(
            bytes: any(named: 'bytes'),
          ),
        ).thenAnswer(
          (_) async => const BlossomUploadResult(
            success: true,
            url: 'https://media.divine.video/vtt123',
          ),
        );

        final result = await privateService(repository: privateVideos)
            .publishVideo(
              draft: privateDraft(
                editorEditingParameters: {
                  'meta': {
                    'captions': const CaptionTrack(
                      presetId: 'classic',
                      languageTag: 'de-CH',
                      cues: [
                        CaptionCue(
                          id: 'cue-0',
                          text: 'Hallo.',
                          start: Duration.zero,
                          end: Duration(seconds: 1),
                        ),
                      ],
                    ).toJson(),
                  },
                },
              ),
            );

        expect(result, isA<PublishedPrivately>());
        verify(
          () => mockBlossomService.uploadSubtitleVtt(
            bytes: any(named: 'bytes'),
          ),
        ).called(1);
        verifyNever(
          () => mockVideoEventPublisher.publishSubtitleTrack(
            vineId: any(named: 'vineId'),
            vttContent: any(named: 'vttContent'),
            blossomUrl: any(named: 'blossomUrl'),
            lang: any(named: 'lang'),
          ),
        );
      });
    });

    group('a post for everyone after a failed "Only me" upload', () {
      late _MockPrivateVideosRepository privateVideos;

      Future<PublishResult> publish() => VideoPublishService(
        isDmRestricted: () => dmRestricted,
        draftMaterializer: mockDraftMaterializer,
        uploadManager: mockUploadManager,
        authService: mockAuthService,
        videoEventPublisher: mockVideoEventPublisher,
        blossomService: mockBlossomService,
        draftService: mockDraftService,
        collaboratorInviteService: mockCollaboratorInviteService,
        privateVideosRepository: privateVideos,
        onProgressChanged: ({required draftId, required progress}) {},
      ).publishVideo(draft: _createTestDraft());

      setUp(() {
        privateVideos = _MockPrivateVideosRepository();
        _setupSuccessfulPublish(
          mockAuthService: mockAuthService,
          mockUploadManager: mockUploadManager,
          mockDraftService: mockDraftService,
          mockVideoEventPublisher: mockVideoEventPublisher,
        );
      });

      test('opens the files that upload closed', () async {
        when(
          () => privateVideos.openFiles(any()),
        ).thenAnswer((_) async {});

        expect(await publish(), isA<PublishSuccess>());

        final urls = verify(
          () => privateVideos.openFiles(captureAny()),
        ).captured.single;
        expect(
          urls,
          equals(['https://test.cdn/video.mp4', _defaultThumbnailPath]),
        );
      });

      test('is not posted while they stay closed', () async {
        when(() => privateVideos.openFiles(any())).thenThrow(
          const PrivateVideoException(PrivateVideoFailure.unavailable),
        );

        expect(
          await publish(),
          isA<PublishError>().having(
            (error) => error.kind,
            'kind',
            PublishErrorKind.nostrPublishFailed,
          ),
        );
        verifyZeroInteractions(mockVideoEventPublisher);
      });
    });

    group('scheduled posts', () {
      late _MockScheduledPostsRepository repository;
      final publishAt = DateTime.now().toUtc().add(const Duration(hours: 5));
      final publishAtSecs = publishAt.millisecondsSinceEpoch ~/ 1000;

      VideoPublishService scheduledService({
        AppendSeriesEpisode? appendToSeries,
      }) => VideoPublishService(
        isDmRestricted: () => dmRestricted,
        draftMaterializer: mockDraftMaterializer,
        uploadManager: mockUploadManager,
        authService: mockAuthService,
        videoEventPublisher: mockVideoEventPublisher,
        blossomService: mockBlossomService,
        draftService: mockDraftService,
        collaboratorInviteService: mockCollaboratorInviteService,
        scheduledPostsRepository: repository,
        onProgressChanged: ({required draftId, required progress}) {},
        appendToSeries: appendToSeries,
      );

      /// Answers `publishVideoEvent` the way the real publisher does for a
      /// scheduled post: signs for the requested time and hands it back.
      /// [handsOver] false breaks that contract: true, but no event.
      /// [degradesAudio] reports the sound dropped, as the publisher does
      /// before handing the event over.
      Event stubScheduledSigning({
        bool handsOver = true,
        bool degradesAudio = false,
        HeldPostEvent? heldSound,
      }) {
        final signed = Event(
          'a' * 64,
          34236,
          const [
            ['d', 'test_video_id'],
          ],
          'Test description',
          createdAt: publishAtSecs,
        );
        when(
          () => mockVideoEventPublisher.publishVideoEvent(
            allowVideoReuse: any(named: 'allowVideoReuse'),
            upload: any(named: 'upload'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            expirationTimestamp: any(named: 'expirationTimestamp'),
            allowAudioReuse: any(named: 'allowAudioReuse'),
            collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
            mentionedPubkeys: any(named: 'mentionedPubkeys'),
            inspiredByAddressableId: any(named: 'inspiredByAddressableId'),
            inspiredByRelayUrl: any(named: 'inspiredByRelayUrl'),
            inspiredByNpubs: any(named: 'inspiredByNpubs'),
            clipSourceCredits: any(named: 'clipSourceCredits'),
            selectedAudio: any(named: 'selectedAudio'),
            audioShareAttribution: any(named: 'audioShareAttribution'),
            selectedAudioEventId: any(named: 'selectedAudioEventId'),
            selectedAudioRelay: any(named: 'selectedAudioRelay'),
            language: any(named: 'language'),
            contentWarning: any(named: 'contentWarning'),
            thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
            replyContext: any(named: 'replyContext'),
            addReplyToFeed: any(named: 'addReplyToFeed'),
            textTrackRefs: any(named: 'textTrackRefs'),
            textTrackLang: any(named: 'textTrackLang'),
            onEventSigned: any(named: 'onEventSigned'),
            onPublishedEvent: any(named: 'onPublishedEvent'),
            onAudioReuseDegraded: any(named: 'onAudioReuseDegraded'),
            seriesCoordinate: any(named: 'seriesCoordinate'),
            scheduledAt: any(named: 'scheduledAt'),
            onScheduledEventSigned: any(named: 'onScheduledEventSigned'),
          ),
        ).thenAnswer((invocation) async {
          if (degradesAudio) {
            (invocation.namedArguments[#onAudioReuseDegraded]
                    as void Function()?)
                ?.call();
          }
          final onSigned =
              invocation.namedArguments[#onScheduledEventSigned]
                  as ScheduledPostSigned?;
          if (handsOver) onSigned?.call(signed, heldSound);
          return true;
        });
        return signed;
      }

      Map<Symbol, dynamic> capturedPublishArguments() {
        final captured = verify(
          () => mockVideoEventPublisher.publishVideoEvent(
            allowVideoReuse: any(named: 'allowVideoReuse'),
            upload: any(named: 'upload'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            expirationTimestamp: captureAny(named: 'expirationTimestamp'),
            allowAudioReuse: any(named: 'allowAudioReuse'),
            collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
            mentionedPubkeys: any(named: 'mentionedPubkeys'),
            inspiredByAddressableId: any(named: 'inspiredByAddressableId'),
            inspiredByRelayUrl: any(named: 'inspiredByRelayUrl'),
            inspiredByNpubs: any(named: 'inspiredByNpubs'),
            clipSourceCredits: any(named: 'clipSourceCredits'),
            seriesCoordinate: captureAny(named: 'seriesCoordinate'),
            selectedAudio: any(named: 'selectedAudio'),
            audioShareAttribution: any(named: 'audioShareAttribution'),
            selectedAudioEventId: any(named: 'selectedAudioEventId'),
            selectedAudioRelay: any(named: 'selectedAudioRelay'),
            language: any(named: 'language'),
            contentWarning: any(named: 'contentWarning'),
            thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
            replyContext: any(named: 'replyContext'),
            addReplyToFeed: any(named: 'addReplyToFeed'),
            textTrackRefs: any(named: 'textTrackRefs'),
            textTrackLang: any(named: 'textTrackLang'),
            onEventSigned: any(named: 'onEventSigned'),
            onPublishedEvent: any(named: 'onPublishedEvent'),
            onAudioReuseDegraded: any(named: 'onAudioReuseDegraded'),
            scheduledAt: captureAny(named: 'scheduledAt'),
            onScheduledEventSigned: any(named: 'onScheduledEventSigned'),
          ),
        ).captured;
        return {
          #expirationTimestamp: captured[0],
          #seriesCoordinate: captured[1],
          #scheduledAt: captured[2],
        };
      }

      setUp(() {
        repository = _MockScheduledPostsRepository();
        when(
          () => repository.config,
        ).thenReturn(const ScheduledPostRetryConfig());
        when(
          () => repository.enqueue(
            event: any(named: 'event'),
            draftId: any(named: 'draftId'),
            uploadId: any(named: 'uploadId'),
            expireAfterSecs: any(named: 'expireAfterSecs'),
          ),
        ).thenAnswer((invocation) async {
          final event = invocation.namedArguments[#event] as Event;
          return ScheduledPost(
            eventId: event.id,
            ownerPubkey: 'a' * 64,
            draftId: invocation.namedArguments[#draftId] as String,
            kind: event.kind,
            signedEventJson: '{}',
            publishAt: event.createdAt,
            createdAt: DateTime.now(),
          );
        });
        when(() => repository.delete(any())).thenAnswer((_) async {});
        _setupSuccessfulPublish(
          mockAuthService: mockAuthService,
          mockUploadManager: mockUploadManager,
          mockDraftService: mockDraftService,
          mockVideoEventPublisher: mockVideoEventPublisher,
        );
      });

      test(
        'hands the signed event to the outbox and reports it scheduled',
        () async {
          final signed = stubScheduledSigning();
          when(
            () => repository.submit(signed.id),
          ).thenAnswer(
            (_) async => const ScheduledPostSubmitResult.submitted(),
          );
          final draft =
              _createTestDraft(
                collaboratorPubkeys: {
                  syntheticTestPubkey,
                },
              ).copyWith(
                scheduledAt: publishAt,
                expireTime: const Duration(days: 1),
                skipUpdateLastModified: true,
              );

          final result = await scheduledService().publishVideo(draft: draft);

          expect(
            result,
            isA<PublishScheduled>()
                .having((r) => r.eventId, 'eventId', signed.id)
                .having((r) => r.publishAt, 'publishAt', publishAt)
                .having((r) => r.submitted, 'submitted', isTrue),
          );
          final arguments = capturedPublishArguments();
          expect(arguments[#scheduledAt], publishAt);
          expect(arguments[#expirationTimestamp], publishAtSecs + 86400);
          verify(
            () => repository.enqueue(
              event: signed,
              draftId: draft.id,
              uploadId: 'test_upload_id',
              expireAfterSecs: 86400,
            ),
          ).called(1);
          // Invites link to the live video, so they wait for the publish.
          verifyNever(
            () => mockCollaboratorInviteService.sendInvites(
              collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
              creatorPubkey: any(named: 'creatorPubkey'),
              videoAddress: any(named: 'videoAddress'),
              title: any(named: 'title'),
              thumbnailUrl: any(named: 'thumbnailUrl'),
              relayHint: any(named: 'relayHint'),
            ),
          );
        },
      );

      group('with a sound and captions', () {
        final sound = HeldPostEvent(
          Event('a' * 64, 1063, const [], '', createdAt: publishAtSecs),
          savesToMySounds: true,
        );
        final captions = Event(
          'a' * 64,
          39307,
          const [
            ['d', 'subtitles:test_video_id'],
          ],
          'WEBVTT',
          createdAt: publishAtSecs,
        );

        List<HeldPostEvent> enqueuedHeldEvents() =>
            verify(
                  () => repository.enqueue(
                    event: any(named: 'event'),
                    draftId: any(named: 'draftId'),
                    uploadId: any(named: 'uploadId'),
                    expireAfterSecs: any(named: 'expireAfterSecs'),
                    heldEvents: captureAny(named: 'heldEvents'),
                  ),
                ).captured.single
                as List<HeldPostEvent>;

        Future<PublishResult> schedule() {
          final signed = stubScheduledSigning(heldSound: sound);
          when(() => repository.submit(signed.id)).thenAnswer(
            (_) async => const ScheduledPostSubmitResult.submitted(),
          );
          return scheduledService().publishVideo(
            draft:
                _createTestDraft(
                  editorEditingParameters: {
                    'meta': {
                      'captions': const CaptionTrack(
                        presetId: 'classic',
                        languageTag: 'de-CH',
                        cues: [
                          CaptionCue(
                            id: 'cue-0',
                            text: 'Hallo.',
                            start: Duration.zero,
                            end: Duration(seconds: 1),
                          ),
                        ],
                      ).toJson(),
                    },
                  },
                ).copyWith(
                  scheduledAt: publishAt,
                  skipUpdateLastModified: true,
                ),
          );
        }

        setUp(() {
          when(
            () => mockBlossomService.uploadSubtitleVtt(
              bytes: any(named: 'bytes'),
            ),
          ).thenAnswer(
            (_) async => const BlossomUploadResult(
              success: true,
              url: 'https://media.divine.video/vtt123',
            ),
          );
          when(
            () => repository.enqueue(
              event: any(named: 'event'),
              draftId: any(named: 'draftId'),
              uploadId: any(named: 'uploadId'),
              expireAfterSecs: any(named: 'expireAfterSecs'),
              heldEvents: any(named: 'heldEvents'),
            ),
          ).thenAnswer((invocation) async {
            final event = invocation.namedArguments[#event] as Event;
            return ScheduledPost(
              eventId: event.id,
              ownerPubkey: 'a' * 64,
              draftId: invocation.namedArguments[#draftId] as String,
              kind: event.kind,
              signedEventJson: '{}',
              publishAt: event.createdAt,
              createdAt: DateTime.now(),
            );
          });
        });

        test('stores both with the post, signed for its time', () async {
          when(
            () => mockVideoEventPublisher.publishSubtitleTrack(
              vineId: any(named: 'vineId'),
              vttContent: any(named: 'vttContent'),
              blossomUrl: any(named: 'blossomUrl'),
              lang: any(named: 'lang'),
              createdAt: publishAtSecs,
              onScheduledEventSigned: any(named: 'onScheduledEventSigned'),
            ),
          ).thenAnswer((invocation) async {
            (invocation.namedArguments[#onScheduledEventSigned]
                as void Function(Event))(captions);
            return '39307:pk:subtitles:test_video_id';
          });

          expect(await schedule(), isA<PublishScheduled>());
          expect(enqueuedHeldEvents(), [sound, HeldPostEvent(captions)]);
        });

        test('leaves out captions the video does not name', () async {
          when(
            () => mockVideoEventPublisher.publishSubtitleTrack(
              vineId: any(named: 'vineId'),
              vttContent: any(named: 'vttContent'),
              blossomUrl: any(named: 'blossomUrl'),
              lang: any(named: 'lang'),
              createdAt: any(named: 'createdAt'),
              onScheduledEventSigned: any(named: 'onScheduledEventSigned'),
            ),
          ).thenAnswer((invocation) async {
            (invocation.namedArguments[#onScheduledEventSigned]
                as void Function(Event))(captions);
            throw TimeoutException('signer');
          });

          expect(await schedule(), isA<PublishScheduled>());
          expect(enqueuedHeldEvents(), [sound]);
        });
      });

      test('reports a sound the scheduled event had to drop', () async {
        final signed = stubScheduledSigning(degradesAudio: true);
        when(
          () => repository.submit(signed.id),
        ).thenAnswer((_) async => const ScheduledPostSubmitResult.submitted());
        final draft = _createTestDraft().copyWith(
          scheduledAt: publishAt,
          skipUpdateLastModified: true,
        );

        final result = await scheduledService().publishVideo(draft: draft);

        expect(
          result,
          isA<PublishScheduled>().having(
            (r) => r.audioReuseDegraded,
            'audioReuseDegraded',
            isTrue,
          ),
        );
      });

      test('keeps the post locally when the relay cannot be reached', () async {
        final signed = stubScheduledSigning();
        when(() => repository.submit(signed.id)).thenAnswer(
          (_) async => const ScheduledPostSubmitResult.retryLater('http_404'),
        );
        final draft = _createTestDraft().copyWith(
          scheduledAt: publishAt,
          skipUpdateLastModified: true,
        );

        final result = await scheduledService().publishVideo(draft: draft);

        expect(
          result,
          isA<PublishScheduled>().having(
            (r) => r.submitted,
            'submitted',
            isFalse,
          ),
        );
        verifyNever(() => repository.delete(any()));
      });

      test(
        'a relay refusal is a scheduleRejected error and drops the row',
        () async {
          final signed = stubScheduledSigning();
          when(() => repository.submit(signed.id)).thenAnswer(
            (_) async => const ScheduledPostSubmitResult.rejected(
              kind: ScheduleRejectionKind.overCap,
              message: 'author already has 100 posts pending',
            ),
          );
          final draft = _createTestDraft().copyWith(
            scheduledAt: publishAt,
            skipUpdateLastModified: true,
          );

          final result = await scheduledService().publishVideo(draft: draft);

          expect(
            result,
            isA<PublishError>().having(
              (e) => e.kind,
              'kind',
              PublishErrorKind.scheduleRejected,
            ),
          );
          verify(() => repository.delete(signed.id)).called(1);
        },
      );

      test(
        'a signer that moves created_at fails as a schedule rejection',
        () async {
          stubScheduledSigning();
          _stubPublishVideoEventThrows(
            mockVideoEventPublisher,
            const ScheduledSignatureTimestampException(
              requestedCreatedAt: 1800000000,
              signedCreatedAt: 1700000000,
            ),
          );
          final draft = _createTestDraft().copyWith(
            scheduledAt: publishAt,
            skipUpdateLastModified: true,
          );

          final result = await scheduledService().publishVideo(draft: draft);

          expect(
            result,
            isA<PublishError>().having(
              (e) => e.kind,
              'kind',
              PublishErrorKind.scheduleRejected,
            ),
          );
          verifyNever(() => repository.submit(any()));
        },
      );

      test(
        'keeps the draft when the publisher returns without the signed event',
        () async {
          stubScheduledSigning(handsOver: false);
          final draft = _createTestDraft(
            collaboratorPubkeys: {syntheticTestPubkey},
          ).copyWith(scheduledAt: publishAt, skipUpdateLastModified: true);

          final result = await scheduledService().publishVideo(draft: draft);

          expect(
            result,
            isA<PublishError>().having(
              (e) => e.rawFallback,
              'no raw text for the user',
              isNull,
            ),
          );
          verifyNever(
            () => mockCollaboratorInviteService.sendInvites(
              collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
              creatorPubkey: any(named: 'creatorPubkey'),
              videoAddress: any(named: 'videoAddress'),
              title: any(named: 'title'),
              thumbnailUrl: any(named: 'thumbnailUrl'),
              relayHint: any(named: 'relayHint'),
            ),
          );
          final saved =
              verify(
                    () => mockDraftService.saveDraft(captureAny()),
                  ).captured.last
                  as DivineVideoDraft;
          expect(saved.publishStatus, PublishStatus.failed);
        },
      );

      test(
        'posts now when the time is inside the direct-publish lead',
        () async {
          stubScheduledSigning();
          final draft = _createTestDraft().copyWith(
            scheduledAt: DateTime.now().toUtc().add(const Duration(minutes: 1)),
            skipUpdateLastModified: true,
          );

          final result = await scheduledService().publishVideo(draft: draft);

          expect(result, isA<PublishSuccess>());
          expect(capturedPublishArguments()[#scheduledAt], isNull);
          verifyNever(() => repository.submit(any()));
        },
      );

      test('refuses a Together post with a post time, before '
          'publishing', () async {
        final draft = DivineVideoDraft.create(
          clips: _createTestDraft().clips,
          title: 'Together',
          description: '',
          hashtags: const {},
          selectedApproach: 'video',
          collabRoomId: '0123456789abcdef0123456789abcdef',
        ).copyWith(scheduledAt: publishAt);

        final result = await scheduledService().publishVideo(draft: draft);

        expect(
          result,
          isA<PublishError>().having(
            (error) => error.kind,
            'kind',
            PublishErrorKind.scheduleRejected,
          ),
        );
        verifyZeroInteractions(mockVideoEventPublisher);
        verifyZeroInteractions(repository);
      });

      test('schedules a series episode signed into its series, and adds it '
          'to the series only once it goes live', () async {
        final creator = testPubkeyFromSeed(1);
        final series = '30005:$creator:series-d-tag';
        when(() => mockAuthService.currentPublicKeyHex).thenReturn(creator);
        final signed = stubScheduledSigning();
        when(
          () => repository.submit(signed.id),
        ).thenAnswer((_) async => const ScheduledPostSubmitResult.submitted());
        final appended = <String>[];
        final draft = _createTestDraft().copyWith(
          seriesSelection: ExistingVideoSeries(series),
          scheduledAt: publishAt,
          skipUpdateLastModified: true,
        );

        final result = await scheduledService(
          appendToSeries: (_, episode) async {
            appended.add(episode);
            return SeriesEpisodeOutcome.settled;
          },
        ).publishVideo(draft: draft);

        expect(result, isA<PublishScheduled>());
        final arguments = capturedPublishArguments();
        expect(arguments[#scheduledAt], publishAt);
        expect(arguments[#seriesCoordinate], series);
        expect(appended, isEmpty);
        verify(
          () => repository.enqueue(
            event: signed,
            draftId: draft.id,
            uploadId: any(named: 'uploadId'),
            expireAfterSecs: any(named: 'expireAfterSecs'),
          ),
        ).called(1);
      });

      test('schedules a timed post outside a series kept while series are '
          'off', () async {
        final creator = testPubkeyFromSeed(1);
        when(() => mockAuthService.currentPublicKeyHex).thenReturn(creator);
        final signed = stubScheduledSigning();
        when(
          () => repository.submit(signed.id),
        ).thenAnswer((_) async => const ScheduledPostSubmitResult.submitted());
        final draft = _createTestDraft().copyWith(
          seriesSelection: ExistingVideoSeries('30005:$creator:series-d-tag'),
          scheduledAt: publishAt,
          skipUpdateLastModified: true,
        );

        final result = await scheduledService().publishVideo(draft: draft);

        expect(result, isA<PublishScheduled>());
        final arguments = capturedPublishArguments();
        expect(arguments[#scheduledAt], publishAt);
        expect(arguments[#seriesCoordinate], isNull);
        verify(
          () => repository.enqueue(
            event: signed,
            draftId: draft.id,
            uploadId: any(named: 'uploadId'),
            expireAfterSecs: any(named: 'expireAfterSecs'),
          ),
        ).called(1);
      });

      test(
        'refuses to post a timed draft now when no outbox is wired',
        () async {
          stubScheduledSigning();
          final draft = _createTestDraft().copyWith(
            scheduledAt: publishAt,
            skipUpdateLastModified: true,
          );

          final result = await service.publishVideo(draft: draft);

          expect(
            result,
            isA<PublishError>().having(
              (e) => e.kind,
              'kind',
              PublishErrorKind.scheduleRejected,
            ),
          );
          verifyNever(
            () => mockVideoEventPublisher.publishVideoEvent(
              allowVideoReuse: any(named: 'allowVideoReuse'),
              upload: any(named: 'upload'),
              title: any(named: 'title'),
              description: any(named: 'description'),
              hashtags: any(named: 'hashtags'),
              expirationTimestamp: any(named: 'expirationTimestamp'),
              allowAudioReuse: any(named: 'allowAudioReuse'),
              collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
              mentionedPubkeys: any(named: 'mentionedPubkeys'),
              inspiredByAddressableId: any(named: 'inspiredByAddressableId'),
              inspiredByRelayUrl: any(named: 'inspiredByRelayUrl'),
              inspiredByNpubs: any(named: 'inspiredByNpubs'),
              clipSourceCredits: any(named: 'clipSourceCredits'),
              selectedAudio: any(named: 'selectedAudio'),
              audioShareAttribution: any(named: 'audioShareAttribution'),
              selectedAudioEventId: any(named: 'selectedAudioEventId'),
              selectedAudioRelay: any(named: 'selectedAudioRelay'),
              language: any(named: 'language'),
              contentWarning: any(named: 'contentWarning'),
              thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
              replyContext: any(named: 'replyContext'),
              addReplyToFeed: any(named: 'addReplyToFeed'),
              textTrackRefs: any(named: 'textTrackRefs'),
              textTrackLang: any(named: 'textTrackLang'),
              onEventSigned: any(named: 'onEventSigned'),
              onPublishedEvent: any(named: 'onPublishedEvent'),
              onAudioReuseDegraded: any(named: 'onAudioReuseDegraded'),
              scheduledAt: any(named: 'scheduledAt'),
              onScheduledEventSigned: any(named: 'onScheduledEventSigned'),
            ),
          );
        },
      );
    });

    group('content language self-labelling', () {
      VideoPublishService buildServiceWithLanguage(
        LanguagePreferenceService languageService,
      ) => VideoPublishService(
        isDmRestricted: () => dmRestricted,
        draftMaterializer: mockDraftMaterializer,
        uploadManager: mockUploadManager,
        authService: mockAuthService,
        videoEventPublisher: mockVideoEventPublisher,
        blossomService: mockBlossomService,
        draftService: mockDraftService,
        collaboratorInviteService: mockCollaboratorInviteService,
        mentionResolutionService: mockMentionResolutionService,
        performanceMonitor: fakePerformanceMonitor,
        languagePreferenceService: languageService,
        onProgressChanged: ({
          required double progress,
          required String draftId,
        }) {},
      );

      test('omits the language tag when the user never declared one', () async {
        _setupSuccessfulPublish(
          mockAuthService: mockAuthService,
          mockUploadManager: mockUploadManager,
          mockDraftService: mockDraftService,
          mockVideoEventPublisher: mockVideoEventPublisher,
        );
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final languageService = LanguagePreferenceService();
        await languageService.initialize();

        await buildServiceWithLanguage(
          languageService,
        ).publishVideo(draft: _createTestDraft());

        final captured = verify(
          () => _verifyPublishVideoEvent(
            mockVideoEventPublisher,
            language: captureAny(named: 'language'),
            textTrackRefs: any(named: 'textTrackRefs'),
            textTrackLang: any(named: 'textTrackLang'),
          ),
        ).captured;
        expect(captured.single, isNull);
      });

      test('sends the declared language when the user chose one', () async {
        _setupSuccessfulPublish(
          mockAuthService: mockAuthService,
          mockUploadManager: mockUploadManager,
          mockDraftService: mockDraftService,
          mockVideoEventPublisher: mockVideoEventPublisher,
        );
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final languageService = LanguagePreferenceService();
        await languageService.initialize();
        await languageService.setContentLanguage('pt');

        await buildServiceWithLanguage(
          languageService,
        ).publishVideo(draft: _createTestDraft());

        final captured = verify(
          () => _verifyPublishVideoEvent(
            mockVideoEventPublisher,
            language: captureAny(named: 'language'),
            textTrackRefs: any(named: 'textTrackRefs'),
            textTrackLang: any(named: 'textTrackLang'),
          ),
        ).captured;
        expect(captured.single, equals('pt'));
      });
    });

    group('64KB metadata size limit', () {
      test(
        'returns metadataLimitReached without uploading when draft metadata '
        'exceeds 64KB',
        () async {
          final overLimitDraft = _createTestDraft().copyWith(
            description: 'x' * (VideoEditorConstants.maxMetadataBytes + 1),
            skipUpdateLastModified: true,
          );

          final result = await service.publishVideo(draft: overLimitDraft);

          expect(
            result,
            isA<PublishError>().having(
              (e) => e.kind,
              'kind',
              PublishErrorKind.metadataLimitReached,
            ),
          );
          verifyNever(
            () => mockUploadManager.startUpload(
              videoFile: any(named: 'videoFile'),
              nostrPubkey: any(named: 'nostrPubkey'),
              title: any(named: 'title'),
              description: any(named: 'description'),
              hashtags: any(named: 'hashtags'),
              videoWidth: any(named: 'videoWidth'),
              videoHeight: any(named: 'videoHeight'),
              videoDuration: any(named: 'videoDuration'),
              proofManifestJson: any(named: 'proofManifestJson'),
              thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
              onProgress: any(named: 'onProgress'),
            ),
          );
        },
      );

      test(
        'returns metadataLimitReached before upload/publish when a distinct '
        'Hashtag or Add Yours sticker pushes a 64KB caption past the limit',
        () async {
          _setupSuccessfulPublish(
            mockAuthService: mockAuthService,
            mockUploadManager: mockUploadManager,
            mockDraftService: mockDraftService,
            mockVideoEventPublisher: mockVideoEventPublisher,
          );

          final exactLimitCaption = 'x' * VideoEditorConstants.maxMetadataBytes;
          for (final sticker in const [
            SocialStickerData(
              kind: SocialStickerKind.hashtag,
              hashtag: 'summer',
            ),
            SocialStickerData(
              kind: SocialStickerKind.addYours,
              prompt: 'Show your desk',
              hashtag: 'desksetup',
            ),
          ]) {
            final draft =
                _createTestDraft(
                  editorStateHistory: _historyWith(sticker),
                ).copyWith(
                  title: '',
                  description: exactLimitCaption,
                  hashtags: const {},
                  skipUpdateLastModified: true,
                );

            final result = await service.publishVideo(draft: draft);

            expect(
              result,
              isA<PublishError>().having(
                (e) => e.kind,
                'kind',
                PublishErrorKind.metadataLimitReached,
              ),
              reason:
                  'distinct ${sticker.kind.name} sticker hashtag must be '
                  'counted against 64KB before upload/publish',
            );
          }

          verifyNever(() => mockDraftService.saveDraft(any()));
          verifyNever(
            () => mockUploadManager.startUpload(
              videoFile: any(named: 'videoFile'),
              nostrPubkey: any(named: 'nostrPubkey'),
              title: any(named: 'title'),
              description: any(named: 'description'),
              hashtags: any(named: 'hashtags'),
              videoWidth: any(named: 'videoWidth'),
              videoHeight: any(named: 'videoHeight'),
              videoDuration: any(named: 'videoDuration'),
              proofManifestJson: any(named: 'proofManifestJson'),
              thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
              onProgress: any(named: 'onProgress'),
            ),
          );
          verifyNever(
            () => mockVideoEventPublisher.publishVideoEvent(
              allowVideoReuse: any(named: 'allowVideoReuse'),
              upload: any(named: 'upload'),
              title: any(named: 'title'),
              description: any(named: 'description'),
              hashtags: any(named: 'hashtags'),
              expirationTimestamp: any(named: 'expirationTimestamp'),
              allowAudioReuse: any(named: 'allowAudioReuse'),
              collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
              mentionedPubkeys: any(named: 'mentionedPubkeys'),
              linkUrls: any(named: 'linkUrls'),
              stickerRegions: any(named: 'stickerRegions'),
              inspiredByAddressableId: any(named: 'inspiredByAddressableId'),
              inspiredByRelayUrl: any(named: 'inspiredByRelayUrl'),
              inspiredByNpubs: any(named: 'inspiredByNpubs'),
              clipSourceCredits: any(named: 'clipSourceCredits'),
              selectedAudio: any(named: 'selectedAudio'),
              creditedSounds: any(named: 'creditedSounds'),
              audioShareAttribution: any(named: 'audioShareAttribution'),
              selectedAudioEventId: any(named: 'selectedAudioEventId'),
              selectedAudioRelay: any(named: 'selectedAudioRelay'),
              language: any(named: 'language'),
              contentWarning: any(named: 'contentWarning'),
              thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
              replyContext: any(named: 'replyContext'),
              addReplyToFeed: any(named: 'addReplyToFeed'),
              textTrackRefs: any(named: 'textTrackRefs'),
              textTrackLang: any(named: 'textTrackLang'),
              onEventSigned: any(named: 'onEventSigned'),
              onPublishedEvent: any(named: 'onPublishedEvent'),
              onAudioReuseDegraded: any(named: 'onAudioReuseDegraded'),
            ),
          );
        },
      );

      test(
        'allows publishing when a sticker hashtag duplicates an existing draft '
        'hashtag and the deduplicated total stays within 64KB',
        () async {
          _setupSuccessfulPublish(
            mockAuthService: mockAuthService,
            mockUploadManager: mockUploadManager,
            mockDraftService: mockDraftService,
            mockVideoEventPublisher: mockVideoEventPublisher,
          );
          const sticker = SocialStickerData(
            kind: SocialStickerKind.hashtag,
            hashtag: 'summer',
          );
          // 65,530 caption bytes + 6 bytes for deduplicated "summer" == 64 KiB.
          final draft =
              _createTestDraft(
                editorStateHistory: {
                  'version': '6.5.0',
                  'position': 0,
                  'references': {
                    'sticker-1': {
                      'id': 'sticker-1',
                      'type': 'widget',
                      'exportConfigs': {
                        'id': 'sticker-1',
                        'meta': sticker.toMeta(),
                      },
                    },
                  },
                  'history': [
                    {
                      'layers': [
                        {'id': 'sticker-1'},
                      ],
                    },
                  ],
                },
              ).copyWith(
                title: '',
                description: 'x' * (VideoEditorConstants.maxMetadataBytes - 6),
                hashtags: const {'summer'},
                skipUpdateLastModified: true,
              );

          final result = await service.publishVideo(draft: draft);

          expect(result, isA<PublishSuccess>());
        },
      );
    });

    group('series', () {
      final creator = testPubkeyFromSeed(1);
      final series = '30005:$creator:9c1d4e2a-series';
      late List<String> steps;
      late List<Object?> titles;
      late List<(String, String)> appended;
      late VideoPublishService seriesService;
      late Object? signedSeries;

      /// Stubs the Nostr publish to report [published], handing back an
      /// event for `episode-d-tag` when it succeeds.
      ///
      /// [fails] and [degradesAudio] decide by how many publishes ran.
      void stubPublish({
        bool published = true,
        bool Function(int publishes)? fails,
        bool Function(int publishes)? degradesAudio,
      }) {
        signedSeries = null;
        when(
          () => mockVideoEventPublisher.publishVideoEvent(
            allowVideoReuse: any(named: 'allowVideoReuse'),
            upload: any(named: 'upload'),
            title: any(named: 'title'),
            description: any(named: 'description'),
            hashtags: any(named: 'hashtags'),
            expirationTimestamp: any(named: 'expirationTimestamp'),
            allowAudioReuse: any(named: 'allowAudioReuse'),
            collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
            mentionedPubkeys: any(named: 'mentionedPubkeys'),
            linkUrls: any(named: 'linkUrls'),
            stickerRegions: any(named: 'stickerRegions'),
            inspiredByAddressableId: any(named: 'inspiredByAddressableId'),
            inspiredByRelayUrl: any(named: 'inspiredByRelayUrl'),
            inspiredByNpubs: any(named: 'inspiredByNpubs'),
            clipSourceCredits: any(named: 'clipSourceCredits'),
            seriesCoordinate: any(named: 'seriesCoordinate'),
            selectedAudio: any(named: 'selectedAudio'),
            creditedSounds: any(named: 'creditedSounds'),
            audioShareAttribution: any(named: 'audioShareAttribution'),
            selectedAudioEventId: any(named: 'selectedAudioEventId'),
            selectedAudioRelay: any(named: 'selectedAudioRelay'),
            language: any(named: 'language'),
            contentWarning: any(named: 'contentWarning'),
            thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
            replyContext: any(named: 'replyContext'),
            addReplyToFeed: any(named: 'addReplyToFeed'),
            textTrackRefs: any(named: 'textTrackRefs'),
            textTrackLang: any(named: 'textTrackLang'),
            onEventSigned: any(named: 'onEventSigned'),
            onPublishedEvent: any(named: 'onPublishedEvent'),
            onAudioReuseDegraded: any(named: 'onAudioReuseDegraded'),
          ),
        ).thenAnswer((invocation) async {
          steps.add('publish');
          titles.add(invocation.namedArguments[#title]);
          signedSeries = invocation.namedArguments[#seriesCoordinate];
          final publishes = steps.where((step) => step == 'publish').length;
          if (!published || (fails?.call(publishes) ?? false)) return false;
          if (degradesAudio?.call(publishes) ?? false) {
            (invocation.namedArguments[#onAudioReuseDegraded]
                    as void Function()?)
                ?.call();
          }
          final onPublished =
              invocation.namedArguments[#onPublishedEvent]
                  as void Function(Event)?;
          onPublished?.call(
            Event(creator, 34236, [
              ['d', 'episode-d-tag'],
            ], 'Episode'),
          );
          return true;
        });
      }

      DivineVideoDraft draftIn(VideoSeriesSelection selection) =>
          _createTestDraft().copyWith(seriesSelection: selection);

      setUp(() {
        steps = [];
        titles = [];
        appended = [];
        _setupSuccessfulPublish(
          mockAuthService: mockAuthService,
          mockUploadManager: mockUploadManager,
          mockDraftService: mockDraftService,
          mockVideoEventPublisher: mockVideoEventPublisher,
        );
        when(() => mockAuthService.currentPublicKeyHex).thenReturn(creator);
        when(
          () => mockBlossomService.getBlossomServer(),
        ).thenAnswer((_) async => 'https://media.divine.video');
        stubPublish();
        seriesService = VideoPublishService(
          isDmRestricted: () => false,
          draftMaterializer: mockDraftMaterializer,
          uploadManager: mockUploadManager,
          authService: mockAuthService,
          videoEventPublisher: mockVideoEventPublisher,
          blossomService: mockBlossomService,
          draftService: mockDraftService,
          onProgressChanged: ({required draftId, required progress}) {},
          appendToSeries: (seriesId, episode) async {
            steps.add('append');
            appended.add((seriesId, episode));
            return SeriesEpisodeOutcome.settled;
          },
        );
      });

      test('signs the chosen series into the video', () async {
        final result = await seriesService.publishVideo(
          draft: draftIn(ExistingVideoSeries(series)),
        );

        expect(result, isA<PublishSuccess>());
        expect(signedSeries, series);
      });

      test(
        'refuses a series another account owns as a generic error',
        () async {
          // Hex digits spell HTTP statuses; the refusal must not read as one.
          final owner = [
            for (var seed = 2; seed < 1000; seed++) testPubkeyFromSeed(seed),
          ].firstWhere((pubkey) => pubkey.contains('404'));

          final result = await seriesService.publishVideo(
            draft: draftIn(ExistingVideoSeries('30005:$owner:their-series')),
          );

          expect(
            result,
            isA<PublishError>().having(
              (e) => e.kind,
              'kind',
              PublishErrorKind.generic,
            ),
          );
          expect(steps, isEmpty);
        },
      );

      test('signs no series for a video outside any series', () async {
        final result = await seriesService.publishVideo(
          draft: _createTestDraft(),
        );

        expect(result, isA<PublishSuccess>());
        expect(steps, ['publish']);
        expect(signedSeries, isNull);
        expect(appended, isEmpty);
      });

      test('appends the published video once, after it is out', () async {
        final result = await seriesService.publishVideo(
          draft: draftIn(ExistingVideoSeries(series)),
        );

        expect(result, isA<PublishSuccess>());
        expect(steps, ['publish', 'append']);
        expect(appended, [
          ('$creator:9c1d4e2a-series', '34236:$creator:episode-d-tag'),
        ]);
      });

      test('appends nothing when the video was not published', () async {
        stubPublish(published: false);

        final result = await seriesService.publishVideo(
          draft: draftIn(ExistingVideoSeries(series)),
        );

        expect(result, isA<PublishError>());
        expect(steps, ['publish']);
        expect(appended, isEmpty);
      });

      test(
        'reports the video published when its series append fails',
        () async {
          final failingAppend = VideoPublishService(
            isDmRestricted: () => false,
            draftMaterializer: mockDraftMaterializer,
            uploadManager: mockUploadManager,
            authService: mockAuthService,
            videoEventPublisher: mockVideoEventPublisher,
            blossomService: mockBlossomService,
            draftService: mockDraftService,
            onProgressChanged: ({required draftId, required progress}) {},
            appendToSeries: (seriesId, episode) async {
              steps.add('append');
              throw StateError('series cache unavailable');
            },
          );

          final result = await failingAppend.publishVideo(
            draft: draftIn(ExistingVideoSeries(series)),
          );

          expect(result, isA<PublishSuccess>());
          expect(steps, ['publish', 'append']);
        },
      );

      test(
        'does not publish again or append again for a published draft',
        () async {
          final published = draftIn(
            ExistingVideoSeries(series),
          ).copyWith(publishStatus: PublishStatus.published);

          final result = await seriesService.publishVideo(draft: published);

          expect(result, isA<PublishSuccess>());
          expect(steps, isEmpty);
        },
      );

      test(
        'refuses a new series that was not created, before uploading',
        () async {
          final result = await seriesService.publishVideo(
            draft: draftIn(const NewVideoSeries(name: 'Shower thoughts')),
          );

          expect(result, isA<PublishError>());
          expect(steps, isEmpty);
          verifyNever(
            () => mockUploadManager.startUpload(
              videoFile: any(named: 'videoFile'),
              nostrPubkey: any(named: 'nostrPubkey'),
              title: any(named: 'title'),
              description: any(named: 'description'),
              hashtags: any(named: 'hashtags'),
              videoWidth: any(named: 'videoWidth'),
              videoHeight: any(named: 'videoHeight'),
              videoDuration: any(named: 'videoDuration'),
              proofManifestJson: any(named: 'proofManifestJson'),
              thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
              onProgress: any(named: 'onProgress'),
            ),
          );
        },
      );

      test('refuses a series another account owns', () async {
        final result = await seriesService.publishVideo(
          draft: draftIn(
            ExistingVideoSeries('30005:${testPubkeyFromSeed(2)}:theirs'),
          ),
        );

        expect(result, isA<PublishError>());
        expect(steps, isEmpty);
        expect(appended, isEmpty);
      });

      group('a 60s recording', () {
        late List<VideoSeriesPartWindow> cuts;
        void Function()? whileCutting;
        late List<({String draftId, double progress})> reports;
        late bool inSeries;
        late SeriesEpisodeOutcome missed;
        late VideoPublishService minuteService;
        Future<DivineVideoDraft> Function(DivineVideoDraft)? retryRender;

        late File parentRender;
        late File source;

        /// A 12 s render: a full part and a shorter one.
        DivineVideoDraft minuteDraft() =>
            draftIn(ExistingVideoSeries(series)).copyWith(
              clips: [
                _createTestClip().copyWith(
                  video: EditorVideo.file(source.path),
                ),
              ],
              finalRenderedClip: _createTestClip().copyWith(
                video: EditorVideo.file(parentRender.path),
                duration: const Duration(seconds: 12),
              ),
              maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
              seriesParts: const {1: VideoSeriesPartDetails(title: 'Part two')},
            );

        setUp(() {
          final directory = Directory.systemTemp.createTempSync('series-test-');
          addTearDown(() => directory.deleteSync(recursive: true));
          source = File('${directory.path}/source.mp4')..writeAsBytesSync([1]);
          parentRender = File('${directory.path}/render.mp4')
            ..writeAsBytesSync([1]);
          cuts = [];
          whileCutting = null;
          retryRender = null;
          reports = [];
          inSeries = true;
          missed = SeriesEpisodeOutcome.retryLater;
          when(
            () => mockDraftService.getDraftById(any()),
          ).thenAnswer((_) async => null);
          when(
            () => mockDraftService.deleteDraft(any()),
          ).thenAnswer((_) async {});
          minuteService = VideoPublishService(
            isDmRestricted: () => false,
            draftMaterializer: mockDraftMaterializer,
            uploadManager: mockUploadManager,
            authService: mockAuthService,
            videoEventPublisher: mockVideoEventPublisher,
            blossomService: mockBlossomService,
            draftService: mockDraftService,
            onProgressChanged: ({required draftId, required progress}) =>
                reports.add((draftId: draftId, progress: progress)),
            appendToSeries: (seriesId, episode) async {
              steps.add('append');
              appended.add((seriesId, episode));
              return inSeries ? SeriesEpisodeOutcome.settled : missed;
            },
            rerenderDraft: (draft) async => retryRender!(draft),
            cutSeriesPart: (draft, window, partId) async {
              cuts.add(window);
              whileCutting?.call();
              return (
                clip: _createTestClip().copyWith(
                  id: partId,
                  duration: window.duration,
                ),
                proofManifestJson: null,
              );
            },
          );
        });

        test(
          'keeps the initial publish owner across the series ownership read',
          () async {
            var active = creator;
            when(() => mockAuthService.currentPublicKeyHex)
                .thenAnswer((_) => active);
            when(() => mockDraftService.isDraftOwnedByAnotherAccount(any()))
                .thenAnswer((_) async {
                  active = testPubkeyFromSeed(2);
                  return false;
                });

            final result = await minuteService.publishVideo(
              draft: minuteDraft(),
            );

            expect(result, const PublishError(PublishErrorKind.accountChanged));
            expect(cuts, isEmpty);
            expect(steps, isEmpty);
            verifyNever(() => mockDraftService.saveDraft(any()));
            verifyZeroInteractions(mockUploadManager);
          },
        );

        for (final withTag in [false, true]) {
          test(
            'checks later metadata before any upload (shared tag: $withTag)',
            () async {
              final draft = minuteDraft().copyWith(
                hashtags: withTag ? {'cat'} : {},
                seriesParts: {
                  1: VideoSeriesPartDetails(
                    description: 'x' * (withTag ? 65534 : 65537),
                  ),
                },
              );
              final result = await minuteService.publishVideo(draft: draft);
              expect(steps, isEmpty);
              expect(cuts, isEmpty);
              expect(
                result,
                const PublishError(PublishErrorKind.metadataLimitReached),
              );
              verifyNever(
                () => mockUploadManager.startUpload(
                  videoFile: any(named: 'videoFile'),
                  nostrPubkey: any(named: 'nostrPubkey'),
                  title: any(named: 'title'),
                  description: any(named: 'description'),
                  hashtags: any(named: 'hashtags'),
                  videoWidth: any(named: 'videoWidth'),
                  videoHeight: any(named: 'videoHeight'),
                  videoDuration: any(named: 'videoDuration'),
                  proofManifestJson: any(named: 'proofManifestJson'),
                  thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
                  onProgress: any(named: 'onProgress'),
                ),
              );
            },
          );
        }

        test(
          'checks later metadata before retrying a pending append',
          () async {
            final draft = minuteDraft().copyWith(
              hashtags: {'cat'},
              seriesParts: {1: VideoSeriesPartDetails(title: 'x' * 65534)},
            );
            final saved = draft.copyWith(
              seriesPublishedUntil: const Duration(seconds: 6),
              seriesEpisodeNotAdded: '34236:$creator:first',
            );
            when(() => mockDraftService.getDraftById(draft.id))
                .thenAnswer((_) async => saved);
            expect(
              await minuteService.publishVideo(draft: draft),
              const PublishError(PublishErrorKind.metadataLimitReached),
            );
            expect(steps, isEmpty);
            expect(cuts, isEmpty);
          },
        );

        test(
          'checks later metadata only within the saved remaining plan',
          () async {
            final draft = minuteDraft().copyWith(
              title: 'x' * 65537,
              hashtags: {'cat'},
              seriesParts: {
                1: VideoSeriesPartDetails(description: 'x' * 65533),
                2: VideoSeriesPartDetails(title: 'x' * 65537),
              },
            );
            final saved = draft.copyWith(
              seriesPartsPublished: 1,
              seriesPublishedUntil: const Duration(seconds: 6),
            );
            when(() => mockDraftService.getDraftById(draft.id))
                .thenAnswer((_) async => saved);
            expect(
              await minuteService.publishVideo(draft: draft),
              isA<PublishSuccess>(),
            );
            expect(steps, ['publish', 'append']);
          },
        );

        for (final version in [1, DivineVideoDraft.currentFinalRenderVersion]) {
          test(
            'rerenders a missing v$version series render and keeps the checkpoint',
            () async {
              final stale = minuteDraft().copyWith(
                finalRenderVersion: version,
                clearFinalRenderedClip: true,
              );
              final saved = stale.copyWith(seriesPartsPublished: 1);
              when(() => mockDraftService.getDraftById(stale.id))
                  .thenAnswer((_) async => saved);
              var renders = 0;
              retryRender = (draft) async {
                renders++;
                expect(
                  draft.maxOutputDuration,
                  VideoEditorConstants.seriesMaxDuration,
                );
                return draft.copyWith(
                  finalRenderedClip: _createTestClip().copyWith(
                    duration: const Duration(seconds: 12),
                  ),
                );
              };
              expect(
                await minuteService.publishVideo(draft: stale),
                isA<PublishSuccess>(),
              );
              expect(renders, 1);
              expect(cuts, [
                const VideoSeriesPartWindow(
                  start: Duration(seconds: 6),
                  end: Duration(seconds: 12),
                ),
              ]);
              expect(steps, ['publish', 'append']);
              final writes = verify(
                () => mockDraftService.saveDraft(captureAny()),
              ).captured.cast<DivineVideoDraft>();
              expect(
                writes
                    .where((draft) => draft.id == stale.id)
                    .last
                    .seriesPartsPublished,
                2,
              );
            },
          );
        }

        test(
          'saves the recovered series render before the first episode '
          'and reuses it after an unconfirmed publish',
          () async {
            final stale = minuteDraft().copyWith(
              clearFinalRenderedClip: true,
            );
            final directory = Directory.systemTemp.createTempSync(
              'series-render-retry-',
            );
            addTearDown(() => directory.deleteSync(recursive: true));
            final renderFile = File('${directory.path}/recovered.mp4')
              ..writeAsBytesSync([0]);
            var stored = stale.copyWith(seriesPartsPublished: 1);
            when(() => mockDraftService.getDraftById(stale.id))
                .thenAnswer((_) async => stored);
            when(() => mockDraftService.draftExists(any()))
                .thenAnswer((_) async => true);
            when(() => mockDraftService.saveDraft(any())).thenAnswer(
              (call) async {
                final draft =
                    call.positionalArguments.single as DivineVideoDraft;
                if (draft.id == stale.id) {
                  steps.add('save parent');
                  stored = draft;
                }
              },
            );
            var renders = 0;
            retryRender = (draft) async {
              renders++;
              expect(draft.seriesPartsPublished, 1);
              return draft.copyWith(
                finalRenderedClip: _createTestClip().copyWith(
                  video: EditorVideo.file(renderFile.path),
                  duration: const Duration(seconds: 12),
                ),
              );
            };

            stubPublish(published: false);
            expect(
              await minuteService.publishVideo(draft: stale),
              isA<PublishError>(),
            );
            expect(steps, ['save parent', 'publish']);
            expect(stored.seriesPartsPublished, 1);
            expect(
              stored.finalRenderedClip?.video?.file?.path,
              renderFile.path,
            );

            steps.clear();
            stubPublish();
            expect(
              await minuteService.publishVideo(draft: stale),
              isA<PublishSuccess>(),
            );
            expect(renders, 1);
            expect(steps, ['publish', 'append', 'save parent']);
            expect(stored.seriesPartsPublished, 2);
          },
        );

        for (final (cleared, version) in [
          (true, DivineVideoDraft.currentFinalRenderVersion),
          (false, DivineVideoDraft.currentFinalRenderVersion),
          // An app update can change the render while an episode waits.
          (true, DivineVideoDraft.currentFinalRenderVersion - 1),
          (false, DivineVideoDraft.currentFinalRenderVersion - 1),
        ]) {
          test(
            'retries an intact first cut before replacing a missing '
            'v$version render (cleared: $cleared)',
            () async {
              final dir = Directory.systemTemp.createTempSync(
                'series-lost-parent-',
              );
              addTearDown(() => dir.delete(recursive: true));
              final minute = minuteDraft();
              var stored = minute.copyWith(
                finalRenderVersion: version,
                finalRenderedClip: minute.finalRenderedClip!.copyWith(
                  video: EditorVideo.file('${dir.path}/original.mp4'),
                ),
              );
              final partId = seriesPartDraftId(stored.id, 0);
              final cut = File('${dir.path}/${partId}_original_0-6000.mp4')
                ..writeAsBytesSync([2, 3]);
              final child = stored.copyWith(
                id: partId,
                sourceDraftId: stored.id,
                clearMaxOutputDuration: true,
                proofManifestJson: 'proof',
                finalRenderVersion: version,
                finalRenderedClip: _createTestClip().copyWith(
                  video: EditorVideo.file(cut.path),
                  duration: const Duration(seconds: 6),
                ),
              );
              when(() => mockDraftService.getDraftById(minute.id))
                  .thenAnswer((_) async => stored);
              when(() => mockDraftService.getDraftById(partId))
                  .thenAnswer((_) async => child);
              when(() => mockDraftService.draftExists(any()))
                  .thenAnswer((_) async => true);
              when(() => mockDraftService.saveDraft(any())).thenAnswer((
                call,
              ) async {
                final row = call.positionalArguments.single as DivineVideoDraft;
                if (row.id == minute.id) stored = row;
              });
              retryRender = (draft) async {
                expect(draft.seriesPartsPublished, 1);
                expect(steps, ['publish', 'append']);
                final file = File('${dir.path}/new.mp4')..writeAsBytesSync([4]);
                return draft.copyWith(
                  finalRenderedClip: minute.finalRenderedClip!.copyWith(
                    video: EditorVideo.file(file.path),
                  ),
                );
              };
              stubPublish();
              final result = await minuteService.publishVideo(
                draft: cleared
                    ? stored.copyWith(clearFinalRenderedClip: true)
                    : stored,
              );
              expect(result, isA<PublishSuccess>());
              expect(stored.seriesPartsPublished, 2);
              expect(cuts.single.start, const Duration(seconds: 6));
              expect(steps, ['publish', 'append', 'publish', 'append']);
            },
          );
        }
        test('Retry refuses to render only the surviving source', () async {
          final draft = minuteDraft();
          final saved = draft.copyWith(
            clips: [
              draft.clips.single,
              draft.clips.single.copyWith(
                id: 'missing',
                video: EditorVideo.file('${source.parent.path}/gone.mp4'),
              ),
            ],
            seriesPartsPublished: 1,
            seriesPublishedUntil: const Duration(seconds: 6),
          );
          parentRender.deleteSync();
          when(() => mockDraftService.getDraftById(saved.id))
              .thenAnswer((_) async => saved);
          var renders = 0;
          retryRender = (_) async {
            renders++;
            return saved;
          };
          expect(
            await minuteService.publishVideo(draft: saved),
            const PublishError(PublishErrorKind.interrupted),
          );
          expect(renders, 0);
          expect(cuts, isEmpty);
          expect(steps, isEmpty);
          verifyNever(() => mockDraftService.saveDraft(any()));
        });

        test(
          'finishes cleanup after the last checkpoint without media',
          () async {
            final saved = minuteDraft().copyWith(
              seriesPartsPublished: 2,
              seriesPublishedUntil: const Duration(seconds: 12),
            );
            parentRender.deleteSync();
            source.deleteSync();
            when(() => mockDraftService.getDraftById(saved.id))
                .thenAnswer((_) async => saved);
            var renders = 0;
            retryRender = (_) async {
              renders++;
              return saved;
            };
            expect(
              await minuteService.publishVideo(draft: saved),
              isA<PublishSuccess>(),
            );
            expect(renders, 0);
            expect(cuts, isEmpty);
            expect(steps, isEmpty);
            verifyNever(() => mockDraftService.saveDraft(any()));
          },
        );

        test('completes a final append with no render or upload', () async {
          final saved = minuteDraft().copyWith(
            seriesPartsPublished: 1,
            seriesPublishedUntil: const Duration(seconds: 12),
            seriesEpisodeNotAdded: '34236:$creator:last',
          );
          parentRender.deleteSync();
          when(() => mockDraftService.getDraftById(saved.id))
              .thenAnswer((_) async => saved);
          retryRender = (_) async => throw StateError('encoder unavailable');
          expect(
            await minuteService.publishVideo(draft: saved),
            isA<PublishSuccess>(),
          );
          expect(cuts, isEmpty);
          expect(steps, ['append']);
          final advanced =
              verify(() => mockDraftService.saveDraft(captureAny()))
                      .captured
                      .single
                  as DivineVideoDraft;
          expect(advanced.seriesEpisodeNotAdded, isNull);
          expect(advanced.seriesPartsPublished, 2);
        });

        test(
          'completes a final append past a padded last frame without media',
          () async {
            const six = Duration(milliseconds: 6300);
            final minute = minuteDraft();
            final saved = minute.copyWith(
              clips: [minute.clips.single.copyWith(duration: six * 2)],
              finalRenderedClip: minute.finalRenderedClip!.copyWith(
                duration: const Duration(milliseconds: 12633),
              ),
              seriesCuts: const [six],
              seriesPartsPublished: 1,
              seriesPublishedUntil: six * 2,
              seriesEpisodeNotAdded: '34236:$creator:last',
            );
            parentRender.deleteSync();
            source.deleteSync();
            when(() => mockDraftService.getDraftById(saved.id))
                .thenAnswer((_) async => saved);

            expect(
              await minuteService.publishVideo(draft: saved),
              isA<PublishSuccess>(),
            );
            expect(cuts, isEmpty);
            expect(steps, ['append']);
          },
        );

        for (final pendingAppend in [true, false]) {
          test(
            'finishes a series rendered by an older version without media '
            '(pending append: $pendingAppend)',
            () async {
              final minute = minuteDraft();
              final saved = minute.copyWith(
                clips: [
                  minute.clips.single.copyWith(
                    duration: const Duration(seconds: 12),
                  ),
                ],
                finalRenderVersion:
                    DivineVideoDraft.currentFinalRenderVersion - 1,
                seriesPartsPublished: pendingAppend ? 1 : 2,
                seriesPublishedUntil: const Duration(seconds: 12),
                seriesEpisodeNotAdded: pendingAppend
                    ? '34236:$creator:last'
                    : null,
              );
              expect(saved.hasStaleFinalRender, isTrue);
              parentRender.deleteSync();
              source.deleteSync();
              when(() => mockDraftService.getDraftById(saved.id))
                  .thenAnswer((_) async => saved);

              expect(
                await minuteService.publishVideo(draft: saved),
                isA<PublishSuccess>(),
              );
              expect(cuts, isEmpty);
              expect(steps, [if (pendingAppend) 'append']);
            },
          );
        }

        group('warnings of an episode resumed before the render', () {
          late DivineVideoDraft stored;

          /// The first episode is cut and may be out; the render is gone.
          setUp(() {
            final minute = minuteDraft();
            stored = minute;
            final partId = seriesPartDraftId(stored.id, 0);
            final cut = File(
              '${source.parent.path}/${partId}_render_0-6000.mp4',
            )..writeAsBytesSync([2, 3]);
            final child = stored.copyWith(
              id: partId,
              sourceDraftId: stored.id,
              clearMaxOutputDuration: true,
              proofManifestJson: 'proof',
              finalRenderedClip: _createTestClip().copyWith(
                video: EditorVideo.file(cut.path),
                duration: const Duration(seconds: 6),
              ),
            );
            parentRender.deleteSync();
            when(() => mockDraftService.getDraftById(stored.id))
                .thenAnswer((_) async => stored);
            when(() => mockDraftService.getDraftById(partId))
                .thenAnswer((_) async => child);
            when(() => mockDraftService.draftExists(any()))
                .thenAnswer((_) async => true);
            when(() => mockDraftService.saveDraft(any())).thenAnswer((
              call,
            ) async {
              final row = call.positionalArguments.single as DivineVideoDraft;
              if (row.id == stored.id) stored = row;
            });
          });

          Future<DivineVideoDraft> renderAgain(DivineVideoDraft draft) async {
            final file = File('${source.parent.path}/new.mp4')
              ..writeAsBytesSync([4]);
            return draft.copyWith(
              finalRenderedClip: _createTestClip().copyWith(
                video: EditorVideo.file(file.path),
                duration: const Duration(seconds: 12),
              ),
            );
          }

          test('reach the result when every episode goes out', () async {
            stubPublish(degradesAudio: (publishes) => publishes == 1);
            retryRender = renderAgain;

            final result = await minuteService.publishVideo(draft: stored);

            expect(steps, ['publish', 'append', 'publish', 'append']);
            expect(
              result,
              isA<PublishSuccess>().having(
                (r) => r.audioReuseDegraded,
                'audioReuseDegraded',
                isTrue,
              ),
            );
          });

          test('reach the result when the next episode fails', () async {
            stubPublish(
              degradesAudio: (publishes) => publishes == 1,
              fails: (publishes) => publishes == 2,
            );
            retryRender = renderAgain;

            final result = await minuteService.publishVideo(draft: stored);

            expect(steps, ['publish', 'append', 'publish']);
            expect(
              result,
              isA<PublishError>().having(
                (r) => r.audioReuseDegraded,
                'audioReuseDegraded',
                isTrue,
              ),
            );
          });

          test('reach the result when the new render fails', () async {
            stubPublish(degradesAudio: (publishes) => publishes == 1);
            retryRender = (_) async => throw StateError('encoder failed');

            final result = await minuteService.publishVideo(draft: stored);

            expect(steps, ['publish', 'append']);
            expect(
              result,
              isA<PublishError>().having(
                (r) => r.audioReuseDegraded,
                'audioReuseDegraded',
                isTrue,
              ),
            );
          });

          test('reach the result when the footage is gone', () async {
            stubPublish(degradesAudio: (publishes) => publishes == 1);
            source.deleteSync();

            final result = await minuteService.publishVideo(draft: stored);

            expect(steps, ['publish', 'append']);
            expect(
              result,
              const PublishError(
                PublishErrorKind.interrupted,
                audioReuseDegraded: true,
              ),
            );
          });
        });

        test(
          'retains the membership checkpoint when a legacy render fails',
          () async {
            final stale = minuteDraft().copyWith(
              finalRenderVersion: 1,
              clearFinalRenderedClip: true,
            );
            final saved = stale.copyWith(
              seriesPartsPublished: 1,
              seriesEpisodeNotAdded: '34236:$creator:already-posted',
            );
            when(() => mockDraftService.getDraftById(stale.id))
                .thenAnswer((_) async => saved);
            retryRender = (_) async => throw StateError('encoder failed');
            expect(
              await minuteService.publishVideo(draft: stale),
              isA<PublishError>(),
            );
            verifyNever(() => mockDraftService.saveDraft(any()));
            expect(
              saved.seriesEpisodeNotAdded,
              '34236:$creator:already-posted',
            );
            expect(cuts, isEmpty);
            expect(steps, isEmpty);
          },
        );

        for (final renderFails in [false, true]) {
          test(
            'rejects identity changes during series recovery (fails=$renderFails)',
            () async {
              var owner = creator;
              when(() => mockAuthService.currentPublicKeyHex)
                  .thenAnswer((_) => owner);
              final started = Completer<void>();
              final completed = Completer<DivineVideoDraft>();
              retryRender = (_) {
                started.complete();
                return completed.future;
              };
              final stale = minuteDraft().copyWith(
                finalRenderVersion: 1,
                clearFinalRenderedClip: true,
              );
              final result = minuteService.publishVideo(draft: stale);
              await started.future;
              owner = testPubkeyFromSeed(2);
              if (renderFails) {
                completed.completeError(StateError('encoder failed'));
              } else {
                completed.complete(minuteDraft());
              }
              expect(
                await result,
                const PublishError(PublishErrorKind.accountChanged),
              );
              expect(cuts, isEmpty);
              expect(steps, isEmpty);
              verifyNever(() => mockDraftService.saveDraft(any()));
            },
          );
        }

        for (final target in ['reply', 'challenge', 'scheduled post']) {
          test(
            'refuses a $target restored from the original series row',
            () async {
              final saved = minuteDraft().copyWith(
                videoReplyContext: target == 'reply'
                    ? VideoReplyContext(
                        rootEventId: 'b' * 64,
                        rootEventKind: 34236,
                        rootAuthorPubkey: creator,
                      )
                    : null,
                challengeContext: target == 'challenge'
                    ? _FakeChallenge()
                    : null,
                scheduledAt: target == 'scheduled post'
                    ? DateTime.now().add(const Duration(days: 1))
                    : null,
              );
              when(() => mockDraftService.getDraftById(saved.id))
                  .thenAnswer((_) async => saved);
              final result = await minuteService.publishVideo(
                draft: minuteDraft().copyWith(clearFinalRenderedClip: true),
              );
              expect(cuts, isEmpty);
              expect(steps, isEmpty);
              expect(
                result,
                target == 'scheduled post'
                    ? const PublishError(PublishErrorKind.scheduleRejected)
                    : const PublishError(PublishErrorKind.generic),
              );
              verifyNever(() => mockDraftService.saveDraft(any()));
            },
          );
        }

        test('refuses a reply before anything is cut or uploaded', () async {
          final result = await minuteService.publishVideo(
            draft: minuteDraft().copyWith(
              videoReplyContext: VideoReplyContext(
                rootEventId: 'root',
                rootEventKind: 34236,
                rootAuthorPubkey: creator,
              ),
            ),
          );

          expect(result, const PublishError(PublishErrorKind.generic));
          expect(cuts, isEmpty);
          expect(steps, isEmpty);
          verifyNever(() => mockDraftService.saveDraft(any()));
        });

        test(
          'drops an episode whose cut outlived an account change',
          () async {
            var owner = creator;
            when(() => mockAuthService.currentPublicKeyHex)
                .thenAnswer((_) => owner);
            whileCutting = () => owner = testPubkeyFromSeed(2);
            when(() => mockDraftService.draftExists(any()))
                .thenAnswer((_) async => false);
            final draft = minuteDraft();

            final result = await minuteService.publishVideo(draft: draft);

            expect(cuts, hasLength(1));
            // The proof of that cut names the account that signed in, so a
            // retry must not find it saved.
            verifyNever(() => mockDraftService.saveDraft(any()));
            expect(
              result,
              const PublishError(PublishErrorKind.accountChanged),
            );
            expect(steps, isEmpty);
            verify(
              () => mockDraftService.deleteDraft(
                seriesPartDraftId(draft.id, 0),
              ),
            ).called(1);
          },
        );

        test(
          'refuses a post time, before anything is cut or uploaded',
          () async {
            final result = await minuteService.publishVideo(
              draft: minuteDraft().copyWith(
                scheduledAt: DateTime.now().add(const Duration(days: 1)),
              ),
            );

            expect(
              result,
              const PublishError(PublishErrorKind.scheduleRejected),
            );
            expect(cuts, isEmpty);
            expect(steps, isEmpty);
            verifyNever(() => mockDraftService.saveDraft(any()));
          },
        );

        test('posts each part as an episode, appended in order', () async {
          final result = await minuteService.publishVideo(
            draft: minuteDraft(),
          );

          expect(result, isA<PublishSuccess>());
          expect(cuts, [
            const VideoSeriesPartWindow(
              start: Duration.zero,
              end: Duration(seconds: 6),
            ),
            const VideoSeriesPartWindow(
              start: Duration(seconds: 6),
              end: Duration(seconds: 12),
            ),
          ]);
          expect(steps, ['publish', 'append', 'publish', 'append']);
          expect(titles, ['Test Video', 'Part two']);
          expect(appended.map((append) => append.$1).toSet(), {
            '$creator:9c1d4e2a-series',
          });
          verify(
            () => mockDraftService.deleteDraft('test_draft_id_part1'),
          ).called(1);
          verify(
            () => mockDraftService.deleteDraft('test_draft_id_part2'),
          ).called(1);
        });

        test("fills the series' bar as its parts go out", () async {
          await minuteService.publishVideo(draft: minuteDraft());

          expect(reports.map((report) => report.draftId).toSet(), {
            'test_draft_id',
          });
          final values = [for (final report in reports) report.progress];
          expect(values, orderedEquals([...values]..sort()));
          expect(values, contains(0.5));
          expect(values.last, 1.0);
        });

        test('goes no further than a part that failed', () async {
          stubPublish(published: false);

          final result = await minuteService.publishVideo(
            draft: minuteDraft(),
          );

          expect(result, isA<PublishError>());
          expect(steps, ['publish']);
          expect(cuts, hasLength(1));
        });

        test('stops at a part that is out but not in its series, keeping its '
            'address for a retry', () async {
          inSeries = false;

          final result = await minuteService.publishVideo(
            draft: minuteDraft(),
          );

          expect(
            result,
            isA<PublishError>().having(
              (error) => error.kind,
              'kind',
              PublishErrorKind.seriesEpisodeNotAdded,
            ),
          );
          expect(steps, ['publish', 'append']);
          expect(cuts, hasLength(1));
          final saved =
              verify(
                    () => mockDraftService.saveDraft(captureAny()),
                  ).captured
                  .cast<DivineVideoDraft>()
                  .where((d) => d.id == 'test_draft_id');
          expect(
            saved.map((draft) => draft.seriesEpisodeNotAdded),
            contains('34236:$creator:episode-d-tag'),
          );
          expect(
            saved.map((draft) => draft.seriesPartsPublished),
            everyElement(0),
          );
        });

        test('posts every part when the series is gone for good', () async {
          inSeries = false;
          missed = SeriesEpisodeOutcome.unavailable;

          final result = await minuteService.publishVideo(
            draft: minuteDraft(),
          );

          expect(result, isA<PublishSuccess>());
          expect(steps, ['publish', 'append', 'publish', 'append']);
          final saved =
              verify(
                    () => mockDraftService.saveDraft(captureAny()),
                  ).captured
                  .cast<DivineVideoDraft>()
                  .where((d) => d.id == 'test_draft_id');
          expect(
            saved.map((draft) => draft.seriesEpisodeNotAdded),
            everyElement(isNull),
          );
          expect(saved.map((draft) => draft.seriesPartsPublished), contains(1));
        });
      });

      group('while series are off', () {
        late VideoPublishService offService;

        setUp(() {
          offService = VideoPublishService(
            isDmRestricted: () => false,
            draftMaterializer: mockDraftMaterializer,
            uploadManager: mockUploadManager,
            authService: mockAuthService,
            videoEventPublisher: mockVideoEventPublisher,
            blossomService: mockBlossomService,
            draftService: mockDraftService,
            onProgressChanged: ({required draftId, required progress}) {},
            cutSeriesPart: (draft, window, partId) async {
              steps.add('cut');
              return (
                clip: _createTestClip().copyWith(
                  id: partId,
                  duration: window.duration,
                ),
                proofManifestJson: null,
              );
            },
          );
        });

        for (final completedParts in [0, 1]) {
          test('keeps a failed series with $completedParts parts published '
              'instead of retrying its uploads', () async {
            final draft = draftIn(ExistingVideoSeries(series)).copyWith(
              finalRenderedClip: _createTestClip().copyWith(
                duration: const Duration(seconds: 12),
              ),
              maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
              publishStatus: PublishStatus.failed,
              seriesPartsPublished: completedParts,
            );
            when(() => mockDraftService.getDraftById(draft.id))
                .thenAnswer((_) async => draft);
            when(() => mockDraftService.deleteDraft(any()))
                .thenAnswer((_) async {});

            final result = await offService.publishVideo(draft: draft);

            expect(result, isA<PublishError>());
            expect(steps, isEmpty);
            expect(draft.seriesPartsPublished, completedParts);
            verifyZeroInteractions(mockUploadManager);
            verifyZeroInteractions(mockVideoEventPublisher);
            verifyZeroInteractions(mockDraftService);
          });
        }

        test(
          'keeps a pending membership retry untouched until series return',
          () async {
            final draft = draftIn(ExistingVideoSeries(series)).copyWith(
              finalRenderedClip: _createTestClip().copyWith(
                duration: const Duration(seconds: 12),
              ),
              maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
              publishStatus: PublishStatus.failed,
              seriesEpisodeNotAdded: '34236:$creator:already-published',
            );
            when(() => mockDraftService.getDraftById(draft.id))
                .thenAnswer((_) async => draft);

            final result = await offService.publishVideo(draft: draft);

            expect(result, isA<PublishError>());
            expect(steps, isEmpty);
            expect(
              draft.seriesEpisodeNotAdded,
              '34236:$creator:already-published',
            );
            verifyZeroInteractions(mockUploadManager);
            verifyZeroInteractions(mockVideoEventPublisher);
            verifyZeroInteractions(mockDraftService);
          },
        );

        test('publishes a video outside the series it chose', () async {
          final result = await offService.publishVideo(
            draft: draftIn(ExistingVideoSeries(series)),
          );

          expect(result, isA<PublishSuccess>());
          expect(steps, ['publish']);
          expect(signedSeries, isNull);
        });

        test('publishes a video whose new series was never created', () async {
          final result = await offService.publishVideo(
            draft: draftIn(const NewVideoSeries(name: 'Shower thoughts')),
          );

          expect(result, isA<PublishSuccess>());
          expect(steps, ['publish']);
          expect(signedSeries, isNull);
        });
      });
    });
  });
}

/// Stubs the publish flow so a fresh upload immediately resolves to a failed
/// [PendingUpload] carrying [errorMessage].
void _stubFailedUpload({
  required MockAuthService mockAuthService,
  required MockDraftStorageService mockDraftService,
  required MockUploadManager mockUploadManager,
  required MockBlossomUploadService mockBlossomService,
  required String errorMessage,
}) {
  when(() => mockAuthService.isAuthenticated).thenReturn(true);
  when(() => mockAuthService.currentPublicKeyHex).thenReturn('test_pubkey');
  when(() => mockDraftService.saveDraft(any())).thenAnswer((_) async {});
  when(() => mockUploadManager.isInitialized).thenReturn(true);
  final failed = _createPendingUpload(
    status: UploadStatus.failed,
    errorMessage: errorMessage,
  );
  when(
    () => mockUploadManager.startUpload(
      videoFile: any(named: 'videoFile'),
      nostrPubkey: any(named: 'nostrPubkey'),
      title: any(named: 'title'),
      description: any(named: 'description'),
      hashtags: any(named: 'hashtags'),
      videoWidth: any(named: 'videoWidth'),
      videoHeight: any(named: 'videoHeight'),
      videoDuration: any(named: 'videoDuration'),
      proofManifestJson: any(named: 'proofManifestJson'),
      thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
      onProgress: any(named: 'onProgress'),
    ),
  ).thenAnswer((_) async => failed);
  when(() => mockUploadManager.getUpload(any())).thenReturn(failed);
  when(
    () => mockBlossomService.getBlossomServer(),
  ).thenAnswer((_) async => 'https://media.divine.video');
}

// Helper functions

DivineVideoClip _createTestClip() {
  return DivineVideoClip(
    id: 'test_clip',
    video: EditorVideo.file('/test/video.mp4'),
    duration: const Duration(seconds: 10),
    recordedAt: DateTime.now(),
    targetAspectRatio: AspectRatio.square,
    originalAspectRatio: 9 / 16,
  );
}

/// A frames-only stop-motion clip whose mp4 is not rendered yet — its rendered
/// video lives in the draft's [DivineVideoDraft.finalRenderedClip].
DivineVideoClip _createStopMotionClip() {
  return DivineVideoClip(
    id: 'clip_sm_test',
    stopMotionFrames: const [
      StopMotionClipFrame(
        path: '/test/frame_0.jpg',
        duration: Duration(microseconds: 83333),
      ),
    ],
    duration: const Duration(seconds: 1),
    recordedAt: DateTime.now(),
    targetAspectRatio: AspectRatio.square,
    originalAspectRatio: 9 / 16,
  );
}

/// Re-stubs `publishVideoEvent` to throw [error], on top of an existing
/// [_setupSuccessfulPublish].
void _stubPublishVideoEventThrows(
  MockVideoEventPublisher publisher,
  Object error,
) {
  when(
    () => publisher.publishVideoEvent(
      allowVideoReuse: any(named: 'allowVideoReuse'),
      upload: any(named: 'upload'),
      title: any(named: 'title'),
      description: any(named: 'description'),
      hashtags: any(named: 'hashtags'),
      expirationTimestamp: any(named: 'expirationTimestamp'),
      allowAudioReuse: any(named: 'allowAudioReuse'),
      collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
      mentionedPubkeys: any(named: 'mentionedPubkeys'),
      inspiredByAddressableId: any(named: 'inspiredByAddressableId'),
      inspiredByRelayUrl: any(named: 'inspiredByRelayUrl'),
      inspiredByNpubs: any(named: 'inspiredByNpubs'),
      clipSourceCredits: any(named: 'clipSourceCredits'),
      selectedAudio: any(named: 'selectedAudio'),
      audioShareAttribution: any(named: 'audioShareAttribution'),
      selectedAudioEventId: any(named: 'selectedAudioEventId'),
      selectedAudioRelay: any(named: 'selectedAudioRelay'),
      language: any(named: 'language'),
      contentWarning: any(named: 'contentWarning'),
      thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
      replyContext: any(named: 'replyContext'),
      addReplyToFeed: any(named: 'addReplyToFeed'),
      textTrackRefs: any(named: 'textTrackRefs'),
      textTrackLang: any(named: 'textTrackLang'),
      onEventSigned: any(named: 'onEventSigned'),
      onPublishedEvent: any(named: 'onPublishedEvent'),
      onAudioReuseDegraded: any(named: 'onAudioReuseDegraded'),
      scheduledAt: any(named: 'scheduledAt'),
      onScheduledEventSigned: any(named: 'onScheduledEventSigned'),
    ),
  ).thenThrow(error);
}

/// A full-argument `publishVideoEvent` matcher for `verify`, so tests only
/// spell out the arguments they capture. Mocktail's verify needs every named
/// argument of the actual invocation to be matched.
const Object _anyLanguageMatcher = Object();
const Object _anyContentWarningMatcher = Object();
const Object _anySelectedAudioEventId = Object();

Future<bool> _verifyPublishVideoEvent(
  MockVideoEventPublisher publisher, {
  required List<String> textTrackRefs,
  required String textTrackLang,
  dynamic language = _anyLanguageMatcher,
  dynamic contentWarning = _anyContentWarningMatcher,
  List<AudioEvent> creditedSounds = const [],
  dynamic selectedAudioEventId = _anySelectedAudioEventId,
}) => publisher.publishVideoEvent(
  allowVideoReuse: any(named: 'allowVideoReuse'),
  upload: any(named: 'upload'),
  title: any(named: 'title'),
  description: any(named: 'description'),
  hashtags: any(named: 'hashtags'),
  expirationTimestamp: any(named: 'expirationTimestamp'),
  allowAudioReuse: any(named: 'allowAudioReuse'),
  collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
  mentionedPubkeys: any(named: 'mentionedPubkeys'),
  inspiredByAddressableId: any(named: 'inspiredByAddressableId'),
  inspiredByRelayUrl: any(named: 'inspiredByRelayUrl'),
  inspiredByNpubs: any(named: 'inspiredByNpubs'),
  clipSourceCredits: any(named: 'clipSourceCredits'),
  selectedAudio: any(named: 'selectedAudio'),
  creditedSounds: creditedSounds,
  audioShareAttribution: any(named: 'audioShareAttribution'),
  selectedAudioEventId:
      identical(selectedAudioEventId, _anySelectedAudioEventId)
      ? any(named: 'selectedAudioEventId') as String?
      : selectedAudioEventId as String?,
  selectedAudioRelay: any(named: 'selectedAudioRelay'),
  language: identical(language, _anyLanguageMatcher)
      ? any(named: 'language') as String?
      : language as String?,
  contentWarning: identical(contentWarning, _anyContentWarningMatcher)
      ? any(named: 'contentWarning') as String?
      : contentWarning as String?,
  thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
  replyContext: any(named: 'replyContext'),
  addReplyToFeed: any(named: 'addReplyToFeed'),
  textTrackRefs: textTrackRefs,
  textTrackLang: textTrackLang,
  onEventSigned: any(named: 'onEventSigned'),
  onPublishedEvent: any(named: 'onPublishedEvent'),
  onAudioReuseDegraded: any(named: 'onAudioReuseDegraded'),
);

/// The edit history of a video that carries [sticker] alone.
Map<String, dynamic> _historyWith(SocialStickerData sticker) => {
  'version': '6.5.0',
  'position': 0,
  'references': {
    'sticker-1': {
      'id': 'sticker-1',
      'type': 'widget',
      'exportConfigs': {'id': 'sticker-1', 'meta': sticker.toMeta()},
    },
  },
  'history': [
    {
      'layers': [
        {'id': 'sticker-1'},
      ],
    },
  ],
};

DivineVideoDraft _createTestDraft({
  String description = 'Test description',
  Map<String, dynamic> editorStateHistory = const {},
  Set<String> collaboratorPubkeys = const {},
  List<CaptionMention> captionMentions = const [],
  Map<String, dynamic>? editorEditingParameters,
  String? proofManifestJson,
  Duration? thumbnailTimestamp,
}) {
  return DivineVideoDraft.create(
    clips: [_createTestClip()],
    title: 'Test Video',
    description: description,
    hashtags: {'test', 'video'},
    selectedApproach: 'test',
    id: 'test_draft_id',
    editorStateHistory: editorStateHistory,
    collaboratorPubkeys: collaboratorPubkeys,
    captionMentions: captionMentions,
    editorEditingParameters: editorEditingParameters,
    proofManifestJson: proofManifestJson,
    thumbnailTimestamp: thumbnailTimestamp,
  );
}

PendingUpload _createPendingUpload({
  required UploadStatus status,
  String? errorMessage,
  Object? thumbnailPath = _defaultThumbnailPath,
  String videoId = 'test_video_id',
}) {
  return PendingUpload(
    id: 'test_upload_id',
    localVideoPath: '/test/video.mp4',
    nostrPubkey: 'test_pubkey',
    status: status,
    createdAt: DateTime.now(),
    errorMessage: errorMessage,
    uploadProgress: status == UploadStatus.readyToPublish ? 1.0 : 0.5,
    videoId: videoId,
    cdnUrl: 'https://test.cdn/video.mp4',
    thumbnailPath: thumbnailPath as String?,
  );
}

const String _defaultThumbnailPath = 'https://test.cdn/thumbnail.jpg';

void _setupSuccessfulPublish({
  required MockAuthService mockAuthService,
  required MockUploadManager mockUploadManager,
  required MockDraftStorageService mockDraftService,
  required MockVideoEventPublisher mockVideoEventPublisher,
  PendingUpload? readyUpload,
}) {
  final upload =
      readyUpload ?? _createPendingUpload(status: UploadStatus.readyToPublish);
  when(() => mockAuthService.isAuthenticated).thenReturn(true);
  when(() => mockAuthService.currentPublicKeyHex).thenReturn('test_pubkey');
  when(() => mockDraftService.saveDraft(any())).thenAnswer((_) async {});
  when(() => mockUploadManager.isInitialized).thenReturn(true);
  when(
    () => mockUploadManager.startUpload(
      videoFile: any(named: 'videoFile'),
      nostrPubkey: any(named: 'nostrPubkey'),
      title: any(named: 'title'),
      description: any(named: 'description'),
      hashtags: any(named: 'hashtags'),
      videoWidth: any(named: 'videoWidth'),
      videoHeight: any(named: 'videoHeight'),
      videoDuration: any(named: 'videoDuration'),
      proofManifestJson: any(named: 'proofManifestJson'),
      thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
      onProgress: any(named: 'onProgress'),
    ),
  ).thenAnswer((_) async => upload);
  when(() => mockUploadManager.getUpload(any())).thenReturn(upload);
  when(
    () => mockVideoEventPublisher.publishVideoEvent(
      allowVideoReuse: any(named: 'allowVideoReuse'),
      upload: any(named: 'upload'),
      title: any(named: 'title'),
      description: any(named: 'description'),
      hashtags: any(named: 'hashtags'),
      expirationTimestamp: any(named: 'expirationTimestamp'),
      allowAudioReuse: any(named: 'allowAudioReuse'),
      collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
      mentionedPubkeys: any(named: 'mentionedPubkeys'),
      linkUrls: any(named: 'linkUrls'),
      stickerRegions: any(named: 'stickerRegions'),
      inspiredByAddressableId: any(named: 'inspiredByAddressableId'),
      inspiredByRelayUrl: any(named: 'inspiredByRelayUrl'),
      inspiredByNpubs: any(named: 'inspiredByNpubs'),
      clipSourceCredits: any(named: 'clipSourceCredits'),
      selectedAudio: any(named: 'selectedAudio'),
      creditedSounds: any(named: 'creditedSounds'),
      audioShareAttribution: any(named: 'audioShareAttribution'),
      selectedAudioEventId: any(named: 'selectedAudioEventId'),
      selectedAudioRelay: any(named: 'selectedAudioRelay'),
      language: any(named: 'language'),
      contentWarning: any(named: 'contentWarning'),
      thumbnailTimestamp: any(named: 'thumbnailTimestamp'),
      replyContext: any(named: 'replyContext'),
      addReplyToFeed: any(named: 'addReplyToFeed'),
      textTrackRefs: any(named: 'textTrackRefs'),
      textTrackLang: any(named: 'textTrackLang'),
      onEventSigned: any(named: 'onEventSigned'),
      onPublishedEvent: any(named: 'onPublishedEvent'),
      onAudioReuseDegraded: any(named: 'onAudioReuseDegraded'),
    ),
  ).thenAnswer((_) async => true);
}
