import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/feed_reactions/feed_reactions_cubit.dart';
import 'package:openvine/blocs/video_feed/video_feed_bloc.dart';
import 'package:openvine/blocs/video_volume/video_volume_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/subtitle_providers.dart';
import 'package:openvine/screens/feed/feed_auto_advance_cubit.dart';
import 'package:openvine/ui/desktop/desktop_layout.dart';
import 'package:openvine/widgets/desktop_stage/desktop_stage.dart';
import 'package:openvine/widgets/video_feed_item/feed_playback_toggles_pill.dart';
import 'package:openvine/widgets/video_feed_item/subtitle_overlay.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_provider_overrides.dart';

class _MockVideoFeedBloc extends MockBloc<VideoFeedEvent, VideoFeedBlocState>
    implements VideoFeedBloc {}

class _MockVideoVolumeCubit extends MockCubit<VideoVolumeState>
    implements VideoVolumeCubit {}

void main() {
  group(FeedPlaybackTogglesPill, () {
    late FeedAutoAdvanceCubit autoAdvanceCubit;
    late VideoVolumeCubit volumeCubit;
    late SharedPreferences mockPrefs;

    final l10n = lookupAppLocalizations(const Locale('en'));

    setUp(() {
      autoAdvanceCubit = FeedAutoAdvanceCubit();
      volumeCubit = _MockVideoVolumeCubit();
      when(() => volumeCubit.state).thenReturn(const VideoVolumeState());
      mockPrefs = createMockSharedPreferences();
    });

    tearDown(() async {
      await autoAdvanceCubit.close();
    });

    Widget buildSubject({
      bool reducedMotion = false,
      bool provideAutoAdvance = true,
      ThemeData? theme,
      VoidCallback? onAutoAdvanceToggled,
    }) {
      Widget pill = Scaffold(
        body: FeedPlaybackTogglesPill(
          onAutoAdvanceToggled: onAutoAdvanceToggled,
        ),
      );

      pill = provideAutoAdvance
          ? MultiBlocProvider(
              providers: [
                BlocProvider<FeedAutoAdvanceCubit>.value(
                  value: autoAdvanceCubit,
                ),
                BlocProvider<VideoVolumeCubit>.value(value: volumeCubit),
              ],
              child: pill,
            )
          : BlocProvider<VideoVolumeCubit>.value(
              value: volumeCubit,
              child: pill,
            );

      return ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(mockPrefs)],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: theme,
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reducedMotion),
            child: pill,
          ),
        ),
      );
    }

    testWidgets('renders the playback toggles when cubits are in scope', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject());
      expect(
        find.bySemanticsLabel(l10n.videoActionEnableAutoAdvance),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(l10n.videoPlayerMute), findsOneWidget);
      expect(
        find.bySemanticsLabel(l10n.videoSettingsCaptionsDisable),
        findsOneWidget,
      );
    });

    testWidgets('hides the compilations toggle under reduced motion', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject(reducedMotion: true));
      expect(
        find.bySemanticsLabel(l10n.videoActionEnableAutoAdvance),
        findsNothing,
      );
      expect(
        find.bySemanticsLabel(l10n.videoActionDisableAutoAdvance),
        findsNothing,
      );
      expect(find.bySemanticsLabel(l10n.videoPlayerMute), findsOneWidget);
    });

    testWidgets(
      'uses light media chrome under the light theme',
      (tester) async {
        await tester.pumpWidget(buildSubject(theme: VineTheme.lightTheme));

        final chromeBox = tester
            .widgetList<DecoratedBox>(find.byType(DecoratedBox))
            .firstWhere(
              (box) =>
                  box.decoration is BoxDecoration &&
                  (box.decoration as BoxDecoration).color ==
                      VineTheme.lightColors.mediaChrome,
            );

        expect(chromeBox, isNotNull);
        final icons = tester.widgetList<DivineIcon>(find.byType(DivineIcon));
        expect(
          icons.map((icon) => icon.color),
          everyElement(equals(VineTheme.lightColors.mediaChromeForeground)),
        );
      },
    );

    testWidgets('tapping the captions toggle turns captions off globally', (
      tester,
    ) async {
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(mockPrefs)],
      );
      addTearDown(container.dispose);
      // Keep the provider subscribed so auto-dispose timers don't fire
      // mid-test and trip the timer-pending invariant in testWidgets.
      container.listen(subtitleVisibilityProvider, (_, _) {});
      expect(container.read(subtitleVisibilityProvider), isTrue);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MultiBlocProvider(
              providers: [
                BlocProvider<FeedAutoAdvanceCubit>.value(
                  value: autoAdvanceCubit,
                ),
                BlocProvider<VideoVolumeCubit>.value(value: volumeCubit),
              ],
              child: const Scaffold(body: FeedPlaybackTogglesPill()),
            ),
          ),
        ),
      );

      await tester.tap(
        find.bySemanticsLabel(l10n.videoSettingsCaptionsDisable),
      );
      await tester.pump();
      expect(container.read(subtitleVisibilityProvider), isFalse);
      verify(
        () => mockPrefs.setBool('subtitle_visibility_enabled', false),
      ).called(1);

      expect(find.text(l10n.videoSettingsCaptionsOff), findsOneWidget);
    });

    testWidgets('captions turned off stay off on the next video', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final positions = StreamController<Duration>.broadcast();
      addTearDown(positions.close);
      final nextVideo = VideoEvent(
        id: 'b2c3d4e5f6789012345678901234567890abcdef123456789012345678901234a1',
        pubkey: 'd4e5f6789012345678901234567890abcdef123456789012345678901234a1b2c3',
        createdAt: 1700000000,
        content: 'Next video',
        timestamp: DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000),
        videoUrl: 'https://example.com/next.mp4',
        textTrackContent: '''
WEBVTT

1
00:00:00.100 --> 00:00:01.000
Next caption
''',
      );

      Widget buildFeed(ProviderContainer container, {required bool showNext}) {
        return UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MultiBlocProvider(
              providers: [
                BlocProvider<FeedAutoAdvanceCubit>.value(
                  value: autoAdvanceCubit,
                ),
                BlocProvider<VideoVolumeCubit>.value(value: volumeCubit),
              ],
              child: Scaffold(
                body: Column(
                  children: [
                    const FeedPlaybackTogglesPill(),
                    if (showNext)
                      SubtitleCueStreamPill(
                        video: nextVideo,
                        positionStream: positions.stream,
                        initialPosition: const Duration(milliseconds: 300),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      }

      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(buildFeed(container, showNext: false));
      await tester.tap(
        find.bySemanticsLabel(l10n.videoSettingsCaptionsDisable),
      );
      await tester.pump();

      await tester.pumpWidget(buildFeed(container, showNext: true));
      await tester.pump();
      expect(find.text('Next caption'), findsNothing);

      final restarted = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(restarted.dispose);
      await tester.pumpWidget(buildFeed(restarted, showNext: true));
      await tester.pump();
      expect(find.text('Next caption'), findsNothing);
      expect(
        find.bySemanticsLabel(l10n.videoSettingsCaptionsEnable),
        findsOneWidget,
      );

      // Unmount, then outlast the confirmation snackbar and the auto-dispose
      // tasks queued by swapping containers, so no timer is left pending.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('turning captions on persists the global preference', (
      tester,
    ) async {
      when(
        () => mockPrefs.getBool('subtitle_visibility_enabled'),
      ).thenReturn(false);
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(mockPrefs)],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MultiBlocProvider(
              providers: [
                BlocProvider<FeedAutoAdvanceCubit>.value(
                  value: autoAdvanceCubit,
                ),
                BlocProvider<VideoVolumeCubit>.value(value: volumeCubit),
              ],
              child: const Scaffold(body: FeedPlaybackTogglesPill()),
            ),
          ),
        ),
      );

      await tester.tap(
        find.bySemanticsLabel(l10n.videoSettingsCaptionsEnable),
      );
      await tester.pump();

      expect(container.read(subtitleVisibilityProvider), isTrue);
      verify(
        () => mockPrefs.setBool('subtitle_visibility_enabled', true),
      ).called(1);
      expect(find.text(l10n.videoSettingsCaptionsOn), findsOneWidget);
    });

    testWidgets(
      'tapping the mute toggle calls VideoVolumeCubit.onPlaybackVolumeChanged',
      (tester) async {
        await tester.pumpWidget(buildSubject());

        await tester.tap(find.bySemanticsLabel(l10n.videoPlayerMute));
        await tester.pump();

        verify(() => volumeCubit.onPlaybackVolumeChanged(0)).called(1);
        // Muting is self-evident — the sound stops and the icon flips — so it
        // deliberately stays banner-free.
        expect(find.byType(SnackBar), findsNothing);
      },
    );

    testWidgets(
      'tapping the compilations toggle calls FeedAutoAdvanceCubit.toggle',
      (tester) async {
        expect(autoAdvanceCubit.state.enabled, isFalse);
        await tester.pumpWidget(buildSubject());

        await tester.tap(
          find.bySemanticsLabel(l10n.videoActionEnableAutoAdvance),
        );
        await tester.pump();

        expect(autoAdvanceCubit.state.enabled, isTrue);
        expect(find.text(l10n.videoSettingsAutoAdvanceOn), findsOneWidget);
      },
    );

    testWidgets(
      'notifies the host after the compilations toggle is tapped',
      (tester) async {
        // The top-bar popover uses this to dismiss itself: turning Auto on is
        // a request to keep watching, so the menu should close and playback
        // resume rather than staying open over a paused video.
        var toggled = 0;
        await tester.pumpWidget(
          buildSubject(onAutoAdvanceToggled: () => toggled++),
        );

        await tester.tap(
          find.bySemanticsLabel(l10n.videoActionEnableAutoAdvance),
        );
        await tester.pump();

        expect(toggled, equals(1));
      },
    );

    testWidgets('turns Auto off in one tap while it is suppressed', (
      tester,
    ) async {
      // The paused-video overlay's own reveal tap suppresses Auto
      // (`_handlePlayerTap` calls `onSuppressAutoAdvance` before pausing), so
      // enabled-and-suppressed is the normal state of the pill on that
      // surface — not an edge case.
      autoAdvanceCubit
        ..toggle()
        ..suppressForInteraction();
      expect(autoAdvanceCubit.state.enabled, isTrue);
      expect(autoAdvanceCubit.state.suppressed, isTrue);

      await tester.pumpWidget(buildSubject());

      await tester.tap(
        find.bySemanticsLabel(l10n.videoActionDisableAutoAdvance),
      );
      await tester.pump();

      expect(autoAdvanceCubit.state.enabled, isFalse);
      expect(find.text(l10n.videoSettingsAutoAdvanceOff), findsOneWidget);
    });

    testWidgets('re-toggling replaces the banner instead of queueing it', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject());

      await tester.tap(
        find.bySemanticsLabel(l10n.videoActionEnableAutoAdvance),
      );
      await tester.pump();
      // Let the first banner finish animating in before re-toggling. With no
      // elapsed time its entrance controller sits at 0, so dismissing it
      // collapses to a zero-duration reverse and the second banner takes over
      // no matter how it was requested — which is exactly the distinction this
      // test exists to pin.
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text(l10n.videoSettingsAutoAdvanceOn), findsOneWidget);

      await tester.tap(
        find.bySemanticsLabel(l10n.videoActionDisableAutoAdvance),
      );
      await tester.pump();

      expect(find.text(l10n.videoSettingsAutoAdvanceOn), findsNothing);
      expect(find.text(l10n.videoSettingsAutoAdvanceOff), findsOneWidget);
    });

    testWidgets('renders without the compilations toggle when '
        'FeedAutoAdvanceCubit is not provided', (tester) async {
      await tester.pumpWidget(buildSubject(provideAutoAdvance: false));

      expect(
        find.bySemanticsLabel(l10n.videoActionEnableAutoAdvance),
        findsNothing,
      );
      expect(find.bySemanticsLabel(l10n.videoPlayerMute), findsOneWidget);
    });

    testWidgets('keeps the scrim-30 capsule under the dark theme', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject(theme: VineTheme.theme));

      expect(
        tester
            .widgetList<DecoratedBox>(find.byType(DecoratedBox))
            .where(
              (box) =>
                  box.decoration is BoxDecoration &&
                  (box.decoration as BoxDecoration).color == VineTheme.scrim30,
            ),
        isNotEmpty,
      );
      expect(
        tester
            .widgetList<DivineIcon>(find.byType(DivineIcon))
            .map((i) => i.color),
        everyElement(equals(VineTheme.onSurface)),
      );
    });

    group('reactions toggle', () {
      late SharedPreferences prefs;
      late FeedReactionsCubit reactionsCubit;

      setUp(() async {
        SharedPreferences.setMockInitialValues({});
        prefs = await SharedPreferences.getInstance();
        reactionsCubit = FeedReactionsCubit(sharedPreferences: prefs);
      });

      tearDown(() => reactionsCubit.close());

      Widget buildWithReactions() => ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(mockPrefs)],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<FeedAutoAdvanceCubit>.value(
                value: autoAdvanceCubit,
              ),
              BlocProvider<VideoVolumeCubit>.value(value: volumeCubit),
              BlocProvider<FeedReactionsCubit>.value(value: reactionsCubit),
            ],
            child: const Scaffold(body: FeedPlaybackTogglesPill()),
          ),
        ),
      );

      testWidgets('is hidden without a $FeedReactionsCubit in scope', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject());

        expect(
          find.bySemanticsLabel(l10n.videoSettingsReactionsEnable),
          findsNothing,
        );
        expect(find.bySemanticsLabel(l10n.videoPlayerMute), findsOneWidget);
      });

      testWidgets('starts off with the outline chat icon', (tester) async {
        await tester.pumpWidget(buildWithReactions());

        expect(
          find.bySemanticsLabel(l10n.videoSettingsReactionsEnable),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate(
            (w) => w is DivineIcon && w.icon == DivineIconName.chatCircle,
          ),
          findsOneWidget,
        );
      });

      testWidgets('turns reactions on, persists it and confirms it', (
        tester,
      ) async {
        await tester.pumpWidget(buildWithReactions());

        await tester.tap(
          find.bySemanticsLabel(l10n.videoSettingsReactionsEnable),
        );
        await tester.pump();

        expect(reactionsCubit.state, isTrue);
        expect(prefs.getBool(FeedReactionsCubit.prefsKey), isTrue);
        expect(find.text(l10n.videoSettingsReactionsOn), findsOneWidget);
        expect(
          find.bySemanticsLabel(l10n.videoSettingsReactionsDisable),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate(
            (w) => w is DivineIcon && w.icon == DivineIconName.chatCircleFill,
          ),
          findsOneWidget,
        );
      });

      testWidgets('turning Auto on turns reactions off, persists and says it', (
        tester,
      ) async {
        await reactionsCubit.setEnabled(enabled: true);
        await tester.pumpWidget(buildWithReactions());

        await tester.tap(
          find.bySemanticsLabel(l10n.videoActionEnableAutoAdvance),
        );
        await tester.pump();

        expect(autoAdvanceCubit.state.enabled, isTrue);
        expect(reactionsCubit.state, isFalse);
        expect(prefs.getBool(FeedReactionsCubit.prefsKey), isFalse);
        expect(
          find.text(
            '${l10n.videoSettingsAutoAdvanceOn} · '
            '${l10n.videoSettingsReactionsOff}',
          ),
          findsOneWidget,
        );
      });

      testWidgets('turning Auto on leaves reactions off', (tester) async {
        await tester.pumpWidget(buildWithReactions());

        await tester.tap(
          find.bySemanticsLabel(l10n.videoActionEnableAutoAdvance),
        );
        await tester.pump();

        expect(autoAdvanceCubit.state.enabled, isTrue);
        expect(reactionsCubit.state, isFalse);
        expect(find.text(l10n.videoSettingsAutoAdvanceOn), findsOneWidget);
      });

      testWidgets('turning Auto off leaves reactions on', (tester) async {
        await reactionsCubit.setEnabled(enabled: true);
        autoAdvanceCubit.setEnabled(enabled: true);
        await tester.pumpWidget(buildWithReactions());

        await tester.tap(
          find.bySemanticsLabel(l10n.videoActionDisableAutoAdvance),
        );
        await tester.pump();

        expect(autoAdvanceCubit.state.enabled, isFalse);
        expect(reactionsCubit.state, isTrue);
      });

      testWidgets('turns reactions off and confirms it', (tester) async {
        await reactionsCubit.setEnabled(enabled: true);
        await tester.pumpWidget(buildWithReactions());

        await tester.tap(
          find.bySemanticsLabel(l10n.videoSettingsReactionsDisable),
        );
        await tester.pump();

        expect(reactionsCubit.state, isFalse);
        expect(prefs.getBool(FeedReactionsCubit.prefsKey), isFalse);
        expect(find.text(l10n.videoSettingsReactionsOff), findsOneWidget);
      });
    });
  });

  group(FeedPlaybackToggleBar, () {
    late FeedAutoAdvanceCubit autoAdvanceCubit;
    late VideoVolumeCubit volumeCubit;
    late FeedReactionsCubit reactionsCubit;
    late SharedPreferences prefs;

    final l10n = lookupAppLocalizations(const Locale('en'));

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      autoAdvanceCubit = FeedAutoAdvanceCubit();
      volumeCubit = _MockVideoVolumeCubit();
      when(() => volumeCubit.state).thenReturn(const VideoVolumeState());
      reactionsCubit = FeedReactionsCubit(sharedPreferences: prefs);
    });

    tearDown(() async {
      await autoAdvanceCubit.close();
      await reactionsCubit.close();
    });

    Widget buildBar({
      VoidCallback? onInteraction,
      Widget? child,
      Locale? locale,
    }) => ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MultiBlocProvider(
          providers: [
            BlocProvider<FeedAutoAdvanceCubit>.value(value: autoAdvanceCubit),
            BlocProvider<VideoVolumeCubit>.value(value: volumeCubit),
            BlocProvider<FeedReactionsCubit>.value(value: reactionsCubit),
          ],
          child: Scaffold(
            body: Center(
              child:
                  child ?? FeedPlaybackToggleBar(onInteraction: onInteraction),
            ),
          ),
        ),
      ),
    );

    Color? iconColor(WidgetTester tester, DivineIconName icon) => tester
        .widget<DivineIcon>(
          find.byWidgetPredicate((w) => w is DivineIcon && w.icon == icon),
        )
        .color;

    testWidgets(
      'keeps the picker and all controls reachable on a narrow desktop at double text size',
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        const locale = Locale('de');
        final labels = lookupAppLocalizations(locale);
        final feed = _MockVideoFeedBloc();
        when(() => feed.state).thenReturn(
          const VideoFeedBlocState(status: VideoFeedStatus.success),
        );
        addTearDown(feed.close);
        await tester.pumpWidget(
          buildBar(
            locale: locale,
            child: BlocProvider<VideoFeedBloc>.value(
              value: feed,
              child: const DesktopLayoutScope(
                isActive: true,
                // Minimum 1100px window less the rail and details panel.
                child: SizedBox(width: 612, child: DesktopStageTopBar()),
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.text(labels.feedModeForYou).hitTestable(), findsOneWidget);
        for (final label in [
          labels.videoActionEnableAutoAdvance,
          labels.videoPlayerMute,
          labels.videoSettingsCaptionsDisable,
          labels.videoSettingsReactionsEnable,
        ]) {
          expect(find.bySemanticsLabel(label).hitTestable(), findsOneWidget);
        }
        await tester.tap(
          find.bySemanticsLabel(labels.videoSettingsReactionsEnable),
        );
        await tester.pump();
        expect(reactionsCubit.state, isTrue);
      },
    );

    testWidgets("labels every toggle, side by side in the design's order", (
      tester,
    ) async {
      await tester.pumpWidget(buildBar());

      final labels = [
        l10n.desktopToggleAutoAdvance,
        l10n.menuBarMute,
        l10n.videoEditorCaptionsLabel,
        l10n.desktopToggleReactions,
      ];
      final lefts = [
        for (final label in labels) tester.getTopLeft(find.text(label)).dx,
      ];
      expect(lefts, orderedEquals([...lefts]..sort()));
      expect(lefts.toSet(), hasLength(labels.length));
      final tops = {
        for (final label in labels) tester.getTopLeft(find.text(label)).dy,
      };
      expect(tops, hasLength(1));
    });

    testWidgets('draws an off toggle muted and an on toggle in green', (
      tester,
    ) async {
      await tester.pumpWidget(buildBar());

      // Reactions start off; captions start on.
      expect(
        iconColor(tester, DivineIconName.chatCircle),
        equals(VineTheme.onSurfaceVariant),
      );
      expect(
        iconColor(tester, DivineIconName.closedCaptioningFill),
        equals(VineTheme.vineGreen),
      );
      expect(
        tester
            .widget<Text>(find.text(l10n.desktopToggleReactions))
            .style
            ?.color,
        equals(VineTheme.onSurfaceVariant),
      );
      expect(
        tester
            .widget<Text>(find.text(l10n.videoEditorCaptionsLabel))
            .style
            ?.color,
        equals(VineTheme.whiteText),
      );
    });

    testWidgets('clicking a label toggles it and reports the interaction', (
      tester,
    ) async {
      var interactions = 0;
      await tester.pumpWidget(buildBar(onInteraction: () => interactions++));
      expect(reactionsCubit.state, isFalse);

      await tester.tap(find.text(l10n.desktopToggleReactions));
      await tester.pump();

      expect(reactionsCubit.state, isTrue);
      expect(interactions, equals(1));
      expect(
        iconColor(tester, DivineIconName.chatCircleFill),
        equals(VineTheme.vineGreen),
      );
      expect(
        find.bySemanticsLabel(l10n.videoSettingsReactionsDisable),
        findsOneWidget,
      );
    });
  });
}
