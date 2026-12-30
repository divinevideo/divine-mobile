import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_clip_origin.dart';

void main() {
  group(RecorderClipOrigin, () {
    group('find', () {
      /// Lays out a page with a clip button at the bottom left, and returns
      /// the context of something else on it.
      Future<BuildContext> pumpRecorder(
        WidgetTester tester, {
        bool hasButton = true,
        bool reduceMotion = false,
      }) async {
        late BuildContext nextButton;
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(disableAnimations: reduceMotion),
              child: child!,
            ),
            home: Stack(
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: Builder(
                    builder: (context) {
                      nextButton = context;
                      return const SizedBox.square(dimension: 40);
                    },
                  ),
                ),
                if (hasButton)
                  Positioned(
                    left: 16,
                    bottom: 20,
                    child: RecorderClipPictureBoundary(
                      borderRadius: BorderRadius.circular(14),
                      child: const SizedBox.square(dimension: 36),
                    ),
                  ),
              ],
            ),
          ),
        );
        return nextButton;
      }

      testWidgets('returns the place of the clip button', (
        tester,
      ) async {
        final context = await pumpRecorder(tester);

        final origin = RecorderClipOrigin.find(context);

        expect(origin?.borderRadius, equals(BorderRadius.circular(14)));
        // The surface is 800 x 600.
        expect(origin?.rect, equals(const Rect.fromLTWH(16, 544, 36, 36)));
      });

      testWidgets('returns null on a page without the button', (tester) async {
        final context = await pumpRecorder(tester, hasButton: false);

        expect(RecorderClipOrigin.find(context), isNull);
      });

      testWidgets('returns null when the user asked for less motion', (
        tester,
      ) async {
        final context = await pumpRecorder(tester, reduceMotion: true);

        expect(RecorderClipOrigin.find(context), isNull);
      });
    });

    group('rect', () {
      testWidgets('is null once the button is gone', (tester) async {
        final hasButton = ValueNotifier(true);
        addTearDown(hasButton.dispose);
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Center(
              child: ValueListenableBuilder(
                valueListenable: hasButton,
                builder: (_, hasButton, _) => hasButton
                    ? const RecorderClipPictureBoundary(
                        borderRadius: BorderRadius.zero,
                        child: SizedBox.square(dimension: 36),
                      )
                    : const Text('no clips'),
              ),
            ),
          ),
        );
        final origin = RecorderClipOrigin.find(
          tester.element(find.byType(RecorderClipPictureBoundary)),
        );
        expect(origin?.rect, isNotNull);

        hasButton.value = false;
        await tester.pump();

        expect(origin?.rect, isNull);
      });
    });
  });
}
