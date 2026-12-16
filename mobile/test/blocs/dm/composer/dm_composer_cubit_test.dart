// ABOUTME: Tests for DmComposerCubit: what waits in the DM composer's field,
// ABOUTME: and sending it in order, stopping at a draft that cannot go.

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' as models show AspectRatio;
import 'package:models/models.dart'
    show LocalizedText, StickerData, StickerPackData;
import 'package:openvine/blocs/dm/composer/dm_composer_cubit.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart' show PublishStatus;
import 'package:openvine/models/draft_summary.dart';
import 'package:openvine/services/draft_dm_sender.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

DivineVideoClip _clip(String id) => DivineVideoClip(
  id: id,
  video: EditorVideo.file('/documents/$id.mp4'),
  duration: const Duration(seconds: 3),
  recordedAt: DateTime.utc(2026, 12),
  targetAspectRatio: models.AspectRatio.square,
  originalAspectRatio: 9 / 16,
);

StickerData _sticker(String name) => StickerData(
  assetPath: 'assets/divine_stickers/$name.webp',
  description: const LocalizedText({'en': 'Sticker'}),
  tags: const [],
  packData: StickerPackData.fallback,
);

DraftSummary _draft(String id) => DraftSummary(
  id: id,
  title: 'Draft $id',
  lastModified: DateTime.utc(2026, 12),
  publishStatus: PublishStatus.draft,
  clipCount: 1,
);

