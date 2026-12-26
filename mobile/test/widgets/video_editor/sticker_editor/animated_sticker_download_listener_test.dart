// ABOUTME: Tests the editor notice of an animated sticker that did not
// ABOUTME: download: it names every one, and its action tries again.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show LocalizedText;
import 'package:openvine/blocs/video_editor/animated_stickers/animated_stickers_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/animated_sticker_download_listener.dart';

import '../../../helpers/animated_sticker_fixture.dart';

class _MockAnimatedStickersCubit extends MockCubit<AnimatedStickersState>
    implements AnimatedStickersCubit {}

void main() {
  group(AnimatedStickerDownloadListener, () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    final fire = animatedTestSticker.copyWith(
      assetPath: 'assets/divine_stickers/fire.webp',
      description: const LocalizedText({'en': 'Fire'}),
    );

    Future<_MockAnimatedStickersCubit> pumpStates(
      WidgetTester tester,
      List<AnimatedStickersState> states,
    ) async {
      final cubit = _MockAnimatedStickersCubit();
      when(cubit.retryFailed).thenAnswer((_) async {});
      whenListen(
        cubit,
        Stream.fromIterable(states),
        initialState: const AnimatedStickersState(),
      );
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BlocProvider<AnimatedStickersCubit>.value(
            value: cubit,
            child: const Scaffold(
              body: AnimatedStickerDownloadListener(child: SizedBox()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return cubit;
    }

    testWidgets('names every sticker that failed in one notice', (
      tester,
    ) async {
      await pumpStates(tester, [
        AnimatedStickersState(failed: {animatedTestSticker}),
        AnimatedStickersState(failed: {animatedTestSticker, fire}),
      ]);

      expect(
        find.text(l10n.videoEditorAnimatedStickerDownloadFailed('Heart, Fire')),
        findsOneWidget,
      );
      expect(find.byType(SnackBar), findsOneWidget);
    });

    testWidgets('says nothing while a sticker downloads', (tester) async {
      await pumpStates(tester, [
        AnimatedStickersState(downloading: {animatedTestSticker}),
        AnimatedStickersState(keptPaths: {animatedTestSticker: '/heart.webp'}),
      ]);

      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('tries again and goes away on Retry', (tester) async {
      final cubit = await pumpStates(tester, [
        AnimatedStickersState(failed: {animatedTestSticker}),
      ]);

      await tester.tap(find.text(l10n.commonRetry));
      await tester.pumpAndSettle();

      verify(cubit.retryFailed).called(1);
      expect(find.byType(SnackBar), findsNothing);
    });
  });
}
