// ABOUTME: Tests the Everyone / Only me switch of a posted video.
// ABOUTME: Covers who gets it, the confirmation, and what each outcome says.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/hide_video/hide_video_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/private_videos_providers.dart';
import 'package:openvine/repositories/private_videos_repository.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/widgets/video_metadata/modes/edit/video_metadata_edit_audience.dart';

import '../../../../helpers/go_router.dart';
import '../../../../helpers/test_provider_overrides.dart';
import '../../../../helpers/test_pubkeys.dart';

class _MockRepository extends Mock implements PrivateVideosRepository {}

class _MockHideVideoCubit extends MockCubit<HideVideoState>
    implements HideVideoCubit {}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  final video = VideoEvent(
    id: 'ab' * 32,
    pubkey: testPubkeyFromSeed(1),
    createdAt: 1798000000,
    content: '',
    timestamp: DateTime(2026, 12, 29),
  );

  group(VideoMetadataEditAudience, () {
    Widget buildSubject(PrivateVideosRepository? repository) => testMaterialApp(
      home: Scaffold(body: VideoMetadataEditAudience(video: video)),
      additionalOverrides: [
        privateVideosRepositoryProvider.overrideWithValue(repository),
      ],
    );

    testWidgets('offers the switch for a video that can be hidden', (
      tester,
    ) async {
      final repository = _MockRepository();
      when(() => repository.canHide(video)).thenReturn(true);

      await tester.pumpWidget(buildSubject(repository));

      expect(find.text(l10n.videoAudienceOnlyMe), findsOneWidget);
    });

    testWidgets('offers nothing for a video that cannot be hidden', (
      tester,
    ) async {
      final repository = _MockRepository();
      when(() => repository.canHide(video)).thenReturn(false);

      await tester.pumpWidget(buildSubject(repository));

      expect(find.text(l10n.videoAudienceOnlyMe), findsNothing);
    });

    testWidgets('offers nothing while the feature is off', (tester) async {
      await tester.pumpWidget(buildSubject(null));

      expect(find.text(l10n.videoAudienceOnlyMe), findsNothing);
    });

    testWidgets(
      'keeps an in-flight hide alive when the repository provider rebuilds',
      (tester) async {
        final firstRepo = _MockRepository();
        final secondRepo = _MockRepository();
        final hideCompleter = Completer<HiddenFilesAccess>();
        when(() => firstRepo.canHide(video)).thenReturn(true);
        when(() => secondRepo.canHide(video)).thenReturn(true);
        when(
          () => firstRepo.hide(video),
        ).thenAnswer((_) => hideCompleter.future);

        final goRouter = MockGoRouter();
        when(goRouter.canPop).thenReturn(true);
        final hidingChanges = <bool>[];
        final activeRepo = ValueNotifier<PrivateVideosRepository?>(firstRepo);

        await tester.pumpWidget(
          ValueListenableBuilder<PrivateVideosRepository?>(
            valueListenable: activeRepo,
            builder: (_, repo, _) => testMaterialApp(
              home: MockGoRouterProvider(
                goRouter: goRouter,
                child: Scaffold(
                  body: VideoMetadataEditAudience(
                    video: video,
                    onHidingChanged: hidingChanges.add,
                  ),
                ),
              ),
              additionalOverrides: [
                privateVideosRepositoryProvider.overrideWithValue(repo),
              ],
            ),
          ),
        );

        await tester.tap(find.text(l10n.videoAudienceOnlyMe));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.privateVideoHideConfirm));
        await tester.pump();

        expect(hidingChanges, equals([true]));

        // Simulate auth capability refresh rebuilding the repository mid-hide.
        activeRepo.value = secondRepo;
        await tester.pump();

        hideCompleter.complete(HiddenFilesAccess.ownerOnly);
        await tester.pumpAndSettle();

        expect(hidingChanges, equals([true, false]));
        verify(() => goRouter.pop<Object?>()).called(1);
        activeRepo.dispose();
      },
    );
  });

  group(VideoMetadataEditAudienceView, () {
    late _MockHideVideoCubit cubit;
    late MockGoRouter goRouter;

    setUp(() {
      cubit = _MockHideVideoCubit();
      goRouter = MockGoRouter();
    });

    Future<void> pumpWith(
      WidgetTester tester, {
      List<HideVideoState> states = const [],
      bool canPop = true,
      ValueChanged<bool>? onHidingChanged,
    }) async {
      when(goRouter.canPop).thenReturn(canPop);
      when(() => goRouter.go(any())).thenReturn(null);
      when(() => cubit.hide(video)).thenAnswer((_) async {});
      when(() => cubit.retryHideFiles(video)).thenAnswer((_) async {});
      whenListen(
        cubit,
        Stream.fromIterable(states),
        initialState: const HideVideoState(),
      );
      await tester.pumpWidget(
        testMaterialApp(
          home: MockGoRouterProvider(
            goRouter: goRouter,
            child: Scaffold(
              body: BlocProvider<HideVideoCubit>.value(
                value: cubit,
                child: VideoMetadataEditAudienceView(
                  video: video,
                  onHidingChanged: onHidingChanged,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    HideVideoState hidden(HiddenFilesAccess access) =>
        HideVideoState(status: HideVideoStatus.hidden, filesAccess: access);

    testWidgets('hides the video once that is confirmed', (tester) async {
      await pumpWith(tester);
      await tester.tap(find.text(l10n.videoAudienceOnlyMe));
      await tester.pumpAndSettle();
      expect(find.text(l10n.privateVideoHideMessage), findsOneWidget);
      verifyNever(() => cubit.hide(video));

      await tester.tap(find.text(l10n.privateVideoHideConfirm));
      await tester.pumpAndSettle();

      verify(() => cubit.hide(video)).called(1);
    });

    testWidgets('changes nothing when the confirmation is cancelled', (
      tester,
    ) async {
      await pumpWith(tester);
      await tester.tap(find.text(l10n.videoAudienceOnlyMe));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.shareMenuCancel));
      await tester.pumpAndSettle();

      expect(find.text(l10n.privateVideoHideMessage), findsNothing);
      verifyNever(() => cubit.hide(video));
    });

    testWidgets('leaves the edit screen once the video is hidden', (
      tester,
    ) async {
      await pumpWith(tester, states: [hidden(HiddenFilesAccess.ownerOnly)]);
      await tester.pump();

      expect(find.text(l10n.privateVideoHidden), findsOneWidget);
      verify(() => goRouter.pop<Object?>()).called(1);
    });

    testWidgets('says when the direct link keeps working', (tester) async {
      await pumpWith(
        tester,
        states: [hidden(HiddenFilesAccess.linkStillWorks)],
      );
      await tester.pump();

      expect(find.text(l10n.privateVideoHiddenLinkWorks), findsOneWidget);
      verify(() => goRouter.pop<Object?>()).called(1);
    });

    testWidgets('offers another try while the file is still open', (
      tester,
    ) async {
      await pumpWith(tester, states: [hidden(HiddenFilesAccess.notSwitched)]);
      await tester.pumpAndSettle();
      expect(find.text(l10n.privateVideoFileOpenMessage), findsOneWidget);
      verifyNever(() => goRouter.pop<Object?>());

      await tester.tap(find.text(l10n.commonRetry));
      await tester.pumpAndSettle();

      verify(() => cubit.retryHideFiles(video)).called(1);
      verifyNever(() => cubit.hide(video));
    });

    testWidgets('notifies enclosing screen while hiding is in progress', (
      tester,
    ) async {
      final changes = <bool>[];
      await pumpWith(
        tester,
        states: [
          const HideVideoState(status: HideVideoStatus.hiding),
          hidden(HiddenFilesAccess.ownerOnly),
        ],
        onHidingChanged: changes.add,
      );
      await tester.pump();

      expect(changes, equals([true, false]));
    });

    testWidgets(
      'navigates to root when hidden from a deep link with nothing to pop',
      (tester) async {
        await pumpWith(
          tester,
          states: [hidden(HiddenFilesAccess.ownerOnly)],
          canPop: false,
        );
        await tester.pump();

        expect(find.text(l10n.privateVideoHidden), findsOneWidget);
        verifyNever(() => goRouter.pop<Object?>());
        verify(() => goRouter.go(RoutePaths.root)).called(1);
      },
    );

    for (final (failure, message) in [
      (PrivateVideoFailure.limitReached, l10n.privateVideoLimitReached),
      (PrivateVideoFailure.notFound, l10n.privateVideoNotOnDivine),
      (PrivateVideoFailure.unavailable, l10n.privateVideoChangeFailed),
    ]) {
      testWidgets('stays open and explains ${failure.name}', (tester) async {
        await pumpWith(
          tester,
          states: [
            HideVideoState(status: HideVideoStatus.failure, failure: failure),
          ],
        );
        await tester.pump();

        expect(find.text(message), findsOneWidget);
        verifyNever(() => goRouter.pop<Object?>());
        expect(
          tester
              .widget<DivineSegmentedControl<bool>>(
                find.byType(DivineSegmentedControl<bool>),
              )
              .selected,
          isFalse,
        );
      });
    }
  });
}
