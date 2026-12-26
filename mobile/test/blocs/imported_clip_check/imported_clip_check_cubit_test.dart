import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' as model show AspectRatio;
import 'package:openvine/blocs/imported_clip_check/imported_clip_check_cubit.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/services/video_clip_import_service.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show EditorVideo;

class _MockVideoClipImportService extends Mock
    implements VideoClipImportService {}

DivineVideoClip _clip(String id) => DivineVideoClip(
  id: id,
  video: EditorVideo.file('/test/$id.mp4'),
  duration: const Duration(seconds: 2),
  recordedAt: DateTime(2026),
  targetAspectRatio: model.AspectRatio.vertical,
  originalAspectRatio: 9 / 16,
);

void main() {
  group(ImportedClipCheckCubit, () {
    late _MockVideoClipImportService service;
    final first = _clip('video_first');
    final second = _clip('video_second');
    final third = _clip('video_third');

    setUp(() => service = _MockVideoClipImportService());

    ImportedClipCheckCubit buildCubit() =>
        ImportedClipCheckCubit(importService: () => service);

    void answer(DivineVideoClip clip, VideoClipImportResult result) => when(
      () => service.checkImportedClip(clip),
    ).thenAnswer((_) async => result);

    group('check', () {
      test('hands back the clip each pick is to be replaced with', () async {
        final replaced = first.copyWith(libraryTitle: 'signed');
        answer(first, VideoClipImportSuccess(replaced));
        answer(second, VideoClipImportSuccess(second));
        final cubit = buildCubit();
        addTearDown(cubit.close);

        final outcome = await cubit.check([first, second]);

        expect(outcome?.isAllowed, isTrue);
        expect(outcome?.clips, [same(replaced), same(second)]);
        expect(cubit.state, ImportedClipCheckStatus.idle);
      });

      test('tells a missing proof from a check that failed', () async {
        answer(
          first,
          const VideoClipImportFailure(
            VideoClipImportFailureReason.noCameraProof,
          ),
        );
        answer(
          second,
          const VideoClipImportFailure(
            VideoClipImportFailureReason.downloadFailed,
          ),
        );
        answer(third, VideoClipImportSuccess(third));
        final cubit = buildCubit();
        addTearDown(cubit.close);

        final outcome = await cubit.check([first, second, third]);

        expect(outcome?.isAllowed, isFalse);
        expect(outcome?.withoutProof, [same(first)]);
        expect(outcome?.unchecked, [same(second)]);
      });

      blocTest<ImportedClipCheckCubit, ImportedClipCheckStatus>(
        'counts a clip whose check throws as unchecked',
        setUp: () => when(
          () => service.checkImportedClip(first),
        ).thenThrow(Exception('disk')),
        build: buildCubit,
        act: (cubit) async {
          final outcome = await cubit.check([first]);
          expect(outcome?.unchecked, [same(first)]);
        },
        expect: () => [
          ImportedClipCheckStatus.checking,
          ImportedClipCheckStatus.idle,
        ],
        errors: () => [isA<Exception>()],
      );

      test('ignores a second pick while one is being checked', () async {
        final pending = Completer<VideoClipImportResult>();
        when(
          () => service.checkImportedClip(first),
        ).thenAnswer((_) => pending.future);
        final cubit = buildCubit();
        addTearDown(cubit.close);

        final running = cubit.check([first]);
        expect(await cubit.check([second]), isNull);
        verifyNever(() => service.checkImportedClip(second));

        pending.complete(VideoClipImportSuccess(first));
        expect((await running)?.isAllowed, isTrue);
      });
    });
  });
}
