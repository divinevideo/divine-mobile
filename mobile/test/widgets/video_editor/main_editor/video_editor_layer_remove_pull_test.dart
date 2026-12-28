// ABOUTME: Tests that a layer held over the trash is pulled into it.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_layer_remove_pull.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show Layer, ProImageEditorState, TextLayer;

class _MockVideoEditorMainBloc
    extends MockBloc<VideoEditorMainEvent, VideoEditorMainState>
    implements VideoEditorMainBloc {}

class _MockEditor extends Mock implements ProImageEditorState {
  @override
  String toString({DiagnosticLevel minLevel = DiagnosticLevel.info}) =>
      '_MockEditor';
}

void main() {
  group(VideoEditorLayerRemovePull, () {
    const trash = Rect.fromLTWH(156, 500, 88, 88);
    final layer = TextLayer(id: 'dragged', text: 'Hi');
    const contentKey = ValueKey('content');
    final trashKey = GlobalKey();

    late _MockVideoEditorMainBloc bloc;
    late _MockEditor editor;

    setUp(() {
      bloc = _MockVideoEditorMainBloc();
      editor = _MockEditor();
    });

    // The canvas shows the layer at half its size, its center on [finger].
    Future<void> pumpLayer(
      WidgetTester tester, {
      required bool isOverTrash,
      Offset finger = const Offset(180, 520),
      Layer? selected,
      bool reduceMotion = false,
    }) {
      when(
        () => bloc.state,
      ).thenReturn(VideoEditorMainState(isLayerOverRemoveArea: isOverTrash));
      when(() => editor.selectedLayer).thenReturn(selected ?? layer);
      return tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: Directionality(
            textDirection: .ltr,
            child: VideoEditorScope(
              editorKey: GlobalKey(),
              editorOverride: editor,
              removeAreaKey: trashKey,
              originalClipAspectRatio: 9 / 16,
              bodySizeNotifier: ValueNotifier(const Size(400, 600)),
              zoomMatrixNotifier: ValueNotifier(Matrix4.identity()),
              playTimeNotifier: ValueNotifier(Duration.zero),
              playheadAdvancingNotifier: ValueNotifier(false),
              fromLibrary: false,
              onOpenCamera: () {},
              onOpenClipsEditor: () {},
              onAddStickers: () {},
              onAddEditTextLayer: ([layer]) async => null,
              onOpenMusicLibrary: () {},
              onOpenVoiceOver: () {},
              onOpenCaptions: () {},
              onOpenEffects: () {},
              child: BlocProvider<VideoEditorMainBloc>.value(
                // A new value rebuilds the layer, as a step of the drag does.
                key: ValueKey(isOverTrash),
                value: bloc,
                child: Stack(
                  children: [
                    Positioned.fromRect(
                      rect: trash,
                      child: SizedBox(key: trashKey),
                    ),
                    Positioned(
                      left: finger.dx,
                      top: finger.dy,
                      child: Transform.scale(
                        scale: 0.5,
                        alignment: .topLeft,
                        child: VideoEditorLayerRemovePull(
                          layer: layer,
                          child: const FractionalTranslation(
                            translation: Offset(-0.5, -0.5),
                            child: SizedBox(
                              key: contentKey,
                              width: 200,
                              height: 80,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    Rect shown(WidgetTester tester) => tester.getRect(find.byKey(contentKey));
    final underFinger = Rect.fromCenter(
      center: const Offset(180, 520),
      width: 100,
      height: 40,
    );

    testWidgets('leaves a layer under the finger away from the trash', (
      tester,
    ) async {
      await pumpLayer(tester, isOverTrash: false);

      expect(shown(tester), rectMoreOrLessEquals(underFinger));
    });

    testWidgets('holds the dragged layer small in the middle of the trash, '
        'wherever the finger is over it', (tester) async {
      await pumpLayer(tester, isOverTrash: true);
      await tester.pumpAndSettle();

      expect(shown(tester).center, offsetMoreOrLessEquals(trash.center));
      expect(shown(tester).width, moreOrLessEquals(trash.width / 4));

      await pumpLayer(
        tester,
        isOverTrash: true,
        finger: const Offset(230, 580),
      );
      expect(shown(tester).center, offsetMoreOrLessEquals(trash.center));
    });

    testWidgets('leaves the other layers where they are', (tester) async {
      await pumpLayer(
        tester,
        isOverTrash: true,
        selected: TextLayer(id: 'other', text: 'Other'),
      );
      await tester.pumpAndSettle();

      expect(shown(tester), rectMoreOrLessEquals(underFinger));
    });
  });
}
