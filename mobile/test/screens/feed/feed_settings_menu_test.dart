// ABOUTME: Widget coverage for the feed settings menu: owner-delete behavior,
// ABOUTME: the playback toggles that dismiss the popover, and how it opens and
// ABOUTME: closes.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:nostr_sdk/event.dart';
import 'package:openvine/blocs/video_volume/video_volume_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/creator_delete_enforcement_providers.dart';
import 'package:openvine/repositories/creator_delete_enforcement_repository.dart';
import 'package:openvine/screens/feed/feed_auto_advance_cubit.dart';
import 'package:openvine/screens/feed/feed_settings_menu.dart';
import 'package:openvine/services/content_deletion_service.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:openvine/widgets/video_feed_item/feed_playback_toggles_pill.dart';
import 'package:openvine/widgets/video_feed_item/feed_settings_menu_motion.dart';

import '../../helpers/test_provider_overrides.dart';

class _MockContentDeletionService extends Mock
    implements ContentDeletionService {}

class _MockEnforcementRepository extends Mock
    implements CreatorDeleteEnforcementRepository {}

class _MockVideoEventService extends Mock implements VideoEventService {}

class _MockVideoVolumeCubit extends MockCubit<VideoVolumeState>
    implements VideoVolumeCubit {}

void main() {
  const ownPubkey =
      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
  final video = VideoEvent(
    id: 'owned-video',
    pubkey: ownPubkey,
    createdAt: DateTime(2026).millisecondsSinceEpoch ~/ 1000,
    content: 'Owned video',
    timestamp: DateTime(2026),
    title: 'Owned video',
    videoUrl: 'https://example.com/owned.mp4',
  );
  final deletionEvent = Event.fromJson({
    'id': 'delete-event-id',
    'pubkey': ownPubkey,
    'created_at': DateTime(2026).millisecondsSinceEpoch ~/ 1000,
    'kind': 5,
    'tags': [
      ['e', video.id],
    ],
    'content': '',
    'sig': '12' * 64,
  });

  group('owner delete', () {
    testWidgets('shows the relay failure result after delete', (tester) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      final authService = createMockAuthService();
      final deletionService = _MockContentDeletionService();
      final enforcementRepository = _MockEnforcementRepository();
      final videoEventService = _MockVideoEventService();
      final volumeCubit = _MockVideoVolumeCubit();
      when(() => authService.currentPublicKeyHex).thenReturn(ownPubkey);
      when(() => volumeCubit.state).thenReturn(const VideoVolumeState());
      when(
        () => deletionService.quickDelete(
          video: video,
          reason: DeleteReason.personalChoice,
        ),
      ).thenAnswer(
        (_) async => DeleteResult.failure(
          'relay rejected',
          DeleteFailureKind.relayRejected,
        ),
      );

      await tester.pumpWidget(
        testMaterialApp(
          home: BlocProvider<VideoVolumeCubit>.value(
            value: volumeCubit,
            child: Scaffold(
              body: Align(
                alignment: Alignment.topRight,
                child: FeedSettingsMenu(video: video),
              ),
            ),
          ),
          mockAuthService: authService,
          additionalOverrides: [
            contentDeletionServiceProvider.overrideWith(
              (ref) async => deletionService,
            ),
            creatorDeleteEnforcementRepositoryProvider.overrideWithValue(
              enforcementRepository,
            ),
            videoEventServiceProvider.overrideWithValue(videoEventService),
          ],
        ),
      );

      await tester.tap(find.bySemanticsLabel(l10n.videoSettingsMenuOpen));
      await tester.pump();
      await tester.tap(find.text(l10n.shareMenuDeleteVideo));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.shareMenuDelete));
      await tester.pumpAndSettle();

      expect(
        find.text(l10n.shareMenuDeleteFailedRelayRejected),
        findsOneWidget,
      );
    });

    testWidgets('keeps Edit disabled until cleanup finishes', (tester) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      final authService = createMockAuthService();
      final deletionService = _MockContentDeletionService();
      final enforcementRepository = _MockEnforcementRepository();
      final videoEventService = _MockVideoEventService();
      final volumeCubit = _MockVideoVolumeCubit();
      final relayCompleter = Completer<DeleteResult>();
      final cleanupCompleter = Completer<CreatorDeleteEnforcementResult>();
      when(() => authService.currentPublicKeyHex).thenReturn(ownPubkey);
      when(() => volumeCubit.state).thenReturn(const VideoVolumeState());
      when(
        () => deletionService.quickDelete(
          video: video,
          reason: DeleteReason.personalChoice,
        ),
      ).thenAnswer((_) => relayCompleter.future);
      when(
        () => enforcementRepository.enforce(
          'delete-event-id',
          deletionEvent: deletionEvent,
        ),
      ).thenAnswer((_) => cleanupCompleter.future);

      await tester.pumpWidget(
        testMaterialApp(
          home: BlocProvider<VideoVolumeCubit>.value(
            value: volumeCubit,
            child: Scaffold(
              body: Align(
                alignment: Alignment.topRight,
                child: FeedSettingsMenu(video: video),
              ),
            ),
          ),
          mockAuthService: authService,
          additionalOverrides: [
            contentDeletionServiceProvider.overrideWith(
              (ref) async => deletionService,
            ),
            creatorDeleteEnforcementRepositoryProvider.overrideWithValue(
              enforcementRepository,
            ),
            videoEventServiceProvider.overrideWithValue(videoEventService),
          ],
        ),
      );

      await tester.tap(find.bySemanticsLabel(l10n.videoSettingsMenuOpen));
      await tester.pump();
      await tester.tap(find.text(l10n.shareMenuDeleteVideo));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.shareMenuDelete));
      await tester.pump();

      final editGesture = find.ancestor(
        of: find.text(l10n.shareMenuEditVideo),
        matching: find.byType(GestureDetector),
      );
      expect(tester.widget<GestureDetector>(editGesture).onTap, isNull);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      relayCompleter.complete(
        DeleteResult.createSuccess(
          'delete-event-id',
          acceptance: DeleteAcceptance.everyRelay,
          deleteEvent: deletionEvent,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel(l10n.videoSettingsMenuOpen));
      await tester.pump();
      final cleanupEditGesture = find.ancestor(
        of: find.text(l10n.shareMenuEditVideo),
        matching: find.byType(GestureDetector),
      );
      expect(tester.widget<GestureDetector>(cleanupEditGesture).onTap, isNull);

      cleanupCompleter.complete(
        const CreatorDeleteEnforcementResult.confirmed(),
      );
      await tester.pumpAndSettle();

      expect(
        tester.widget<GestureDetector>(cleanupEditGesture).onTap,
        isNotNull,
      );
    });
  });

  group('playback toggles', () {
    testWidgets('the button swaps the sliders icon for an X while open', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      final authService = createMockAuthService();
      final volumeCubit = _MockVideoVolumeCubit();
      final autoAdvance = FeedAutoAdvanceCubit();
      addTearDown(autoAdvance.close);
      when(() => authService.currentPublicKeyHex).thenReturn(ownPubkey);
      when(() => volumeCubit.state).thenReturn(const VideoVolumeState());

      await tester.pumpWidget(
        testMaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<VideoVolumeCubit>.value(value: volumeCubit),
              BlocProvider<FeedAutoAdvanceCubit>.value(value: autoAdvance),
            ],
            child: Scaffold(
              body: Align(
                alignment: Alignment.topRight,
                child: FeedSettingsMenu(video: video),
              ),
            ),
          ),
          mockAuthService: authService,
        ),
      );

      DivineIconName? buttonIcon() =>
          tester.widget<DivineIconButton>(find.byType(DivineIconButton)).icon;

      expect(buttonIcon(), equals(DivineIconName.slidersHorizontal));

      await tester.tap(find.bySemanticsLabel(l10n.videoSettingsMenuOpen));
      await tester.pump();

      expect(buttonIcon(), equals(DivineIconName.x));
    });

    testWidgets('turning Auto on dismisses the popover', (tester) async {
      // The popover used to stay open over a still-paused video, so the
      // viewer could not see that Auto had taken effect.
      final l10n = lookupAppLocalizations(const Locale('en'));
      final authService = createMockAuthService();
      final volumeCubit = _MockVideoVolumeCubit();
      final autoAdvance = FeedAutoAdvanceCubit();
      addTearDown(autoAdvance.close);
      when(() => authService.currentPublicKeyHex).thenReturn(ownPubkey);
      when(() => volumeCubit.state).thenReturn(const VideoVolumeState());

      await tester.pumpWidget(
        testMaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<VideoVolumeCubit>.value(value: volumeCubit),
              BlocProvider<FeedAutoAdvanceCubit>.value(value: autoAdvance),
            ],
            child: Scaffold(
              body: Align(
                alignment: Alignment.topRight,
                child: FeedSettingsMenu(video: video),
              ),
            ),
          ),
          mockAuthService: authService,
        ),
      );

      await tester.tap(find.bySemanticsLabel(l10n.videoSettingsMenuOpen));
      await tester.pumpAndSettle();
      expect(find.byType(FeedPlaybackTogglesPill), findsOneWidget);

      await tester.tap(
        find.bySemanticsLabel(l10n.videoActionEnableAutoAdvance),
      );
      await tester.pumpAndSettle();

      expect(
        autoAdvance.state.enabled,
        isTrue,
        reason: 'sanity: the tap reached the Auto toggle',
      );
      expect(find.byType(FeedPlaybackTogglesPill), findsNothing);
    });

    testWidgets('turning Auto off keeps the popover available for captions', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      final authService = createMockAuthService();
      final volumeCubit = _MockVideoVolumeCubit();
      final autoAdvance = FeedAutoAdvanceCubit()..toggle();
      addTearDown(autoAdvance.close);
      when(() => authService.currentPublicKeyHex).thenReturn(ownPubkey);
      when(() => volumeCubit.state).thenReturn(const VideoVolumeState());

      await tester.pumpWidget(
        testMaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<VideoVolumeCubit>.value(value: volumeCubit),
              BlocProvider<FeedAutoAdvanceCubit>.value(value: autoAdvance),
            ],
            child: Scaffold(
              body: Align(
                alignment: Alignment.topRight,
                child: FeedSettingsMenu(video: video),
              ),
            ),
          ),
          mockAuthService: authService,
        ),
      );

      await tester.tap(find.bySemanticsLabel(l10n.videoSettingsMenuOpen));
      await tester.pumpAndSettle();
      expect(find.byType(FeedPlaybackTogglesPill), findsOneWidget);

      await tester.tap(
        find.bySemanticsLabel(l10n.videoActionDisableAutoAdvance),
      );
      await tester.pumpAndSettle();

      expect(
        autoAdvance.state.enabled,
        isFalse,
        reason: 'sanity: the tap reached the Auto toggle',
      );
      expect(find.byType(FeedPlaybackTogglesPill), findsOneWidget);

      await tester.tap(
        find.bySemanticsLabel(l10n.videoSettingsCaptionsDisable),
      );
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel(l10n.videoSettingsCaptionsEnable),
        findsOneWidget,
      );
    });
  });

  group('opening and closing', () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    final pill = find.byType(FeedPlaybackTogglesPill);
    final partlyOpen = FeedSettingsMenuMotion.openDuration * 0.25;
    final halfwayClosed = FeedSettingsMenuMotion.closeDuration * 0.5;

    Finder openButton() => find.bySemanticsLabel(l10n.videoSettingsMenuOpen);

    late List<bool> openChanges;
    late int tapsBehindMenu;

    setUp(() {
      openChanges = [];
      tapsBehindMenu = 0;
    });

    Future<void> pumpMenu(
      WidgetTester tester, {
      bool reduceMotion = false,
      TextDirection textDirection = TextDirection.ltr,
    }) async {
      final authService = createMockAuthService();
      final volumeCubit = _MockVideoVolumeCubit();
      final autoAdvance = FeedAutoAdvanceCubit();
      addTearDown(autoAdvance.close);
      when(() => authService.currentPublicKeyHex).thenReturn(ownPubkey);
      when(() => volumeCubit.state).thenReturn(const VideoVolumeState());

      await tester.pumpWidget(
        testMaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<VideoVolumeCubit>.value(value: volumeCubit),
              BlocProvider<FeedAutoAdvanceCubit>.value(value: autoAdvance),
            ],
            child: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(disableAnimations: reduceMotion),
                child: Directionality(
                  textDirection: textDirection,
                  child: Scaffold(
                    body: Stack(
                      children: [
                        Positioned.fill(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => tapsBehindMenu++,
                          ),
                        ),
                        Align(
                          alignment: AlignmentDirectional.topEnd,
                          child: FeedSettingsMenu(
                            onOpenChanged: openChanges.add,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          mockAuthService: authService,
        ),
      );
    }

    testWidgets('the popover rolls out to the left from under the button', (
      tester,
    ) async {
      await pumpMenu(tester);
      await tester.tap(openButton());
      await tester.pump();
      await tester.pump(partlyOpen);
      final opening = tester.getRect(pill);

      await tester.pumpAndSettle();
      final open = tester.getRect(pill);

      expect(opening.width, lessThan(open.width));
      expect(opening.left, greaterThan(open.left));
      expect(opening.top, lessThan(open.top));
      expect(openChanges, equals([true]));
    });

    testWidgets('the popover rolls out to the right in a right-to-left '
        'language', (tester) async {
      await pumpMenu(tester, textDirection: TextDirection.rtl);
      await tester.tap(openButton());
      await tester.pump();
      await tester.pump(partlyOpen);
      final opening = tester.getRect(pill);

      await tester.pumpAndSettle();
      final open = tester.getRect(pill);

      expect(opening.width, lessThan(open.width));
      expect(opening.right, lessThan(open.right));
      expect(open.left, isZero);
    });

    testWidgets('a closing popover lets taps through until it is gone', (
      tester,
    ) async {
      await pumpMenu(tester);
      await tester.tap(openButton());
      await tester.pumpAndSettle();
      final center = tester.getCenter(pill);

      await tester.tapAt(const Offset(400, 400));
      await tester.pump();
      await tester.pump(halfwayClosed);

      expect(pill, findsOneWidget);
      expect(openButton(), findsOneWidget);
      expect(openChanges, equals([true, false]));
      expect(tapsBehindMenu, isZero);

      await tester.tapAt(center);
      expect(tapsBehindMenu, equals(1));

      await tester.pumpAndSettle();
      expect(pill, findsNothing);
    });

    testWidgets('the button opens a popover again that is still closing', (
      tester,
    ) async {
      await pumpMenu(tester);
      await tester.tap(openButton());
      await tester.pumpAndSettle();
      final open = tester.getRect(pill);

      await tester.tapAt(const Offset(400, 400));
      await tester.pump();
      await tester.pump(halfwayClosed);
      await tester.tap(openButton());
      await tester.pumpAndSettle();

      expect(tester.getRect(pill), equals(open));
      expect(openChanges, equals([true, false, true]));
    });

    testWidgets('reduced motion shows and hides the popover at once', (
      tester,
    ) async {
      await pumpMenu(tester, reduceMotion: true);
      await tester.tap(openButton());
      await tester.pump();
      final open = tester.getRect(pill);
      await tester.pumpAndSettle();
      expect(tester.getRect(pill), equals(open));

      await tester.tapAt(const Offset(400, 400));
      await tester.pump();
      expect(pill, findsNothing);
    });
  });
}
