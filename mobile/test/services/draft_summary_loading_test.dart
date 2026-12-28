// ABOUTME: Regression coverage for Library reads that must not decode histories.
// ABOUTME: Exercises real SQLite projections and media validation.

import 'dart:convert';
import 'dart:io';

import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hashtag_repository/hashtag_repository.dart';
import 'package:openvine/blocs/drafts_library/drafts_library_bloc.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/draft_summary.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/library_backup_service.dart';
import 'package:openvine/services/video_publish/draft_publish_metadata_guard.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

import '../mocks/mock_path_provider_platform.dart';

void main() {
  group('Library draft summaries', () {
    late AppDatabase db;
    late Directory directory;
    late PathProviderPlatform originalPaths;

    setUp(() async {
      directory = await Directory.systemTemp.createTemp('draft-summary-');
      originalPaths = PathProviderPlatform.instance;
      PathProviderPlatform.instance = MockPathProviderPlatform()
        ..setApplicationDocumentsPath(directory.path);
      db = AppDatabase.test(NativeDatabase.memory());
      await File('${directory.path}/clip.mp4').writeAsBytes([0]);
    });
    tearDown(() async {
      await db.close();
      PathProviderPlatform.instance = originalPaths;
      await directory.delete(recursive: true);
    });

    Future<void> seed({String history = 'opaque, not a history map'}) =>
        db.draftsDao.saveDraftWithClips(
          id: 'draft',
          title: 'Saved title',
          description: '',
          publishStatus: 'failed',
          createdAt: DateTime(2026),
          lastModified: DateTime(2026, 2),
          data: jsonEncode({'editorStateHistory': history}),
          renderedFilePath: null,
          renderedThumbnailPath: null,
          customThumbnailPath: 'cover.jpg',
          clipDataList: [
            DraftClipData(
              id: 'clip',
              orderIndex: 0,
              durationMs: 6000,
              recordedAt: DateTime(2026),
              filePath: 'clip.mp4',
              data: jsonEncode({
                'id': 'clip',
                'filePath': 'clip.mp4',
                'durationMs': 6000,
                'recordedAt': DateTime(2026).toIso8601String(),
              }),
            ),
          ],
        );

    group('addToSeries', () {
      const owner =
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      const other =
          'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
      const selection = ExistingVideoSeries(
        '30005:$owner:travel',
        name: 'Travel',
      );
      late DraftStorageService service;
      setUp(() {
        service = DraftStorageService(
          draftsDao: db.draftsDao,
          clipsDao: db.clipsDao,
          ownerPubkey: owner,
        );
      });

      DivineVideoDraft makeDraft(String id) => DivineVideoDraft.create(
        id: id,
        clips: [
          DivineVideoClip(
            id: 'clip-$id',
            video: EditorVideo.file('${directory.path}/clip.mp4'),
            duration: const Duration(seconds: 6),
            recordedAt: DateTime(2026),
            originalAspectRatio: 1,
            targetAspectRatio: .square,
          ),
        ],
        title: 'Draft $id',
        description: 'Caption',
        hashtags: {'travel'},
        selectedApproach: 'video',
      );

      test('local recordings reopen in the library without a path to sharing or backup', () async {
        final kept = makeDraft('local')
            .copyWith(publishStatus: PublishStatus.localOnly);
        await service.saveDraft(kept);
        final reopened = DraftStorageService(
          draftsDao: db.draftsDao,
          clipsDao: db.clipsDao,
          ownerPubkey: owner,
        );
        final summary = (await reopened.getDraftSummaries()).single;
        expect(summary.id, kept.id);
        expect(summary.isLocalOnly, isTrue);
        expect(summary.canPost, isFalse);
        expect(summary.canAddToSeries, isFalse);
        expect(
          (await reopened.getValidatedDraftById(kept.id))!.isLocalOnly,
          isTrue,
        );
        expect(await reopened.addToSeries({kept.id}, selection), isFalse);
        expect(
          await reopened.getDraftsByPublishStatuses(
            LibraryBackupService.backedUpStatuses,
          ),
          isEmpty,
        );

        final library = DraftsLibraryBloc(draftStorageService: reopened);
        addTearDown(library.close);
        expect(await library.loadDraftForPost(kept.id), isNull);
        expect(await library.loadDraftForShare(kept.id), isNull);

        final picker = DraftsLibraryBloc(
          draftStorageService: reopened,
          onlyShareable: true,
        );
        addTearDown(picker.close);
        final loaded = picker.stream
            .where((s) => s is DraftsLibraryLoaded)
            .first;
        picker.add(const DraftsLibraryLoadRequested());
        expect((await loaded as DraftsLibraryLoaded).drafts, isEmpty);
      });

      test('a minute without a list cannot join an unrelated series', () async {
        final minute = makeDraft('minute').copyWith(
          maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
        );
        await service.saveDraft(minute);
        expect(
          (await service.getDraftSummaries()).single.canAddToSeries,
          isFalse,
        );
        expect(DraftSummary.fromDraft(minute).canAddToSeries, isFalse);
        expect(await service.addToSeries({minute.id}, selection), isFalse);
        expect(
          (await service.getDraftById(minute.id))!.seriesSelection,
          isNull,
        );
      });

      test(
        'only background retry owns a failed minute until it is parked',
        () async {
          final minute = makeDraft('minute').copyWith(
            maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
            seriesSelection: selection,
          );
          final upload = minute.copyWith(
            id: 'publish_1',
            sourceDraftId: minute.id,
            publishStatus: PublishStatus.failed,
            seriesPartsPublished: 1,
          );
          await service.saveDraft(minute);
          await service.saveDraft(upload);
          final library = DraftsLibraryBloc(draftStorageService: service);
          addTearDown(library.close);
          library.add(const DraftsLibraryLoadRequested());
          final result = await library.stream.firstWhere(
            (state) =>
                state is DraftsLibraryLoaded || state is DraftsLibraryError,
          );
          expect((result as DraftsLibraryLoaded).drafts, isEmpty);
          expect(await library.loadDraftForPost(minute.id), isNull);
          expect(await library.loadDraftForPost(upload.id), isNull);
          expect(
            (await service.getDraftById(upload.id))!.seriesPartsPublished,
            1,
          );
          await service.deleteDraft(upload.id);
          expect((await library.loadDraftForPost(minute.id))?.id, minute.id);
        },
      );

      test('lists a parked publish copy in place of its original', () async {
        final source = makeDraft('original').copyWith(
          maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
        );
        final parked = makeDraft('${VideoEditorConstants.publishPrefixId}_1')
            .copyWith(
              maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
              sourceDraftId: source.id,
              publishStatus: PublishStatus.draft,
            );
        await service.saveDraft(source);
        await service.saveDraft(parked);

        expect((await service.getDraftSummaries()).map((d) => d.id), [
          parked.id,
        ]);
        expect(await service.isPendingSeriesDraft(source.id), isTrue);
        expect(await service.isPendingSeriesDraft(parked.id), isFalse);
      });

      test(
        'keeps a local-only parked publish copy in place of its original',
        () async {
          final source = makeDraft('original-local').copyWith(
            maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
          );
          final parked = makeDraft('${VideoEditorConstants.publishPrefixId}_2')
              .copyWith(
                maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
                sourceDraftId: source.id,
                publishStatus: PublishStatus.localOnly,
              );
          await service.saveDraft(source);
          await service.saveDraft(parked);

          final summaries = await service.getDraftSummaries();
          expect(summaries.map((d) => d.id), [parked.id]);
          expect(summaries.single.isLocalOnly, isTrue);
          expect(await service.isPendingSeriesDraft(source.id), isTrue);
          expect(await service.isPendingSeriesDraft(parked.id), isFalse);

          final library = DraftsLibraryBloc(draftStorageService: service);
          addTearDown(library.close);
          expect(await library.loadDraftForPost(source.id), isNull);
          expect(await library.loadDraftForShare(source.id), isNull);
          expect(
            await service.getDraftsByPublishStatuses(
              LibraryBackupService.backedUpStatuses,
            ),
            isEmpty,
          );

          await service.deleteListedDraft(parked.id);
          expect(await service.getDraftById(parked.id), isNull);
          expect(await service.getDraftById(source.id), isNull);
        },
      );

      test(
        'a failed series move rolls back and retry keeps exactly one draft',
        () async {
          const slot = VideoEditorConstants.autoSaveId;
          final draft = makeDraft(slot).copyWith(
            maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
            seriesSelection: selection,
            seriesPartsPublished: 1,
            seriesPublishedUntil: const Duration(seconds: 6),
          );
          await service.saveDraft(draft);
          await db.customStatement('''
          CREATE TRIGGER fail_move BEFORE DELETE ON drafts
          WHEN OLD.id = '$slot' BEGIN SELECT RAISE(ABORT, 'disk full'); END
        ''');
          await expectLater(
            service.moveSeriesAutosaveToDraft(),
            throwsA(anything),
          );
          expect(await service.draftExists(slot), isTrue);
          expect((await service.getDraftSummaries()).single.id, slot);

          await db.customStatement('DROP TRIGGER fail_move');
          final keptId = await service.moveSeriesAutosaveToDraft();
          expect(keptId, isNotNull);
          expect(await service.moveSeriesAutosaveToDraft(), isNull);
          expect(await service.draftExists(slot), isFalse);
          expect((await service.getDraftSummaries()).single.id, keptId);
          final kept = await service.getDraftById(keptId!);
          expect(kept!.seriesSelection, selection);
          expect(kept.seriesPartsPublished, 1);
          expect(kept.clips.single.id, draft.clips.single.id);
        },
      );

      test(
        'Save for Later keeps one retry address through rollback and restart',
        () async {
          const slot = VideoEditorConstants.autoSaveId;
          const request = NewVideoSeries(
            name: 'Trip',
            address: (listId: 'reserved', createdAt: 123),
          );
          final draft = makeDraft(slot).copyWith(
            maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
            pendingSeries: request,
            title: 'Latest edit',
          );
          await service.saveDraft(draft);
          bool matches(DivineVideoDraft source) =>
              source.pendingSeries == request;
          await db.customStatement('''
          CREATE TRIGGER fail_save BEFORE DELETE ON drafts
          WHEN OLD.id = '$slot' BEGIN SELECT RAISE(ABORT, 'disk full'); END
        ''');
          await expectLater(
            service.moveSeriesAutosaveToDraft(matches: matches),
            throwsA(anything),
          );
          final restarted = DraftStorageService(
            draftsDao: db.draftsDao,
            clipsDao: db.clipsDao,
            ownerPubkey: owner,
          );
          expect((await restarted.getDraftSummaries()).single.id, slot);
          expect((await restarted.getDraftById(slot))!.pendingSeries, request);
          await db.customStatement('DROP TRIGGER fail_save');
          final kept = await restarted.moveSeriesAutosaveToDraft(
            matches: matches,
          );
          expect(kept, isNotNull);
          expect((await restarted.getDraftSummaries()).single.id, kept);
          final restored = await restarted.getDraftById(kept!);
          expect(restored!.title, 'Latest edit');
          expect(restored.pendingSeries, request);
          await restarted.saveDraft(
            draft.copyWith(
              pendingSeries: const NewVideoSeries(
                name: 'Another recording',
                address: (listId: 'other', createdAt: 456),
              ),
            ),
          );
          expect(
            await restarted.moveSeriesAutosaveToDraft(matches: matches),
            isNull,
          );
          expect(
            (await restarted.getDraftById(slot))!.pendingSeries?.name,
            'Another recording',
          );
        },
      );

      test('a single-video recovery stays in the autosave slot', () async {
        const slot = VideoEditorConstants.autoSaveId;
        await service.saveDraft(makeDraft(slot));
        expect(await service.moveSeriesAutosaveToDraft(), isNull);
        expect(await service.draftExists(slot), isTrue);
      });

      for (final mode in [
        'handoff',
        'delete failure',
        'replaced',
        'another owner',
      ]) {
        test('series autosave handoff is atomic ($mode)', () async {
          const slot = VideoEditorConstants.autoSaveId;
          final original = makeDraft(slot).copyWith(
            maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
            seriesSelection: selection,
          );
          final copy = original.copyWith(
            id: 'publish_first',
            sourceDraftId: slot,
            publishStatus: PublishStatus.publishing,
          );
          final replacement = original.copyWith(
            clips: [original.clips.single.copyWith(id: 'a-different-clip')],
          );
          final holder = mode == 'another owner'
              ? DraftStorageService(
                  draftsDao: db.draftsDao,
                  clipsDao: db.clipsDao,
                  ownerPubkey: other,
                )
              : service;
          await holder.saveDraft(mode == 'replaced' ? replacement : original);
          if (mode == 'delete failure') {
            await db.customStatement('''
              CREATE TRIGGER fail_delete BEFORE DELETE ON drafts
              WHEN OLD.id = '$slot' BEGIN SELECT RAISE(ABORT, 'disk full'); END
            ''');
            await expectLater(service.saveDraft(copy), throwsA(anything));
            expect(await service.draftExists(copy.id), isFalse);
            expect(await service.draftExists(slot), isTrue);
            return;
          }
          await service.saveDraft(copy);
          expect(await service.draftExists(copy.id), isTrue);
          expect(await holder.draftExists(slot), mode != 'handoff');
          expect(File('${directory.path}/clip.mp4').existsSync(), isTrue);
          if (mode == 'handoff') {
            await service.saveDraft(replacement);
            await service.saveDraft(copy.copyWith(seriesPartsPublished: 1));
            expect(
              (await service.getDraftById(slot))!.clips.single.id,
              'a-different-clip',
            );
          }
        });
      }

      for (final sourceId in ['original', VideoEditorConstants.autoSaveId]) {
        test('deleting a partly posted series from the Library leaves nothing '
            'of it to post again (source: $sourceId)', () async {
          final source = makeDraft(sourceId).copyWith(
            maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
            seriesSelection: selection,
          );
          final parked = source.copyWith(
            id: '${VideoEditorConstants.publishPrefixId}_1',
            sourceDraftId: source.id,
            seriesPartsPublished: 1,
          );
          final cut = File('${directory.path}/cut.mp4');
          await cut.writeAsBytes([0]);
          final episode = makeDraft('${parked.id}_part2').copyWith(
            sourceDraftId: parked.id,
            publishStatus: PublishStatus.failed,
            finalRenderedClip: source.clips.single.copyWith(
              id: 'cut',
              video: EditorVideo.file(cut.path),
            ),
          );
          final other = makeDraft('other');
          final slot = sourceId == VideoEditorConstants.autoSaveId
              ? source.copyWith(
                  clips: [source.clips.single.copyWith(id: 'new-clip')],
                )
              : source;
          for (final draft in [slot, parked, episode, other]) {
            await service.saveDraft(draft);
          }
          final library = DraftsLibraryBloc(draftStorageService: service);
          addTearDown(library.close);
          library.add(const DraftsLibraryLoadRequested());
          await library.stream.firstWhere((s) => s is DraftsLibraryLoaded);

          library.add(DraftsLibraryDeleteRequested(parked.id));
          await library.stream.firstWhere(
            (s) => s is DraftsLibraryDraftDeleted,
          );

          // The autosave slot can hold a newer recording by now.
          expect((await service.getDraftSummaries()).map((d) => d.id).toSet(), {
            other.id,
            if (sourceId == VideoEditorConstants.autoSaveId) sourceId,
          });
          expect(await service.draftExists(episode.id), isFalse);
          expect(cut.existsSync(), isFalse);
          expect(File('${directory.path}/clip.mp4').existsSync(), isTrue);
        });
      }

      test(
        'posts a parked series from its render when the source is missing',
        () async {
          final draft = makeDraft(
            '${VideoEditorConstants.publishPrefixId}_render',
          );
          final source = draft.clips.single.copyWith(
            video: EditorVideo.file('${directory.path}/missing.mp4'),
          );
          final render = File('${directory.path}/rendered.mp4');
          await render.writeAsBytes([0]);
          final parked = draft.copyWith(
            clips: [source],
            finalRenderedClip: draft.clips.single.copyWith(
              id: 'render',
              video: EditorVideo.file(render.path),
            ),
            maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
            sourceDraftId: 'original',
          );
          await service.saveDraft(parked);
          final library = DraftsLibraryBloc(draftStorageService: service);
          addTearDown(library.close);

          final row = (await db.draftsDao.getDraftSummaries()).single;
          expect(row.renderedFilePath, 'rendered.mp4');
          expect(
            row.finalRenderVersion,
            DivineVideoDraft.currentFinalRenderVersion,
          );
          expect(
            row.maxOutputDurationMs,
            VideoEditorConstants.seriesMaxDuration.inMilliseconds,
          );
          expect(render.existsSync(), isTrue);
          expect((await service.getDraftSummaries()).map((draft) => draft.id), [
            parked.id,
          ]);
          expect(await service.getValidatedDraftById(parked.id), isNull);
          final retry = await library.loadDraftForPost(parked.id);
          expect(retry?.clips.single.id, source.id);
          expect(retry?.finalRenderedClip?.id, 'render');

          final nextPart = makeDraft('${parked.id}_part1').copyWith(
            sourceDraftId: parked.id,
            publishStatus: PublishStatus.failed,
          );
          await service.saveDraft(nextPart);
          final parkedSummary = (await service.getDraftSummaries()).singleWhere(
            (draft) => draft.id == parked.id,
          );
          expect(parkedSummary.hasUnresolvedSeriesPart, isTrue);
          await service.saveDraft(parked.copyWith(seriesPartsPublished: 1));
          final advancedSummary = (await service.getDraftSummaries())
              .singleWhere((draft) => draft.id == parked.id);
          expect(advancedSummary.hasUnresolvedSeriesPart, isFalse);
        },
      );

      test(
        'Post refuses a shorter timeline after a membership failure',
        () async {
          final draft = makeDraft('publish_partial');
          final clip = draft.clips.single;
          final series = draft.copyWith(
            clips: [
              clip,
              clip.copyWith(
                id: 'second',
                video: EditorVideo.file('${directory.path}/lost.mp4'),
              ),
            ],
            finalRenderedClip: clip.copyWith(
              id: 'render',
              duration: const Duration(seconds: 12),
              video: EditorVideo.file('${directory.path}/lost-render.mp4'),
            ),
            maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
            seriesSelection: selection,
            seriesEpisodeNotAdded: '34236:$owner:first',
            seriesPublishedUntil: const Duration(seconds: 6),
            sourceDraftId: 'original',
          );
          for (final status in [
            PublishStatus.publishing,
            PublishStatus.failed,
          ]) {
            await service.saveDraft(series.copyWith(publishStatus: status));
            final startup = await service.getDraftsByPublishStatuses({status});
            expect(startup.single.clips, hasLength(2));
            expect(
              startup.single.seriesEpisodeNotAdded,
              series.seriesEpisodeNotAdded,
            );
            expect(await service.getDraftForPost(series.id), isNull);
            await service.updatePublishStatus(
              draftId: series.id,
              status: PublishStatus.draft,
            );
            final parked = (await service.getDraftSummaries()).single;
            expect(parked.id, series.id);
            expect(parked.clipCount, 1);
          }
          expect(
            (await service.getValidatedDraftById(series.id))?.clips,
            hasLength(1),
          );
          expect(await service.getDraftForPost(series.id), isNull);
          expect((await service.getDraftById(series.id))?.clips, hasLength(2));
        },
      );

      for (final stage in ['cut', 'append', 'cleanup', 'first of two']) {
        test(
          'series retry survives missing media at $stage',
          () async {
            final draft = makeDraft('publish_final');
            final clip = draft.clips.single;
            final series = draft.copyWith(
              clips: [
                clip.copyWith(
                  video: EditorVideo.file('${directory.path}/missing.mp4'),
                ),
                if (stage == 'first of two') clip.copyWith(id: 'surviving'),
              ],
              finalRenderedClip: clip.copyWith(
                duration: Duration(seconds: stage == 'first of two' ? 12 : 6),
                id: 'render',
                video: EditorVideo.file('${directory.path}/lost.mp4'),
              ),
              maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
              seriesSelection: selection,
              seriesPartsPublished: stage == 'cleanup' ? 1 : 0,
              seriesEpisodeNotAdded: stage == 'append'
                  ? '34236:$owner:last'
                  : null,
              seriesPublishedUntil: stage == 'append' || stage == 'cleanup'
                  ? const Duration(seconds: 6)
                  : null,
              sourceDraftId: 'original',
              publishStatus: PublishStatus.failed,
            );
            await service.saveDraft(series);
            if (stage == 'cut' || stage == 'first of two') {
              final cut = File(
                '${directory.path}/publish_final_part1_lost_0-6000.mp4',
              )..writeAsBytesSync([1]);
              await service.saveDraft(
                makeDraft('publish_final_part1').copyWith(
                  sourceDraftId: series.id,
                  publishStatus: PublishStatus.failed,
                  finalRenderedClip: clip.copyWith(
                    id: 'cut',
                    video: EditorVideo.file(cut.path),
                  ),
                ),
              );
            }
            final startup = await service.getDraftsByPublishStatuses({
              PublishStatus.failed,
            });
            expect(startup.map((d) => d.id), contains(series.id));
            await service.saveDraft(
              series.copyWith(publishStatus: PublishStatus.draft),
            );
            final library = DraftsLibraryBloc(draftStorageService: service);
            addTearDown(library.close);
            final row = (await service.getDraftSummaries()).singleWhere(
              (d) => d.id == series.id,
            );
            expect(row.canPost, isTrue);
            expect(
              (await library.loadDraftForPost(series.id))
                  ?.finalRenderedClip
                  ?.id,
              'render',
            );
          },
        );
      }

      test('failed episode stays available only to its series retry', () async {
        final parent = makeDraft('publish_1').copyWith(
          publishStatus: PublishStatus.failed,
          sourceDraftId: 'original',
        );
        final part = makeDraft('publish_1_part2').copyWith(
          publishStatus: PublishStatus.failed,
          sourceDraftId: parent.id,
        );
        await service.saveDraft(parent);
        await service.saveDraft(part);
        for (final share in [false, true]) {
          final library = DraftsLibraryBloc(
            draftStorageService: service,
            onlyShareable: share,
          );
          addTearDown(library.close);
          library.add(const DraftsLibraryLoadRequested());
          final loaded = await library.stream.firstWhere(
            (state) =>
                state is DraftsLibraryLoaded || state is DraftsLibraryError,
          );
          expect((loaded as DraftsLibraryLoaded).drafts.map((d) => d.id), [
            parent.id,
          ]);
          expect(await library.loadDraftForPost(part.id), isNull);
          expect(await library.loadDraftForShare(part.id), isNull);
          expect((await library.loadDraftForPost(parent.id))?.id, parent.id);
        }
        expect((await service.getDraftById(part.id))?.sourceDraftId, parent.id);
      });

      test(
        'preserves clips and editor data while saving multiple local choices',
        () async {
          for (final id in ['first', 'second']) {
            await service.saveDraft(makeDraft(id));
          }
          final before = await service.getDraftSummaries();
          expect(before.where((d) => d.canAddToSeries), hasLength(2));
          final original = await db.draftsDao.getDraftById('first');
          expect(
            await service.addToSeries({'first', 'second'}, selection),
            isTrue,
          );
          final updated = await db.draftsDao.getDraftById('first');
          Map<String, dynamic> metadata(String data) =>
              (jsonDecode(data) as Map<String, dynamic>)
                ..remove('lastModified')
                ..remove('series');
          expect(metadata(updated!.data), metadata(original!.data));
          final summaries = await service.getDraftSummaries();
          expect(summaries, hasLength(2));
          for (final summary in summaries) {
            expect(summary.canAddToSeries, isFalse);
            expect(summary.seriesName, 'Travel');
            final saved = await service.getDraftById(summary.id);
            expect(saved!.seriesSelection, selection);
            expect(saved.publishStatus, PublishStatus.draft);
            expect(saved.clips.single.id, 'clip-${summary.id}');
          }
        },
      );

      test(
        'saves a new series once and refuses stale or foreign selections',
        () async {
          const planned = NewVideoSeries(name: 'Next');
          await service.saveDraft(makeDraft('first'));
          await service.saveDraft(makeDraft('second'));
          expect(
            await service.addToSeries({'first', 'second'}, planned),
            isFalse,
          );
          expect(
            await service.addToSeries({
              'first',
            }, const ExistingVideoSeries('30005:$other:travel')),
            isFalse,
          );
          expect(await service.addToSeries({'first'}, planned), isTrue);
          expect(
            await service.addToSeries({'first', 'second'}, selection),
            isFalse,
          );
          expect(
            (await service.getDraftById('first'))!.seriesSelection,
            planned,
          );
          expect(
            (await service.getDraftById('second'))!.seriesSelection,
            isNull,
          );
        },
      );

      group('episode tags', () {
        Future<Set<String>> tagsOf(String id) async =>
            (await service.getDraftById(id))!.hashtags;

        test("adds a new series' tags after the draft's own", () async {
          await service.saveDraft(makeDraft('first'));

          expect(
            await service.addToSeries(
              {'first'},
              const NewVideoSeries(name: 'Road trip', tags: ['vanlife']),
              episodeTags: const ['vanlife', 'travel'],
            ),
            isTrue,
          );

          expect(await tagsOf('first'), orderedEquals(['travel', 'vanlife']));
        });

        test('adds the tags to every draft of a batch', () async {
          await service.saveDraft(makeDraft('first'));
          await service.saveDraft(
            makeDraft('second').copyWith(hashtags: {'beach'}),
          );

          expect(
            await service.addToSeries(
              {'first', 'second'},
              selection,
              episodeTags: const ['vanlife'],
            ),
            isTrue,
          );

          expect(await tagsOf('first'), {'travel', 'vanlife'});
          expect(await tagsOf('second'), {'beach', 'vanlife'});
        });

        test('adds only as many tags as a post can carry', () async {
          final own = {
            for (var i = 0; i < HashtagExtractor.maxHashtagsPerVideo - 1; i++)
              'own$i',
          };
          await service.saveDraft(makeDraft('first').copyWith(hashtags: own));

          expect(
            await service.addToSeries(
              {'first'},
              selection,
              episodeTags: const ['vanlife', 'roadtrip'],
            ),
            isTrue,
          );

          expect(await tagsOf('first'), {...own, 'vanlife'});
        });

        test('keeps a tag the creator took off before posting', () async {
          await service.saveDraft(makeDraft('first'));
          await service.addToSeries(
            {'first'},
            selection,
            episodeTags: const ['vanlife'],
          );
          final assigned = (await service.getDraftById('first'))!;
          expect(assigned.hashtags, contains('vanlife'));

          await service.saveDraft(assigned.copyWith(hashtags: {'travel'}));
          final posted = resolveDraftPublishMetadata(
            (await service.getDraftById('first'))!,
          );

          expect(posted.hashtags, ['travel']);
        });
      });

      test('adds a draft with a post time and keeps that time', () async {
        final postTime = DateTime.utc(2027);
        final timed = makeDraft('timed').copyWith(scheduledAt: postTime);
        await service.saveDraft(timed);

        for (final summary in [
          (await service.getDraftSummaries()).single,
          DraftSummary.fromDraft(timed),
        ]) {
          expect(summary.canAddToSeries, isTrue);
          expect(summary.hasPostTime, isTrue);
        }
        expect(await service.addToSeries({'timed'}, selection), isTrue);

        final saved = await service.getDraftById('timed');
        expect(saved!.seriesSelection, selection);
        expect(saved.scheduledAt, postTime);
      });

      test('rejects foreign, deleted, scheduled and publishing drafts and their sources', () async {
        await DraftStorageService(
          draftsDao: db.draftsDao,
          clipsDao: db.clipsDao,
          ownerPubkey: other,
        ).saveDraft(makeDraft('foreign'));
        await service.saveDraft(makeDraft('source'));
        await service.saveDraft(
          makeDraft('upload').copyWith(
            publishStatus: PublishStatus.publishing,
            sourceDraftId: 'source',
          ),
        );
        await service.saveDraft(
          makeDraft('scheduled')
              .copyWith(publishStatus: PublishStatus.scheduled),
        );
        expect(
          (await service.getDraftSummaries()).where((d) => d.canAddToSeries),
          isEmpty,
        );
        for (final id in [
          'foreign',
          'missing',
          'source',
          'upload',
          'scheduled',
        ]) {
          expect(
            await service.addToSeries({id}, selection),
            isFalse,
            reason: id,
          );
        }
      });
    });

    test('lists scalar metadata without decoding editor history', () async {
      await seed();
      final summaries = await DraftStorageService(
        draftsDao: db.draftsDao,
        clipsDao: db.clipsDao,
      ).getDraftSummaries();
      expect(summaries, hasLength(1));
      expect(summaries.single.title, 'Saved title');
      expect(summaries.single.clipCount, 1);
      expect(summaries.single.canPost, isTrue);
      expect(
        summaries.single.coverThumbnailPath,
        '${directory.path}/cover.jpg',
      );
    });

    test('deletes a listed draft even when its history cannot load', () async {
      await seed();
      await File('${directory.path}/cover.jpg').writeAsBytes([0]);
      final service = DraftStorageService(
        draftsDao: db.draftsDao,
        clipsDao: db.clipsDao,
      );
      expect(await service.getDraftSummaries(), hasLength(1));
      expect(await service.getDraftById('draft'), isNull);

      await service.deleteDraft('draft');

      expect(await db.draftsDao.getDraftById('draft'), isNull);
      expect(await db.clipsDao.getClipsByDraftId('draft'), isEmpty);
      expect(await service.getDraftSummaries(), isEmpty);
      expect(File('${directory.path}/clip.mp4').existsSync(), isFalse);
      expect(File('${directory.path}/cover.jpg').existsSync(), isFalse);
    });

    test("deleting an unreadable draft keeps another draft's media", () async {
      await seed();
      final service = DraftStorageService(
        draftsDao: db.draftsDao,
        clipsDao: db.clipsDao,
      );
      final clip = DivineVideoClip(
        id: 'shared-clip',
        video: EditorVideo.file('${directory.path}/clip.mp4'),
        duration: const Duration(seconds: 6),
        recordedAt: DateTime(2026),
        originalAspectRatio: 1,
        targetAspectRatio: .square,
      );
      await service.saveDraft(
        DivineVideoDraft.create(
          id: 'survivor',
          clips: [clip],
          title: 'Survivor',
          description: '',
          hashtags: {},
          selectedApproach: 'video',
        ),
      );
      expect(await service.getDraftSummaries(), hasLength(2));

      await service.deleteDraft('draft');

      expect(await db.draftsDao.getDraftById('draft'), isNull);
      expect(await service.getValidatedDraftById('survivor'), isNotNull);
      expect(File('${directory.path}/clip.mp4').existsSync(), isTrue);
    });

    for (final scenario in [
      'source',
      'rendered',
      'stale',
      'missing-render',
      'custom',
      'stop-motion',
    ]) {
      test(
        'matches full-draft media and cover validation for $scenario',
        () async {
          for (final name in [
            'source.jpg',
            'render.mp4',
            'render.jpg',
            'still.jpg',
          ]) {
            await File('${directory.path}/$name').writeAsBytes([0]);
          }
          final service = DraftStorageService(
            draftsDao: db.draftsDao,
            clipsDao: db.clipsDao,
          );
          final clip = DivineVideoClip(
            id: 'clip',
            video: scenario == 'stop-motion'
                ? null
                : EditorVideo.file('${directory.path}/clip.mp4'),
            stopMotionFrames: scenario == 'stop-motion'
                ? [
                    StopMotionClipFrame(
                      path: '${directory.path}/missing.jpg',
                      duration: const Duration(seconds: 1),
                    ),
                    StopMotionClipFrame(
                      path: '${directory.path}/still.jpg',
                      duration: const Duration(seconds: 1),
                    ),
                  ]
                : null,
            thumbnailPath: '${directory.path}/source.jpg',
            duration: const Duration(seconds: 6),
            recordedAt: DateTime(2026),
            originalAspectRatio: 1,
            targetAspectRatio: .square,
          );
          final rendered = DivineVideoClip(
            id: 'render',
            video: EditorVideo.file('${directory.path}/render.mp4'),
            thumbnailPath: '${directory.path}/render.jpg',
            duration: const Duration(seconds: 6),
            recordedAt: DateTime(2026),
            originalAspectRatio: 1,
            targetAspectRatio: .square,
          );
          final draft =
              DivineVideoDraft.create(
                id: 'draft',
                clips: [clip],
                title: 'Saved title',
                description: '',
                hashtags: {},
                selectedApproach: 'video',
                finalRenderedClip: scenario == 'source' ? null : rendered,
                customThumbnailPath: scenario == 'custom'
                    ? '${directory.path}/custom.jpg'
                    : null,
              ).copyWith(
                finalRenderVersion: scenario == 'stale'
                    ? 1
                    : DivineVideoDraft.currentFinalRenderVersion,
              );
          await service.saveDraft(draft);
          if (scenario == 'missing-render') {
            await File('${directory.path}/render.mp4').delete();
          }
          final full = (await service.getAllDrafts()).single;
          final summary = (await service.getDraftSummaries()).single;
          expect(summary, DraftSummary.fromDraft(full));
        },
      );
    }

    test('hides missing media without deleting the saved draft', () async {
      await seed();
      await File('${directory.path}/clip.mp4').delete();
      expect(
        await DraftStorageService(
          draftsDao: db.draftsDao,
          clipsDao: db.clipsDao,
        ).getDraftSummaries(),
        isEmpty,
      );
      expect(await db.draftsDao.getDraftById('draft'), isNotNull);
    });
  });
}