void main() {
  group(DmComposerCubit, () {
    late List<Object> sent;
    late List<int> dates;
    late Future<DraftDmSendOutcome> Function(String) sendDraft;
    late Future<Uint8List?> Function(File) readFrame;

    setUp(() {
      sent = [];
      dates = [];
      sendDraft = (id) async {
        sent.add('draft:$id');
        return DraftDmSendOutcome.queued;
      };
      readFrame = (_) async => null;
    });

    DmComposerCubit buildCubit() => DmComposerCubit(
      sendClips: (clips, createdAt) {
        sent.add([for (final clip in clips) clip.id]);
        dates.add(createdAt);
      },
      sendVideo: (video, createdAt) {
        sent.add('video:${video.path}');
        dates.add(createdAt);
      },
      sendDraft: (id, createdAt) {
        dates.add(createdAt);
        return sendDraft(id);
      },
      sendSticker: (sticker, createdAt) {
        sent.add('sticker:${sticker.assetPath}');
        dates.add(createdAt);
      },
      readFrame: (video) => readFrame(video),
    );

    List<String> waiting(DmComposerCubit cubit) => [
      for (final attachment in cubit.state.attachments)
        switch (attachment) {
          DmComposerClip(:final clip) => clip.id,
          DmComposerGalleryVideo(:final file) => file.path,
          DmComposerDraft(:final draft) => draft.id,
          DmComposerSticker(:final sticker) => sticker.assetPath!,
        },
    ];

    group('addClips', () {
      test('puts the clips after what already waits', () {
        final cubit = buildCubit()
          ..addDraft(_draft('d'))
          ..addClips([_clip('a'), _clip('b')]);
        addTearDown(cubit.close);

        expect(waiting(cubit), equals(['d', 'a', 'b']));
        expect(
          cubit.state.attachments.map((a) => a.id).toSet(),
          hasLength(3),
        );
      });

      test('ignores an empty pick', () {
        final cubit = buildCubit()..addClips(const []);
        addTearDown(cubit.close);

        expect(cubit.state.attachments, isEmpty);
      });
    });

    group('addGalleryVideo', () {
      test('shows the video at once and its frame once read', () async {
        final frame = Completer<Uint8List?>();
        readFrame = (_) => frame.future;
        final cubit = buildCubit();
        addTearDown(cubit.close);

        final adding = cubit.addGalleryVideo(File('/gallery/a.mp4'));
        final video = cubit.state.attachments.single as DmComposerGalleryVideo;
        expect(video.frame, isNull);

        frame.complete(Uint8List.fromList(const [1, 2, 3]));
        await adding;

        final framed = cubit.state.attachments.single as DmComposerGalleryVideo;
        expect(framed.frame, equals(const [1, 2, 3]));
        expect(framed.id, equals(video.id));
      });

      test('keeps the video when its frame cannot be read', () async {
        final cubit = buildCubit();
        addTearDown(cubit.close);

        await cubit.addGalleryVideo(File('/gallery/a.mp4'));

        expect(waiting(cubit), equals(['/gallery/a.mp4']));
      });
    });

    group('addDraft', () {
      test('puts a draft in the field only once', () {
        final cubit = buildCubit()
          ..addDraft(_draft('d'))
          ..addDraft(_draft('d'));
        addTearDown(cubit.close);

        expect(waiting(cubit), equals(['d']));
      });
    });

    group('addSticker', () {
      test('puts the sticker after what already waits', () {
        final cubit = buildCubit()
          ..addClips([_clip('a')])
          ..addSticker(_sticker('cat'));
        addTearDown(cubit.close);

        expect(
          waiting(cubit),
          equals(['a', 'assets/divine_stickers/cat.webp']),
        );
      });
    });

    group('hasClips and hasDrafts', () {
      test('say whether a clip or a draft waits', () async {
        final cubit = buildCubit();
        addTearDown(cubit.close);
        cubit.addSticker(_sticker('cat'));
        await cubit.addGalleryVideo(File('/gallery/v.mp4'));

        expect(cubit.state.hasClips, isFalse);
        expect(cubit.state.hasDrafts, isFalse);

        cubit.addClips([_clip('a')]);
        expect(cubit.state.hasClips, isTrue);
        expect(cubit.state.hasDrafts, isFalse);

        cubit.addDraft(_draft('d'));
        expect(cubit.state.hasDrafts, isTrue);
      });
    });

    group('remove', () {
      test('takes out only that attachment', () {
        final cubit = buildCubit()..addClips([_clip('a'), _clip('b')]);
        addTearDown(cubit.close);

        cubit.remove(cubit.state.attachments.first.id);

        expect(waiting(cubit), equals(['b']));
      });
    });

    group('send', () {
      test('resolves true and sends nothing when nothing waits', () async {
        final cubit = buildCubit();
        addTearDown(cubit.close);

        expect(await cubit.send(createdAt: 100), isTrue);
        expect(sent, isEmpty);
      });

      test('sends in pick order, with neighbouring clips as one batch, and '
          'empties the field', () async {
        final cubit = buildCubit()..addClips([_clip('a'), _clip('b')]);
        addTearDown(cubit.close);
        await cubit.addGalleryVideo(File('/gallery/v.mp4'));
        cubit
          ..addDraft(_draft('d'))
          ..addSticker(_sticker('cat'))
          ..addClips([_clip('c')]);

        expect(await cubit.send(createdAt: 100), isTrue);

        expect(
          sent,
          equals([
            ['a', 'b'],
            'video:/gallery/v.mp4',
            'draft:d',
            'sticker:assets/divine_stickers/cat.webp',
            ['c'],
          ]),
        );
        // Each attachment a second after the one before it, the clips of a
        // batch counted one by one.
        expect(dates, equals([100, 102, 103, 104, 105]));
        expect(cubit.state.attachments, isEmpty);
        expect(cubit.state.status, equals(DmComposerStatus.idle));
      });

      test('holds the field while a draft exports', () async {
        final export = Completer<DraftDmSendOutcome>();
        sendDraft = (_) => export.future;
        final cubit = buildCubit()
          ..addClips([_clip('a')])
          ..addDraft(_draft('d'));
        addTearDown(cubit.close);

        final sending = cubit.send(createdAt: 100);
        await pumpEventQueue();

        expect(cubit.state.isSending, isTrue);
        // The clip ahead of the draft has gone out and left the field.
        expect(waiting(cubit), equals(['d']));
        cubit
          ..addClips([_clip('late')])
          ..remove(cubit.state.attachments.single.id);
        expect(waiting(cubit), equals(['d']));

        export.complete(DraftDmSendOutcome.queued);
        expect(await sending, isTrue);
        expect(cubit.state.isSending, isFalse);
      });

      for (final (outcome, status) in [
        (DraftDmSendOutcome.failed, DmComposerStatus.draftFailed),
        (DraftDmSendOutcome.tooLarge, DmComposerStatus.draftTooLarge),
        (DraftDmSendOutcome.blocked, DmComposerStatus.blocked),
        (
          DraftDmSendOutcome.recipientBlockedByUs,
          DmComposerStatus.recipientBlockedByUs,
        ),
        (
          DraftDmSendOutcome.retiredRecipient,
          DmComposerStatus.retiredRecipient,
        ),
        (DraftDmSendOutcome.accountChanged, DmComposerStatus.idle),
      ]) {
        test('stops at a draft that ends $outcome, keeping it and what '
            'follows', () async {
          sendDraft = (_) async => outcome;
          final cubit = buildCubit()
            ..addClips([_clip('a')])
            ..addDraft(_draft('d'))
            ..addClips([_clip('b')]);
          addTearDown(cubit.close);

          expect(await cubit.send(createdAt: 100), isFalse);

          expect(
            sent,
            equals([
              ['a'],
            ]),
          );
          expect(waiting(cubit), equals(['d', 'b']));
          expect(cubit.state.status, equals(status));
        });
      }

      test('sends nothing more once closed while a draft exports', () async {
        final export = Completer<DraftDmSendOutcome>();
        sendDraft = (_) => export.future;
        final cubit = buildCubit()
          ..addDraft(_draft('d'))
          ..addClips([_clip('b')]);

        final sending = cubit.send(createdAt: 100);
        await pumpEventQueue();
        await cubit.close();
        export.complete(DraftDmSendOutcome.queued);

        expect(await sending, isFalse);
        expect(sent, isEmpty);
      });
    });
  });
}
