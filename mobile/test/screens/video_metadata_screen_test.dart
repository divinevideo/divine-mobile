// ABOUTME: Tests for VideoMetadataScreen basic rendering and structure
// ABOUTME: Verifies screen renders with expected UI elements

import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' as models;
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/audio_share_attribution.dart';
import 'package:openvine/models/clip_manager_state.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/video_editor_provider_state.dart';
import 'package:openvine/models/video_editor/video_render_failure_reason.dart';
import 'package:openvine/models/video_publish/video_publish_provider_state.dart';
import 'package:openvine/models/video_publish/video_publish_state.dart';
import 'package:openvine/models/video_recorder/video_recorder_mode.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/relay_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/providers/video_publish_provider.dart';
import 'package:openvine/screens/video_metadata/video_metadata_screen.dart';
import 'package:openvine/services/native_proofmode_service.dart';
import 'package:openvine/widgets/video_metadata/modes/capture/video_metadata_capture_stack.dart';
import 'package:openvine/widgets/video_metadata/modes/classic/video_metadata_classic_stack.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/animated_sticker_fixture.dart';

DivineVideoClip _createTestClip({String id = 'test-clip'}) {
  return DivineVideoClip(
    id: id,
    video: EditorVideo.file('test.mp4'),
    duration: const Duration(seconds: 10),
    recordedAt: DateTime.now(),
    targetAspectRatio: models.AspectRatio.square,
    originalAspectRatio: 9 / 16,
  );
}

