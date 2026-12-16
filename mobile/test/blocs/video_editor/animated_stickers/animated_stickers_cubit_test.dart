// ABOUTME: Tests for downloading the animated stickers of the editor canvas:
// ABOUTME: one download each, and what is left after one fails.

import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/blocs/video_editor/animated_stickers/animated_stickers_cubit.dart';

import '../../../helpers/animated_sticker_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(AnimatedStickersCubit, () {
    late Directory directory;

    setUp(() {
      directory = Directory.systemTemp.createTempSync('animated_stickers');
    });

    tearDown(() {
      stopServingAnimatedStickers();
      directory.deleteSync(recursive: true);
    });

    group('keep', () {
      late String keptPath;

      blocTest<AnimatedStickersCubit, AnimatedStickersState>(
        'downloads a sticker the canvas shows twice only once',
        setUp: () {
          final documents = serveAnimatedStickers(directory: directory);
          keptPath = '${documents.path}/animated_sticker_heart.webp';
        },
        build: AnimatedStickersCubit.new,
        act: (cubit) => Future.wait([
          cubit.keep(animatedTestSticker),
          cubit.keep(animatedTestSticker),
        ]),
        expect: () => [
          AnimatedStickersState(downloading: {animatedTestSticker}),
          AnimatedStickersState(keptPaths: {animatedTestSticker: keptPath}),
        ],
      );

      blocTest<AnimatedStickersCubit, AnimatedStickersState>(
        'leaves a sticker that holds still alone',
        setUp: serveAnimatedStickers,
        build: AnimatedStickersCubit.new,
        act: (cubit) => cubit.keep(animatedTestSticker.still),
        expect: () => const <AnimatedStickersState>[],
      );

      test('emits nothing once the editor is closed', () async {
        serveAnimatedStickers(directory: directory);
        final cubit = AnimatedStickersCubit();
        final keeping = cubit.keep(animatedTestSticker);
        await cubit.close();

        await expectLater(keeping, completes);
        expect(cubit.state.keptPaths, isEmpty);
      });
    });

    group('retryFailed', () {
      test('downloads what failed', () async {
        serveAnimatedStickers();
        final cubit = AnimatedStickersCubit();
        addTearDown(cubit.close);
        await cubit.keep(animatedTestSticker);
        expect(cubit.state.failed, {animatedTestSticker});

        serveAnimatedStickers(directory: directory);
        await cubit.retryFailed();

        expect(cubit.state.failed, isEmpty);
        expect(cubit.state.keptPaths.keys, [animatedTestSticker]);
      });
    });
  });
}
