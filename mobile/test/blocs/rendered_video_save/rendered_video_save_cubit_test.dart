// ABOUTME: Tests for RenderedVideoSaveCubit: how each answer of the gallery is
// ABOUTME: reported, and that one save runs at a time.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/rendered_video_save/rendered_video_save_cubit.dart';
import 'package:openvine/services/gallery_save_service.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show EditorVideo;

class _MockGallerySaveService extends Mock implements GallerySaveService {}

void main() {
  group(RenderedVideoSaveCubit, () {
    late _MockGallerySaveService gallery;

    setUpAll(
      () => registerFallbackValue(EditorVideo.file('/tmp/fallback.mp4')),
    );

    setUp(() => gallery = _MockGallerySaveService());

    group('save', () {
      for (final (result, status) in const [
        (GallerySaveSuccess(), RenderedVideoSaveStatus.saved),
        (
          GallerySavePermissionDenied(),
          RenderedVideoSaveStatus.permissionDenied,
        ),
        (GallerySaveFailure('disk full'), RenderedVideoSaveStatus.failed),
      ]) {
        blocTest<RenderedVideoSaveCubit, RenderedVideoSaveStatus>(
          'ends as ${status.name} after a ${result.runtimeType}',
          setUp: () => when(
            () => gallery.saveVideoToGallery(any()),
          ).thenAnswer((_) async => result),
          build: () => RenderedVideoSaveCubit(gallerySaveService: gallery),
          act: (cubit) => cubit.save('/tmp/video.mp4'),
          expect: () => [RenderedVideoSaveStatus.saving, status],
        );
      }

      test('saves the video once while a save is under way', () async {
        final saved = Completer<GallerySaveResult>();
        when(
          () => gallery.saveVideoToGallery(any()),
        ).thenAnswer((_) => saved.future);
        final cubit = RenderedVideoSaveCubit(gallerySaveService: gallery);
        addTearDown(cubit.close);

        final first = cubit.save('/tmp/video.mp4');
        await cubit.save('/tmp/video.mp4');
        saved.complete(const GallerySaveSuccess());
        await first;

        verify(() => gallery.saveVideoToGallery(any())).called(1);
        expect(cubit.state, RenderedVideoSaveStatus.saved);
      });
    });
  });
}
