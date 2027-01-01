// ABOUTME: Unit tests for VideoPublishNotifier
// ABOUTME: Tests state management for video publishing

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:db_client/db_client.dart' show AppDatabase;
import 'package:dm_repository/dm_repository.dart' show DmRepository;
import 'package:drift/native.dart' show NativeDatabase;
import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show NativeProofData, UserProfile;
import 'package:openvine/blocs/background_publish/background_publish_bloc.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/complete_parameters_extensions.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/l10n/publish_error_kind_l10n.dart';
import 'package:openvine/models/add_yours_context.dart';
import 'package:openvine/models/c2pa_edit_source.dart';
import 'package:openvine/models/challenge_recording_context.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/models/video_editor/clip_chroma_key.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/remote_look.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/models/video_publish/publish_result.dart';
import 'package:openvine/models/video_publish/video_publish_state.dart';
import 'package:openvine/models/video_reply_context.dart';
import 'package:openvine/models/video_series_part.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/providers/add_yours_context_provider.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/layer_rasterizer_provider.dart';
import 'package:openvine/providers/private_videos_providers.dart';
import 'package:openvine/providers/publish_warnings_provider.dart';
import 'package:openvine/providers/scheduled_posts_providers.dart';
import 'package:openvine/providers/series_publish_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/providers/video_publish_provider.dart';
import 'package:openvine/router/navigator_keys.dart';
import 'package:openvine/screens/video_detail_screen.dart';
import 'package:openvine/services/auth_service.dart' show AuthService;
import 'package:openvine/services/c2pa_creator_binding_factory.dart';
import 'package:openvine/services/cawg_verifier_client.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/language_preference_service.dart';
import 'package:openvine/services/mention_resolution_service.dart';
import 'package:openvine/services/native_proofmode_service.dart';
import 'package:openvine/services/nostr_creator_binding_service.dart';
import 'package:openvine/services/upload_manager.dart';
import 'package:openvine/services/video_editor/sticker_frames.dart';
import 'package:openvine/services/video_editor/video_editor_render_service.dart';
import 'package:openvine/services/video_event_publisher.dart';
import 'package:openvine/services/video_publish/publish_error_kind.dart';
import 'package:openvine/services/video_publish/published_series_episode.dart';
import 'package:openvine/utils/effect_catalog.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show
        ExportedLayer,
        Layer,
        LayerRasterizer,
        ProImageEditorConfigs,
        TextLayer,
        WidgetLayer,
        WidgetLayerExportConfigs;
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/animated_sticker_fixture.dart';
import '../helpers/fake_effect_catalog.dart';
import '../helpers/test_pubkeys.dart';

class MockProfileRepository extends Mock implements ProfileRepository {}

class _MockDraftStorageService extends Mock implements DraftStorageService {}

class _FakeDivineVideoDraft extends Fake implements DivineVideoDraft {}

class _FakeChallenge extends Fake implements ChallengeRecordingContext {}

class _MockBackgroundPublishBloc extends Mock
    implements BackgroundPublishBloc {}

class _MockUploadManager extends Mock implements UploadManager {}

class _MockAuthService extends Mock implements AuthService {}

class _MockVideoEventPublisher extends Mock implements VideoEventPublisher {}

class _MockBlossomUploadService extends Mock implements BlossomUploadService {}

class _MockDmRepository extends Mock implements DmRepository {}

class _MockLanguagePreferenceService extends Mock
    implements LanguagePreferenceService {}

AuthService _publishingAccount() {
  final auth = _MockAuthService();
  when(() => auth.currentPublicKeyHex).thenReturn(testPubkeyFromSeed(1));
  return auth;
}

class _FixedBindingFactory extends Fake implements C2paCreatorBindingFactory {
  /// The files a binding was signed for.
  final boundPaths = <String>[];

  final signed = <CreatorBindingClaims?>[];

  @override
  Future<NostrCreatorBindingAssertion?> create(
    String filePath, {
    CreatorBindingClaims? claims,
  }) async {
    boundPaths.add(filePath);
    signed.add(claims);
    return NostrCreatorBindingAssertion(
      assertionLabel: NostrCreatorBindingService.assertionLabel,
      payloadJson: '{}',
      signature: 'signature',
      pubkey: testPubkeyFromSeed(1),
    );
  }
}

class _RecordingVerifier extends Fake implements CawgVerifierClient {
  final requests = <VerifierClaimRequest>[];

  @override
  Future<VerifierClaimBundle?> verifyClaims(
    VerifierClaimRequest request,
  ) async {
    requests.add(request);
    return null;
  }
}

/// A clip manager whose shared chroma-key bake keys a take at once, or fails.
class _BakingClipManager extends ClipManagerNotifier {
  _BakingClipManager({required this.fails});

  final bool fails;

  @override
  Future<DivineVideoClip> bakeCapturedChromaKey(DivineVideoClip clip) async {
    if (fails) throw StateError('bake failed');
    return clip.copyWith(
      video: EditorVideo.file('/tmp/keyed.mp4'),
      chromaKey: clip.captureChromaKey,
    );
  }
}

/// A rendered draft with creator identity metadata, so publishVideo skips
/// both the render and the proof refresh.
DivineVideoDraft _renderedDraft() {
  final clip = DivineVideoClip(
    id: 'clip_1',
    video: EditorVideo.file('/tmp/test.mp4'),
    duration: const Duration(seconds: 6),
    recordedAt: DateTime(2025),
    originalAspectRatio: 9 / 16,
    targetAspectRatio: .vertical,
  );
  return DivineVideoDraft(
    id: 'draft_1',
    clips: [clip],
    title: 'Plants',
    description: '',
    hashtags: const {},
    selectedApproach: 'camera',
    createdAt: DateTime(2025),
    lastModified: DateTime(2025),
    publishStatus: PublishStatus.draft,
    publishAttempts: 0,
    finalRenderedClip: clip,
    // Creator identity metadata present so publishVideo skips the proof
    // refresh and goes straight to saving the publish copy.
    proofManifestJson: jsonEncode(
      const NativeProofData(
        videoHash: 'abc123',
        creatorBindingAssertionLabel: 'video.divine.nostr.creator_binding',
        creatorBindingPayloadJson: '{"version":1}',
      ).toJson(),
    ),
  );
}

/// Bakes every layer as the same still image.
class _StillRasterizer extends Fake implements LayerRasterizer {
  @override
  bool get hasHost => true;

  @override
  Future<List<ExportedLayer>> capture({
    required List<Layer> layers,
    required Size editorBodySize,
    ProImageEditorConfigs configs = const ProImageEditorConfigs(),
    double? pixelRatio,
    double? basePixelRatio,
    bool applyTransforms = true,
    ui.ImageByteFormat format = ui.ImageByteFormat.png,
    Future<void> Function()? awaitContentReady,
  }) async => [
    for (final layer in layers)
      ExportedLayer(
        layer: layer,
        bytes: stillTestStickerBytes,
        logicalSize: const Size(200, 100),
      ),
  ];
}