void main() {
  group(VideoMetadataScreen, () {
    late DivineVideoClip testClip;
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      testClip = _createTestClip();
    });

    // VideoMetadataScreen is pushed as a top-level route, OUTSIDE the recorder's
    // BlocProvider, so it must NOT depend on VideoRecorderBloc — it reads the
    // persisted recorder mode from SharedPreferences instead. These tests pump
    // it without any BlocProvider on purpose: a regression to reading the bloc
    // would throw a ProviderNotFoundException and fail here (the crash hm21
    // hit in classic mode).
    Widget buildScreen({VideoRecorderMode? draftMode}) {
      return ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          clipManagerProvider.overrideWith(
            () => _MockClipManagerNotifier([testClip]),
          ),
          videoEditorProvider.overrideWith(
            () => _MockVideoEditorNotifier(
              VideoEditorProviderState(finalRenderedClip: testClip),
            ),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: VideoMetadataScreen(draftMode: draftMode),
        ),
      );
    }

    group('initState', () {
      testWidgets('clears stale publish error state on screen init', (
        tester,
      ) async {
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            clipManagerProvider.overrideWith(
              () => _MockClipManagerNotifier([testClip]),
            ),
            videoPublishProvider.overrideWith(
              () => _MockVideoPublishNotifier(
                const VideoPublishProviderState(
                  publishState: VideoPublishState.error,
                  errorMessage: 'Previous error',
                ),
              ),
            ),
            videoEditorProvider.overrideWith(
              () => _MockVideoEditorNotifier(
                VideoEditorProviderState(finalRenderedClip: testClip),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: VideoMetadataScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final state = container.read(videoPublishProvider);
        expect(state.publishState, VideoPublishState.idle);
        expect(state.errorMessage, isNull);
      });
    });

    group('renders', () {
      testWidgets('renders $VideoMetadataScreen with basic structure', (
        tester,
      ) async {
        await tester.pumpWidget(buildScreen());
        await tester.pumpAndSettle();

        expect(find.text('Post details'), findsOneWidget);
        expect(find.text('Post'), findsOneWidget);
      });

      testWidgets('renders audio reuse opt-in and updates editor state', (
        tester,
      ) async {
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            clipManagerProvider.overrideWith(
              () => _MockClipManagerNotifier([testClip]),
            ),
            videoEditorProvider.overrideWith(
              () => _MockVideoEditorNotifier(
                VideoEditorProviderState(finalRenderedClip: testClip),
              ),
            ),
          ],
        );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: VideoMetadataScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text('Allow others to remix this sound'), findsOneWidget);
        expect(find.text(l10n.videoMetadataAudioReuseSubtitle), findsOneWidget);
        expect(container.read(videoEditorProvider).allowAudioReuse, isFalse);

        await tester.ensureVisible(
          find.text('Allow others to remix this sound'),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Allow others to remix this sound'));
        await tester.pumpAndSettle();

        expect(container.read(videoEditorProvider).allowAudioReuse, isTrue);
        expect(find.text('Public sound credit'), findsOneWidget);
        expect(find.text('Shared as'), findsOneWidget);
        expect(
          container
              .read(videoEditorProvider)
              .audioShareAttribution
              ?.confirmedOwnWork,
          isTrue,
        );

        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
      });

      testWidgets('requires public creator and source for imported audio', (
        tester,
      ) async {
        final imported = models.AudioEvent.fromLocalImport(
          id: 'local_import_test',
          filePath: '/tmp/test.m4a',
          title: 'Kitchen rhythm',
          createdAt: 1700000000,
          mimeType: 'audio/mp4',
        );
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            clipManagerProvider.overrideWith(
              () => _MockClipManagerNotifier([testClip]),
            ),
            videoEditorProvider.overrideWith(
              () => _MockVideoEditorNotifier(
                VideoEditorProviderState(
                  finalRenderedClip: testClip,
                  selectedSound: imported,
                ),
              ),
            ),
          ],
        );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: VideoMetadataScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.text('Allow others to remix this sound'),
        );
        // The scroll view lays its slivers out on the next frame.
        await tester.pump();
        await tester.tap(find.text('Allow others to remix this sound'));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('audio_credit_creator')), findsOneWidget);
        expect(find.byKey(const Key('audio_credit_source')), findsOneWidget);
        expect(
          container.read(videoEditorProvider).audioShareAttribution?.isValid,
          isFalse,
        );
        expect(container.read(videoEditorProvider).isValidToPost, isFalse);
        expect(
          find.byKey(const Key('audio_credit_validation')),
          findsOneWidget,
        );

        await tester.enterText(
          find.byKey(const Key('audio_credit_creator')),
          'Bucket drummer',
        );
        await tester.enterText(
          find.byKey(const Key('audio_credit_source')),
          'https://example.com/source',
        );
        // Settle: the validation line fades out over the section's switcher
        // rather than disappearing on the next frame.
        await tester.pumpAndSettle();

        final credit = container
            .read(videoEditorProvider)
            .audioShareAttribution;
        expect(credit?.creatorName, 'Bucket drummer');
        expect(credit?.sourceUrl, 'https://example.com/source');
        expect(credit?.isValid, isTrue);
        expect(container.read(videoEditorProvider).isValidToPost, isTrue);
        expect(
          find.byKey(const Key('audio_credit_validation')),
          findsNothing,
        );

        await tester.pump(const Duration(seconds: 1));
        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
      });

      testWidgets('reseeds attribution after selected sound changes', (
        tester,
      ) async {
        final original = models.AudioEvent.fromLocalImport(
          id: 'local_import_original',
          filePath: '/tmp/original.m4a',
          title: 'Original kitchen rhythm',
          createdAt: 1700000000,
          mimeType: 'audio/mp4',
        );
        final replacement = models.AudioEvent.fromLocalImport(
          id: 'local_import_replacement',
          filePath: '/tmp/replacement.m4a',
          title: 'Replacement kitchen rhythm',
          createdAt: 1700000001,
          mimeType: 'audio/mp4',
        );
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            clipManagerProvider.overrideWith(
              () => _MockClipManagerNotifier([testClip]),
            ),
            videoEditorProvider.overrideWith(
              () => _MockVideoEditorNotifier(
                VideoEditorProviderState(
                  finalRenderedClip: testClip,
                  selectedSound: original,
                  allowAudioReuse: true,
                  audioShareAttribution: const AudioShareAttribution(
                    title: 'Original kitchen rhythm',
                    creatorName: 'Bucket drummer',
                    publicTags: [],
                    confirmedOwnWork: true,
                  ),
                ),
              ),
            ),
          ],
        );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: VideoMetadataScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        container.read(videoEditorProvider.notifier).selectSound(replacement);
        await tester.pump();
        final credit = container
            .read(videoEditorProvider)
            .audioShareAttribution;
        expect(credit?.title, 'Replacement kitchen rhythm');
        expect(credit?.creatorName, isEmpty);
        expect(credit?.isValid, isFalse);
        expect(
          find.byKey(const Key('audio_credit_validation')),
          findsOneWidget,
        );

        await tester.pump(const Duration(seconds: 1));
        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
      });

      testWidgets('shows provider credit read-only and honors license limits', (
        tester,
      ) async {
        final providerSound = models.AudioEvent(
          id: 'external_provider_freesound_42',
          pubkey: models.AudioEvent.externalProviderMarker,
          createdAt: 1700000000,
          title: 'Rain on glass',
          externalSource: models.AudioExternalSource(
            provider: 'freesound',
            providerSoundId: '42',
            providerName: 'Freesound',
            creatorName: 'Field Recorder',
            sourceUrl: 'https://freesound.org/s/42',
            previewUrl: 'https://cdn.example.com/42.mp3',
            license: models.AudioLicenseMetadata(
              type: 'cc-by-nd',
              name: 'CC BY-ND 4.0',
              url: 'https://creativecommons.org/licenses/by-nd/4.0/',
              allowsCommercialUse: true,
              allowsDerivatives: false,
              requiresAttribution: true,
            ),
          ),
        );
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            clipManagerProvider.overrideWith(
              () => _MockClipManagerNotifier([testClip]),
            ),
            videoEditorProvider.overrideWith(
              () => _MockVideoEditorNotifier(
                VideoEditorProviderState(
                  finalRenderedClip: testClip,
                  selectedSound: providerSound,
                  allowAudioReuse: true,
                ),
              ),
            ),
          ],
        );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: VideoMetadataScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Public sound credit'), findsOneWidget);
        expect(find.text('By Field Recorder'), findsOneWidget);
        expect(find.text('CC BY-ND 4.0'), findsOneWidget);
        expect(find.text('Credit only'), findsOneWidget);
        expect(find.byKey(const Key('audio_credit_creator')), findsNothing);
        expect(find.byKey(const Key('audio_credit_source')), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
      });
    });

    group('C2PA signing prompt (#6058)', () {
      // The note under the prompt is chosen from *device* connectivity, not
      // from ConnectionStatusService, which since #8331 reports relay
      // reachability. Blaming a working connection is the one wrong answer
      // here, so both branches are pinned.
      Future<void> pumpWithConnectivity(
        WidgetTester tester,
        List<ConnectivityResult> results,
      ) async {
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            c2paSigningTokenMissingProvider.overrideWithValue(false),
            connectivityCheckProvider.overrideWithValue(() async => results),
            clipManagerProvider.overrideWith(
              () => _MockClipManagerNotifier([testClip]),
            ),
            videoEditorProvider.overrideWith(
              () => _MockVideoEditorNotifier(
                VideoEditorProviderState(finalRenderedClip: testClip),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: VideoMetadataScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final notifier = container.read(videoEditorProvider.notifier);
        notifier.state = notifier.state.copyWith(c2paSigningFailed: true);
        await tester.pumpAndSettle();
      }

      group('animated stickers that did not download', () {
        final l10n = lookupAppLocalizations(const Locale('en'));

        Future<_MockVideoEditorNotifier> pumpFailed(
          WidgetTester tester, {
          bool failedBeforeOpening = false,
        }) async {
          final failed = VideoEditorProviderState(
            renderFailed: true,
            renderFailureReason: VideoRenderFailureReason.stickerUnavailable,
            unavailableStickers: const [animatedTestSticker],
          );
          final notifier = _MockVideoEditorNotifier(
            failedBeforeOpening ? failed : VideoEditorProviderState(),
          );
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                sharedPreferencesProvider.overrideWithValue(prefs),
                clipManagerProvider.overrideWith(
                  () => _MockClipManagerNotifier([testClip]),
                ),
                videoEditorProvider.overrideWith(() => notifier),
              ],
              child: const MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: VideoMetadataScreen(),
              ),
            ),
          );
          await tester.pump();
          if (!failedBeforeOpening) notifier.state = failed;
          await tester.pumpAndSettle();
          return notifier;
        }

        testWidgets('are named, and downloaded again on Retry', (tester) async {
          final notifier = await pumpFailed(tester);
          expect(
            find.text(l10n.videoMetadataAnimatedStickersMissingBody('Heart')),
            findsOneWidget,
          );

          await tester.tap(find.text(l10n.commonRetry));
          await tester.pumpAndSettle();

          expect(notifier.renders, [isEmpty]);
        });

        testWidgets('render as their still version when asked to', (
          tester,
        ) async {
          final notifier = await pumpFailed(tester);

          await tester.tap(
            find.text(l10n.videoMetadataAnimatedStickersMissingUseStill),
          );
          await tester.pumpAndSettle();

          expect(notifier.renders, [
            {animatedTestSticker.assetPath},
          ]);
        });

        testWidgets('are asked about too when the render failed before the '
            'screen opened', (tester) async {
          await pumpFailed(tester, failedBeforeOpening: true);

          expect(
            find.text(l10n.videoMetadataAnimatedStickersMissingBody('Heart')),
            findsOneWidget,
          );
        });
      });

      group('a look that did not download', () {
        final l10n = lookupAppLocalizations(const Locale('en'));
        final tableHash = 'a' * 64;

        Future<_MockVideoEditorNotifier> pumpFailed(WidgetTester tester) async {
          final notifier = _MockVideoEditorNotifier(VideoEditorProviderState());
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                sharedPreferencesProvider.overrideWithValue(prefs),
                clipManagerProvider.overrideWith(
                  () => _MockClipManagerNotifier([testClip]),
                ),
                videoEditorProvider.overrideWith(() => notifier),
              ],
              child: const MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: VideoMetadataScreen(),
              ),
            ),
          );
          await tester.pump();
          notifier.state = VideoEditorProviderState(
            renderFailed: true,
            renderFailureReason: VideoRenderFailureReason.lookUnavailable,
            unavailableLooks: {tableHash},
          );
          await tester.pumpAndSettle();
          return notifier;
        }

        testWidgets('is asked about, and downloaded again on Retry', (
          tester,
        ) async {
          final notifier = await pumpFailed(tester);
          expect(find.text(l10n.videoMetadataLooksMissingBody), findsOneWidget);

          await tester.tap(find.text(l10n.commonRetry));
          await tester.pumpAndSettle();

          expect(notifier.rendersWithoutLooks, [isEmpty]);
        });

        testWidgets('is left out when asked to', (tester) async {
          final notifier = await pumpFailed(tester);

          await tester.tap(find.text(l10n.videoMetadataLooksMissingLeaveOut));
          await tester.pumpAndSettle();

          expect(notifier.rendersWithoutLooks, [
            {tableHash},
          ]);
        });
      });

      testWidgets('blames the service when the device has a network', (
        tester,
      ) async {
        await pumpWithConnectivity(tester, [ConnectivityResult.wifi]);

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.videoMetadataC2paMissingTitle), findsOneWidget);
        expect(
          find.text(l10n.videoMetadataC2paMissingNoteServiceUnavailable),
          findsOneWidget,
        );
        expect(
          find.text(l10n.videoMetadataC2paMissingNote),
          findsNothing,
          reason: 'wifi is up, so the connection is not the likely cause',
        );
      });

      testWidgets('blames the connection only when the device is offline', (
        tester,
      ) async {
        await pumpWithConnectivity(tester, [ConnectivityResult.none]);

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.videoMetadataC2paMissingTitle), findsOneWidget);
        expect(find.text(l10n.videoMetadataC2paMissingNote), findsOneWidget);
        expect(
          find.text(l10n.videoMetadataC2paMissingNoteServiceUnavailable),
          findsNothing,
        );
      });

      testWidgets('prompts to regenerate or skip when signing fails, and '
          '"Skip" clears the flag', (tester) async {
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            c2paSigningTokenMissingProvider.overrideWithValue(false),
            connectivityCheckProvider.overrideWithValue(
              () async => [ConnectivityResult.wifi],
            ),
            clipManagerProvider.overrideWith(
              () => _MockClipManagerNotifier([testClip]),
            ),
            videoEditorProvider.overrideWith(
              () => _MockVideoEditorNotifier(
                VideoEditorProviderState(finalRenderedClip: testClip),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: VideoMetadataScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        // Nothing while signing hasn't failed.
        expect(find.text(l10n.videoMetadataC2paMissingTitle), findsNothing);

        // The render finishes without a C2PA content credential.
        final notifier = container.read(videoEditorProvider.notifier);
        notifier.state = notifier.state.copyWith(c2paSigningFailed: true);
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoMetadataC2paMissingTitle), findsOneWidget);
        expect(
          find.text(l10n.videoMetadataC2paMissingRegenerate),
          findsOneWidget,
        );

        await tester.tap(find.text(l10n.videoMetadataC2paMissingSkip));
        await tester.pumpAndSettle();

        expect(
          container.read(videoEditorProvider).c2paSigningFailed,
          isFalse,
          reason: 'skipping clears the pending prompt',
        );
        expect(find.text(l10n.videoMetadataC2paMissingTitle), findsNothing);
      });

      testWidgets(
        '"Regenerate" re-signs (isProcessing) rather than posting without '
        'provenance',
        (tester) async {
          // A re-sign that never resolves keeps isProcessing observably true,
          // which distinguishes retryC2paSigning (sets it) from a mis-wire to
          // acknowledgeC2paSigningFailure (which would not).
          NativeProofModeService.proofFileOverride = (
            file, {
            required enableAdvancedCawgEmbedding,
            creatorBindingAssertion,
            cawgIdentityAssertion,
            verifiedIdentityBundle,
            clips,
            editorStateHistory,
            derivedFrom,
          }) => Completer<models.NativeProofData?>().future;
          addTearDown(() => NativeProofModeService.proofFileOverride = null);

          final container = ProviderContainer(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              c2paSigningTokenMissingProvider.overrideWithValue(false),
              connectivityCheckProvider.overrideWithValue(
                () async => [ConnectivityResult.wifi],
              ),
              clipManagerProvider.overrideWith(
                () => _MockClipManagerNotifier([testClip]),
              ),
              videoEditorProvider.overrideWith(
                () => _MockVideoEditorNotifier(
                  VideoEditorProviderState(finalRenderedClip: testClip),
                ),
              ),
            ],
          );
          addTearDown(container.dispose);

          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: const MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: VideoMetadataScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final l10n = lookupAppLocalizations(const Locale('en'));
          final notifier = container.read(videoEditorProvider.notifier);
          notifier.state = notifier.state.copyWith(c2paSigningFailed: true);
          await tester.pumpAndSettle();

          await tester.tap(find.text(l10n.videoMetadataC2paMissingRegenerate));
          // The re-sign turns on the processing spinner, which animates
          // forever — pumpAndSettle would time out. Pump fixed frames to run
          // the sheet-dismiss animation and the retry microtask instead.
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          await tester.pump();

          final state = container.read(videoEditorProvider);
          expect(
            find.text(l10n.videoMetadataC2paMissingTitle),
            findsNothing,
            reason: 'the prompt is dismissed once a choice is made',
          );
          expect(
            state.c2paSigningFailed,
            isFalse,
            reason: 'the retry clears the prompt while it re-signs',
          );
          expect(
            state.isProcessing,
            isTrue,
            reason:
                'Regenerate re-signs the existing render, so it enters the '
                'processing state — it does not silently post without '
                'provenance',
          );
        },
      );

      testWidgets(
        'a system-back (null pop) re-signs rather than posting without '
        'provenance (#6058)',
        (tester) async {
          // A re-sign that never resolves keeps isProcessing observably true,
          // distinguishing retryC2paSigning from a silent postAnyway.
          NativeProofModeService.proofFileOverride = (
            file, {
            required enableAdvancedCawgEmbedding,
            creatorBindingAssertion,
            cawgIdentityAssertion,
            verifiedIdentityBundle,
            clips,
            editorStateHistory,
            derivedFrom,
          }) => Completer<models.NativeProofData?>().future;
          addTearDown(() => NativeProofModeService.proofFileOverride = null);

          final container = ProviderContainer(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              c2paSigningTokenMissingProvider.overrideWithValue(false),
              connectivityCheckProvider.overrideWithValue(
                () async => [ConnectivityResult.wifi],
              ),
              clipManagerProvider.overrideWith(
                () => _MockClipManagerNotifier([testClip]),
              ),
              videoEditorProvider.overrideWith(
                () => _MockVideoEditorNotifier(
                  VideoEditorProviderState(finalRenderedClip: testClip),
                ),
              ),
            ],
          );
          addTearDown(container.dispose);

          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: const MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: VideoMetadataScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final l10n = lookupAppLocalizations(const Locale('en'));
          final notifier = container.read(videoEditorProvider.notifier);
          notifier.state = notifier.state.copyWith(c2paSigningFailed: true);
          await tester.pumpAndSettle();
          expect(find.text(l10n.videoMetadataC2paMissingTitle), findsOneWidget);

          // Dismiss the non-dismissible sheet with a system back (no button
          // choice) — the pop resolves the prompt future with null.
          await tester.binding.handlePopRoute();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          await tester.pump();

          final state = container.read(videoEditorProvider);
          expect(
            find.text(l10n.videoMetadataC2paMissingTitle),
            findsNothing,
            reason: 'the prompt is dismissed by the system back',
          );
          expect(
            state.c2paSigningFailed,
            isFalse,
            reason: 'the null pop re-signs, which clears the prompt flag',
          );
          expect(
            state.isProcessing,
            isTrue,
            reason:
                'a system back re-signs the existing render (retryC2paSigning) '
                'instead of silently posting without provenance',
          );
        },
      );

      testWidgets(
        'prompts on mount when signing already failed before the screen '
        'mounted (#6058)',
        (tester) async {
          final container = ProviderContainer(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              c2paSigningTokenMissingProvider.overrideWithValue(false),
              connectivityCheckProvider.overrideWithValue(
                () async => [ConnectivityResult.wifi],
              ),
              clipManagerProvider.overrideWith(
                () => _MockClipManagerNotifier([testClip]),
              ),
              videoEditorProvider.overrideWith(
                () => _MockVideoEditorNotifier(
                  VideoEditorProviderState(
                    finalRenderedClip: testClip,
                    c2paSigningFailed: true,
                  ),
                ),
              ),
            ],
          );
          addTearDown(container.dispose);

          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: const MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: VideoMetadataScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(
            find.text(l10n.videoMetadataC2paMissingTitle),
            findsOneWidget,
            reason:
                'ref.listen misses a value already true at mount, so the '
                'post-frame check must surface the prompt',
          );
        },
      );

      group('in a build without a signing token', () {
        Future<ProviderContainer> pumpTokenlessSigningFailure(
          WidgetTester tester,
        ) async {
          // A re-sign that never resolves would keep isProcessing true, so a
          // notice mis-wired to retryC2paSigning cannot pass unnoticed.
          NativeProofModeService.proofFileOverride = (
            file, {
            required enableAdvancedCawgEmbedding,
            creatorBindingAssertion,
            cawgIdentityAssertion,
            verifiedIdentityBundle,
            clips,
            editorStateHistory,
            derivedFrom,
          }) => Completer<models.NativeProofData?>().future;
          addTearDown(() => NativeProofModeService.proofFileOverride = null);

          final container = ProviderContainer(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              c2paSigningTokenMissingProvider.overrideWithValue(true),
              connectivityCheckProvider.overrideWithValue(
                () async => [ConnectivityResult.wifi],
              ),
              clipManagerProvider.overrideWith(
                () => _MockClipManagerNotifier([testClip]),
              ),
              videoEditorProvider.overrideWith(
                () => _MockVideoEditorNotifier(
                  VideoEditorProviderState(finalRenderedClip: testClip),
                ),
              ),
            ],
          );
          addTearDown(container.dispose);

          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: const MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: VideoMetadataScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final notifier = container.read(videoEditorProvider.notifier);
          notifier.state = notifier.state.copyWith(c2paSigningFailed: true);
          await tester.pumpAndSettle();
          return container;
        }

        testWidgets('explains the missing credential instead of offering a '
            'regenerate that cannot succeed', (tester) async {
          final container = await pumpTokenlessSigningFailure(tester);

          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(
            find.text(l10n.videoMetadataC2paUnavailableTitle),
            findsOneWidget,
          );
          expect(
            find.text(l10n.videoMetadataC2paMissingRegenerate),
            findsNothing,
          );

          await tester.tap(find.text(l10n.videoMetadataGotItButton));
          await tester.pumpAndSettle();

          final state = container.read(videoEditorProvider);
          expect(
            find.text(l10n.videoMetadataC2paUnavailableTitle),
            findsNothing,
          );
          expect(
            state.c2paSigningFailed,
            isFalse,
            reason: 'acknowledging the notice lets the user post without it',
          );
          expect(
            state.isProcessing,
            isFalse,
            reason: 'every re-sign would fail the same way, so none is started',
          );
        });

        testWidgets(
          'points to the store build for the platform',
          (tester) async {
            await pumpTokenlessSigningFailure(tester);

            final l10n = lookupAppLocalizations(const Locale('en'));
            final isIos = defaultTargetPlatform == TargetPlatform.iOS;
            expect(
              find.text(l10n.videoMetadataC2paUnavailableNoteIos),
              isIos ? findsOneWidget : findsNothing,
            );
            expect(
              find.text(l10n.videoMetadataC2paUnavailableNoteAndroid),
              isIos ? findsNothing : findsOneWidget,
              reason: 'App Review rejects iOS copy that names Google Play',
            );
          },
          variant: const TargetPlatformVariant({
            TargetPlatform.android,
            TargetPlatform.iOS,
          }),
        );
      });
    });

    group('recorder mode switch', () {
      testWidgets('persisted upload mode falls back to capture metadata', (
        tester,
      ) async {
        await prefs.setString(
          VideoRecorderMode.persistenceKey,
          VideoRecorderMode.upload.name,
        );

        await tester.pumpWidget(buildScreen());
        await tester.pumpAndSettle();

        expect(find.byType(VideoMetadataCaptureStack), findsOneWidget);
        expect(find.text('Post details'), findsOneWidget);
      });

      testWidgets('draft stop-motion mode overrides a persisted classic mode', (
        tester,
      ) async {
        await prefs.setString(
          VideoRecorderMode.persistenceKey,
          VideoRecorderMode.classic.name,
        );

        await tester.pumpWidget(
          buildScreen(draftMode: VideoRecorderMode.stopMotion),
        );
        await tester.pumpAndSettle();

        expect(find.byType(VideoMetadataCaptureStack), findsOneWidget);
        expect(find.byType(VideoMetadataClassicStack), findsNothing);
      });

      testWidgets('renders $VideoMetadataCaptureStack when mode is capture', (
        tester,
      ) async {
        await prefs.setString(
          VideoRecorderMode.persistenceKey,
          VideoRecorderMode.capture.name,
        );

        await tester.pumpWidget(buildScreen());
        await tester.pumpAndSettle();

        expect(find.byType(VideoMetadataCaptureStack), findsOneWidget);
        expect(find.byType(VideoMetadataClassicStack), findsNothing);
      });

      testWidgets('renders $VideoMetadataClassicStack when mode is classic', (
        tester,
      ) async {
        await prefs.setString(
          VideoRecorderMode.persistenceKey,
          VideoRecorderMode.classic.name,
        );

        await tester.pumpWidget(buildScreen());
        await tester.pumpAndSettle();

        expect(find.byType(VideoMetadataClassicStack), findsOneWidget);
        expect(find.byType(VideoMetadataCaptureStack), findsNothing);
      });
    });
  });
}

/// Mock clip manager notifier for testing.
class _MockClipManagerNotifier extends ClipManagerNotifier {
  _MockClipManagerNotifier(this._clips);

  final List<DivineVideoClip> _clips;

  @override
  ClipManagerState build() => ClipManagerState(clips: _clips);
}

/// Mock publish notifier that starts with a given state.
class _MockVideoPublishNotifier extends VideoPublishNotifier {
  _MockVideoPublishNotifier(this._initialState);

  final VideoPublishProviderState _initialState;

  @override
  VideoPublishProviderState build() => _initialState;
}

/// Mock video editor notifier that returns a fixed state.
class _MockVideoEditorNotifier extends VideoEditorNotifier {
  _MockVideoEditorNotifier(this._initialState);

  final VideoEditorProviderState _initialState;

  /// What a render was started with: the stickers to keep still.
  final List<Set<String>> renders = [];

  /// What a render was started with: the looks to leave out.
  final List<Set<String>> rendersWithoutLooks = [];

  @override
  Future<void> startRenderVideo() async {
    renders.add(state.stillStickers);
    rendersWithoutLooks.add(state.leftOutLooks);
  }

  @override
  VideoEditorProviderState build() => _initialState;
}