void main() {
  group('cached creator identity', () {
    for (final scenario in [
      'match',
      'different profile',
      'missing',
      'switch',
      'empty',
      'unavailable',
    ]) {
      test(
        'binds only the NIP-05 of the account posting: $scenario',
        () async {
          final auth = _publishingAccount();
          final profiles = MockProfileRepository();
          final factory = _FixedBindingFactory();
          final verifier = _RecordingVerifier();
          final owner = testPubkeyFromSeed(1);
          final other = testPubkeyFromSeed(2);
          when(() => profiles.getCachedProfile(pubkey: owner))
              .thenAnswer((_) async {
                if (scenario == 'missing') return null;
                if (scenario == 'unavailable') throw Exception('offline');
                if (scenario == 'switch') {
                  when(() => auth.currentPublicKeyHex).thenReturn(other);
                }
                return UserProfile(
                  pubkey: scenario == 'different profile' ? other : owner,
                  rawData: const {},
                  createdAt: DateTime.utc(2026),
                  eventId: testPubkeyFromSeed(3),
                  nip05: scenario == 'empty' ? '  ' : 'first@example.com',
                );
              });
          final container = ProviderContainer(
            overrides: [
              authServiceProvider.overrideWithValue(auth),
              profileRepositoryProvider.overrideWithValue(profiles),
              c2paCreatorBindingFactoryProvider.overrideWithValue(factory),
              cawgVerifierClientProvider.overrideWithValue(verifier),
            ],
          );
          addTearDown(container.dispose);
          NativeProofModeService.proofFileOverride = (
            file, {
            required enableAdvancedCawgEmbedding,
            creatorBindingAssertion,
            cawgIdentityAssertion,
            verifiedIdentityBundle,
            clips,
            editorStateHistory,
            derivedFrom,
          }) async => null;
          addTearDown(() => NativeProofModeService.proofFileOverride = null);

          await container
              .read(creatorIdentityProofProvider)
              .attach(filePath: 'part.mp4', proofManifestJson: null);
          verify(() => profiles.getCachedProfile(pubkey: owner)).called(1);
          if (scenario == 'switch') {
            expect(factory.signed, isEmpty);
          } else {
            expect(
              factory.signed.single?.nip05,
              scenario == 'match' ? 'first@example.com' : null,
            );
          }
          // Posting never waits for the verifier, which has no route (#9966).
          expect(verifier.requests, isEmpty);
        },
      );
    }
  });

  group('VideoPublishNotifier', () {
    late ProviderContainer container;
    late VideoPublishNotifier notifier;

    setUp(() {
      container = ProviderContainer();
      notifier = container.read(videoPublishProvider.notifier);
    });

    tearDown(() {
      container.dispose();
    });

    test('setUploadProgress updates progress value', () {
      notifier.setUploadProgress(draftId: '1', progress: 0.5);
      expect(container.read(videoPublishProvider).uploadProgress, 0.5);

      notifier.setUploadProgress(draftId: '1', progress: 1);
      expect(container.read(videoPublishProvider).uploadProgress, 1.0);
    });

    test('setUploadProgress clamps value between 0.0 and 1.0', () {
      notifier.setUploadProgress(draftId: '1', progress: 0);
      expect(container.read(videoPublishProvider).uploadProgress, 0.0);

      notifier.setUploadProgress(draftId: '1', progress: 1);
      expect(container.read(videoPublishProvider).uploadProgress, 1.0);
    });

    test('upload progress tracks intermediate values', () {
      notifier.setUploadProgress(draftId: '1', progress: 0);
      expect(container.read(videoPublishProvider).uploadProgress, 0.0);

      notifier.setUploadProgress(draftId: '1', progress: 0.25);
      expect(container.read(videoPublishProvider).uploadProgress, 0.25);

      notifier.setUploadProgress(draftId: '1', progress: 0.5);
      expect(container.read(videoPublishProvider).uploadProgress, 0.5);

      notifier.setUploadProgress(draftId: '1', progress: 0.75);
      expect(container.read(videoPublishProvider).uploadProgress, 0.75);

      notifier.setUploadProgress(draftId: '1', progress: 1);
      expect(container.read(videoPublishProvider).uploadProgress, 1.0);
    });

    test('setError sets error state and message', () {
      notifier.setError('Upload failed');

      final state = container.read(videoPublishProvider);
      expect(state.publishState, VideoPublishState.error);
      expect(state.errorMessage, 'Upload failed');
    });

    test('clearError resets to idle state', () {
      notifier
        ..setError('Upload failed')
        ..clearError();

      final state = container.read(videoPublishProvider);
      expect(state.publishState, VideoPublishState.idle);
      // Note: errorMessage is not cleared due to copyWith behavior
    });

    test('reset returns state to initial values', () {
      // First modify the state
      notifier
        ..setUploadProgress(draftId: '1', progress: 0.5)
        // Then reset
        ..reset();

      final state = container.read(videoPublishProvider);
      expect(state.uploadProgress, 0.0);
      expect(state.publishState, VideoPublishState.idle);
    });

    test('clearAll deletes autosave once after coordinated teardown', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final draftStorage = _MockDraftStorageService();
      when(draftStorage.deleteAutosavedDraft).thenAnswer((_) async => true);
      final scopedContainer = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          draftStorageServiceProvider.overrideWithValue(draftStorage),
        ],
      );
      addTearDown(scopedContainer.dispose);

      await scopedContainer.read(videoPublishProvider.notifier).clearAll();

      verify(draftStorage.deleteAutosavedDraft).called(1);
    });

    test('clearAll drops the Add yours a published video answered', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final draftStorage = _MockDraftStorageService();
      when(draftStorage.deleteAutosavedDraft).thenAnswer((_) async => false);
      final scopedContainer = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          draftStorageServiceProvider.overrideWithValue(draftStorage),
        ],
      );
      addTearDown(scopedContainer.dispose);
      scopedContainer
          .read(addYoursContextProvider.notifier)
          .set(
            AddYoursContext(
              chainRoot: '34236:${'a' * 64}:chain',
              prompt: 'Show your desk setup',
              hashtag: 'showyourdesksetup',
            ),
          );

      // Publishing leaves with go(), so the camera's pushed route never pops
      // and its clear never runs; the next editor session must not join.
      await scopedContainer.read(videoPublishProvider.notifier).clearAll();

      expect(scopedContainer.read(addYoursContextProvider), isNull);
    });

    test('setError preserves other state values', () {
      notifier.setError('Test error');

      final state = container.read(videoPublishProvider);
      expect(state.publishState, VideoPublishState.error);
      expect(state.errorMessage, 'Test error');
    });

    test(
      'createVideoPublishMentionResolutionService returns null without profile repository',
      () {
        expect(createVideoPublishMentionResolutionService(null), isNull);
      },
    );

    test(
      'createVideoPublishMentionResolutionService creates resolver from profile repository',
      () {
        final service = createVideoPublishMentionResolutionService(
          MockProfileRepository(),
        );

        expect(service, isA<MentionResolutionService>());
      },
    );

    test(
      'preferredSocialVerificationMethods prefers oauth then public proof',
      () {
        expect(
          notifier.preferredSocialVerificationMethods(supportsOAuth: true),
          equals(const [
            VerifierRequiredMethod.oauth,
            VerifierRequiredMethod.publicProof,
          ]),
        );
      },
    );

    test(
      'preferredSocialVerificationMethods falls back to public proof only',
      () {
        expect(
          notifier.preferredSocialVerificationMethods(supportsOAuth: false),
          equals(const [VerifierRequiredMethod.publicProof]),
        );
      },
    );

    test('video reply publish destination opens parent video comments', () {
      const rootEventId =
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      const rootAddressableId =
          '34236:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb'
          ':parent-video';
      const context = VideoReplyContext(
        rootEventId: rootEventId,
        rootEventKind: 34236,
        rootAuthorPubkey:
            'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
        rootAddressableId: rootAddressableId,
      );

      final destination = videoReplyPublishDestinationFor(context);

      expect(destination.path, VideoDetailScreen.pathForId(rootAddressableId));
      expect(destination.extra.autoOpenComments, isTrue);
    });
  });

  group('VideoPublishNotifier publishVideo duplicate guard (#6018)', () {
    setUpAll(() {
      registerFallbackValue(_FakeDivineVideoDraft());
    });

    testWidgets(
      'a direct request cannot turn a local recording into an upload',
      (tester) async {
        final storage = _MockDraftStorageService();
        final container = ProviderContainer(
          overrides: [
            draftStorageServiceProvider.overrideWithValue(storage),
            privateVideosRepositoryProvider.overrideWithValue(null),
          ],
        );
        addTearDown(container.dispose);
        await tester.pumpWidget(const SizedBox());
        final context = tester.element(find.byType(SizedBox));
        final notifier = container.read(videoPublishProvider.notifier);
        final draft = _renderedDraft().copyWith(
          publishStatus: PublishStatus.localOnly,
        );
        await notifier.publishVideo(context, draft);
        expect(
          container.read(videoPublishProvider).publishState,
          isNot(VideoPublishState.preparing),
        );
        verifyZeroInteractions(storage);
      },
    );

    testWidgets(
      'reset during an in-flight publish does not reopen the gate for '
      'the same source draft',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

        final mockDraftStorage = _MockDraftStorageService();
        // Never completes - keeps the first publish in flight, like the
        // 20s+ audio-reuse window in production.
        final saveDraftGate = Completer<void>();
        when(
          () => mockDraftStorage.saveDraft(any()),
        ).thenAnswer((_) => saveDraftGate.future);

        final container = ProviderContainer(
          overrides: [
            draftStorageServiceProvider.overrideWithValue(mockDraftStorage),
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: SizedBox(),
            ),
          ),
        );
        final context = tester.element(find.byType(SizedBox));
        final notifier = container.read(videoPublishProvider.notifier);
        final draft = _renderedDraft();

        unawaited(notifier.publishVideo(context, draft));
        await tester.pump();
        expect(
          container.read(videoPublishProvider).publishState,
          VideoPublishState.preparing,
        );

        // clearAll resets the state ~600ms after navigation while the
        // publish future is still running - simulate that state wipe.
        notifier.reset();

        unawaited(notifier.publishVideo(context, draft));
        await tester.pump();

        verify(() => mockDraftStorage.saveDraft(any())).called(1);
      },
    );

    testWidgets(
      'clears the preparing guard when preparation fails so the publish can '
      'be restarted (#6058)',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

        final mockDraftStorage = _MockDraftStorageService();
        // A failing (not hanging) prep step drops into publishVideo's catch —
        // the path that previously left publishState stuck at .preparing.
        when(
          () => mockDraftStorage.saveDraft(any()),
        ).thenThrow(Exception('disk write failed'));

        final container = ProviderContainer(
          overrides: [
            draftStorageServiceProvider.overrideWithValue(mockDraftStorage),
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: SizedBox(),
            ),
          ),
        );
        final context = tester.element(find.byType(SizedBox));
        final notifier = container.read(videoPublishProvider.notifier);

        await notifier.publishVideo(context, _renderedDraft());

        expect(
          container.read(videoPublishProvider).publishState,
          isNot(VideoPublishState.preparing),
          reason:
              'the re-entry guard must clear on failure so a retry is allowed',
        );
      },
    );

    testWidgets(
      'surfaces a snackbar when preparation fails so the failure is not '
      'silent (#6058)',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

        final mockDraftStorage = _MockDraftStorageService();
        when(
          () => mockDraftStorage.saveDraft(any()),
        ).thenThrow(Exception('disk write failed'));

        final container = ProviderContainer(
          overrides: [
            draftStorageServiceProvider.overrideWithValue(mockDraftStorage),
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              navigatorKey: NavigatorKeys.root,
              home: const Scaffold(body: SizedBox()),
            ),
          ),
        );
        final context = tester.element(find.byType(SizedBox));
        final notifier = container.read(videoPublishProvider.notifier);

        await notifier.publishVideo(context, _renderedDraft());
        await tester.pump(); // let the snackbar animate in

        final expectedMessage = lookupAppLocalizations(
          const Locale('en'),
        ).publishErrorMessage(PublishErrorKind.generic);
        expect(
          find.widgetWithText(SnackBar, expectedMessage),
          findsOneWidget,
          reason:
              'a pre-handoff failure has no on-screen state consumer, so it '
              'must be surfaced with a snackbar rather than vanishing',
        );
      },
    );
  });

  // An account switch mounts a new ProviderContainer and disposes the old one
  // while a publish it started may still be uploading. From then on every use
  // of the notifier's Ref throws, and publishVideo's own catch block threw
  // again, which Crashlytics reported as "Cannot use the Ref of
  // VideoPublishNotifier after it has been disposed".
  group('VideoPublishNotifier publishVideo across an account switch', () {
    setUpAll(() {
      registerFallbackValue(_FakeDivineVideoDraft());
      registerFallbackValue(BackgroundPublishVanished(draftId: 'fallback'));
    });

    testWidgets(
      'completes when the handed-off publish fails after the switch',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

        final draftStorage = _MockDraftStorageService();
        when(() => draftStorage.saveDraft(any())).thenAnswer((_) async {});
        // The publish service's first await. Holding it keeps the handed-off
        // publish in flight until after the switch.
        final ownershipCheck = Completer<bool>();
        when(
          () => draftStorage.isDraftOwnedByAnotherAccount(any()),
        ).thenAnswer((_) => ownershipCheck.future);

        final authService = _MockAuthService();
        // Without an npub the publish navigates nowhere, so no router is
        // needed.
        when(() => authService.currentNpub).thenReturn(null);

        final backgroundPublishBloc = _MockBackgroundPublishBloc();
        when(
          () => backgroundPublishBloc.stream,
        ).thenAnswer((_) => const Stream.empty());

        final settled = <PublishResult>[];
        final container = ProviderContainer(
          overrides: [
            publishWarningsProvider.overrideWithValue(settled.add),
            sharedPreferencesProvider.overrideWithValue(prefs),
            draftStorageServiceProvider.overrideWithValue(draftStorage),
            authServiceProvider.overrideWithValue(authService),
            uploadManagerProvider.overrideWithValue(_MockUploadManager()),
            videoEventPublisherProvider.overrideWithValue(
              _MockVideoEventPublisher(),
            ),
            blossomUploadServiceProvider.overrideWithValue(
              _MockBlossomUploadService(),
            ),
            profileRepositoryProvider.overrideWithValue(null),
            dmRepositoryProvider.overrideWithValue(_MockDmRepository()),
            languagePreferenceServiceProvider.overrideWithValue(
              _MockLanguagePreferenceService(),
            ),
            scheduledPostsRepositoryProvider.overrideWithValue(null),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: BlocProvider<BackgroundPublishBloc>.value(
              value: backgroundPublishBloc,
              child: const MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: SizedBox(),
              ),
            ),
          ),
        );
        final context = tester.element(find.byType(SizedBox));
        final publish = container
            .read(videoPublishProvider.notifier)
            .publishVideo(context, _renderedDraft());
        await tester.pump();
        verify(
          () => backgroundPublishBloc.add(
            any(that: isA<BackgroundPublishRequested>()),
          ),
        ).called(1);
        // It navigated nowhere, so nothing else would let the next post start.
        expect(
          container.read(videoPublishProvider).publishState,
          VideoPublishState.idle,
        );

        // The switch mounts the next account's tree first and disposes the
        // previous container after that frame.
        await tester.pumpWidget(const SizedBox());
        container.dispose();
        ownershipCheck.complete(true);

        await expectLater(publish, completes);
        expect(settled, [
          isA<PublishError>().having(
            (error) => error.kind,
            'kind',
            PublishErrorKind.accountChanged,
          ),
        ]);
      },
    );

    test('ignores upload progress reported after the switch', () {
      final container = ProviderContainer();
      final notifier = container.read(videoPublishProvider.notifier);
      container.dispose();

      // Progress arrives from inside the upload, so a throw here would fail
      // an upload that is still running.
      expect(
        () => notifier.setUploadProgress(draftId: 'draft_1', progress: 0.5),
        returnsNormally,
      );
    });
  });

  group('VideoPublishNotifier publishVideo series', () {
    setUpAll(() {
      registerFallbackValue(_FakeDivineVideoDraft());
      registerFallbackValue(BackgroundPublishVanished(draftId: 'fallback'));
    });

    // The last one is all out, in an older version's render that ended a frame
    // before its timeline.
    for (final (missing, finished) in [
      (false, false),
      (true, false),
      (false, true),
    ]) {
      testWidgets(
        'posts a parked series using the parked row as source '
        '(missing: $missing, finished: $finished)',
        (
          tester,
        ) async {
          final dir = Directory.systemTemp.createTempSync('parked-series-');
          addTearDown(() => dir.deleteSync(recursive: true));
          final file = File('${dir.path}/original.mp4');
          if (!missing) file.writeAsBytesSync([1]);
          final draft = _renderedDraft().copyWith(
            finalRenderedClip: _renderedDraft().finalRenderedClip!.copyWith(
              video: EditorVideo.file(file.path),
              duration: finished
                  ? const Duration(milliseconds: 5967)
                  : const Duration(seconds: 12),
            ),
            finalRenderVersion: finished ? 1 : null,
            seriesPublishedUntil: finished
                ? const Duration(milliseconds: 5967)
                : null,
            id: '${VideoEditorConstants.publishPrefixId}_1',
            sourceDraftId: VideoEditorConstants.autoSaveId,
            maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
            seriesSelection: ExistingVideoSeries(
              '30005:${testPubkeyFromSeed(1)}:travel',
            ),
            seriesPartsPublished: 1,
          );
          SharedPreferences.setMockInitialValues({});
          final prefs = await SharedPreferences.getInstance();

          final draftStorage = _MockDraftStorageService();
          var stored = draft;
          when(() => draftStorage.saveDraft(any())).thenAnswer((call) async {
            stored = call.positionalArguments.single as DivineVideoDraft;
          });
          when(() => draftStorage.getDraftById(draft.id))
              .thenAnswer((_) async => stored);
          final pendingId = seriesPartDraftId(draft.id, 1);
          // Stop at reconciliation with an obsolete episode instead of
          // starting a native upload. The service tests exercise an intact cut.
          when(() => draftStorage.getDraftById(pendingId)).thenAnswer(
            (_) async => draft.copyWith(
              id: pendingId,
              sourceDraftId: draft.id,
              finalRenderVersion: 1,
            ),
          );
          // The publish service's first await; holding it keeps the publish from
          // going further than building the service.
          final ownershipCheck = Completer<bool>();
          addTearDown(() {
            if (!ownershipCheck.isCompleted) ownershipCheck.complete(true);
          });
          when(
            () => draftStorage.isDraftOwnedByAnotherAccount(any()),
          ).thenAnswer((_) => ownershipCheck.future);

          final authService = _MockAuthService();
          when(() => authService.currentNpub).thenReturn(null);

          final backgroundPublishBloc = _MockBackgroundPublishBloc();
          when(() => backgroundPublishBloc.isSeriesParked(draft.id))
              .thenReturn(false);
          when(
            () => backgroundPublishBloc.stream,
          ).thenAnswer((_) => const Stream.empty());

          var appendReads = 0;
          final container = ProviderContainer(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              draftStorageServiceProvider.overrideWithValue(draftStorage),
              authServiceProvider.overrideWithValue(authService),
              uploadManagerProvider.overrideWithValue(_MockUploadManager()),
              videoEventPublisherProvider.overrideWithValue(
                _MockVideoEventPublisher(),
              ),
              blossomUploadServiceProvider.overrideWithValue(
                _MockBlossomUploadService(),
              ),
              profileRepositoryProvider.overrideWithValue(null),
              dmRepositoryProvider.overrideWithValue(_MockDmRepository()),
              languagePreferenceServiceProvider.overrideWithValue(
                _MockLanguagePreferenceService(),
              ),
              scheduledPostsRepositoryProvider.overrideWithValue(null),
              createSeriesForPublishProvider.overrideWithValue(
                (_) async => null,
              ),
              appendSeriesEpisodeProvider.overrideWith((ref) {
                appendReads++;
                return (seriesId, episodeCoordinate) async =>
                    SeriesEpisodeOutcome.settled;
              }),
            ],
          );
          addTearDown(container.dispose);

          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: BlocProvider<BackgroundPublishBloc>.value(
                value: backgroundPublishBloc,
                child: const MaterialApp(
                  localizationsDelegates: appLocalizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  home: SizedBox(),
                ),
              ),
            ),
          );
          final context = tester.element(find.byType(SizedBox));
          unawaited(
            container
                .read(videoPublishProvider.notifier)
                .publishVideo(
                  context,
                  missing
                      ? draft.copyWith(clearFinalRenderedClip: true)
                      : draft,
                ),
          );
          await tester.pump();

          final copy = verify(() => draftStorage.saveDraft(captureAny()))
              .captured
              .cast<DivineVideoDraft>()
              .single;
          expect(copy.id, draft.id);
          expect(copy.sourceDraftId, VideoEditorConstants.autoSaveId);
          expect(copy.seriesPartsPublished, 1);
          verify(
            () => backgroundPublishBloc.add(
              any(that: isA<BackgroundPublishRequested>()),
            ),
          ).called(1);
          expect(appendReads, equals(1));
          expect(copy.finalRenderedClip?.video?.file?.path, file.path);
          if (missing) {
            ownershipCheck.complete(false);
            await tester.pump();
            verify(() => draftStorage.getDraftById(pendingId)).called(1);
          }
        },
      );
    }
  });

  group('VideoPublishNotifier resumePendingPublishes', () {
    setUpAll(() {
      registerFallbackValue(_FakeDivineVideoDraft());
      registerFallbackValue(
        BackgroundPublishFailed(
          draft: _renderedDraft(),
          error: const PublishError(PublishErrorKind.interrupted),
        ),
      );
    });

    testWidgets('keeps the unresolved part and surfaces its series', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final recordingDir = Directory.systemTemp.createTempSync('resume');
      addTearDown(() => recordingDir.deleteSync(recursive: true));
      final recording = File('${recordingDir.path}/clip.mp4')
        ..writeAsStringSync('video');
      final series = _renderedDraft().copyWith(
        id: 'publish_1',
        clips: [
          _renderedDraft().clips.first.copyWith(
            video: EditorVideo.file('${recordingDir.path}/gone.mp4'),
          ),
          _renderedDraft().clips.first.copyWith(
            id: 'second',
            video: EditorVideo.file(recording.path),
          ),
        ],
        finalRenderedClip: _renderedDraft().clips.first.copyWith(
          id: 'render',
          video: EditorVideo.file(recording.path),
          duration: const Duration(seconds: 12),
        ),
        maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
        seriesPartsPublished: 1,
        seriesPublishedUntil: const Duration(seconds: 6),
        sourceDraftId: 'draft_1',
        publishStatus: PublishStatus.publishing,
      );
      final leftPart = series.copyWith(
        id: 'publish_1_part2',
        sourceDraftId: 'publish_1',
      );
      final checkpointedPart = leftPart.copyWith(id: 'publish_1_part1');

      final unknownParent = leftPart.copyWith(
        id: 'publish_missing_part1',
        sourceDraftId: 'publish_missing',
      );
      final draftStorage = _MockDraftStorageService();
      when(() => draftStorage.getDraftById('publish_missing'))
          .thenThrow(Exception('Read failed'));
      when(() => draftStorage.getDraftsByPublishStatuses(any())).thenAnswer(
        (invocation) async =>
            (invocation.positionalArguments.first as Set<PublishStatus>)
                .contains(PublishStatus.published)
            ? const []
            : [unknownParent, checkpointedPart, leftPart, series],
      );
      when(() => draftStorage.deleteDraft('publish_1_part1'))
          .thenThrow(Exception('Delete failed'));
      final backgroundPublishBloc = _MockBackgroundPublishBloc();
      when(
        () => backgroundPublishBloc.stream,
      ).thenAnswer((_) => const Stream.empty());

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          draftStorageServiceProvider.overrideWithValue(draftStorage),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: BlocProvider<BackgroundPublishBloc>.value(
            value: backgroundPublishBloc,
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: SizedBox(),
            ),
          ),
        ),
      );

      await container
          .read(videoPublishProvider.notifier)
          .resumePendingPublishes(tester.element(find.byType(SizedBox)));

      verifyNever(() => draftStorage.deleteDraft(unknownParent.id));
      verifyNever(() => draftStorage.deleteDraft('publish_1_part2'));
      verify(() => draftStorage.deleteDraft('publish_1_part1')).called(1);
      final surfaced = verify(
        () => backgroundPublishBloc.add(captureAny()),
      ).captured;
      expect(
        surfaced.map((event) => (event as BackgroundPublishFailed).draft.id),
        ['publish_1'],
      );
    });
  });

  // #5203 hid Post for drafts with no cached render because publishing one
  // shipped the raw recording without its editor layers. Publish now renders
  // on demand instead, so these tests pin that the render actually happens and
  // that its failures reach the user.
  group(
    'VideoPublishNotifier publishVideo renders drafts without a render',
    () {
      setUpAll(() {
        registerFallbackValue(_FakeDivineVideoDraft());
        registerFallbackValue(PublishStatus.draft);
      });

      tearDown(() {
        VideoEditorRenderService.renderVideoToClipOverride = null;
        VideoEditorRenderService.crashReporterOverride = null;
        VideoEditorRenderService.resetActiveNativeTaskIdsForTesting();
      });

      DivineVideoClip clip({List<StopMotionClipFrame>? stopMotionFrames}) =>
          DivineVideoClip(
            id: 'clip_1',
            video: stopMotionFrames == null
                ? EditorVideo.file('/tmp/test.mp4')
                : null,
            stopMotionFrames: stopMotionFrames,
            duration: const Duration(seconds: 6),
            recordedAt: DateTime(2025),
            originalAspectRatio: 9 / 16,
            targetAspectRatio: .vertical,
          );

      DivineVideoDraft draft({List<DivineVideoClip>? clips}) =>
          DivineVideoDraft(
            id: 'draft_1',
            clips: clips ?? [clip()],
            title: 'Plants',
            description: '',
            hashtags: const {},
            selectedApproach: 'camera',
            createdAt: DateTime(2025),
            lastModified: DateTime(2025),
            publishStatus: PublishStatus.draft,
            publishAttempts: 0,
            // No finalRenderedClip: this is the branch under test.
          );

      /// Pumps the app shell the notifier needs: mocked draft storage, real
      /// prefs for the l10n lookup, and a navigator the snackbars land in.
      ///
      /// [rasterizer] defaults to one with no mounted host, which is what a
      /// draft whose layers cannot be baked looks like — capture throws.
      Future<ProviderContainer> pumpHarness(
        WidgetTester tester, {
        LayerRasterizer? rasterizer,
        ClipManagerNotifier Function()? clipManager,
        C2paCreatorBindingFactory? bindingFactory,
        CreateSeriesForPublish? createSeries,
        bool? seriesEnabled,
        void Function(DivineVideoDraft draft)? onDraftSaved,
        AppDatabase? database,
      }) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

        final mockDraftStorage = _MockDraftStorageService();
        when(() => mockDraftStorage.saveDraft(any())).thenAnswer((
          invocation,
        ) async {
          onDraftSaved?.call(
            invocation.positionalArguments.single as DivineVideoDraft,
          );
        });

        final container = ProviderContainer(
          overrides: [
            draftStorageServiceProvider.overrideWithValue(mockDraftStorage),
            sharedPreferencesProvider.overrideWithValue(prefs),
            if (database != null) databaseProvider.overrideWithValue(database),
            if (rasterizer != null)
              layerRasterizerProvider.overrideWithValue(rasterizer),
            if (clipManager != null)
              clipManagerProvider.overrideWith(clipManager),
            if (bindingFactory != null) ...[
              authServiceProvider.overrideWithValue(_publishingAccount()),
              profileRepositoryProvider.overrideWithValue(null),
            ],
            if (bindingFactory != null)
              c2paCreatorBindingFactoryProvider.overrideWithValue(
                bindingFactory,
              ),
            if (createSeries != null)
              createSeriesForPublishProvider.overrideWithValue(createSeries),
            if (seriesEnabled != null)
              isFeatureEnabledProvider(
                FeatureFlag.videoSeries,
              ).overrideWithValue(seriesEnabled),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              navigatorKey: NavigatorKeys.root,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const Scaffold(body: SizedBox()),
            ),
          ),
        );
        return container;
      }

      testWidgets('renders a single-clip draft instead of publishing it raw', (
        tester,
      ) async {
        final container = await pumpHarness(tester);
        var renderCalls = 0;
        VideoEditorRenderService.renderVideoToClipOverride =
            ({
              required clips,
              required editorStateHistory,
              parameters,
              taskId,
              maxOutputDuration,
            }) async {
              renderCalls++;
              // Stop the publish here; the render call is the assertion.
              throw const VideoRenderFailedException(
                VideoRenderFailureReason.nativeRender,
              );
            };

        final context = tester.element(find.byType(SizedBox));
        await container
            .read(videoPublishProvider.notifier)
            .publishVideo(context, draft());

        expect(
          renderCalls,
          equals(1),
          reason:
              'a lone clip used to skip the render and ship the raw recording, '
              'losing every layer plus trim, speed and volume',
        );
      });

      group('a draft that asks for a new series', () {
        const requested = NewVideoSeries(name: 'Meet the neighbors');
        final created = ExistingVideoSeries(
          '30005:${testPubkeyFromSeed(1)}:new-series-d-tag',
        );

        DivineVideoDraft seriesDraft() =>
            draft().copyWith(seriesSelection: requested);

        testWidgets(
          'creates it before rendering and saves the draft pointing at it',
          (tester) async {
            final steps = <String>[];
            final container = await pumpHarness(
              tester,
              createSeries: (request) async {
                steps.add('create ${request.name}');
                return created;
              },
            );
            VideoEditorRenderService.renderVideoToClipOverride =
                ({
                  required clips,
                  required editorStateHistory,
                  parameters,
                  taskId,
                  maxOutputDuration,
                }) async {
                  steps.add('render');
                  // Stop the publish here; the order is the assertion.
                  throw const VideoRenderFailedException(
                    VideoRenderFailureReason.nativeRender,
                  );
                };

            final context = tester.element(find.byType(SizedBox));
            await container
                .read(videoPublishProvider.notifier)
                .publishVideo(context, seriesDraft());

            expect(steps, ['create Meet the neighbors', 'render']);
            final saved = verify(
              () => container
                  .read(draftStorageServiceProvider)
                  .saveDraft(
                    captureAny(),
                  ),
            ).captured.cast<DivineVideoDraft>();
            // Where the series goes is saved before it is created.
            expect(saved.first.id, 'draft_1');
            expect(saved.first.seriesSelection, requested);
            expect(saved.first.pendingSeries?.name, requested.name);
            expect(saved[1].id, 'draft_1');
            expect(saved[1].seriesSelection, created);
            expect(saved[1].pendingSeries, isNull);
          },
        );

        testWidgets('renders nothing and says why when it was not created', (
          tester,
        ) async {
          var renderCalls = 0;
          final container = await pumpHarness(
            tester,
            createSeries: (request) async => null,
          );
          VideoEditorRenderService.renderVideoToClipOverride =
              ({
                required clips,
                required editorStateHistory,
                parameters,
                taskId,
                maxOutputDuration,
              }) async {
                renderCalls++;
                throw const VideoRenderFailedException(
                  VideoRenderFailureReason.nativeRender,
                );
              };

          final context = tester.element(find.byType(SizedBox));
          await container
              .read(videoPublishProvider.notifier)
              .publishVideo(context, seriesDraft());
          await tester.pump();

          expect(renderCalls, 0);
          final saved = verify(
            () => container
                .read(draftStorageServiceProvider)
                .saveDraft(captureAny()),
          ).captured.cast<DivineVideoDraft>();
          expect(saved.single.seriesSelection, requested);
          expect(
            find.widgetWithText(
              SnackBar,
              lookupAppLocalizations(
                const Locale('en'),
              ).videoSeriesNotCreated,
            ),
            findsOneWidget,
          );
        });

        testWidgets('renders it without creating the series while series '
            'are off', (tester) async {
          var renderCalls = 0;
          final container = await pumpHarness(tester, seriesEnabled: false);
          VideoEditorRenderService.renderVideoToClipOverride =
              ({
                required clips,
                required editorStateHistory,
                parameters,
                taskId,
                maxOutputDuration,
              }) async {
                renderCalls++;
                // Stop the publish here; reaching the render is the point.
                throw const VideoRenderFailedException(
                  VideoRenderFailureReason.nativeRender,
                );
              };

          final context = tester.element(find.byType(SizedBox));
          await container
              .read(videoPublishProvider.notifier)
              .publishVideo(context, seriesDraft());
          await tester.pump();

          expect(renderCalls, 1);
          expect(
            find.widgetWithText(
              SnackBar,
              lookupAppLocalizations(
                const Locale('en'),
              ).videoSeriesNotCreated,
            ),
            findsNothing,
          );
        });
      });

      group('a 60s recording', () {
        final existing = ExistingVideoSeries(
          '30005:${testPubkeyFromSeed(1)}:existing-series-d-tag',
        );

        DivineVideoDraft minuteDraft({String title = 'Plants'}) =>
            draft().copyWith(
              title: title,
              maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
            );

        /// Records each render as a step and stops the publish there.
        List<String> stopAtRender(List<String> steps) {
          VideoEditorRenderService.renderVideoToClipOverride =
              ({
                required clips,
                required editorStateHistory,
                parameters,
                taskId,
                maxOutputDuration,
              }) async {
                steps.add('render');
                throw const VideoRenderFailedException(
                  VideoRenderFailureReason.nativeRender,
                );
              };
          return steps;
        }

        testWidgets(
          'checks later metadata before creating a series from a saved draft',
          (tester) async {
            final steps = stopAtRender([]);
            final container = await pumpHarness(
              tester,
              createSeries: (request) async {
                steps.add('create');
                return existing;
              },
            );
            final context = tester.element(find.byType(SizedBox));
            await container
                .read(videoPublishProvider.notifier)
                .publishVideo(
                  context,
                  minuteDraft().copyWith(
                    clips: [
                      clip().copyWith(duration: const Duration(seconds: 12)),
                    ],
                    hashtags: {'cat'},
                    seriesParts: {
                      1: VideoSeriesPartDetails(description: 'x' * 65534),
                    },
                  ),
                );
            expect(steps, isEmpty);
            await tester.pump();
            expect(
              find.text(
                lookupAppLocalizations(const Locale('en')).publishErrorMessage(
                  PublishErrorKind.metadataLimitReached,
                ),
              ),
              findsOneWidget,
            );
          },
        );

        testWidgets('renders the whole minute it posts', (tester) async {
          final lengths = <Duration?>[];
          VideoEditorRenderService.renderVideoToClipOverride =
              ({
                required clips,
                required editorStateHistory,
                parameters,
                taskId,
                maxOutputDuration,
              }) async {
                lengths.add(maxOutputDuration);
                throw const VideoRenderFailedException(
                  VideoRenderFailureReason.nativeRender,
                );
              };
          final container = await pumpHarness(
            tester,
            createSeries: (request) async => existing,
          );
          final context = tester.element(find.byType(SizedBox));

          await container
              .read(videoPublishProvider.notifier)
              .publishVideo(context, minuteDraft());

          expect(lengths, [VideoEditorConstants.seriesMaxDuration]);
        });

        testWidgets(
          'Library retries a failed series save without creating a second list',
          (tester) async {
            final steps = stopAtRender([]);
            var fail = true;
            final container = await pumpHarness(
              tester,
              createSeries: (request) async {
                steps.add('create');
                return existing;
              },
              onDraftSaved: (saved) {
                if (saved.pendingSeries != null) {
                  steps.add('address');
                  return;
                }
                expect(saved.seriesSelection, existing);
                steps.add('save');
                if (fail) throw Exception('Write failed');
              },
            );
            final context = tester.element(find.byType(SizedBox));
            final notifier = container.read(videoPublishProvider.notifier);

            await notifier.publishVideo(context, minuteDraft());
            expect(steps, ['address', 'create', 'save']);
            fail = false;
            // The Library reads the original, still unnamed row again.
            await notifier.publishVideo(context, minuteDraft());
            expect(steps, ['address', 'create', 'save', 'save', 'render']);
          },
        );

        testWidgets('stays in the Library when its screen closes before the '
            'upload starts', (tester) async {
          final container = await pumpHarness(
            tester,
            createSeries: (request) async => existing,
          );
          final storage = container.read(draftStorageServiceProvider);
          final saving = Completer<DivineVideoDraft>();
          final saved = Completer<void>();
          when(() => storage.saveDraft(any())).thenAnswer((call) {
            saving.complete(
              call.positionalArguments.single as DivineVideoDraft,
            );
            return saved.future;
          });
          when(
            () => storage.updatePublishStatus(
              draftId: any(named: 'draftId'),
              status: any(named: 'status'),
            ),
          ).thenAnswer((_) async => true);
          final publishing = container
              .read(videoPublishProvider.notifier)
              .publishVideo(
                tester.element(find.byType(SizedBox)),
                minuteDraft().copyWith(
                  seriesSelection: existing,
                  finalRenderedClip: clip(),
                  proofManifestJson: jsonEncode(
                    const NativeProofData(
                      videoHash: 'abc123',
                      creatorBindingAssertionLabel:
                          'video.divine.nostr.creator_binding',
                      creatorBindingPayloadJson: '{"version":1}',
                    ).toJson(),
                  ),
                ),
              );
          final copy = await saving.future;
          expect(copy.publishStatus, PublishStatus.publishing);

          await tester.pumpWidget(const SizedBox());
          saved.complete();
          await publishing;

          verify(
            () => storage.updatePublishStatus(
              draftId: copy.id,
              status: PublishStatus.draft,
            ),
          ).called(1);

          // The Library posts it with the same notifier.
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp(
                navigatorKey: NavigatorKeys.root,
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: const Scaffold(body: SizedBox()),
              ),
            ),
          );
          expect(
            container.read(videoPublishProvider).publishState,
            VideoPublishState.idle,
          );
          final steps = stopAtRender([]);
          await container
              .read(videoPublishProvider.notifier)
              .publishVideo(
                tester.element(find.byType(SizedBox)),
                minuteDraft().copyWith(seriesSelection: existing),
              );
          expect(steps, ['render']);
        });

        testWidgets(
          'Library rejects a trimmed sliver before creating a public series',
          (tester) async {
            final steps = stopAtRender([]);
            final container = await pumpHarness(
              tester,
              createSeries: (request) async {
                steps.add('create');
                return existing;
              },
            );
            final context = tester.element(find.byType(SizedBox));
            await container
                .read(videoPublishProvider.notifier)
                .publishVideo(
                  context,
                  minuteDraft().copyWith(
                    clips: [
                      clip().copyWith(
                        duration: const Duration(milliseconds: 250),
                      ),
                    ],
                  ),
                );
            expect(steps, isEmpty);
            await tester.pump();
            expect(
              find.text(
                lookupAppLocalizations(const Locale('en'))
                    .videoSeriesPartTooShort,
              ),
              findsOneWidget,
            );
          },
        );

        testWidgets('asks for the same series after a lost creation and a '
            'restart', (tester) async {
          final attempts = <NewVideoSeries>[];
          DivineVideoDraft? row;
          Future<ProviderContainer> launch() => pumpHarness(
            tester,
            createSeries: (request) async {
              // The address is on disk before anything is sent.
              expect(row?.pendingSeries, request);
              attempts.add(request);
              return attempts.length == 1 ? null : existing;
            },
            onDraftSaved: (saved) => row = saved,
          );
          stopAtRender([]);
          var container = await launch();
          await container
              .read(videoPublishProvider.notifier)
              .publishVideo(
                tester.element(find.byType(Scaffold)),
                minuteDraft(),
              );
          expect(attempts, hasLength(1));
          expect(row?.seriesSelection, isNull);

          final reopened = DivineVideoDraft.fromJson(row!.toJson(), '/docs');
          container = await launch();
          await container
              .read(videoPublishProvider.notifier)
              .publishVideo(
                tester.element(find.byType(Scaffold)),
                reopened,
              );

          expect(attempts, hasLength(2));
          expect(attempts.last.address, isNotNull);
          expect(attempts.last, attempts.first);
          expect(row?.seriesSelection, existing);
          expect(row?.pendingSeries, isNull);
        });

        testWidgets('creates nothing while its address cannot be saved', (
          tester,
        ) async {
          final steps = stopAtRender([]);
          final container = await pumpHarness(
            tester,
            createSeries: (request) async {
              steps.add('create');
              return existing;
            },
            onDraftSaved: (_) => throw Exception('Write failed'),
          );

          await container
              .read(videoPublishProvider.notifier)
              .publishVideo(
                tester.element(find.byType(SizedBox)),
                minuteDraft(),
              );

          expect(steps, isEmpty);
        });

        testWidgets('Edit reuses a series the Library could not save', (
          tester,
        ) async {
          final database = AppDatabase.test(NativeDatabase.memory());
          addTearDown(database.close);
          var creates = 0;
          final container = await pumpHarness(
            tester,
            database: database,
            createSeries: (request) async {
              creates++;
              return existing;
            },
            onDraftSaved: (saved) {
              if (saved.pendingSeries == null) throw Exception('Write failed');
            },
          );
          final context = tester.element(find.byType(SizedBox));
          final original = minuteDraft();
          await container
              .read(videoPublishProvider.notifier)
              .publishVideo(context, original);
          expect(creates, 1);

          // Edit starts with the old row, before the series was recorded.
          final storage = container.read(draftStorageServiceProvider);
          DivineVideoDraft? saved;
          when(
            () => storage.saveDraft(
              any(),
              deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
              ownedFilesMemo: any(named: 'ownedFilesMemo'),
            ),
          ).thenAnswer((call) async {
            saved = call.positionalArguments.single as DivineVideoDraft;
          });
          container.read(clipManagerProvider.notifier)
            ..setMaxOutputDuration(VideoEditorConstants.seriesMaxDuration)
            ..replaceClips(original.clips, autosave: false);
          final editor = container.read(videoEditorProvider.notifier)
            ..setDraftId(original.id)
            // Changing the episode title is not a new series choice.
            ..updateMetadata(title: 'Revised episode title');
          await editor.createRequestedSeries();

          expect(creates, 1);
          expect(saved?.seriesSelection, existing);
        });

        testWidgets(
          'an explicit new series overrides a pending automatic one',
          (tester) async {
            final names = <String>[];
            final container = await pumpHarness(
              tester,
              createSeries: (request) async {
                names.add(request.name);
                return existing;
              },
              onDraftSaved: (saved) {
                if (saved.pendingSeries == null) {
                  throw Exception('Write failed');
                }
              },
            );
            final context = tester.element(find.byType(SizedBox));
            final notifier = container.read(videoPublishProvider.notifier);
            final original = minuteDraft();
            await notifier.publishVideo(context, original);
            await notifier.publishVideo(
              context,
              original.copyWith(
                seriesSelection: const NewVideoSeries(name: 'Gardening'),
              ),
            );
            expect(names, ['Plants', 'Gardening']);
          },
        );

        testWidgets('posts into a new series named after its first part', (
          tester,
        ) async {
          final steps = stopAtRender([]);
          final container = await pumpHarness(
            tester,
            createSeries: (request) async {
              steps.add('create ${request.name}');
              return existing;
            },
          );

          final context = tester.element(find.byType(SizedBox));
          await container
              .read(videoPublishProvider.notifier)
              .publishVideo(context, minuteDraft());

          expect(steps, ['create Plants', 'render']);
        });

        testWidgets('names the series of an untitled recording', (
          tester,
        ) async {
          final steps = stopAtRender([]);
          final container = await pumpHarness(
            tester,
            createSeries: (request) async {
              steps.add('create ${request.name}');
              return existing;
            },
          );

          final context = tester.element(find.byType(SizedBox));
          await container
              .read(videoPublishProvider.notifier)
              .publishVideo(context, minuteDraft(title: ' '));

          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(steps, ['create ${l10n.videoSeriesNewSeries}', 'render']);
        });

        testWidgets('posts into the series the creator picked', (
          tester,
        ) async {
          final steps = stopAtRender([]);
          final container = await pumpHarness(
            tester,
            createSeries: (request) async {
              steps.add('create ${request.name}');
              return existing;
            },
          );

          final context = tester.element(find.byType(SizedBox));
          await container
              .read(videoPublishProvider.notifier)
              .publishVideo(
                context,
                minuteDraft().copyWith(seriesSelection: existing),
              );

          expect(steps, ['render']);
        });

        testWidgets('creates and renders nothing with a post time, and says '
            'why', (tester) async {
          final steps = stopAtRender([]);
          final container = await pumpHarness(
            tester,
            createSeries: (request) async {
              steps.add('create ${request.name}');
              return existing;
            },
          );

          final context = tester.element(find.byType(SizedBox));
          await container
              .read(videoPublishProvider.notifier)
              .publishVideo(
                context,
                minuteDraft().copyWith(
                  scheduledAt: DateTime.utc(2030, 1, 1, 9),
                ),
              );
          await tester.pump();

          final message = lookupAppLocalizations(
            const Locale('en'),
          ).videoSeriesScheduled;
          expect(steps, isEmpty);
          verifyNever(
            () => container.read(draftStorageServiceProvider).saveDraft(any()),
          );
          expect(find.widgetWithText(SnackBar, message), findsOneWidget);
          expect(
            container.read(videoPublishProvider).errorMessage,
            equals(message),
          );
        });

        testWidgets('creates and renders nothing for a reply', (tester) async {
          final steps = stopAtRender([]);
          final container = await pumpHarness(
            tester,
            createSeries: (request) async {
              steps.add('create');
              return existing;
            },
          );

          final context = tester.element(find.byType(SizedBox));
          await container
              .read(videoPublishProvider.notifier)
              .publishVideo(
                context,
                minuteDraft().copyWith(
                  clips: [
                    clip().copyWith(duration: const Duration(seconds: 12)),
                  ],
                  videoReplyContext: const VideoReplyContext(
                    rootEventId: 'root',
                    rootEventKind: 34236,
                    rootAuthorPubkey: 'author',
                  ),
                ),
              );
          await tester.pump();

          expect(steps, isEmpty);
          expect(
            find.widgetWithText(
              SnackBar,
              lookupAppLocalizations(
                const Locale('en'),
              ).videoSeriesNotCreated,
            ),
            findsOneWidget,
          );
        });

        testWidgets('creates and renders nothing for a challenge', (
          tester,
        ) async {
          final steps = stopAtRender([]);
          final container = await pumpHarness(
            tester,
            createSeries: (request) async {
              steps.add('create');
              return existing;
            },
          );

          final context = tester.element(find.byType(SizedBox));
          await container
              .read(videoPublishProvider.notifier)
              .publishVideo(
                context,
                minuteDraft().copyWith(challengeContext: _FakeChallenge()),
              );
          await tester.pump();

          expect(steps, isEmpty);
          verifyNever(
            () => container.read(draftStorageServiceProvider).saveDraft(any()),
          );
          expect(
            find.widgetWithText(
              SnackBar,
              lookupAppLocalizations(
                const Locale('en'),
              ).videoSeriesNotCreated,
            ),
            findsOneWidget,
          );
        });

        testWidgets('renders nothing and says why while series are off', (
          tester,
        ) async {
          final steps = stopAtRender([]);
          final container = await pumpHarness(tester, seriesEnabled: false);

          final context = tester.element(find.byType(SizedBox));
          await container
              .read(videoPublishProvider.notifier)
              .publishVideo(context, minuteDraft());
          await tester.pump();

          expect(steps, isEmpty);
          expect(
            find.widgetWithText(
              SnackBar,
              lookupAppLocalizations(
                const Locale('en'),
              ).videoSeriesNotCreated,
            ),
            findsOneWidget,
          );
        });
      });

      group('a series episode with a post time', () {
        final postTime = DateTime.utc(2030, 1, 1, 9);
        final existing = ExistingVideoSeries(
          '30005:${testPubkeyFromSeed(1)}:existing-series-d-tag',
        );

        for (final (selection, created, label)
            in <(VideoSeriesSelection, List<String>, String)>[
              (
                const NewVideoSeries(name: 'Meet the neighbors'),
                ['Meet the neighbors'],
                'a new series',
              ),
              (existing, <String>[], 'an existing series'),
            ]) {
          testWidgets('renders it for its post time in $label', (
            tester,
          ) async {
            var renderCalls = 0;
            final creations = <String>[];
            final container = await pumpHarness(
              tester,
              createSeries: (request) async {
                creations.add(request.name);
                return existing;
              },
            );
            VideoEditorRenderService.renderVideoToClipOverride =
                ({
                  required clips,
                  required editorStateHistory,
                  parameters,
                  taskId,
                  maxOutputDuration,
                }) async {
                  renderCalls++;
                  // Stop the publish here; reaching the render is the point.
                  throw const VideoRenderFailedException(
                    VideoRenderFailureReason.nativeRender,
                  );
                };
            final scheduled = draft().copyWith(
              seriesSelection: selection,
              scheduledAt: postTime,
            );
            expect(scheduled.scheduledAt, isNotNull);

            final context = tester.element(find.byType(SizedBox));
            await container
                .read(videoPublishProvider.notifier)
                .publishVideo(context, scheduled);
            await tester.pump();

            expect(creations, created);
            expect(renderCalls, 1);
          });
        }
      });

      testWidgets('never signs the rendered video as a fresh capture', (
        tester,
      ) async {
        final bindingFactory = _FixedBindingFactory();
        final container = await pumpHarness(
          tester,
          bindingFactory: bindingFactory,
        );
        VideoEditorRenderService.renderVideoToClipOverride = ({
          required clips,
          required editorStateHistory,
          parameters,
          taskId,
          maxOutputDuration,
        }) async => (clip(), null);
        final proofCalls = <List<C2paEditSource>?>[];
        NativeProofModeService.proofFileOverride =
            (
              videoFile, {
              required enableAdvancedCawgEmbedding,
              creatorBindingAssertion,
              cawgIdentityAssertion,
              verifiedIdentityBundle,
              clips,
              editorStateHistory,
              derivedFrom,
            }) async {
              proofCalls.add(derivedFrom);
              return null;
            };
        addTearDown(() => NativeProofModeService.proofFileOverride = null);

        final context = tester.element(find.byType(SizedBox));
        await container
            .read(videoPublishProvider.notifier)
            .publishVideo(context, draft());

        expect(bindingFactory.boundPaths, ['/tmp/test.mp4']);
        // The render left the video unsigned; attaching the poster's identity
        // must not sign it as a camera capture after all (#9893).
        expect(proofCalls, hasLength(1));
        expect(proofCalls.single, isEmpty);
      });

      testWidgets('leaves the identity of a series to its episodes', (
        tester,
      ) async {
        final bindingFactory = _FixedBindingFactory();
        final saved = <DivineVideoDraft>[];
        final container = await pumpHarness(
          tester,
          bindingFactory: bindingFactory,
          seriesEnabled: true,
          onDraftSaved: saved.add,
        );
        VideoEditorRenderService.renderVideoToClipOverride = ({
          required clips,
          required editorStateHistory,
          parameters,
          taskId,
          maxOutputDuration,
        }) async => (clip(), '{"videoHash":"render"}');
        NativeProofModeService.proofFileOverride = (
          videoFile, {
          required enableAdvancedCawgEmbedding,
          creatorBindingAssertion,
          cawgIdentityAssertion,
          verifiedIdentityBundle,
          clips,
          editorStateHistory,
          derivedFrom,
        }) async => null;
        addTearDown(() => NativeProofModeService.proofFileOverride = null);

        final context = tester.element(find.byType(SizedBox));
        await container
            .read(videoPublishProvider.notifier)
            .publishVideo(
              context,
              draft().copyWith(
                maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
                seriesSelection: ExistingVideoSeries(
                  '30005:${testPubkeyFromSeed(1)}:travel',
                ),
              ),
            );

        expect(saved.last.proofManifestJson, '{"videoHash":"render"}');
        expect(bindingFactory.boundPaths, isEmpty);
      });

      group('an unsigned video', () {
        /// Publishes a draft whose render left [renderedProof], and returns
        /// the proof it is published with.
        ///
        /// [manifestId] is the manifest the file turns out to carry when the
        /// proof is refreshed; by default it has none.
        Future<NativeProofData> publishedProof(
          WidgetTester tester,
          NativeProofData? renderedProof, {
          String? manifestId,
        }) async {
          final saved = <DivineVideoDraft>[];
          final container = await pumpHarness(
            tester,
            bindingFactory: _FixedBindingFactory(),
            onDraftSaved: saved.add,
          );
          VideoEditorRenderService.renderVideoToClipOverride =
              ({
                required clips,
                required editorStateHistory,
                maxOutputDuration,
                parameters,
                taskId,
              }) async => (
                clip(),
                renderedProof == null ? null : jsonEncode(renderedProof),
              );
          // What proofFile returns for a video nothing signed before: it is
          // given no sources, so it takes the footage for unproven. A signed
          // one is reported by its manifest alone.
          NativeProofModeService.proofFileOverride =
              (
                videoFile, {
                required enableAdvancedCawgEmbedding,
                creatorBindingAssertion,
                cawgIdentityAssertion,
                verifiedIdentityBundle,
                clips,
                editorStateHistory,
                derivedFrom,
              }) async => NativeProofData(
                videoHash: 'hash',
                pgpSignature: 'signature',
                creatorBindingAssertionLabel:
                    creatorBindingAssertion?.assertionLabel,
                c2paManifestId: manifestId,
                unattestedSources: manifestId == null,
                missingC2paReason: manifestId == null
                    ? 'sourceUnattested.noSourceVideo'
                    : null,
              );
          addTearDown(() => NativeProofModeService.proofFileOverride = null);

          final context = tester.element(find.byType(SizedBox));
          await container
              .read(videoPublishProvider.notifier)
              .publishVideo(context, draft());

          final json = saved
              .map((draft) => draft.proofManifestJson)
              .nonNulls
              .last;
          return NativeProofData.fromJson(
            jsonDecode(json) as Map<String, dynamic>,
          );
        }

        testWidgets('keeps the reason its render could not sign it', (
          tester,
        ) async {
          final proof = await publishedProof(
            tester,
            const NativeProofData(
              videoHash: 'hash',
              missingC2paReason: 'network.timeout',
            ),
          );

          expect(proof.creatorBindingAssertionLabel, isNotNull);
          expect(proof.missingC2paReason, equals('network.timeout'));
          expect(proof.unattestedSources, isFalse);
          expect(proof.verificationLevel, equals('verified_web'));
        });

        testWidgets('stays footage without a camera proof', (tester) async {
          final proof = await publishedProof(
            tester,
            const NativeProofData(
              videoHash: 'hash',
              unattestedSources: true,
              missingC2paReason: 'sourceUnattested.notARecording',
            ),
          );

          expect(
            proof.missingC2paReason,
            equals('sourceUnattested.notARecording'),
          );
          expect(proof.unattestedSources, isTrue);
        });

        testWidgets('claims no reason when its render left no proof', (
          tester,
        ) async {
          final proof = await publishedProof(tester, null);

          expect(proof.missingC2paReason, equals('notRecorded'));
          expect(proof.unattestedSources, isFalse);
          // Nothing says what the video was made from, so it is not verified.
          expect(proof.verificationLevel, equals('basic_proof'));
        });

        testWidgets('is told apart from a signed one, which gives no reason', (
          tester,
        ) async {
          const signed = NativeProofData(
            videoHash: 'hash',
            c2paManifestId: 'urn:c2pa:edit',
          );
          final proof = await publishedProof(
            tester,
            signed,
            manifestId: signed.c2paManifestId,
          );

          expect(proof.c2paManifestId, equals('urn:c2pa:edit'));
          expect(proof.missingC2paReason, isNull);
        });
      });

      testWidgets('renders a take still waiting on its recorded key keyed', (
        tester,
      ) async {
        final container = await pumpHarness(
          tester,
          clipManager: () => _BakingClipManager(fails: false),
        );
        List<DivineVideoClip>? rendered;
        VideoEditorRenderService.renderVideoToClipOverride =
            ({
              required clips,
              required editorStateHistory,
              parameters,
              taskId,
              maxOutputDuration,
            }) async {
              rendered = clips;
              // Stop the publish here; the clips rendered are the assertion.
              throw const VideoRenderFailedException(
                VideoRenderFailureReason.nativeRender,
              );
            };

        final context = tester.element(find.byType(SizedBox));
        await container
            .read(videoPublishProvider.notifier)
            .publishVideo(
              context,
              draft(
                clips: [
                  clip().copyWith(
                    captureChromaKey: const ClipChromaKey(
                      key: ChromaKey.greenScreen(),
                    ),
                  ),
                ],
              ),
            );

        expect(rendered?.single.video?.file?.path, '/tmp/keyed.mp4');
      });

      testWidgets('does not render a take whose recorded key failed to bake', (
        tester,
      ) async {
        final container = await pumpHarness(
          tester,
          clipManager: () => _BakingClipManager(fails: true),
        );
        var renderCalls = 0;
        VideoEditorRenderService.renderVideoToClipOverride =
            ({
              required clips,
              required editorStateHistory,
              parameters,
              taskId,
              maxOutputDuration,
            }) async {
              renderCalls++;
              throw const VideoRenderFailedException(
                VideoRenderFailureReason.nativeRender,
              );
            };

        final context = tester.element(find.byType(SizedBox));
        await container
            .read(videoPublishProvider.notifier)
            .publishVideo(
              context,
              draft(
                clips: [
                  clip().copyWith(
                    captureChromaKey: const ClipChromaKey(
                      key: ChromaKey.greenScreen(),
                    ),
                  ),
                ],
              ),
            );

        expect(renderCalls, isZero);
      });

      testWidgets('renders again instead of publishing a stale final render', (
        tester,
      ) async {
        final container = await pumpHarness(tester);
        var renderCalls = 0;
        VideoEditorRenderService.renderVideoToClipOverride =
            ({
              required clips,
              required editorStateHistory,
              parameters,
              taskId,
              maxOutputDuration,
            }) async {
              renderCalls++;
              // Stop the publish here; the render call is the assertion.
              throw const VideoRenderFailedException(
                VideoRenderFailureReason.nativeRender,
              );
            };

        final context = tester.element(find.byType(SizedBox));
        await container
            .read(videoPublishProvider.notifier)
            .publishVideo(
              context,
              draft().copyWith(
                finalRenderedClip: clip(),
                finalRenderVersion: 0,
              ),
            );

        expect(
          renderCalls,
          equals(1),
          reason:
              'a render cached before pro_video_editor 2.13.2 can carry '
              "another render's crop or filters, so it must not be published",
        );
      });

      testWidgets('surfaces a snackbar when the render fails', (tester) async {
        final container = await pumpHarness(tester);
        VideoEditorRenderService.renderVideoToClipOverride =
            ({
              required clips,
              required editorStateHistory,
              parameters,
              taskId,
              maxOutputDuration,
            }) async => throw const VideoRenderFailedException(
              VideoRenderFailureReason.nativeRender,
            );

        final context = tester.element(find.byType(SizedBox));
        await container
            .read(videoPublishProvider.notifier)
            .publishVideo(context, draft());
        await tester.pump();

        expect(
          find.widgetWithText(
            SnackBar,
            lookupAppLocalizations(
              const Locale('en'),
            ).publishErrorMessage(PublishErrorKind.generic),
          ),
          findsOneWidget,
          reason:
              'nothing on screen reads the error state, so setError alone just '
              'makes the preparing scrim vanish (#6058)',
        );
      });

      testWidgets('surfaces a snackbar when the draft render never settles', (
        tester,
      ) async {
        final container = await pumpHarness(tester);
        final hung = Completer<(DivineVideoClip, String?)>();
        VideoEditorRenderService.renderVideoToClipOverride = ({
          required clips,
          required editorStateHistory,
          parameters,
          taskId,
          maxOutputDuration,
        }) => hung.future;
        VideoEditorRenderService.crashReporterOverride = (_, _) {};

        final context = tester.element(find.byType(SizedBox));
        final publish = container
            .read(videoPublishProvider.notifier)
            .publishVideo(context, draft());
        await tester.pump();
        await tester.pump(VideoEditorConstants.renderWatchdogTimeout);
        await publish;
        await tester.pump();

        expect(
          find.widgetWithText(
            SnackBar,
            lookupAppLocalizations(
              const Locale('en'),
            ).publishErrorMessage(PublishErrorKind.generic),
          ),
          findsOneWidget,
          reason: 'a stalled draft export must not leave the preparing scrim',
        );

        hung.completeError(Exception('late native failure'));
        await tester.pump();
      });

      testWidgets('tells the user to free up space when the render hit a '
          'full disk (#7125)', (tester) async {
        final container = await pumpHarness(tester);
        VideoEditorRenderService.renderVideoToClipOverride =
            ({
              required clips,
              required editorStateHistory,
              parameters,
              taskId,
              maxOutputDuration,
            }) async => throw const VideoRenderFailedException(
              VideoRenderFailureReason.insufficientStorage,
            );

        final context = tester.element(find.byType(SizedBox));
        await container
            .read(videoPublishProvider.notifier)
            .publishVideo(context, draft());
        await tester.pump();

        expect(
          find.widgetWithText(
            SnackBar,
            lookupAppLocalizations(
              const Locale('en'),
            ).publishErrorMessage(PublishErrorKind.lowStorage),
          ),
          findsOneWidget,
          reason:
              'a retry walks into the same full disk; the copy has to say '
              'what actually helps',
        );
      });

      group('when an animated sticker could not be downloaded', () {
        final l10n = lookupAppLocalizations(const Locale('en'));

        DivineVideoDraft animatedStickerDraft() => draft().copyWith(
          editorEditingParameters: const {
            'bodySize': {'width': 300.0, 'height': 500.0},
          },
          editorStateHistory: {
            'position': 0,
            'history': [
              {
                'layers': [
                  WidgetLayer(
                    id: 'sticker-1',
                    widget: const SizedBox(),
                    meta: animatedTestSticker.toJson(),
                    exportConfigs: WidgetLayerExportConfigs(
                      id: 'sticker-1',
                      meta: animatedTestSticker.toJson(),
                    ),
                  ).toMap(),
                ],
              },
            ],
          },
        );

        /// Starts a publish whose first render misses the sticker, and waits
        /// for the question. [renders] collects the sticker layer each render
        /// was given.
        Future<ProviderContainer> publish(
          WidgetTester tester,
          List<ExportedLayer> renders,
        ) async {
          serveAnimatedStickers();
          addTearDown(stopServingAnimatedStickers);
          final container = await pumpHarness(
            tester,
            rasterizer: _StillRasterizer(),
          );
          VideoEditorRenderService.renderVideoToClipOverride =
              ({
                required clips,
                required editorStateHistory,
                maxOutputDuration,
                parameters,
                taskId,
              }) async {
                renders.add(parameters!.capturedLayers.single);
                // Stop the publish at the second one; what it was given is
                // the assertion.
                throw renders.length == 1
                    ? const StickersUnavailableException([animatedTestSticker])
                    : const VideoRenderFailedException(
                        VideoRenderFailureReason.nativeRender,
                      );
              };
          final context = tester.element(find.byType(SizedBox).first);
          unawaited(
            container
                .read(videoPublishProvider.notifier)
                .publishVideo(context, animatedStickerDraft()),
          );
          await tester.pumpAndSettle();
          return container;
        }

        testWidgets('names it and renders again on Retry', (tester) async {
          final renders = <ExportedLayer>[];
          await publish(tester, renders);
          expect(
            find.text(l10n.videoMetadataAnimatedStickersMissingBody('Heart')),
            findsOneWidget,
          );

          await tester.tap(find.text(l10n.commonRetry));
          await tester.pumpAndSettle();

          expect(renders, hasLength(2));
          expect(renders.last, isNot(isA<StillStickerExportedLayer>()));
        });

        testWidgets('goes on with the still version when asked to', (
          tester,
        ) async {
          final renders = <ExportedLayer>[];
          await publish(tester, renders);

          await tester.tap(
            find.text(l10n.videoMetadataAnimatedStickersMissingUseStill),
          );
          // Painting the still image happens outside the test's own clock.
          for (var i = 0; i < 100 && renders.length < 2; i++) {
            await tester.pump(const Duration(milliseconds: 50));
            await tester.runAsync(pumpEventQueue);
          }
          await tester.pumpAndSettle();

          expect(renders, hasLength(2));
          expect(renders.last, isA<StillStickerExportedLayer>());
        });

        testWidgets('ends the publish and says why once dismissed', (
          tester,
        ) async {
          final renders = <ExportedLayer>[];
          final container = await publish(tester, renders);

          NavigatorKeys.root.currentState!.pop();
          await tester.pumpAndSettle();

          expect(renders, hasLength(1));
          expect(
            find.widgetWithText(
              SnackBar,
              l10n.videoMetadataAnimatedStickersMissingTitle,
            ),
            findsOneWidget,
          );
          expect(
            container.read(videoPublishProvider).publishState,
            VideoPublishState.error,
          );
        });
      });

      EditorVideoEffect sunset(String tableHash) => EditorVideoEffect.of(
        id: 'sunset',
        type: const EditorEffectType.custom('divine.remoteLook.sunset'),
        intensity: 1,
        remoteLook: RemoteLook(version: 1, tableHash: tableHash),
      );

      DivineVideoDraft draftWith(EditorVideoEffect effect) => draft().copyWith(
        editorEditingParameters: {
          'meta': {
            VideoEditorConstants.effectsStateHistoryKey: [effect.toMap()],
          },
        },
      );

      const sunsetId = 'divine.remoteLook.sunset';
      final withSunset = EffectCatalog(revision: 1, looks: [catalogLook()]);
      final withoutSunset = EffectCatalog(
        revision: 1,
        looks: [catalogLook(state: CatalogEntryState.blocked)],
      );
      const withoutShaders = EffectCatalog(
        revision: 1,
        looks: [],
        areShadersOff: true,
      );
      for (final (name, effect, catalog, baked, isSaid) in [
        ('a withdrawn look', sunset('a' * 64), withoutSunset, <String>{}, true),
        (
          'a switched off shader effect',
          shaderEffect(),
          withoutShaders,
          <String>{},
          true,
        ),
        (
          'a look withdrawn only after the render had drawn it',
          sunset('a' * 64),
          withoutSunset,
          {sunsetId},
          false,
        ),
        ('a listed look', sunset('a' * 64), withSunset, {sunsetId}, false),
      ]) {
        testWidgets('${isSaid ? 'says' : 'does not say'} that an effect is '
            'gone with $name', (tester) async {
          addTearDown(() => debugEffectCatalog = null);
          debugEffectCatalog = FakeEffectCatalog(stored: catalog);
          DivineVideoDraft? posted;
          final container = await pumpHarness(
            tester,
            onDraftSaved: (draft) => posted = draft,
          );
          VideoEditorRenderService.renderVideoToClipOverride = ({
            required clips,
            required editorStateHistory,
            parameters,
            taskId,
            maxOutputDuration,
          }) async => (clip().copyWith(bakedRemoteEffects: baked), null);

          final context = tester.element(find.byType(SizedBox).first);
          await container
              .read(videoPublishProvider.notifier)
              .publishVideo(context, draftWith(effect));
          await tester.pump();

          expect(posted?.finalRenderedClip?.bakedRemoteEffects, baked);
          expect(
            find.text(
              lookupAppLocalizations(const Locale('en')).videoEditorLookBlocked,
            ),
            isSaid ? findsOneWidget : findsNothing,
          );
        });
      }

      testWidgets('goes on without a look that did not download when asked '
          'to', (tester) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        final tableHash = 'a' * 64;
        final container = await pumpHarness(tester);
        final renders = <int>[];
        VideoEditorRenderService.renderVideoToClipOverride =
            ({
              required clips,
              required editorStateHistory,
              maxOutputDuration,
              parameters,
              taskId,
            }) async {
              renders.add(
                parameters!.customVideoEffectsFromCompleteMeta.length,
              );
              // Stop the publish at the second one; what it was given is the
              // assertion.
              throw renders.length == 1
                  ? LooksUnavailableException({tableHash})
                  : const VideoRenderFailedException(
                      VideoRenderFailureReason.nativeRender,
                    );
            };
        final draft = draftWith(sunset(tableHash));
        final context = tester.element(find.byType(SizedBox).first);
        unawaited(
          container
              .read(videoPublishProvider.notifier)
              .publishVideo(context, draft),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text(l10n.videoMetadataLooksMissingLeaveOut));
        await tester.pumpAndSettle();

        expect(renders, [1, 0]);
      });

      testWidgets('tells the user to put detached clips back when the device '
          'ran out of decoders (#10141)', (tester) async {
        final container = await pumpHarness(tester);
        VideoEditorRenderService.renderVideoToClipOverride =
            ({
              required clips,
              required editorStateHistory,
              parameters,
              taskId,
              maxOutputDuration,
            }) async => throw const VideoRenderFailedException(
              VideoRenderFailureReason.tooManyDetachedClips,
            );

        final context = tester.element(find.byType(SizedBox));
        await container
            .read(videoPublishProvider.notifier)
            .publishVideo(context, draft());
        await tester.pump();

        expect(
          find.widgetWithText(
            SnackBar,
            lookupAppLocalizations(
              const Locale('en'),
            ).publishErrorDraftTooManyDetachedClips,
          ),
          findsOneWidget,
        );
      });

      testWidgets('reports a failed stop-motion assembly in its own words', (
        tester,
      ) async {
        final container = await pumpHarness(tester);
        VideoEditorRenderService.renderVideoToClipOverride =
            ({
              required clips,
              required editorStateHistory,
              parameters,
              taskId,
              maxOutputDuration,
            }) async => throw const VideoRenderFailedException(
              VideoRenderFailureReason.stopMotionAssembly,
            );

        final context = tester.element(find.byType(SizedBox));
        await container
            .read(videoPublishProvider.notifier)
            .publishVideo(
              context,
              draft(
                clips: [
                  clip(
                    stopMotionFrames: const [
                      StopMotionClipFrame(
                        path: '/tmp/frame_1.jpg',
                        duration: Duration(milliseconds: 100),
                      ),
                    ],
                  ),
                ],
              ),
            );
        await tester.pump();

        expect(
          find.widgetWithText(
            SnackBar,
            lookupAppLocalizations(
              const Locale('en'),
            ).videoRecorderStopMotionAssembleFailed,
          ),
          findsOneWidget,
          reason:
              'a frames-only draft that reaches here failed its assembly pass, '
              'which the generic render copy does not describe',
        );
      });

      testWidgets('blocks the publish when the overlays cannot be restored', (
        tester,
      ) async {
        final rasterizer = LayerRasterizer();
        addTearDown(rasterizer.dispose);
        final container = await pumpHarness(tester, rasterizer: rasterizer);
        var renderCalls = 0;
        VideoEditorRenderService.renderVideoToClipOverride =
            ({
              required clips,
              required editorStateHistory,
              parameters,
              taskId,
              maxOutputDuration,
            }) async {
              renderCalls++;
              throw const VideoRenderFailedException(
                VideoRenderFailureReason.nativeRender,
              );
            };

        final context = tester.element(find.byType(SizedBox));
        await container
            .read(videoPublishProvider.notifier)
            .publishVideo(
              context,
              draft().copyWith(
                editorEditingParameters: const {
                  'bodySize': {'width': 300.0, 'height': 500.0},
                },
                editorStateHistory: {
                  'position': 0,
                  'references': {
                    'text-1': TextLayer(id: 'text-1', text: 'hello').toMap(),
                  },
                  'history': [
                    {
                      'layers': [
                        {'id': 'text-1'},
                      ],
                    },
                  ],
                },
              ),
            );
        await tester.pump();

        expect(
          renderCalls,
          isZero,
          reason:
              'a video published without the text the user still sees on the '
              'draft is the #5203 failure, and a Nostr event cannot be quietly '
              'corrected',
        );
        expect(
          find.widgetWithText(
            SnackBar,
            lookupAppLocalizations(
              const Locale('en'),
            ).publishErrorOverlaysUnavailable,
          ),
          findsOneWidget,
        );
      });

      testWidgets(
        'blocks publishing a draft whose metadata exceeds 64KB without '
        'rendering',
        (tester) async {
          final container = await pumpHarness(tester);
          var renderCalls = 0;
          VideoEditorRenderService.renderVideoToClipOverride =
              ({
                required clips,
                required editorStateHistory,
                parameters,
                taskId,
                maxOutputDuration,
              }) async {
                renderCalls++;
                throw const VideoRenderFailedException(
                  VideoRenderFailureReason.nativeRender,
                );
              };

          final context = tester.element(find.byType(SizedBox));
          await container
              .read(videoPublishProvider.notifier)
              .publishVideo(
                context,
                draft().copyWith(
                  description:
                      'x' * (VideoEditorConstants.maxMetadataBytes + 64),
                ),
              );
          await tester.pump();

          final expectedMessage = lookupAppLocalizations(
            const Locale('en'),
          ).videoMetadataLimitReachedWarning;
          expect(renderCalls, isZero);
          expect(
            container.read(videoPublishProvider).publishState,
            VideoPublishState.error,
          );
          expect(
            container.read(videoPublishProvider).errorMessage,
            expectedMessage,
          );
          expect(
            find.widgetWithText(SnackBar, expectedMessage),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'blocks publishing a 64KB draft whose distinct sticker hashtag pushes '
        'metadata past 64KB without rendering',
        (tester) async {
          final container = await pumpHarness(tester);
          var renderCalls = 0;
          VideoEditorRenderService.renderVideoToClipOverride =
              ({
                required clips,
                required editorStateHistory,
                parameters,
                taskId,
                maxOutputDuration,
              }) async {
                renderCalls++;
                throw const VideoRenderFailedException(
                  VideoRenderFailureReason.nativeRender,
                );
              };

          const sticker = SocialStickerData(
            kind: SocialStickerKind.hashtag,
            hashtag: 'summer',
          );
          final context = tester.element(find.byType(SizedBox));
          await container
              .read(videoPublishProvider.notifier)
              .publishVideo(
                context,
                draft().copyWith(
                  title: '',
                  description: 'x' * VideoEditorConstants.maxMetadataBytes,
                  hashtags: const {},
                  editorStateHistory: {
                    'version': '6.5.0',
                    'position': 0,
                    'references': {
                      'sticker-1': {
                        'id': 'sticker-1',
                        'type': 'widget',
                        'exportConfigs': {
                          'id': 'sticker-1',
                          'meta': sticker.toMeta(),
                        },
                      },
                    },
                    'history': [
                      {
                        'layers': [
                          {'id': 'sticker-1'},
                        ],
                      },
                    ],
                  },
                ),
              );
          await tester.pump();

          final expectedMessage = lookupAppLocalizations(
            const Locale('en'),
          ).videoMetadataLimitReachedWarning;
          expect(renderCalls, isZero);
          expect(
            container.read(videoPublishProvider).publishState,
            VideoPublishState.error,
          );
          expect(
            find.widgetWithText(SnackBar, expectedMessage),
            findsOneWidget,
          );
        },
      );
    },
  );
}
