// ABOUTME: Unit tests for EditorProvider (Riverpod) validating state mutations and provider behavior
// ABOUTME: Tests all EditorNotifier methods and state transitions using ProviderContainer

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:analytics/analytics.dart';
import 'package:challenge_protocol/challenge_protocol.dart';
import 'package:characters/characters.dart';
import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flash_detector/flash_detector.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show BuildContext, Locale, SizedBox;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/collab_room/collab_room_providers.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/exceptions/video_exceptions.dart';
import 'package:openvine/extensions/complete_parameters_extensions.dart';
import 'package:openvine/extensions/draft_content_warning_extensions.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/caption_mention.dart';
import 'package:openvine/models/challenge_recording_context.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/series_video_edit.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/models/video_editor/clip_chroma_key.dart';
import 'package:openvine/models/video_editor/clip_flash_check.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/remote_look.dart';
import 'package:openvine/models/video_editor/series_checkpoint.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/models/video_editor/video_editor_provider_state.dart';
import 'package:openvine/models/video_publish/publish_result.dart';
import 'package:openvine/models/video_publish/video_publish_provider_state.dart';
import 'package:openvine/models/video_reply_context.dart';
import 'package:openvine/models/video_series_part.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/editor_background_work.dart';
import 'package:openvine/providers/flash_check_provider.dart';
import 'package:openvine/providers/series_publish_providers.dart';
import 'package:openvine/providers/service_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/providers/video_publish_provider.dart';
import 'package:openvine/providers/video_reply_context_provider.dart';
import 'package:openvine/services/account_label_service.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/c2pa_signing_service.dart';
import 'package:openvine/services/c2pa_trust_anchor_service.dart';
import 'package:openvine/services/clip_provenance_verifier.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/native_proofmode_service.dart';
import 'package:openvine/services/performance_monitoring_service.dart';
import 'package:openvine/services/video_editor/look_tables.dart';
import 'package:openvine/services/video_editor/video_editor_audio_render.dart';
import 'package:openvine/services/video_editor/video_editor_render_service.dart';
import 'package:openvine/services/video_publish/flash_check_service.dart';
import 'package:openvine/services/video_publish/series_parts_publish.dart';
import 'package:openvine/utils/effect_catalog.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/utils/public_identifier_normalizer.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/video_editor_sticker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show
        CompleteParameters,
        ExportedLayer,
        WidgetLayer,
        WidgetLayerExportConfigs;
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../packages/challenges_repository/test/synthetic.dart';
import '../helpers/animated_sticker_fixture.dart';
import '../helpers/fake_effect_catalog.dart';
import '../helpers/test_provider_overrides.dart';
import '../helpers/test_pubkeys.dart';
import '../mocks/mock_path_provider_platform.dart';

class _MockDraftStorageService extends Mock implements DraftStorageService {}

class _MockAppDatabase extends Mock implements AppDatabase {}

class _MockDraftsDao extends Mock implements DraftsDao {}

class _MockClipsDao extends Mock implements ClipsDao {}

class _MockStringSet extends Mock implements Set<String> {}

/// An operation-scoped trace handle that records its attributes and stop count
/// so tests can assert the `video_generation` per-render trace behaviour —
/// which the real (uninitialised) service would silently no-op.
class _RecordingTrace implements PerformanceTrace {
  _RecordingTrace(this.name);

  final String name;
  final Map<String, String> attributes = {};
  final Map<String, int> metrics = {};
  int stopCount = 0;

  @override
  void putAttribute(String attribute, String value) =>
      attributes[attribute] = value;

  @override
  void setMetric(String metric, int value) => metrics[metric] = value;

  @override
  Future<void> stop() async => stopCount++;
}

/// A clip manager whose shared chroma-key bake keys a take at once, or fails.
class _BakingClipManager extends ClipManagerNotifier {
  _BakingClipManager({required this.fails, this.writesBack = false});

  final bool fails;

  /// Whether the bake is written into the session, as the real bake does.
  final bool writesBack;

  @override
  Future<DivineVideoClip> bakeCapturedChromaKey(DivineVideoClip clip) async {
    if (fails) throw StateError('bake failed');
    final keyed = clip.copyWith(
      video: EditorVideo.file('/docs/keyed.mp4'),
      chromaKey: clip.captureChromaKey,
    );
    if (writesBack) {
      refreshClip(getClipById(clip.id)!.withCapturedChromaKeyBake(keyed));
    }
    return keyed;
  }
}

/// Hands out — and retains — a [_RecordingTrace] per [startOperationTrace] call.
class _RecordingPerformanceMonitor extends PerformanceMonitoringService {
  final List<_RecordingTrace> traces = [];

  @override
  PerformanceTrace startOperationTrace(String traceName) {
    final trace = _RecordingTrace(traceName);
    traces.add(trace);
    return trace;
  }
}

class _RecordingAnalyticsSink extends NoOpAnalyticsEventSink {
  _RecordingAnalyticsSink();

  final postDetails = <Map<String, Object>>[];

  @override
  Future<void> logEvent({
    required String name,
    required Map<String, Object> parameters,
  }) async {
    if (name == 'post_details_submitted') postDetails.add(parameters);
  }
}

class _MockAccountLabelService extends Mock implements AccountLabelService {}

/// An editor session already rendered and ready to post into [series].
class _ReadyToPostEditorNotifier extends VideoEditorNotifier {
  _ReadyToPostEditorNotifier(
    this.series, {
    this.clipDuration = const Duration(seconds: 3),
    this.seriesEpisodeNotAdded,
    this.seriesPublishedUntil,
    this.contentWarnings = const {},
  });

  final VideoSeriesSelection series;
  final Duration clipDuration;
  final String? seriesEpisodeNotAdded;
  final Duration? seriesPublishedUntil;
  final Set<ContentLabel> contentWarnings;

  @override
  VideoEditorProviderState build() {
    super.build();
    return VideoEditorProviderState(
      title: 'Episode',
      seriesSelection: series,
      seriesEpisodeNotAdded: seriesEpisodeNotAdded,
      seriesPublishedUntil: seriesPublishedUntil,
      contentWarnings: contentWarnings,
      finalRenderedClip: DivineVideoClip(
        id: 'rendered',
        video: EditorVideo.file('/docs/rendered.mp4'),
        duration: clipDuration,
        recordedAt: DateTime(2026),
        targetAspectRatio: .vertical,
        originalAspectRatio: 9 / 16,
      ),
    );
  }
}

/// Answers flash checks with [pending], or as given up without one, and
/// records what it was asked to measure.
class _FakeFlashCheckService extends FlashCheckService {
  _FakeFlashCheckService() : super(readFrames: (_) => const Stream.empty());

  final List<EditorVideo> measured = [];
  final List<bool Function()> cancellations = [];
  Completer<ClipFlashCheck?>? pending;

  @override
  Future<ClipFlashCheck?> check(
    EditorVideo video, {
    bool Function()? isCancelled,
  }) {
    measured.add(video);
    cancellations.add(isCancelled ?? () => false);
    return pending?.future ?? Future.value();
  }
}

/// Records the drafts it is asked to publish instead of publishing them.
class _RecordingVideoPublishNotifier extends VideoPublishNotifier {
  final List<DivineVideoDraft> published = [];
  Completer<void>? handoff;

  @override
  VideoPublishProviderState build() => const VideoPublishProviderState();

  @override
  Future<void> publishVideo(
    BuildContext context,
    DivineVideoDraft requestedDraft,
  ) async {
    published.add(requestedDraft);
    await handoff?.future;
  }
}

void main() {
  group('VideoEditorProvider', () {
    late ProviderContainer container;
    late _RecordingPerformanceMonitor performanceMonitor;
    late _FakeFlashCheckService flashChecks;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      performanceMonitor = _RecordingPerformanceMonitor();
      flashChecks = _FakeFlashCheckService();
      container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          flashCheckServiceProvider.overrideWithValue(flashChecks),
          performanceMonitoringServiceProvider.overrideWithValue(
            performanceMonitor,
          ),
        ],
      );
    });

    tearDown(() {
      container.dispose();
    });

    group('initial state', () {
      test('should have default values', () {
        final state = container.read(videoEditorProvider);

        expect(
          state.isProcessing,
          false,
          reason: 'isProcessing should default to false',
        );
        expect(
          state.isSavingDraft,
          false,
          reason: 'isSavingDraft should default to false',
        );
        expect(
          state.allowAudioReuse,
          false,
          reason: 'allowAudioReuse should default to false',
        );
        expect(state.title, isEmpty, reason: 'title should default to empty');
        expect(
          state.description,
          isEmpty,
          reason: 'description should default to empty',
        );
        expect(state.tags, isEmpty, reason: 'tags should default to empty');
        expect(
          state.metadataLimitReached,
          false,
          reason: 'metadataLimitReached should default to false',
        );
        expect(
          state.finalRenderedClip,
          isNull,
          reason: 'finalRenderedClip should default to null',
        );
      });
    });

    group('reset', () {
      test(
        'mode reset preserves owned challenge; ordinary reset retires it',
        () async {
          final signer = SyntheticSigner();
          final auth = createMockAuthService(
            currentPublicKeyHex: signer.pubkey,
          );
          container.dispose();
          container = ProviderContainer(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(
                await SharedPreferences.getInstance(),
              ),
              authServiceProvider.overrideWithValue(auth),
            ],
          );
          final notifier = container.read(videoEditorProvider.notifier);
          final context = ChallengeRecordingContext(
            owner: signer.pubkey,
            generation: 'generation',
            definition: NostrEvent.fromJson(signer.definition()),
            recordingId: 'recording',
            clientTags: const [],
          );
          notifier.attachChallengeContext(context);
          await notifier.resetForRecorderMode(keepAutosavedDraft: true);
          expect(notifier.getActiveDraft().challengeContext, context);
          await notifier.reset(keepAutosavedDraft: true);
          expect(notifier.getActiveDraft().challengeContext, isNull);
        },
      );

      test('should reset all state to defaults', () async {
        // Modify some provider-owned state
        container
            .read(videoEditorProvider.notifier)
            .updateMetadata(title: 'Test Title');

        // Verify state changed
        var state = container.read(videoEditorProvider);
        expect(state.title, 'Test Title');

        // Reset
        await container.read(videoEditorProvider.notifier).reset();
        state = container.read(videoEditorProvider);

        expect(state.title, isEmpty, reason: 'title should reset to empty');
        expect(
          state.isProcessing,
          false,
          reason: 'isProcessing should reset to false',
        );
        expect(
          state.metadataLimitReached,
          false,
          reason: 'metadataLimitReached should reset to false',
        );
      });
    });

    group('updateMetadata hashtag extraction', () {
      test('extracts hashtag when # is typed before existing word', () {
        final notifier = container.read(videoEditorProvider.notifier);

        // First type "hello"
        notifier.updateMetadata(description: 'hello');
        expect(container.read(videoEditorProvider).tags, isEmpty);

        // Then insert # before "hello" to make "#hello"
        notifier.updateMetadata(description: '#hello');
        expect(container.read(videoEditorProvider).tags, contains('hello'));
      });

      test('extracts hashtag at end of description', () {
        final notifier = container.read(videoEditorProvider.notifier);

        notifier.updateMetadata(description: 'check out #flutter');
        expect(container.read(videoEditorProvider).tags, contains('flutter'));
      });

      test('extracts hashtag in middle of description', () {
        final notifier = container.read(videoEditorProvider.notifier);

        notifier.updateMetadata(description: 'check #dart today');
        expect(container.read(videoEditorProvider).tags, contains('dart'));
      });

      test('removes tag when # is deleted from description', () {
        final notifier = container.read(videoEditorProvider.notifier);

        notifier.updateMetadata(description: 'hello #world');
        expect(container.read(videoEditorProvider).tags, contains('world'));

        notifier.updateMetadata(description: 'hello world');
        expect(
          container.read(videoEditorProvider).tags,
          isNot(contains('world')),
        );
      });

      test('preserves manually added tags when description changes', () {
        final notifier = container.read(videoEditorProvider.notifier);

        // Manually add a tag
        notifier.updateMetadata(tags: {'manual'});
        expect(container.read(videoEditorProvider).tags, contains('manual'));

        // Change description - manual tag should persist
        notifier.updateMetadata(description: 'some text');
        expect(container.read(videoEditorProvider).tags, contains('manual'));
      });

      test('keeps a manually added tag when the caption types through its '
          'hashtag', () {
        final notifier = container.read(videoEditorProvider.notifier)
          ..updateMetadata(tags: {'cat'})
          ..updateMetadata(description: '#cat')
          ..updateMetadata(description: '#cats');

        expect(container.read(videoEditorProvider).tags, {'cat', 'cats'});

        notifier.updateMetadata(description: '');
        expect(container.read(videoEditorProvider).tags, {'cat'});
      });

      test('extracts hashtag from title field', () {
        final notifier = container.read(videoEditorProvider.notifier);

        notifier.updateMetadata(title: 'My #video title');
        expect(container.read(videoEditorProvider).tags, contains('video'));
      });

      test('stores caption hashtags in lowercase', () {
        final notifier = container.read(videoEditorProvider.notifier);

        notifier.updateMetadata(description: 'meet #FunnyDivines');
        expect(container.read(videoEditorProvider).tags, {'funnydivines'});
      });

      test('ignores a caption hashtag over the length limit', () {
        final notifier = container.read(videoEditorProvider.notifier);
        final pastedList = 'vine' * 20;

        notifier.updateMetadata(description: '#$pastedList #ok');
        expect(container.read(videoEditorProvider).tags, {'ok'});
      });

      test('keeps at most 10 hashtags from the caption', () {
        final notifier = container.read(videoEditorProvider.notifier);

        notifier.updateMetadata(
          description: [for (var i = 0; i < 12; i++) '#tag$i'].join(' '),
        );
        expect(container.read(videoEditorProvider).tags, hasLength(10));
      });

      test('normalizes manually edited tags', () {
        final notifier = container.read(videoEditorProvider.notifier);

        notifier.updateMetadata(tags: {'Manual', 'x' * 51});
        expect(container.read(videoEditorProvider).tags, {'manual'});
      });
    });

    group('updateMetadata description trimming and 64KB byte limit', () {
      test(
        'preserves descriptions longer than 1,000 characters within the 64KB '
        'limit',
        () {
          final notifier = container.read(videoEditorProvider.notifier);

          const emoji = '🎉';
          final longDescription = emoji * 1_500;

          notifier.updateMetadata(description: longDescription);
          final state = container.read(videoEditorProvider);

          expect(state.metadataLimitReached, isFalse);
          expect(state.description, equals(longDescription));
          expect(state.description.characters.length, 1_500);
        },
      );

      test('preserves short descriptions verbatim', () {
        final notifier = container.read(videoEditorProvider.notifier);

        notifier.updateMetadata(description: 'short text');
        expect(container.read(videoEditorProvider).description, 'short text');
      });

      test('trims surrounding whitespace', () {
        final notifier = container.read(videoEditorProvider.notifier);

        notifier.updateMetadata(description: '   hello world   ');
        expect(container.read(videoEditorProvider).description, 'hello world');
      });

      test(
        'keeps over-64KB description synchronized across subsequent title/tag '
        'edits and recovers once shortened',
        () {
          final notifier = container.read(videoEditorProvider.notifier);
          final atLimit = 'a' * VideoEditorConstants.maxMetadataBytes;
          final overLimit = 'b' * (VideoEditorConstants.maxMetadataBytes + 100);

          notifier.updateMetadata(description: 'old caption');
          expect(
            container.read(videoEditorProvider).metadataLimitReached,
            isFalse,
          );

          notifier.updateMetadata(description: atLimit);
          expect(
            container.read(videoEditorProvider).metadataLimitReached,
            isFalse,
          );
          expect(container.read(videoEditorProvider).description, atLimit);

          // Over-limit caption stays in state so subsequent title or tag edits
          // still evaluate the actual visible caption instead of reverting to
          // an older accepted value and falsely clearing metadataLimitReached.
          notifier.updateMetadata(description: overLimit);
          expect(
            container.read(videoEditorProvider).metadataLimitReached,
            isTrue,
          );
          expect(container.read(videoEditorProvider).description, overLimit);

          notifier.updateMetadata(title: 'edited title');
          expect(
            container.read(videoEditorProvider).metadataLimitReached,
            isTrue,
          );
          expect(
            container.read(videoEditorProvider).title,
            'edited title',
          );
          expect(container.read(videoEditorProvider).description, overLimit);

          notifier.updateMetadata(tags: const {'vine'});
          expect(
            container.read(videoEditorProvider).metadataLimitReached,
            isTrue,
          );
          expect(container.read(videoEditorProvider).description, overLimit);

          notifier.updateMetadata(description: 'shorter');
          expect(
            container.read(videoEditorProvider).metadataLimitReached,
            isFalse,
          );
          expect(container.read(videoEditorProvider).title, 'edited title');
          expect(container.read(videoEditorProvider).description, 'shorter');
        },
      );

      test(
        'fitsMetadataLimit accounts for hashtags extracted from description',
        () {
          final notifier = container.read(videoEditorProvider.notifier);
          // 6 bytes remain before 64KB; " #abc" adds 5 bytes to description
          // plus 3 bytes for the extracted tag "abc".
          final base = 'a' * (VideoEditorConstants.maxMetadataBytes - 6);
          notifier.updateMetadata(description: base);
          expect(
            container.read(videoEditorProvider).metadataLimitReached,
            isFalse,
          );

          // Plain 5-byte suffix fits within 64KB.
          expect(
            notifier.fitsMetadataLimit(description: '$base hello'),
            isTrue,
          );
          // Same 5-byte text with a hashtag (" #abc" = 5 description bytes +
          // 3 extracted tag bytes) exceeds 64KB.
          expect(
            notifier.fitsMetadataLimit(description: '$base #abc'),
            isFalse,
          );
        },
      );

      test(
        'counts distinct sticker hashtags against the 64KB budget in editor '
        'state, updateMetadata, and fitsMetadataLimit without dropping text',
        () {
          final notifier = container.read(videoEditorProvider.notifier);
          final exactLimit = 'a' * VideoEditorConstants.maxMetadataBytes;

          notifier.updateMetadata(description: exactLimit);
          expect(
            container.read(videoEditorProvider).metadataLimitReached,
            isFalse,
          );

          // Adding a distinct Hashtag sticker ("summer" = 6 bytes) pushes
          // combined metadata over 64KB while preserving the caption text.
          const sticker = SocialStickerData(
            kind: SocialStickerKind.hashtag,
            hashtag: 'summer',
          );
          final stickerLayer = WidgetLayer(
            widget: const SizedBox(),
            exportConfigs: WidgetLayerExportConfigs(
              id: 'sticker-1',
              meta: sticker.toMeta(),
            ),
          );
          notifier.updateEditorEditingParameters(
            CompleteParameters.fromMap(const {}).copyWith(
              layers: [stickerLayer],
            ),
          );

          final overState = container.read(videoEditorProvider);
          expect(overState.description, exactLimit);
          expect(overState.metadataLimitReached, isTrue);
          expect(notifier.fitsMetadataLimit(description: exactLimit), isFalse);

          // Shortening by 6 bytes brings caption + sticker hashtag back to
          // exactly 64KB and clears the warning.
          final trimmedToFit =
              'a' * (VideoEditorConstants.maxMetadataBytes - 6);
          expect(notifier.fitsMetadataLimit(description: trimmedToFit), isTrue);
          notifier.updateMetadata(description: trimmedToFit);
          expect(
            container.read(videoEditorProvider).metadataLimitReached,
            isFalse,
          );
        },
      );
    });

    group('caption mentions', () {
      const alice = CaptionMention(
        display: 'alice',
        pubkey:
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
        start: 3,
        end: 9,
      );

      test('recordCaptionMention keeps every pick in order', () {
        final notifier = container.read(videoEditorProvider.notifier)
          ..updateMetadata(description: 'hi @alice and @OG-AB')
          ..recordCaptionMention(alice);
        const ogab = CaptionMention(
          display: 'OG-AB',
          pubkey:
              'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb'
              'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
        );
        notifier.recordCaptionMention(ogab);

        expect(
          container.read(videoEditorProvider).captionMentions,
          equals([alice, ogab]),
        );
      });

      test('recordCaptionMention ignores an identical pick', () {
        container.read(videoEditorProvider.notifier)
          ..updateMetadata(description: 'hi @alice')
          ..recordCaptionMention(alice)
          ..recordCaptionMention(alice);

        expect(
          container.read(videoEditorProvider).captionMentions,
          equals([alice]),
        );
      });

      test('drops a mention once its handle is edited out of the caption', () {
        final notifier = container.read(videoEditorProvider.notifier)
          ..updateMetadata(description: 'hi @alice')
          ..recordCaptionMention(alice);
        expect(
          container.read(videoEditorProvider).captionMentions,
          isNotEmpty,
        );

        notifier.updateMetadata(description: 'hi there');

        expect(container.read(videoEditorProvider).captionMentions, isEmpty);
      });

      test('keeps a mention while its handle is still written', () {
        final notifier = container.read(videoEditorProvider.notifier)
          ..updateMetadata(description: 'hi @alice')
          ..recordCaptionMention(alice);

        notifier.updateMetadata(description: 'hello @alice, welcome');

        expect(
          container.read(videoEditorProvider).captionMentions,
          equals([alice]),
        );
      });

      test('carries picks into the draft it builds', () {
        container.read(videoEditorProvider.notifier)
          ..updateMetadata(description: 'hi @alice')
          ..recordCaptionMention(alice);

        final draft = container
            .read(videoEditorProvider.notifier)
            .getActiveDraft();

        expect(draft.captionMentions, equals([alice]));
      });
    });

    group('local audience', () {
      test('clears delivery time and keeps local status through autosave and edits', () {
        final notifier = container.read(videoEditorProvider.notifier);
        final scheduled = DateTime.utc(2030);
        notifier.setScheduledAt(scheduled);
        expect(notifier.getActiveDraft().scheduledAt, scheduled);

        notifier
          ..setLocalOnly(value: true)
          ..setScheduledAt(scheduled)
          ..updateMetadata(title: 'Local');
        final saved = notifier.getActiveDraft(isAutosave: true);
        expect(saved.isLocalOnly, isTrue);
        expect(saved.scheduledAt, isNull);
        expect(notifier.getActiveDraft(forPublish: true).isLocalOnly, isTrue);
        expect(container.read(videoEditorProvider).isValidToPost, isFalse);

        notifier.setLocalOnly(value: false);
        expect(notifier.getActiveDraft().publishStatus, PublishStatus.draft);
        expect(notifier.getActiveDraft().scheduledAt, isNull);
      });

      test('a post in progress cannot be relabelled as local', () {
        final notifier = container.read(videoEditorProvider.notifier)
          ..setPosting(value: true)
          ..setLocalOnly(value: true);
        expect(notifier.getActiveDraft().isLocalOnly, isFalse);
      });
    });

    group('setSeriesSelection', () {
      final series = ExistingVideoSeries(
        '30005:${testPubkeyFromSeed(1)}:series-dtag',
      );

      test('hands the chosen series to the draft it publishes', () {
        final notifier = container.read(videoEditorProvider.notifier)
          ..setSeriesSelection(series);

        expect(container.read(videoEditorProvider).seriesSelection, series);
        expect(notifier.getActiveDraft().seriesSelection, series);
        expect(
          notifier.getActiveDraft(isAutosave: true).seriesSelection,
          series,
        );
      });

      test('replaces the series and clears it with null', () {
        final notifier = container.read(videoEditorProvider.notifier)
          ..setSeriesSelection(series)
          ..setSeriesSelection(const NewVideoSeries(name: 'Shower thoughts'));

        expect(
          container.read(videoEditorProvider).seriesSelection,
          const NewVideoSeries(name: 'Shower thoughts'),
        );

        notifier.setSeriesSelection(null);

        expect(container.read(videoEditorProvider).seriesSelection, isNull);
        expect(notifier.getActiveDraft().seriesSelection, isNull);
      });
    });

    group('pickSeries', () {
      final kitchen = ExistingVideoSeries(
        '30005:${testPubkeyFromSeed(1)}:kitchen',
      );
      final travel = ExistingVideoSeries(
        '30005:${testPubkeyFromSeed(1)}:travel',
      );
      final tagsBySeries = {
        kitchen.coordinate: ['cooking', 'mine'],
        travel.coordinate: ['travel'],
      };
      late SeriesTagsForPost readTags;

      setUp(() async {
        readTags = (series) async =>
            tagsBySeries[series.coordinate] ?? const [];
        container.dispose();
        container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(
              await SharedPreferences.getInstance(),
            ),
            flashCheckServiceProvider.overrideWithValue(flashChecks),
            performanceMonitoringServiceProvider.overrideWithValue(
              performanceMonitor,
            ),
            seriesTagsForPostProvider.overrideWithValue(
              (series) => readTags(series),
            ),
          ],
        );
      });

      test(
        "fills in the series' tags beside the creator's own",
        () async {
          final notifier = container.read(videoEditorProvider.notifier)
            ..updateMetadata(tags: {'mine'});

          await notifier.pickSeries(kitchen);

          expect(container.read(videoEditorProvider).seriesSelection, kitchen);
          expect(container.read(videoEditorProvider).tags, {'mine', 'cooking'});
          expect(
            notifier.getActiveDraft().hashtags,
            containsAll(['mine', 'cooking']),
          );
        },
      );

      test(
        "takes the previous series' tags off when another is picked",
        () async {
          final notifier = container.read(videoEditorProvider.notifier)
            ..updateMetadata(tags: {'mine'});

          await notifier.pickSeries(kitchen);
          await notifier.pickSeries(travel);

          expect(container.read(videoEditorProvider).tags, {'mine', 'travel'});

          await notifier.pickSeries(null);

          expect(container.read(videoEditorProvider).tags, {'mine'});
        },
      );

      test(
        'keeps a tag the creator typed after the series filled it in',
        () async {
          final notifier = container.read(videoEditorProvider.notifier);

          await notifier.pickSeries(kitchen);
          expect(container.read(videoEditorProvider).tags, contains('cooking'));
          notifier.updateMetadata(description: 'Dinner #cooking');
          await notifier.pickSeries(travel);

          expect(container.read(videoEditorProvider).tags, {
            'cooking',
            'travel',
          });
        },
      );

      test(
        'counts caption tags as the creator’s after an untagged pick',
        () async {
          final notifier = container.read(videoEditorProvider.notifier);
          await notifier.pickSeries(kitchen);
          expect(
            container.read(videoEditorProvider).seriesTags,
            contains('cooking'),
          );
          notifier.updateMetadata(description: 'Dinner #cooking');

          await notifier.pickSeries(const NewVideoSeries(name: 'Meals'));

          final editor = container.read(videoEditorProvider);
          expect(editor.tags, {'cooking'});
          expect(editor.seriesTags, isEmpty);
        },
      );

      test('fills in the tags a new series gives its episodes', () async {
        final notifier = container.read(videoEditorProvider.notifier);

        await notifier.pickSeries(
          const NewVideoSeries(name: 'Road trip', tags: ['travel']),
        );

        expect(container.read(videoEditorProvider).tags, {'travel'});
      });

      test('drops tags that arrive after another pick', () async {
        final slowRead = Completer<List<String>>();
        readTags = (_) => slowRead.future;
        final notifier = container.read(videoEditorProvider.notifier);

        final picking = notifier.pickSeries(kitchen);
        await notifier.pickSeries(null);
        slowRead.complete(['cooking']);
        await picking;

        expect(container.read(videoEditorProvider).tags, isEmpty);
      });

      test('drops a first read when the same series is picked again', () async {
        final reads = [Completer<List<String>>(), Completer<List<String>>()];
        final pending = reads.iterator;
        readTags = (_) => (pending..moveNext()).current.future;
        final notifier = container.read(videoEditorProvider.notifier);

        final firstPick = notifier.pickSeries(kitchen);
        await notifier.pickSeries(null);
        final secondPick = notifier.pickSeries(kitchen);
        reads.first.complete(['cooking']);
        await firstPick;
        expect(container.read(videoEditorProvider).tags, isEmpty);
        reads.last.complete(['cooking']);
        await secondPick;
        expect(container.read(videoEditorProvider).tags, {'cooking'});

        await notifier.pickSeries(null);
        expect(container.read(videoEditorProvider).tags, isEmpty);
      });
    });

    group('setDraftId', () {
      test('should set the draft ID', () {
        const id = 'test-draft-id';
        container.read(videoEditorProvider.notifier).setDraftId(id);

        expect(id, container.read(videoEditorProvider.notifier).draftId);
      });
    });

    group('setInspiredByPeople', () {
      final npubA = NostrKeyUtils.encodePubKey('a' * 64);
      final npubB = NostrKeyUtils.encodePubKey('b' * 64);

      test('normalizes the picked list and keeps its order', () {
        container.read(videoEditorProvider.notifier).setInspiredByPeople([
          '  $npubA  ',
          '',
          npubB,
          npubA,
        ]);

        final state = container.read(videoEditorProvider);
        expect(state.inspiredByNpubs, equals([npubA, npubB]));
        // Position 0 is the creator the NIP-27 content line names.
        expect(state.inspiredByNpub, equals(npubA));
      });

      test('an empty list clears the credited creators', () {
        final notifier = container.read(videoEditorProvider.notifier)
          ..setInspiredByPeople([npubA]);
        expect(container.read(videoEditorProvider).inspiredByNpubs, [npubA]);

        notifier.setInspiredByPeople([]);

        final state = container.read(videoEditorProvider);
        expect(state.inspiredByNpubs, isEmpty);
        expect(state.inspiredByNpub, isNull);
      });

      test('crediting a creator drops an inspiring-video reference', () {
        // The two are alternative modes of the same attribution slot, so
        // picking a person replaces a video the audio-reuse flow set.
        final notifier = container.read(videoEditorProvider.notifier)
          ..setInspiredByVideo(
            InspiredByInfo(addressableId: '34236:${'c' * 64}:vine1'),
          );
        expect(container.read(videoEditorProvider).inspiredByVideo, isNotNull);

        notifier.setInspiredByPeople([npubA]);

        final state = container.read(videoEditorProvider);
        expect(state.inspiredByVideo, isNull);
        expect(state.inspiredByNpubs, equals([npubA]));
      });
    });

    group('audio render mapping', () {
      test('selected local import is rendered as file audio', () {
        final sound = AudioEvent.fromLocalImport(
          id: 'local_import_1700000000000',
          filePath: '/tmp/imported/snare.mp3',
          createdAt: 1700000000,
          title: 'snare',
          mimeType: 'audio/mpeg',
          duration: 2,
        );

        final track = audioTrackFromSoundForRender(sound);

        expect(track, isNotNull);
        expect(track!.audio.hasFile, isTrue);
        expect(track.audio.file?.path, equals('/tmp/imported/snare.mp3'));
        expect(track.audio.hasNetworkUrl, isFalse);
      });

      test('selected absolute-path url is rendered as file audio', () {
        final sound = AudioEvent(
          id: 'video_source_copy_3',
          pubkey: 'pk',
          createdAt: 1700000000,
          url: '/tmp/extracted/selected.m4a',
          duration: 3,
        );

        final track = audioTrackFromSoundForRender(sound);

        expect(track, isNotNull);
        expect(track!.audio.hasFile, isTrue);
        expect(track.audio.file?.path, equals('/tmp/extracted/selected.m4a'));
        expect(track.audio.hasNetworkUrl, isFalse);
      });

      test('selected sound without a resolvable source is skipped', () {
        final sound = AudioEvent(
          id: 'video_source_no_url',
          pubkey: 'pk',
          createdAt: 1700000000,
          duration: 3,
        );

        expect(audioTrackFromSoundForRender(sound), isNull);
      });

      test('selected sound without a known duration is skipped', () {
        final sound = AudioEvent(
          id: 'video_source_no_duration',
          pubkey: 'pk',
          createdAt: 1700000000,
          url: 'https://media.divine.video/abc',
        );

        expect(audioTrackFromSoundForRender(sound), isNull);
      });

      test(
        'selected sound with a start offset gets a valid composition window',
        () {
          final sound = AudioEvent(
            id: 'video_selected_offset',
            pubkey: 'pk',
            createdAt: 1700000000,
            url: 'https://media.divine.video/abc',
            duration: 6.533,
            startOffset: const Duration(milliseconds: 292),
          );

          final track = audioTrackFromSoundForRender(sound);

          // Regression: previously startTime=startOffset and endTime=null
          // produced an invalid [0.292s, 0.0s] window the native renderer
          // dropped with "no time remaining in composition".
          expect(track, isNotNull);
          expect(track!.startTime, equals(Duration.zero));
          expect(track.endTime, equals(const Duration(milliseconds: 6533)));
          expect(
            track.audioStartTime,
            equals(const Duration(milliseconds: 292)),
          );
          // Null = play to file end, clipped by the composition window.
          expect(track.audioEndTime, isNull);
        },
      );

      test(
        'meta network original sound renders with its composition window and '
        'plays to file end',
        () {
          final event = AudioEvent(
            id: 'video_source_copy_1',
            pubkey: 'pk',
            createdAt: 1700000000,
            url: 'https://media.divine.video/abc123',
            duration: 6.533,
            startOffset: const Duration(milliseconds: 292),
            endTime: const Duration(milliseconds: 3966),
          );

          final track = audioTrackFromMetaForRender(event);

          expect(track, isNotNull);
          expect(track!.audio.hasNetworkUrl, isTrue);
          expect(
            track.audioStartTime,
            equals(const Duration(milliseconds: 292)),
          );
          // Null = play to the end of the file; the composition window clips
          // it. (Previously startOffset + full length overran the file end.)
          expect(track.audioEndTime, isNull);
          expect(track.startTime, equals(Duration.zero));
          expect(track.endTime, equals(const Duration(milliseconds: 3966)));
        },
      );

      test(
        'meta track with an invalid window plays across the whole video',
        () {
          // A sound added before its duration was known persists endTime=0.
          final event = AudioEvent(
            id: 'video_source_no_window',
            pubkey: 'pk',
            createdAt: 1700000000,
            url: 'https://media.divine.video/abc123',
            startOffset: const Duration(milliseconds: 100),
          );

          final track = audioTrackFromMetaForRender(event);

          expect(track, isNotNull);
          // Both null = play for the entire video, instead of an invalid
          // zero-length [start, 0] window the native renderer would drop.
          expect(track!.startTime, isNull);
          expect(track.endTime, isNull);
          expect(
            track.audioStartTime,
            equals(const Duration(milliseconds: 100)),
          );
          expect(track.audioEndTime, isNull);
        },
      );

      test('meta absolute-path url renders as file audio', () {
        final event = AudioEvent(
          id: 'video_source_copy_2',
          pubkey: 'pk',
          createdAt: 1700000000,
          url: '/tmp/extracted/original.m4a',
          duration: 3,
        );

        final track = audioTrackFromMetaForRender(event);

        expect(track, isNotNull);
        expect(track!.audio.hasFile, isTrue);
        expect(track.audio.file?.path, equals('/tmp/extracted/original.m4a'));
      });

      test('meta local import renders as file audio', () {
        final event = AudioEvent.fromLocalImport(
          id: 'local_import_1700000000000',
          filePath: '/tmp/imported/beat.mp3',
          createdAt: 1700000000,
          title: 'beat',
          mimeType: 'audio/mpeg',
          duration: 4,
        );

        final track = audioTrackFromMetaForRender(event);

        expect(track, isNotNull);
        expect(track!.audio.hasFile, isTrue);
        expect(track.audio.file?.path, equals('/tmp/imported/beat.mp3'));
      });

      test('meta track without a resolvable source is skipped', () {
        final event = AudioEvent(
          id: 'video_source_no_url',
          pubkey: 'pk',
          createdAt: 1700000000,
        );

        expect(audioTrackFromMetaForRender(event), isNull);
      });
    });

    group('setProcessing', () {
      test('sets isProcessing to true', () {
        container.read(videoEditorProvider.notifier).setProcessing(true);

        expect(container.read(videoEditorProvider).isProcessing, isTrue);
      });

      test('sets isProcessing to false', () {
        container.read(videoEditorProvider.notifier).setProcessing(true);
        container.read(videoEditorProvider.notifier).setProcessing(false);

        expect(container.read(videoEditorProvider).isProcessing, isFalse);
      });

      test('is no-op when value unchanged', () {
        final stateBefore = container.read(videoEditorProvider);

        container.read(videoEditorProvider.notifier).setProcessing(false);

        expect(
          identical(container.read(videoEditorProvider), stateBefore),
          isTrue,
        );
      });
    });

    group('flash check', () {
      const flagged = ClipFlashCheck(kind: FlashKind.general);

      DivineVideoClip renderedClip([ClipFlashCheck? check]) => DivineVideoClip(
        id: 'rendered',
        video: EditorVideo.file('/docs/rendered.mp4'),
        duration: const Duration(seconds: 2),
        recordedAt: DateTime(2026),
        targetAspectRatio: .vertical,
        originalAspectRatio: 9 / 16,
        flashCheck: check,
      );

      tearDown(() {
        VideoEditorRenderService.renderVideoToClipOverride = null;
      });

      test('measures a finished render and keeps the result on it', () async {
        final rendered = renderedClip();
        container
            .read(clipManagerProvider.notifier)
            .addClip(
              limitClipDuration: false,
              video: EditorVideo.file('/docs/clip.mp4'),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
              duration: const Duration(seconds: 2),
            );
        VideoEditorRenderService.renderVideoToClipOverride = ({
          required clips,
          required editorStateHistory,
          parameters,
          taskId,
          maxOutputDuration,
        }) async => (rendered, null);
        final pending = flashChecks.pending = Completer();

        await container.read(videoEditorProvider.notifier).startRenderVideo();

        expect(flashChecks.measured, [same(rendered.video)]);
        expect(
          container.read(videoEditorProvider).requiredContentWarnings,
          isEmpty,
        );

        pending.complete(flagged);
        await pumpEventQueue();

        final state = container.read(videoEditorProvider);
        expect(state.finalRenderedClip?.flashCheck, flagged);
        expect(state.requiredContentWarnings, {ContentLabel.flashingLights});
      });

      test('measures a restored render once Post details opens it', () async {
        final notifier = container.read(videoEditorProvider.notifier);
        final restored = renderedClip();
        notifier.state = notifier.state.copyWith(finalRenderedClip: restored);

        await notifier.startRenderVideo();

        expect(flashChecks.measured, [same(restored.video)]);
      });

      test('leaves a render with a current check alone', () async {
        final notifier = container.read(videoEditorProvider.notifier);
        notifier.state = notifier.state.copyWith(
          finalRenderedClip: renderedClip(flagged),
        );

        await notifier.startRenderVideo();

        expect(flashChecks.measured, isEmpty);
      });

      test('measures a render once while its check runs', () async {
        final notifier = container.read(videoEditorProvider.notifier);
        notifier.state = notifier.state.copyWith(
          finalRenderedClip: renderedClip(),
        );
        flashChecks.pending = Completer();

        await notifier.startRenderVideo();
        await notifier.startRenderVideo();

        expect(flashChecks.measured, hasLength(1));
      });

      test('drops the result once the render is thrown away', () async {
        final notifier = container.read(videoEditorProvider.notifier);
        notifier.state = notifier.state.copyWith(
          finalRenderedClip: renderedClip(),
        );
        final pending = flashChecks.pending = Completer();
        await notifier.startRenderVideo();
        expect(flashChecks.cancellations.single(), isFalse);

        notifier.state = notifier.state.copyWith(clearFinalRenderedClip: true);
        expect(flashChecks.cancellations.single(), isTrue);

        pending.complete(flagged);
        await pumpEventQueue();
        expect(container.read(videoEditorProvider).finalRenderedClip, isNull);
      });

      test(
        'keeps the result off a render that replaced the measured one',
        () async {
          final notifier = container.read(videoEditorProvider.notifier);
          notifier.state = notifier.state.copyWith(
            finalRenderedClip: renderedClip(),
          );
          final pending = flashChecks.pending = Completer();
          await notifier.startRenderVideo();

          final replacement = renderedClip();
          notifier.state = notifier.state.copyWith(
            finalRenderedClip: replacement,
          );
          pending.complete(flagged);
          await pumpEventQueue();

          final render = container.read(videoEditorProvider).finalRenderedClip;
          expect(render?.video, same(replacement.video));
          expect(render?.flashCheck, isNull);
        },
      );

      test('keeps the effect warning when the check fails', () async {
        final notifier = container.read(videoEditorProvider.notifier);
        notifier.state = notifier.state.copyWith(
          editorEditingParameters:
              CompleteParameters.fromMap(
                const <String, dynamic>{},
              ).copyWith(
                meta: {
                  VideoEditorConstants.effectsStateHistoryKey: [
                    const VideoEffect.strobe().toMap(),
                  ],
                },
              ),
          finalRenderedClip: renderedClip(),
        );
        final pending = flashChecks.pending = Completer();
        await notifier.startRenderVideo();

        pending.completeError(PlatformException(code: 'DECODE'));
        await pumpEventQueue();

        final state = container.read(videoEditorProvider);
        expect(state.finalRenderedClip, isNotNull);
        expect(state.finalRenderedClip?.flashCheck, isNull);
        expect(state.requiredContentWarnings, {ContentLabel.flashingLights});
      });
    });

    group('startRenderVideo', () {
      tearDown(() {
        VideoEditorRenderService.renderVideoToClipOverride = null;
      });

      test('resets isProcessing to false when finalRenderedClip '
          'already exists', () async {
        final notifier = container.read(videoEditorProvider.notifier);

        // Simulate the UI calling setProcessing(true) before render
        notifier.setProcessing(true);
        expect(
          container.read(videoEditorProvider).isProcessing,
          isTrue,
          reason: 'isProcessing should be true before startRenderVideo',
        );

        // Set finalRenderedClip on the notifier state to simulate
        // a previously completed render
        notifier.state = notifier.state.copyWith(
          finalRenderedClip: DivineVideoClip(
            id: 'already-rendered',
            video: EditorVideo.file('/docs/rendered.mp4'),
            duration: const Duration(seconds: 5),
            recordedAt: DateTime.now(),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          ),
        );

        // Call startRenderVideo — should early-return and reset
        // isProcessing to false
        await notifier.startRenderVideo();

        expect(
          container.read(videoEditorProvider).isProcessing,
          isFalse,
          reason:
              'isProcessing should be false after early return '
              'when finalRenderedClip already exists',
        );
      });

      /// A session holding one take still waiting on its recorded key, whose
      /// bake keys it or fails as [bakeFails] says.
      Future<ProviderContainer> containerWithPendingTake({
        required bool bakeFails,
        bool bakeWritesBack = false,
      }) async {
        final database = AppDatabase.test(NativeDatabase.memory());
        addTearDown(database.close);
        final pendingContainer = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(
              await SharedPreferences.getInstance(),
            ),
            performanceMonitoringServiceProvider.overrideWithValue(
              _RecordingPerformanceMonitor(),
            ),
            databaseProvider.overrideWithValue(database),
            clipManagerProvider.overrideWith(
              () => _BakingClipManager(
                fails: bakeFails,
                writesBack: bakeWritesBack,
              ),
            ),
          ],
        );
        addTearDown(pendingContainer.dispose);
        pendingContainer
            .read(clipManagerProvider.notifier)
            .addClip(
              limitClipDuration: false,
              video: EditorVideo.file('/docs/raw.mp4'),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
              duration: const Duration(seconds: 2),
              captureChromaKey: const ClipChromaKey(
                key: ChromaKey.greenScreen(),
              ),
            );
        return pendingContainer;
      }

      test('exports a take still waiting on its recorded key keyed', () async {
        final pendingContainer = await containerWithPendingTake(
          bakeFails: false,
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
              return (clips.single, null);
            };

        await pendingContainer
            .read(videoEditorProvider.notifier)
            .startRenderVideo();

        expect(rendered?.single.video?.file?.path, '/docs/keyed.mp4');
      });

      test('settles when the export writes back the bake it made', () async {
        final pendingContainer = await containerWithPendingTake(
          bakeFails: false,
          bakeWritesBack: true,
        );
        var renders = 0;
        VideoEditorRenderService.renderVideoToClipOverride =
            ({
              required clips,
              required editorStateHistory,
              parameters,
              taskId,
              maxOutputDuration,
            }) async {
              renders++;
              return (
                DivineVideoClip(
                  id: 'rendered-$renders',
                  video: EditorVideo.file('/docs/rendered-$renders.mp4'),
                  duration: const Duration(seconds: 2),
                  recordedAt: DateTime.now(),
                  targetAspectRatio: .vertical,
                  originalAspectRatio: 9 / 16,
                ),
                null,
              );
            };

        await pendingContainer
            .read(videoEditorProvider.notifier)
            .startRenderVideo();
        await pumpEventQueue();

        final state = pendingContainer.read(videoEditorProvider);
        expect(state.finalRenderedClip, isNotNull);
        expect(state.isProcessing, isFalse);
        expect(renders, lessThanOrEqualTo(2));
      });

      test(
        'does not export a take whose recorded key failed to bake',
        () async {
          final pendingContainer = await containerWithPendingTake(
            bakeFails: true,
          );
          var rendered = false;
          VideoEditorRenderService.renderVideoToClipOverride =
              ({
                required clips,
                required editorStateHistory,
                parameters,
                taskId,
                maxOutputDuration,
              }) async {
                rendered = true;
                return (clips.single, null);
              };

          await pendingContainer
              .read(videoEditorProvider.notifier)
              .startRenderVideo();

          expect(rendered, isFalse);
          expect(
            pendingContainer.read(videoEditorProvider).finalRenderedClip,
            isNull,
          );
        },
      );

      test('sets finalRenderedClip when render completes', () async {
        final notifier = container.read(videoEditorProvider.notifier);

        container
            .read(clipManagerProvider.notifier)
            .addClip(
              limitClipDuration: false,
              video: EditorVideo.file('/docs/clip.mp4'),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
              duration: const Duration(seconds: 2),
            );

        final renderedClip = DivineVideoClip(
          id: 'rendered',
          video: EditorVideo.file('/docs/rendered.mp4'),
          duration: const Duration(seconds: 2),
          recordedAt: DateTime.now(),
          targetAspectRatio: .vertical,
          originalAspectRatio: 9 / 16,
        );

        VideoEditorRenderService.renderVideoToClipOverride = ({
          required clips,
          required editorStateHistory,
          parameters,
          taskId,
          maxOutputDuration,
        }) async => (renderedClip, null);

        await notifier.startRenderVideo();

        final state = container.read(videoEditorProvider);
        expect(state.finalRenderedClip, equals(renderedClip));
        expect(state.isProcessing, isFalse);
      });

      test('flags renderFailed and clears isProcessing when render returns '
          'null (#6058)', () async {
        final notifier = container.read(videoEditorProvider.notifier);

        container
            .read(clipManagerProvider.notifier)
            .addClip(
              limitClipDuration: false,
              video: EditorVideo.file('/docs/clip.mp4'),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
              duration: const Duration(seconds: 2),
            );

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

        await notifier.startRenderVideo();

        final state = container.read(videoEditorProvider);
        expect(state.isProcessing, isFalse);
        expect(state.finalRenderedClip, isNull);
        // A render that produced no video is the primary way a genuine failure
        // surfaces the retry overlay — a regression that drops this flag would
        // leave the user stuck with no way to retry (#6058).
        expect(
          state.renderFailed,
          isTrue,
          reason: 'a failed render surfaces the retry affordance',
        );
        expect(
          state.renderFailureReason,
          VideoRenderFailureReason.nativeRender,
        );
      });

      test('keeps the reason of a render that hit a full disk, and drops it '
          'once a retry starts (#7125)', () async {
        final notifier = container.read(videoEditorProvider.notifier);

        container
            .read(clipManagerProvider.notifier)
            .addClip(
              limitClipDuration: false,
              video: EditorVideo.file('/docs/clip.mp4'),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
              duration: const Duration(seconds: 2),
            );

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

        await notifier.startRenderVideo();

        final failed = container.read(videoEditorProvider);
        expect(failed.renderFailed, isTrue);
        expect(
          failed.renderFailureReason,
          VideoRenderFailureReason.insufficientStorage,
          reason: 'the overlay needs the reason to ask for space, not a retry',
        );

        // The retry throws something unclassified; the stale storage reason
        // must not survive into the new failure.
        VideoEditorRenderService.renderVideoToClipOverride = ({
          required clips,
          required editorStateHistory,
          parameters,
          taskId,
          maxOutputDuration,
        }) async => throw Exception('proof step hung');

        await notifier.startRenderVideo();

        final retried = container.read(videoEditorProvider);
        expect(retried.renderFailed, isTrue);
        expect(retried.renderFailureReason, isNull);
      });

      test('keeps a still fallback for the current export only', () async {
        final notifier = container.read(videoEditorProvider.notifier);
        container
            .read(clipManagerProvider.notifier)
            .addClip(
              limitClipDuration: false,
              video: EditorVideo.file('/docs/clip.mp4'),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
              duration: const Duration(seconds: 2),
            );
        final renderedClip = DivineVideoClip(
          id: 'rendered-with-still-sticker',
          video: EditorVideo.file('/docs/rendered.mp4'),
          duration: const Duration(seconds: 2),
          recordedAt: DateTime(2026),
          targetAspectRatio: .vertical,
          originalAspectRatio: 9 / 16,
        );
        const proof = '{"manifest":"rendered-with-still-sticker"}';
        var renders = 0;
        VideoEditorRenderService.renderVideoToClipOverride =
            ({
              required clips,
              required editorStateHistory,
              maxOutputDuration,
              parameters,
              taskId,
            }) async {
              if (renders++ == 0) {
                throw const StickersUnavailableException([animatedTestSticker]);
              }
              return (renderedClip, proof);
            };

        await notifier.startRenderVideo();
        expect(container.read(videoEditorProvider).unavailableStickers, [
          animatedTestSticker,
        ]);

        await notifier.renderWithStillStickers();
        expect(container.read(videoEditorProvider).stillStickers, {
          animatedTestSticker.assetPath,
        });
        expect(
          container.read(videoEditorProvider).finalRenderedClip,
          renderedClip,
        );
        expect(notifier.getActiveDraft().finalRenderedClip, isNull);
        expect(notifier.getActiveDraft().proofManifestJson, isNull);
        expect(
          notifier.getActiveDraft(isAutosave: true).finalRenderedClip,
          isNull,
        );
        final publishDraft = notifier.getActiveDraft(forPublish: true);
        expect(publishDraft.finalRenderedClip, renderedClip);
        expect(publishDraft.proofManifestJson, proof);

        notifier.updateEditorEditingParameters(CompleteParameters.fromMap({}));
        expect(container.read(videoEditorProvider).stillStickers, isEmpty);
      });

      test('leaves a look out of the current export only', () async {
        final notifier = container.read(videoEditorProvider.notifier);
        container
            .read(clipManagerProvider.notifier)
            .addClip(
              limitClipDuration: false,
              video: EditorVideo.file('/docs/clip.mp4'),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
              duration: const Duration(seconds: 2),
            );
        final tableHash = 'a' * 64;
        final edits = CompleteParameters.fromMap(const {}).copyWith(
          meta: {
            VideoEditorConstants.effectsStateHistoryKey: [
              EditorVideoEffect.of(
                id: 'sunset',
                type: const EditorEffectType.custom('divine.remoteLook.sunset'),
                intensity: 1,
                remoteLook: RemoteLook(version: 1, tableHash: tableHash),
              ).toMap(),
            ],
          },
        );
        notifier.updateEditorEditingParameters(edits);
        final renderedClip = DivineVideoClip(
          id: 'rendered-without-look',
          video: EditorVideo.file('/docs/rendered.mp4'),
          duration: const Duration(seconds: 2),
          recordedAt: DateTime(2026),
          targetAspectRatio: .vertical,
          originalAspectRatio: 9 / 16,
        );
        VideoEditorRenderService.renderVideoToClipOverride =
            ({
              required clips,
              required editorStateHistory,
              maxOutputDuration,
              parameters,
              taskId,
            }) async {
              if (parameters!.customVideoEffectsFromCompleteMeta.isNotEmpty) {
                throw LooksUnavailableException({tableHash});
              }
              return (renderedClip, null);
            };

        await notifier.startRenderVideo();
        final failed = container.read(videoEditorProvider);
        expect(
          failed.renderFailureReason,
          VideoRenderFailureReason.lookUnavailable,
        );
        expect(failed.unavailableLooks, {tableHash});

        await notifier.renderWithoutLooks();
        expect(
          container.read(videoEditorProvider).finalRenderedClip,
          renderedClip,
        );
        expect(notifier.getActiveDraft().finalRenderedClip, isNull);
        expect(
          notifier.getActiveDraft(forPublish: true).finalRenderedClip,
          renderedClip,
        );

        notifier.updateEditorEditingParameters(edits);
        final edited = container.read(videoEditorProvider);
        expect(edited.leftOutLooks, isEmpty);
        expect(edited.finalRenderedClip, isNull);
      });

      test(
        'canceling a still fallback before encoding keeps it from starting',
        () async {
          final notifier = container.read(videoEditorProvider.notifier);
          container
              .read(clipManagerProvider.notifier)
              .addClip(
                limitClipDuration: false,
                video: EditorVideo.file('/docs/clip.mp4'),
                targetAspectRatio: .vertical,
                originalAspectRatio: 9 / 16,
                duration: const Duration(seconds: 2),
              );
          notifier.updateEditorEditingParameters(
            CompleteParameters.fromMap({}).copyWith(
              capturedLayers: [
                ExportedLayer(
                  layer: WidgetLayer(
                    widget: const SizedBox(),
                    meta: animatedTestSticker.toJson(),
                  ),
                  bytes: stillTestStickerBytes,
                  logicalSize: const Size(2, 1),
                ),
              ],
            ),
          );
          var renders = 0;
          VideoEditorRenderService.renderVideoToClipOverride =
              ({
                required clips,
                required editorStateHistory,
                maxOutputDuration,
                parameters,
                taskId,
              }) async {
                renders++;
                throw const StickersUnavailableException([animatedTestSticker]);
              };

          await notifier.startRenderVideo();
          final retry = notifier.renderWithStillStickers();
          await notifier.cancelRenderVideo();
          await retry;

          expect(renders, 1);
          expect(container.read(videoEditorProvider).isProcessing, isFalse);
        },
      );

      test('flags renderFailed and clears isProcessing when render throws, '
          'then a retry re-renders (#6058)', () async {
        final notifier = container.read(videoEditorProvider.notifier);

        container
            .read(clipManagerProvider.notifier)
            .addClip(
              limitClipDuration: false,
              video: EditorVideo.file('/docs/clip.mp4'),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
              duration: const Duration(seconds: 2),
            );

        VideoEditorRenderService.renderVideoToClipOverride = ({
          required clips,
          required editorStateHistory,
          parameters,
          taskId,
          maxOutputDuration,
        }) async => throw Exception('C2PA network failure'); // hung proof

        await notifier.startRenderVideo();

        final failed = container.read(videoEditorProvider);
        expect(failed.isProcessing, isFalse);
        expect(
          failed.renderFailed,
          isTrue,
          reason: 'a failed render surfaces the retry affordance',
        );
        expect(failed.finalRenderedClip, isNull);

        // Retry: the render now succeeds and the failure state clears.
        final renderedClip = DivineVideoClip(
          id: 'rendered-after-retry',
          video: EditorVideo.file('/docs/rendered.mp4'),
          duration: const Duration(seconds: 2),
          recordedAt: DateTime.now(),
          targetAspectRatio: .vertical,
          originalAspectRatio: 9 / 16,
        );
        VideoEditorRenderService.renderVideoToClipOverride = ({
          required clips,
          required editorStateHistory,
          parameters,
          taskId,
          maxOutputDuration,
        }) async => (renderedClip, null);

        await notifier.startRenderVideo();

        final retried = container.read(videoEditorProvider);
        expect(retried.renderFailed, isFalse);
        expect(retried.isProcessing, isFalse);
        expect(retried.finalRenderedClip, equals(renderedClip));
      });

      test('discards stale render when a newer render was started', () async {
        final notifier = container.read(videoEditorProvider.notifier);

        container
            .read(clipManagerProvider.notifier)
            .addClip(
              limitClipDuration: false,
              video: EditorVideo.file('/docs/clip.mp4'),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
              duration: const Duration(seconds: 2),
            );

        final slowCompleter = Completer<(DivineVideoClip, String?)>();
        final fastCompleter = Completer<(DivineVideoClip, String?)>();

        var callCount = 0;
        VideoEditorRenderService.renderVideoToClipOverride =
            ({
              required clips,
              required editorStateHistory,
              parameters,
              taskId,
              maxOutputDuration,
            }) {
              callCount++;
              // First call = slow render, second call = fast render
              return callCount == 1
                  ? slowCompleter.future
                  : fastCompleter.future;
            };

        final staleClip = DivineVideoClip(
          id: 'stale',
          video: EditorVideo.file('/docs/stale.mp4'),
          duration: const Duration(seconds: 2),
          recordedAt: DateTime.now(),
          targetAspectRatio: .vertical,
          originalAspectRatio: 9 / 16,
        );
        final freshClip = DivineVideoClip(
          id: 'fresh',
          video: EditorVideo.file('/docs/fresh.mp4'),
          duration: const Duration(seconds: 3),
          recordedAt: DateTime.now(),
          targetAspectRatio: .vertical,
          originalAspectRatio: 9 / 16,
        );

        // Start first (slow) render
        final render1 = notifier.startRenderVideo();
        // Start second (fast) render — increments _renderGeneration
        final render2 = notifier.startRenderVideo();

        expect(callCount, equals(2));

        // Fast render completes first
        fastCompleter.complete((freshClip, null));
        await render2;

        // Slow render completes after — should be discarded
        slowCompleter.complete((staleClip, null));
        await render1;

        final state = container.read(videoEditorProvider);
        expect(
          state.finalRenderedClip?.id,
          equals('fresh'),
          reason:
              'should keep the result from the latest render, '
              'not the stale one',
        );
      });

      test('stale render does not reset isProcessing', () async {
        final notifier = container.read(videoEditorProvider.notifier);

        container
            .read(clipManagerProvider.notifier)
            .addClip(
              limitClipDuration: false,
              video: EditorVideo.file('/docs/clip.mp4'),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
              duration: const Duration(seconds: 2),
            );

        final slowCompleter = Completer<(DivineVideoClip, String?)>();
        final fastCompleter = Completer<(DivineVideoClip, String?)>();

        var callCount = 0;
        VideoEditorRenderService.renderVideoToClipOverride =
            ({
              required clips,
              required editorStateHistory,
              parameters,
              taskId,
              maxOutputDuration,
            }) {
              callCount++;
              return callCount == 1
                  ? slowCompleter.future
                  : fastCompleter.future;
            };

        // Start first (slow) render
        final render1 = notifier.startRenderVideo();
        // Start second render — will fail
        final render2 = notifier.startRenderVideo();

        // Second render produces no video (simulating a native failure)
        fastCompleter.completeError(
          const VideoRenderFailedException(
            VideoRenderFailureReason.nativeRender,
          ),
        );
        await render2;

        // isProcessing should be false after the latest render failed
        expect(container.read(videoEditorProvider).isProcessing, isFalse);

        // Now the stale render completes — should be silently
        // discarded without touching state
        final staleClip = DivineVideoClip(
          id: 'stale',
          video: EditorVideo.file('/docs/stale.mp4'),
          duration: const Duration(seconds: 2),
          recordedAt: DateTime.now(),
          targetAspectRatio: .vertical,
          originalAspectRatio: 9 / 16,
        );
        slowCompleter.complete((staleClip, null));
        await render1;

        expect(
          container.read(videoEditorProvider).finalRenderedClip,
          isNull,
          reason:
              'stale render result must not set '
              'finalRenderedClip',
        );
      });

      test('passes draftId as taskId to render service', () async {
        final notifier = container.read(videoEditorProvider.notifier);

        container
            .read(clipManagerProvider.notifier)
            .addClip(
              limitClipDuration: false,
              video: EditorVideo.file('/docs/clip.mp4'),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
              duration: const Duration(seconds: 2),
            );

        notifier.setDraftId('my-draft-123');

        String? capturedTaskId;
        VideoEditorRenderService.renderVideoToClipOverride =
            ({
              required clips,
              required editorStateHistory,
              parameters,
              taskId,
              maxOutputDuration,
            }) async {
              capturedTaskId = taskId;
              throw const VideoRenderFailedException(
                VideoRenderFailureReason.nativeRender,
              );
            };

        await notifier.startRenderVideo();

        expect(
          capturedTaskId,
          equals('my-draft-123'),
          reason: 'draftId should be used as the render taskId',
        );
      });

      test('uses autoSaveId as taskId when no draftId is set', () async {
        final notifier = container.read(videoEditorProvider.notifier);

        container
            .read(clipManagerProvider.notifier)
            .addClip(
              limitClipDuration: false,
              video: EditorVideo.file('/docs/clip.mp4'),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
              duration: const Duration(seconds: 2),
            );

        String? capturedTaskId;
        VideoEditorRenderService.renderVideoToClipOverride =
            ({
              required clips,
              required editorStateHistory,
              parameters,
              taskId,
              maxOutputDuration,
            }) async {
              capturedTaskId = taskId;
              throw const VideoRenderFailedException(
                VideoRenderFailureReason.nativeRender,
              );
            };

        await notifier.startRenderVideo();

        expect(
          capturedTaskId,
          equals(VideoEditorConstants.autoSaveId),
          reason:
              'should fall back to autoSaveId when '
              'no draftId is set',
        );
      });

      // #8488: a native call in the render chain can hang — the platform
      // channel neither returns nor throws, so the awaiting coroutine stays
      // suspended and every `catch`/`finally` that would reset the flags is
      // unreachable. Without a bound the editor sits on a 0% spinner with Post
      // disabled forever, and the retry overlay that already exists is never
      // shown.
      test('surfaces a failure when the render never settles', () {
        fakeAsync((async) {
          final notifier = container.read(videoEditorProvider.notifier);
          container
              .read(clipManagerProvider.notifier)
              .addClip(
                limitClipDuration: false,
                video: EditorVideo.file('/docs/clip.mp4'),
                targetAspectRatio: .vertical,
                originalAspectRatio: 9 / 16,
                duration: const Duration(seconds: 2),
              );

          // Never completes and never throws — a hung native call.
          final hung = Completer<(DivineVideoClip, String?)>();
          VideoEditorRenderService.renderVideoToClipOverride = ({
            required clips,
            required editorStateHistory,
            parameters,
            taskId,
            maxOutputDuration,
          }) => hung.future;

          unawaited(notifier.startRenderVideo());
          async.flushMicrotasks();

          expect(
            container.read(videoEditorProvider).isProcessing,
            isTrue,
            reason: 'the render is in flight',
          );

          async.elapse(VideoEditorConstants.renderWatchdogTimeout);
          async.flushMicrotasks();

          final state = container.read(videoEditorProvider);
          expect(
            state.isProcessing,
            isFalse,
            reason: 'a render that cannot finish must stop reporting progress',
          );
          expect(
            state.renderFailed,
            isTrue,
            reason: 'the retry overlay is the only way out of a hung render',
          );
          expect(
            state.isValidToPost,
            isFalse,
            reason: 'there is no rendered clip to post',
          );
        });
      });
    });

    group('c2paSigningFailedFor (#6058)', () {
      String proofJson({String? c2paManifestId}) => jsonEncode(
        NativeProofData(
          videoHash: 'hash',
          c2paManifestId: c2paManifestId,
        ).toJson(),
      );

      test('is false when signing is not configured (CI / unconfigured)', () {
        expect(
          VideoEditorNotifier.c2paSigningFailedFor(
            signingConfigured: false,
            proofManifestJson: proofJson(),
          ),
          isFalse,
        );
      });

      test('is true when configured but the proof has no C2PA manifest', () {
        expect(
          VideoEditorNotifier.c2paSigningFailedFor(
            signingConfigured: true,
            proofManifestJson: proofJson(),
          ),
          isTrue,
        );
      });

      test('is true when configured and there is no proof at all', () {
        expect(
          VideoEditorNotifier.c2paSigningFailedFor(
            signingConfigured: true,
            proofManifestJson: null,
          ),
          isTrue,
        );
      });

      test(
        'is false when configured and the proof carries a C2PA manifest',
        () {
          expect(
            VideoEditorNotifier.c2paSigningFailedFor(
              signingConfigured: true,
              proofManifestJson: proofJson(c2paManifestId: 'urn:c2pa:abc'),
            ),
            isFalse,
          );
        },
      );

      test('is false for footage without a camera proof (#9893)', () {
        // Left unsigned on purpose; a retry would refuse to sign it again.
        expect(
          VideoEditorNotifier.c2paSigningFailedFor(
            signingConfigured: true,
            proofManifestJson: jsonEncode(
              const NativeProofData(
                videoHash: 'hash',
                unattestedSources: true,
              ).toJson(),
            ),
          ),
          isFalse,
        );
      });
    });

    group('c2paSigningTokenMissingProvider', () {
      test('reflects whether the build carries a signing token', () {
        expect(
          container.read(c2paSigningTokenMissingProvider),
          equals(!C2paSigningService.hasSigningToken),
        );
      });
    });

    group('copyWith clearFinalRenderedClip (#6058)', () {
      test(
        'drops renderFailed and c2paSigningFailed when the clip is cleared',
        () {
          final rendered = DivineVideoClip(
            id: 'rendered',
            video: EditorVideo.file('/docs/rendered.mp4'),
            duration: const Duration(seconds: 3),
            recordedAt: DateTime.now(),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          );
          final failed = VideoEditorProviderState(
            renderFailed: true,
            c2paSigningFailed: true,
            finalRenderedClip: rendered,
          );

          // invalidateFinalRenderedClip clears the clip on every post-render
          // edit; a stuck failure/prompt over a clip that no longer exists must
          // not survive that clear (#6058).
          final cleared = failed.copyWith(clearFinalRenderedClip: true);

          expect(cleared.finalRenderedClip, isNull);
          expect(cleared.renderFailed, isFalse);
          expect(cleared.c2paSigningFailed, isFalse);
        },
      );

      test('keeps editorEditingParameters when the clip is cleared', () {
        final params = CompleteParameters.fromMap(
          <String, dynamic>{},
        ).copyWith(blur: 0.25);
        final state = VideoEditorProviderState(
          finalRenderedClip: DivineVideoClip(
            id: 'rendered',
            video: EditorVideo.file('/docs/rendered.mp4'),
            duration: const Duration(seconds: 3),
            recordedAt: DateTime.now(),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          ),
          editorEditingParameters: params,
        );

        final cleared = state.copyWith(clearFinalRenderedClip: true);

        expect(cleared.finalRenderedClip, isNull);
        expect(
          cleared.editorEditingParameters,
          same(params),
          reason:
              'restoring a draft with a missing cached render must keep the '
              'editing parameters needed to re-render overlays at publish time',
        );
      });
    });

    group('acknowledgeC2paSigningFailure (#6058)', () {
      test('clears the pending C2PA prompt flag', () {
        final notifier = container.read(videoEditorProvider.notifier);
        notifier.state = notifier.state.copyWith(c2paSigningFailed: true);

        notifier.acknowledgeC2paSigningFailure();

        expect(container.read(videoEditorProvider).c2paSigningFailed, isFalse);
      });
    });

    group('retryC2paSigning (#6058)', () {
      tearDown(() {
        VideoEditorRenderService.renderVideoToClipOverride = null;
        NativeProofModeService.proofFileOverride = null;
      });

      test('re-signs the existing render without re-encoding', () async {
        final notifier = container.read(videoEditorProvider.notifier);
        final rendered = DivineVideoClip(
          id: 'rendered',
          video: EditorVideo.file('/docs/rendered.mp4'),
          duration: const Duration(seconds: 3),
          recordedAt: DateTime.now(),
          targetAspectRatio: .vertical,
          originalAspectRatio: 9 / 16,
        );
        notifier.state = notifier.state.copyWith(
          finalRenderedClip: rendered,
          c2paSigningFailed: true,
        );

        var reRendered = false;
        VideoEditorRenderService.renderVideoToClipOverride =
            ({
              required clips,
              required editorStateHistory,
              parameters,
              taskId,
              maxOutputDuration,
            }) async {
              reRendered = true;
              throw const VideoRenderFailedException(
                VideoRenderFailureReason.nativeRender,
              );
            };
        NativeProofModeService.proofFileOverride =
            (
              file, {
              required enableAdvancedCawgEmbedding,
              creatorBindingAssertion,
              cawgIdentityAssertion,
              verifiedIdentityBundle,
              clips,
              editorStateHistory,
              derivedFrom,
            }) async => const NativeProofData(
              videoHash: 'h',
              c2paManifestId: 'urn:c2pa:new',
            );

        await notifier.retryC2paSigning();

        final state = container.read(videoEditorProvider);
        expect(
          reRendered,
          isFalse,
          reason: 'a C2PA-only retry must not re-encode the video',
        );
        expect(
          state.finalRenderedClip,
          equals(rendered),
          reason: 'the existing rendered clip is reused',
        );
        expect(state.proofManifestJson, contains('urn:c2pa:new'));
        expect(state.isProcessing, isFalse);
      });

      test('re-signs a 60s export against all of its clips', () async {
        final clipManager = container.read(clipManagerProvider.notifier)
          ..setMaxOutputDuration(VideoEditorConstants.seriesMaxDuration);
        for (final id in ['a', 'b', 'c']) {
          clipManager.addClip(
            limitClipDuration: false,
            video: EditorVideo.file('/docs/$id.mp4'),
            duration: const Duration(seconds: 4),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          );
        }
        final notifier = container.read(videoEditorProvider.notifier);
        notifier.state = notifier.state.copyWith(
          finalRenderedClip: DivineVideoClip(
            id: 'rendered',
            video: EditorVideo.file('/docs/rendered.mp4'),
            duration: const Duration(seconds: 12),
            recordedAt: DateTime.now(),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          ),
          c2paSigningFailed: true,
        );
        final sourcesByOutput = <String, List<String>>{};
        NativeProofModeService.proofFileOverride =
            (
              file, {
              required enableAdvancedCawgEmbedding,
              creatorBindingAssertion,
              cawgIdentityAssertion,
              verifiedIdentityBundle,
              clips,
              editorStateHistory,
              derivedFrom,
            }) async {
              sourcesByOutput[file.path] = [
                ...?derivedFrom?.map((source) => source.path),
              ];
              return const NativeProofData(
                videoHash: 'h',
                c2paManifestId: 'urn:c2pa:series',
              );
            };

        await notifier.retryC2paSigning();

        expect(sourcesByOutput['/docs/rendered.mp4'], [
          '/docs/a.mp4',
          '/docs/b.mp4',
          '/docs/c.mp4',
        ]);
      });

      test(
        're-signs rendered stop-motion output without requiring a source mp4',
        () async {
          final notifier = container.read(videoEditorProvider.notifier);
          container
              .read(clipManagerProvider.notifier)
              .addStopMotionClip(
                id: 'frames-only',
                frames: [
                  const StopMotionClipFrame(
                    path: '/docs/frame.jpg',
                    duration: Duration(milliseconds: 83),
                  ),
                ],
                duration: const Duration(milliseconds: 83),
                targetAspectRatio: .vertical,
                originalAspectRatio: 9 / 16,
              );
          final rendered = DivineVideoClip(
            id: 'rendered',
            video: EditorVideo.file('/docs/rendered.mp4'),
            duration: const Duration(seconds: 3),
            recordedAt: DateTime.now(),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          );
          notifier.state = notifier.state.copyWith(
            finalRenderedClip: rendered,
            c2paSigningFailed: true,
          );

          String? proofedPath;
          NativeProofModeService.proofFileOverride =
              (
                file, {
                required enableAdvancedCawgEmbedding,
                creatorBindingAssertion,
                cawgIdentityAssertion,
                verifiedIdentityBundle,
                clips,
                editorStateHistory,
                derivedFrom,
              }) async {
                proofedPath = file.path;
                return const NativeProofData(
                  videoHash: 'h',
                  c2paManifestId: 'urn:c2pa:stop-motion',
                );
              };

          await notifier.retryC2paSigning();

          final state = container.read(videoEditorProvider);
          expect(proofedPath, '/docs/rendered.mp4');
          expect(state.c2paSigningFailed, isFalse);
          expect(state.proofManifestJson, contains('urn:c2pa:stop-motion'));
          expect(state.finalRenderedClip, equals(rendered));
          expect(state.isProcessing, isFalse);
        },
      );

      test(
        're-raises the prompt when the re-sign fails again (#6058)',
        () async {
          final notifier = container.read(videoEditorProvider.notifier);
          final rendered = DivineVideoClip(
            id: 'rendered',
            video: EditorVideo.file('/docs/rendered.mp4'),
            duration: const Duration(seconds: 3),
            recordedAt: DateTime.now(),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          );
          notifier.state = notifier.state.copyWith(
            finalRenderedClip: rendered,
            c2paSigningFailed: false,
          );

          // Network still down on retry — the re-sign throws.
          NativeProofModeService.proofFileOverride = (
            file, {
            required enableAdvancedCawgEmbedding,
            creatorBindingAssertion,
            cawgIdentityAssertion,
            verifiedIdentityBundle,
            clips,
            editorStateHistory,
            derivedFrom,
          }) async => throw Exception('still offline');

          await notifier.retryC2paSigning();

          final state = container.read(videoEditorProvider);
          expect(
            state.c2paSigningFailed,
            isTrue,
            reason:
                'a failed re-sign must re-raise the prompt so the user '
                'learns it did not work',
          );
          expect(state.isProcessing, isFalse);
          expect(
            state.finalRenderedClip,
            equals(rendered),
            reason:
                'the rendered clip is kept — only the credential is missing',
          );
        },
      );

      test(
        'clears a failed trust-anchor fetch even when no rendered clip exists '
        'yet so the replacement render fetches fresh anchors',
        () async {
          const pem =
              '-----BEGIN CERTIFICATE-----\n'
              'MIIB\n'
              '-----END CERTIFICATE-----\n';
          var now = DateTime.utc(2026, 12, 19, 12);
          var requests = 0;
          final httpClient = MockClient((_) async {
            requests++;
            if (requests == 1) {
              return http.Response('unavailable', 503);
            }
            return http.Response(pem, 200);
          });
          addTearDown(httpClient.close);

          final anchors = C2paTrustAnchorService(
            httpClient: httpClient,
            now: () => now,
          );
          C2paSigningService.defaultSourceVerifierOverride =
              ClipProvenanceVerifier(trustAnchors: anchors);
          addTearDown(
            () => C2paSigningService.defaultSourceVerifierOverride = null,
          );

          // Initial failed anchor fetch memoizes the failure for refetchInterval.
          expect(await anchors.load(forceRefresh: true), isNull);
          expect(requests, 1);

          // Simulate a late clip proof having cleared finalRenderedClip before
          // the user taps Regenerate on the still-open prompt.
          final notifier = container.read(videoEditorProvider.notifier);
          expect(container.read(videoEditorProvider).finalRenderedClip, isNull);

          await notifier.retryC2paSigning();

          // Still well inside refetchInterval: without forgetting the failed
          // memo before the clip == null fallback, this would reuse null
          // without issuing a second request.
          now = now.add(const Duration(seconds: 5));
          final loaded = await anchors.load(forceRefresh: true);
          expect(requests, 2);
          expect(loaded?.pem, pem);
          expect(loaded?.isFresh, isTrue);
        },
      );
    });

    group('invalidateFinalRenderedClip', () {
      test('is a no-op when finalRenderedClip is null', () {
        final notifier = container.read(videoEditorProvider.notifier);
        final stateBefore = container.read(videoEditorProvider);

        expect(stateBefore.finalRenderedClip, isNull);

        notifier.invalidateFinalRenderedClip();

        expect(
          identical(container.read(videoEditorProvider), stateBefore),
          isTrue,
          reason:
              'state should be the exact same instance '
              'when clip is already null',
        );
      });

      test('is a no-op when finalRenderedClip is null even if '
          'isProcessing is true', () {
        final notifier = container.read(videoEditorProvider.notifier);

        notifier.setProcessing(true);
        final stateBefore = container.read(videoEditorProvider);

        expect(stateBefore.finalRenderedClip, isNull);
        expect(stateBefore.isProcessing, isTrue);

        notifier.invalidateFinalRenderedClip();

        // isProcessing should still be true — cancelRenderVideo was
        // never called because clip was null.
        expect(
          container.read(videoEditorProvider).isProcessing,
          isTrue,
          reason:
              'isProcessing should remain true because '
              'invalidate is a no-op when clip is null',
        );
      });

      group('after Post details has the render', () {
        late ProviderContainer postDetails;
        late List<Map<String, dynamic>> renderedHistories;

        setUp(() async {
          final database = AppDatabase.test(NativeDatabase.memory());
          addTearDown(database.close);
          postDetails = ProviderContainer(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(
                await SharedPreferences.getInstance(),
              ),
              performanceMonitoringServiceProvider.overrideWithValue(
                _RecordingPerformanceMonitor(),
              ),
              databaseProvider.overrideWithValue(database),
            ],
          );
          addTearDown(postDetails.dispose);
          addTearDown(
            () => VideoEditorRenderService.renderVideoToClipOverride = null,
          );

          renderedHistories = [];
          VideoEditorRenderService.renderVideoToClipOverride =
              ({
                required clips,
                required editorStateHistory,
                parameters,
                taskId,
                maxOutputDuration,
              }) async {
                renderedHistories.add(editorStateHistory);
                return (
                  DivineVideoClip(
                    id: 'rendered-${renderedHistories.length}',
                    video: EditorVideo.file(
                      '/docs/rendered-${renderedHistories.length}.mp4',
                    ),
                    duration: const Duration(seconds: 2),
                    recordedAt: DateTime.now(),
                    targetAspectRatio: .vertical,
                    originalAspectRatio: 9 / 16,
                  ),
                  null,
                );
              };

          postDetails
              .read(clipManagerProvider.notifier)
              .addClip(
                limitClipDuration: false,
                video: EditorVideo.file('/docs/take.mp4'),
                targetAspectRatio: .vertical,
                originalAspectRatio: 9 / 16,
                duration: const Duration(seconds: 2),
              );
          await postDetails
              .read(videoEditorProvider.notifier)
              .startRenderVideo();
        });

        /// What the take's provenance signing does when it finishes after the
        /// export: it writes the proof onto the clip.
        void landTakeProof() {
          final clipManager = postDetails.read(clipManagerProvider.notifier);
          clipManager.refreshClip(
            clipManager.clips.single.copyWith(proofManifestJson: '{}'),
          );
        }

        test('renders again so Post becomes available again', () async {
          landTakeProof();
          await pumpEventQueue();

          final state = postDetails.read(videoEditorProvider);
          expect(renderedHistories, hasLength(2));
          expect(state.finalRenderedClip?.id, 'rendered-2');
          expect(state.isProcessing, isFalse);
        });

        test('renders the change that discarded the render', () async {
          postDetails
              .read(videoEditorProvider.notifier)
              .updateEditorStateHistory({'adopted': true});
          await pumpEventQueue();

          expect(renderedHistories.last, {'adopted': true});
        });

        test('does not render once the user has left Post details', () async {
          await postDetails
              .read(videoEditorProvider.notifier)
              .cancelRenderVideo();

          landTakeProof();
          await pumpEventQueue();

          expect(renderedHistories, hasLength(1));
          expect(
            postDetails.read(videoEditorProvider).finalRenderedClip,
            isNull,
          );
        });

        test('does not render once a new editor session starts', () async {
          await postDetails.read(videoEditorProvider.notifier).initialize();

          landTakeProof();
          await pumpEventQueue();

          expect(renderedHistories, hasLength(1));
        });

        test('does not render while a post is in flight', () async {
          postDetails
              .read(videoEditorProvider.notifier)
              .setPosting(value: true);

          landTakeProof();
          await pumpEventQueue();

          expect(renderedHistories, hasLength(1));
        });

        test('renders again once a post that lost its render ends', () async {
          final notifier = postDetails.read(videoEditorProvider.notifier)
            ..setPosting(value: true);
          landTakeProof();
          await pumpEventQueue();

          notifier.setPosting(value: false);
          await pumpEventQueue();

          final state = postDetails.read(videoEditorProvider);
          expect(renderedHistories, hasLength(2));
          expect(state.finalRenderedClip?.id, 'rendered-2');
        });

        test('deletes the video of a render the edit changed under', () async {
          final dir = Directory.systemTemp.createTempSync('stale_render');
          addTearDown(() => dir.deleteSync(recursive: true));
          final staleVideo = File(p.join(dir.path, 'stale.mp4'))
            ..writeAsBytesSync(const [0]);
          final gate = Completer<void>();
          final render = VideoEditorRenderService.renderVideoToClipOverride!;
          var staleRender = true;
          VideoEditorRenderService.renderVideoToClipOverride =
              ({
                required clips,
                required editorStateHistory,
                parameters,
                taskId,
                maxOutputDuration,
              }) async {
                final (clip, proof) = await render(
                  clips: clips,
                  editorStateHistory: editorStateHistory,
                  parameters: parameters,
                  taskId: taskId,
                );
                if (!staleRender) return (clip, proof);
                staleRender = false;
                await gate.future;
                return (
                  clip.copyWith(video: EditorVideo.file(staleVideo.path)),
                  proof,
                );
              };
          final clipManager = postDetails.read(clipManagerProvider.notifier);
          clipManager.refreshClip(
            clipManager.clips.single.copyWith(
              thumbnailPath: '/docs/thumb.jpg',
            ),
          );
          await pumpEventQueue();

          landTakeProof();
          gate.complete();
          await pumpEventQueue();
          await postDetails.read(editorBackgroundWorkProvider).settle();

          expect(staleVideo.existsSync(), isFalse);
          expect(
            postDetails.read(videoEditorProvider).finalRenderedClip?.id,
            'rendered-3',
          );
        });

        group('with an effect that is not in the app', () {
          const sunset = 'divine.remoteLook.sunset';
          final sunsetEffect = EditorVideoEffect.of(
            id: 'sunset',
            type: const EditorEffectType.custom(sunset),
            intensity: 1,
            remoteLook: RemoteLook(version: 1, tableHash: 'a' * 64),
          );
          late List<Set<String>> looksOfRenders;
          late Future<void> Function() duringRender;

          setUp(() async {
            addTearDown(() => debugEffectCatalog = null);
            looksOfRenders = [];
            duringRender = () async {};
            final render = VideoEditorRenderService.renderVideoToClipOverride!;
            VideoEditorRenderService.renderVideoToClipOverride =
                ({
                  required clips,
                  required editorStateHistory,
                  parameters,
                  taskId,
                  maxOutputDuration,
                }) async {
                  // As the render service does, which reads what is withdrawn
                  // at the start.
                  final looks = {
                    for (final effect in loadedEffectsOf(parameters)) effect.id,
                  }.difference(withdrawnEffectsOf(parameters));
                  looksOfRenders.add(looks);
                  await duringRender();
                  final (clip, proof) = await render(
                    clips: clips,
                    editorStateHistory: editorStateHistory,
                    parameters: parameters,
                    taskId: taskId,
                  );
                  return (clip.copyWith(bakedRemoteEffects: looks), proof);
                };
          });

          Future<void> renderWith(EditorVideoEffect effect) async {
            postDetails
                .read(videoEditorProvider.notifier)
                .updateEditorEditingParameters(
                  CompleteParameters.fromMap(const {}).copyWith(
                    meta: {
                      VideoEditorConstants.effectsStateHistoryKey: [
                        effect.toMap(),
                      ],
                    },
                  ),
                );
            await pumpEventQueue();
          }

          void withdrawSunset() => debugEffectCatalog = FakeEffectCatalog(
            stored: EffectCatalog(
              revision: 2,
              looks: [catalogLook(state: CatalogEntryState.blocked)],
            ),
          );

          test('renders again without it once it is withdrawn', () async {
            await renderWith(sunsetEffect);
            withdrawSunset();

            postDetails
                .read(videoEditorProvider.notifier)
                .discardVideoWithBlockedEffects({sunset});
            await pumpEventQueue();

            expect(looksOfRenders, [
              {sunset},
              isEmpty,
            ]);
            expect(
              postDetails
                  .read(videoEditorProvider)
                  .finalRenderedClip
                  ?.bakedRemoteEffects,
              isEmpty,
            );
          });

          test('keeps a video that was already made without it', () async {
            withdrawSunset();
            await renderWith(sunsetEffect);
            final finished = postDetails
                .read(videoEditorProvider)
                .finalRenderedClip;
            expect(finished, isNotNull);

            postDetails
                .read(videoEditorProvider.notifier)
                .discardVideoWithBlockedEffects({sunset});
            await pumpEventQueue();

            expect(looksOfRenders, [isEmpty]);
            expect(
              postDetails.read(videoEditorProvider).finalRenderedClip,
              same(finished),
            );
          });

          test('renders again when it is withdrawn during a render that draws '
              'it', () async {
            duringRender = () async => withdrawSunset();

            await renderWith(sunsetEffect);

            expect(looksOfRenders, [
              {sunset},
              isEmpty,
            ]);
            expect(
              postDetails.read(videoEditorProvider).finalRenderedClip,
              isNotNull,
            );
          });

          test('renders again when shader effects are switched off during a '
              'render that draws one', () async {
            duringRender = () async => debugEffectCatalog = FakeEffectCatalog(
              stored: const EffectCatalog(
                revision: 2,
                looks: [],
                areShadersOff: true,
              ),
            );

            await renderWith(shaderEffect());

            expect(looksOfRenders, [
              {honeycombId},
              isEmpty,
            ]);
          });

          test('renders once when that render already leaves it out', () async {
            withdrawSunset();
            duringRender = () async => postDetails
                .read(videoEditorProvider.notifier)
                .discardVideoWithBlockedEffects({sunset});

            await renderWith(sunsetEffect);

            expect(looksOfRenders, [isEmpty]);
          });

          test('leaves no video with it in a saved draft whose editor is '
              'closed right after', () async {
            final notifier = postDetails.read(videoEditorProvider.notifier)
              ..setDraftId('saved');
            await renderWith(sunsetEffect);
            await notifier.cancelRenderVideo();
            // Leaves no save waiting that would hide a missing one.
            await notifier.flushPendingAutosave();
            final drafts = postDetails.read(draftStorageServiceProvider);
            expect(
              (await drafts.getDraftById('saved'))
                  ?.finalRenderedClip
                  ?.bakedRemoteEffects,
              {sunset},
            );

            notifier.discardVideoWithBlockedEffects({sunset});
            await notifier.reset();
            await pumpEventQueue();

            final saved = await drafts.getDraftById('saved');
            expect(saved?.clips, hasLength(1));
            expect(saved?.finalRenderedClip, isNull);
          });
        });

        group('while the new render runs', () {
          late Completer<void> gate;
          late List<List<DivineVideoClip>> renderedClips;

          setUp(() {
            gate = Completer<void>();
            renderedClips = [];
            final render = VideoEditorRenderService.renderVideoToClipOverride!;
            VideoEditorRenderService.renderVideoToClipOverride =
                ({
                  required clips,
                  required editorStateHistory,
                  parameters,
                  taskId,
                  maxOutputDuration,
                }) async {
                  renderedClips.add(clips);
                  await gate.future;
                  return render(
                    clips: clips,
                    editorStateHistory: editorStateHistory,
                    parameters: parameters,
                    taskId: taskId,
                  );
                };
            final clipManager = postDetails.read(clipManagerProvider.notifier);
            clipManager.refreshClip(
              clipManager.clips.single.copyWith(
                thumbnailPath: '/docs/thumb.jpg',
              ),
            );
          });

          test('renders a take proof that lands during it', () async {
            await pumpEventQueue();

            landTakeProof();
            gate.complete();
            await pumpEventQueue();

            final state = postDetails.read(videoEditorProvider);
            expect(renderedClips.last.single.proofManifestJson, isNotNull);
            expect(state.finalRenderedClip?.id, 'rendered-3');
          });

          test('does not finish into the next editor session', () async {
            await pumpEventQueue();

            await postDetails.read(videoEditorProvider.notifier).reset();
            gate.complete();
            await pumpEventQueue();

            expect(
              postDetails.read(videoEditorProvider).finalRenderedClip,
              isNull,
            );
          });
        });
      });
    });

    group('updateCover', () {
      test('is a no-op when finalRenderedClip is null', () {
        final notifier = container.read(videoEditorProvider.notifier);
        final stateBefore = container.read(videoEditorProvider);

        expect(stateBefore.finalRenderedClip, isNull);

        notifier.updateCover(
          thumbnailPath: '/docs/cover.jpg',
          thumbnailTimestamp: const Duration(seconds: 2),
        );

        expect(
          identical(container.read(videoEditorProvider), stateBefore),
          isTrue,
          reason:
              'state should be the exact same instance when '
              'finalRenderedClip is null — no autosave triggered',
        );
      });

      test('updates thumbnailPath and thumbnailTimestamp on the clip', () {
        final notifier = container.read(videoEditorProvider.notifier);

        notifier.state = notifier.state.copyWith(
          finalRenderedClip: DivineVideoClip(
            id: 'rendered',
            video: EditorVideo.file('/docs/rendered.mp4'),
            duration: const Duration(seconds: 5),
            recordedAt: DateTime.now(),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          ),
        );

        notifier.updateCover(
          thumbnailPath: '/docs/cover.jpg',
          thumbnailTimestamp: const Duration(seconds: 2),
        );

        final updatedClip = container
            .read(videoEditorProvider)
            .finalRenderedClip;
        expect(updatedClip, isNotNull);
        expect(updatedClip!.thumbnailPath, '/docs/cover.jpg');
        expect(updatedClip.thumbnailTimestamp, const Duration(seconds: 2));
      });

      test('persists the cover position on state so it survives a '
          're-render', () {
        final notifier = container.read(videoEditorProvider.notifier);

        notifier.state = notifier.state.copyWith(
          finalRenderedClip: DivineVideoClip(
            id: 'rendered',
            video: EditorVideo.file('/docs/rendered.mp4'),
            duration: const Duration(seconds: 5),
            recordedAt: DateTime.now(),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          ),
        );

        notifier.updateCover(
          thumbnailPath: '/docs/cover.jpg',
          thumbnailTimestamp: const Duration(seconds: 2),
        );

        final state = container.read(videoEditorProvider);
        expect(
          state.thumbnailTimestamp,
          const Duration(seconds: 2),
          reason:
              'updateCover must record the cover position on state, not '
              'only on finalRenderedClip, so it survives invalidation',
        );
        expect(
          state.customThumbnailPath,
          '/docs/cover.jpg',
          reason:
              'updateCover must record the cover image path durably so cover '
              'displays survive finalRenderedClip being cleared',
        );
      });
    });

    group('video_generation trace', () {
      // Telemetry-only: a regression here mislabels a Firebase sample, not a
      // user-facing bug — a touch belt-and-suspenders, kept so the per-render
      // trace scoping and outcome mapping can't silently rot.
      tearDown(() {
        VideoEditorRenderService.renderVideoToClipOverride = null;
      });

      void addOneClip() {
        container
            .read(clipManagerProvider.notifier)
            .addClip(
              limitClipDuration: false,
              video: EditorVideo.file('/docs/clip.mp4'),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
              duration: const Duration(seconds: 2),
            );
      }

      test(
        'overlapping renders each own a trace, stopped once, with their own '
        'attributes',
        () async {
          final notifier = container.read(videoEditorProvider.notifier);
          addOneClip();

          final slowCompleter = Completer<(DivineVideoClip, String?)>();
          final fastCompleter = Completer<(DivineVideoClip, String?)>();
          var callCount = 0;
          VideoEditorRenderService.renderVideoToClipOverride =
              ({
                required clips,
                required editorStateHistory,
                parameters,
                taskId,
                maxOutputDuration,
              }) {
                callCount++;
                return callCount == 1
                    ? slowCompleter.future
                    : fastCompleter.future;
              };

          final freshClip = DivineVideoClip(
            id: 'fresh',
            video: EditorVideo.file('/docs/fresh.mp4'),
            duration: const Duration(seconds: 3),
            recordedAt: DateTime.now(),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          );

          // render1 = generation 1 (slow, superseded); render2 = generation 2
          // (fast, winner). Each captures its own operation-scoped trace.
          final render1 = notifier.startRenderVideo();
          final render2 = notifier.startRenderVideo();
          expect(callCount, equals(2));
          expect(
            performanceMonitor.traces.length,
            2,
            reason: 'each render must start its own trace, not share one',
          );

          fastCompleter.complete((freshClip, null));
          await render2;
          slowCompleter.complete((freshClip, null));
          await render1;

          final trace1 = performanceMonitor.traces[0];
          final trace2 = performanceMonitor.traces[1];

          // Each trace is stopped exactly once — neither render stops the
          // other's trace.
          expect(trace1.stopCount, 1);
          expect(trace2.stopCount, 1);

          // Each trace keeps its own outcome: the winner is success, the
          // superseded render is incomplete (not overwritten onto the winner).
          expect(trace2.attributes['outcome'], 'success');
          expect(trace1.attributes['outcome'], 'incomplete');
          expect(trace1.attributes['clip_count'], '1');
          expect(trace2.attributes['clip_count'], '1');
        },
      );

      test(
        'tags a render the edit changed under stale, not success, and traces '
        'the render that replaces it',
        () async {
          final notifier = container.read(videoEditorProvider.notifier);
          addOneClip();

          final staleRender = Completer<(DivineVideoClip, String?)>();
          final replacingRender = Completer<(DivineVideoClip, String?)>();
          var callCount = 0;
          VideoEditorRenderService.renderVideoToClipOverride =
              ({
                required clips,
                required editorStateHistory,
                parameters,
                taskId,
                maxOutputDuration,
              }) {
                callCount++;
                return callCount == 1
                    ? staleRender.future
                    : replacingRender.future;
              };
          DivineVideoClip rendered(String id) => DivineVideoClip(
            id: id,
            video: EditorVideo.file('/docs/$id.mp4'),
            duration: const Duration(seconds: 2),
            recordedAt: DateTime.now(),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          );

          final render = notifier.startRenderVideo();
          // The edit changes while the render runs, as a take's proof
          // landing does.
          notifier.invalidateFinalRenderedClip();
          staleRender.complete((rendered('stale'), null));
          await render;

          expect(callCount, 2, reason: 'the stale video is rendered again');
          expect(performanceMonitor.traces, hasLength(2));
          final stale = performanceMonitor.traces.first;
          expect(stale.attributes['outcome'], 'stale');
          expect(stale.stopCount, 1);

          replacingRender.complete((rendered('fresh'), null));
          await pumpEventQueue();
          expect(
            container.read(videoEditorProvider).finalRenderedClip?.id,
            'fresh',
          );
        },
      );

      test('reports the features of the render and no bake for a take '
          'without a pending key', () async {
        final notifier = container.read(videoEditorProvider.notifier);
        addOneClip();
        VideoEditorRenderService.renderVideoToClipOverride = ({
          required clips,
          required editorStateHistory,
          parameters,
          taskId,
          maxOutputDuration,
        }) async => (clips.single, null);

        await notifier.startRenderVideo();

        expect(performanceMonitor.traces.single.metrics, {
          'layer_count': 0,
          'has_text': 0,
          'has_filter': 0,
          'has_adjustment': 0,
          'has_effect': 0,
          'has_audio_track': 0,
          'has_speed_change': 0,
          'has_reverse': 0,
          'has_chroma_key': 0,
          'has_stop_motion': 0,
        });
      });

      test(
        'times the bake of a take still waiting on its recorded key',
        () async {
          final database = AppDatabase.test(NativeDatabase.memory());
          addTearDown(database.close);
          final monitor = _RecordingPerformanceMonitor();
          final pendingContainer = ProviderContainer(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(
                await SharedPreferences.getInstance(),
              ),
              performanceMonitoringServiceProvider.overrideWithValue(monitor),
              databaseProvider.overrideWithValue(database),
              clipManagerProvider.overrideWith(
                () => _BakingClipManager(fails: false),
              ),
            ],
          );
          addTearDown(pendingContainer.dispose);
          pendingContainer
              .read(clipManagerProvider.notifier)
              .addClip(
                limitClipDuration: false,
                video: EditorVideo.file('/docs/raw.mp4'),
                targetAspectRatio: .vertical,
                originalAspectRatio: 9 / 16,
                duration: const Duration(seconds: 2),
                captureChromaKey: const ClipChromaKey(
                  key: ChromaKey.greenScreen(),
                ),
              );
          VideoEditorRenderService.renderVideoToClipOverride = ({
            required clips,
            required editorStateHistory,
            parameters,
            taskId,
            maxOutputDuration,
          }) async => (clips.single, null);

          await pendingContainer
              .read(videoEditorProvider.notifier)
              .startRenderVideo();

          final trace = monitor.traces.single;
          expect(trace.attributes['outcome'], 'success');
          expect(trace.metrics, contains('chroma_bake_ms'));
          expect(trace.metrics['has_chroma_key'], 1);
        },
      );

      void failRenderWith(VideoRenderFailedException failure) {
        VideoEditorRenderService.renderVideoToClipOverride = ({
          required clips,
          required editorStateHistory,
          parameters,
          taskId,
          maxOutputDuration,
        }) async => throw failure;
      }

      test('tags outcome=failed with the reason behind a render that produced '
          'no video (#7125)', () async {
        final notifier = container.read(videoEditorProvider.notifier);
        addOneClip();
        failRenderWith(
          const VideoRenderFailedException(
            VideoRenderFailureReason.stopMotionAssembly,
          ),
        );

        await notifier.startRenderVideo();
        final trace = performanceMonitor.traces.single;
        expect(trace.attributes['outcome'], 'failed');
        expect(trace.attributes['failure_reason'], 'stop_motion_assembly');
      });

      test('carries the native cause type in the reason, not its message '
          '(#7125)', () async {
        final notifier = container.read(videoEditorProvider.notifier);
        addOneClip();
        failRenderWith(
          VideoRenderFailedException(
            VideoRenderFailureReason.nativeRender,
            cause: PlatformException(
              code: 'RENDER_ERROR',
              message: '/var/mobile/Containers/Data/Application/x/clip.mp4',
            ),
          ),
        );

        await notifier.startRenderVideo();
        final reason =
            performanceMonitor.traces.single.attributes['failure_reason'];
        expect(reason, 'native_render:RENDER_ERROR');
        expect(
          reason,
          isNot(contains('/var/mobile')),
          reason: 'device paths must not ride into a trace attribute',
        );
      });

      test('tags a full disk as failed under its own reason (#7125)', () async {
        final notifier = container.read(videoEditorProvider.notifier);
        addOneClip();
        failRenderWith(
          VideoRenderFailedException.native(
            PlatformException(
              code: 'RENDER_ERROR',
              message: 'Disk Full',
              details: <Object?, Object?>{
                'domain': 'AVFoundationErrorDomain',
                'code': NativeFailureDetails.avErrorDiskFull,
              },
            ),
          ),
        );

        await notifier.startRenderVideo();
        final trace = performanceMonitor.traces.single;
        expect(trace.attributes['outcome'], 'failed');
        expect(
          trace.attributes['failure_reason'],
          'insufficient_storage:disk_full',
        );
      });

      test('tags a cancelled render incomplete, not failed (#7125)', () async {
        final notifier = container.read(videoEditorProvider.notifier);
        addOneClip();
        failRenderWith(
          const VideoRenderFailedException(VideoRenderFailureReason.canceled),
        );

        await notifier.startRenderVideo();
        final trace = performanceMonitor.traces.single;
        expect(
          trace.attributes['outcome'],
          'incomplete',
          reason:
              'teardown cancelling in-flight native tasks is not a render that '
              'could not produce a video',
        );
        expect(trace.attributes['failure_reason'], 'canceled');
      });

      test('tags outcome=error with the type when the render throws', () async {
        final notifier = container.read(videoEditorProvider.notifier);
        addOneClip();
        VideoEditorRenderService.renderVideoToClipOverride = ({
          required clips,
          required editorStateHistory,
          parameters,
          taskId,
          maxOutputDuration,
        }) async => throw StateError('render boom');

        await notifier.startRenderVideo();
        final trace = performanceMonitor.traces.single;
        expect(trace.attributes['outcome'], 'error');
        expect(trace.attributes['failure_reason'], 'StateError');
      });
    });

    group('cancelRenderVideo', () {
      tearDown(() {
        VideoEditorRenderService.renderVideoToClipOverride = null;
      });

      test(
        'resets isProcessing to false when clips are already empty',
        () async {
          final notifier = container.read(videoEditorProvider.notifier);

          container
              .read(clipManagerProvider.notifier)
              .addClip(
                video: EditorVideo.file('/docs/original.mp4'),
                targetAspectRatio: .vertical,
                originalAspectRatio: 9 / 16,
                duration: const Duration(seconds: 2),
                limitClipDuration: false,
              );

          notifier.setProcessing(true);
          container.read(clipManagerProvider.notifier).clearClips();

          await notifier.cancelRenderVideo();

          expect(container.read(videoEditorProvider).isProcessing, isFalse);
        },
      );

      test('resets isProcessing to false without clips', () async {
        final notifier = container.read(videoEditorProvider.notifier);

        notifier.setProcessing(true);
        expect(container.read(videoEditorProvider).isProcessing, isTrue);

        await notifier.cancelRenderVideo();

        expect(
          container.read(videoEditorProvider).isProcessing,
          isFalse,
          reason:
              'isProcessing should always reset to false '
              'after cancel, regardless of clip state',
        );
      });

      test('uses draftId as taskId for cancel', () async {
        final notifier = container.read(videoEditorProvider.notifier);

        notifier.setDraftId('custom-draft-id');
        notifier.setProcessing(true);

        // cancelRenderVideo should not throw — it uses
        // draftId internally as the task identifier
        await notifier.cancelRenderVideo();

        expect(container.read(videoEditorProvider).isProcessing, isFalse);
        expect(notifier.draftId, equals('custom-draft-id'));
      });

      test('uses default autoSaveId when no draftId is set', () async {
        final notifier = container.read(videoEditorProvider.notifier);

        notifier.setProcessing(true);

        // Without setting a custom draftId, it should fall back
        // to VideoEditorConstants.autoSaveId
        expect(notifier.draftId, equals(VideoEditorConstants.autoSaveId));

        await notifier.cancelRenderVideo();

        expect(container.read(videoEditorProvider).isProcessing, isFalse);
      });

      test(
        'waits for active render future to unwind before completing cancel',
        () async {
          final notifier = container.read(videoEditorProvider.notifier);

          container
              .read(clipManagerProvider.notifier)
              .addClip(
                video: EditorVideo.file('/docs/original.mp4'),
                targetAspectRatio: .vertical,
                originalAspectRatio: 9 / 16,
                duration: const Duration(seconds: 2),
                limitClipDuration: false,
              );

          final renderCompleter = Completer<(DivineVideoClip, String?)>();
          final renderStarted = Completer<void>();
          VideoEditorRenderService.renderVideoToClipOverride =
              ({
                required clips,
                required editorStateHistory,
                parameters,
                taskId,
                maxOutputDuration,
              }) {
                renderStarted.complete();
                return renderCompleter.future;
              };

          final render = notifier.startRenderVideo();
          await renderStarted.future;

          var cancelCompleted = false;
          final cancel = notifier.cancelRenderVideo().then(
            (_) => cancelCompleted = true,
          );

          await pumpEventQueue();
          expect(
            cancelCompleted,
            isFalse,
            reason:
                'cancel must not let the editor rebuild its preview decoder '
                'until the active render future has released native resources',
          );

          renderCompleter.completeError(
            const VideoRenderFailedException(
              VideoRenderFailureReason.canceled,
            ),
          );
          await cancel;
          await render;

          expect(cancelCompleted, isTrue);
          expect(container.read(videoEditorProvider).isProcessing, isFalse);
        },
      );
    });
  });

  group('videoEditorCompositeProgressProvider', () {
    late ProviderContainer container;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test('keeps reporting progress after the draft id is reassigned', () async {
      final notifier = container.read(videoEditorProvider.notifier)
        ..setDraftId('draft-before');

      final readings = <double>[];
      final subscription = container.listen(
        videoEditorCompositeProgressProvider,
        (_, next) {
          final value = next.asData?.value;
          if (value != null) readings.add(value.progress);
        },
      );
      addTearDown(subscription.close);

      VideoEditorRenderService.emitCompositeProgressForTesting(
        taskId: 'draft-before',
        progress: 0.25,
      );
      await pumpEventQueue();
      expect(
        readings,
        equals([0.25]),
        reason:
            'Without a first reading under the original id the assertion '
            'below could pass on an provider that reports nothing at all.',
      );

      notifier.setDraftId('draft-after');
      VideoEditorRenderService.emitCompositeProgressForTesting(
        taskId: 'draft-after',
        progress: 0.5,
      );
      await pumpEventQueue();

      expect(
        readings,
        equals([0.25, 0.5]),
        reason:
            'A filter pinned to the id this provider first saw goes silent '
            'when the export publishes under a new draft id, which the '
            'overlay cannot tell apart from a genuine 0% (#8796).',
      );
    });

    test('ignores progress published under a different draft id', () async {
      container.read(videoEditorProvider.notifier).setDraftId('mine');

      final readings = <double>[];
      final subscription = container.listen(
        videoEditorCompositeProgressProvider,
        (_, next) {
          final value = next.asData?.value;
          if (value != null) readings.add(value.progress);
        },
      );
      addTearDown(subscription.close);

      VideoEditorRenderService.emitCompositeProgressForTesting(
        taskId: 'someone-elses-draft',
        progress: 0.9,
      );
      VideoEditorRenderService.emitCompositeProgressForTesting(
        taskId: 'mine',
        progress: 0.1,
      );
      await pumpEventQueue();

      expect(readings, equals([0.1]));
    });
  });

  group('getActiveDraft', () {
    late ProviderContainer container;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test('should use _clips when finalRenderedClip is null', () {
      // Add clips to the clip manager
      container
          .read(clipManagerProvider.notifier)
          .addClip(
            limitClipDuration: false,
            video: EditorVideo.file('/docs/original.mp4'),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
            duration: const Duration(seconds: 2),
          );

      container.read(videoEditorProvider.notifier).setDraftId('test-draft');

      // finalRenderedClip is null by default, so getActiveDraft should
      // use _clips for both autosave and non-autosave
      final draft = container
          .read(videoEditorProvider.notifier)
          .getActiveDraft();

      expect(draft.clips, hasLength(1));
      expect(draft.id, equals('test-draft'));
    });

    group('series parts', () {
      test('carries the minute and the later parts of a 60s recording', () {
        container
            .read(clipManagerProvider.notifier)
            .setMaxOutputDuration(VideoEditorConstants.seriesMaxDuration);
        container.read(videoEditorProvider.notifier)
          ..updateSeriesPart(1, title: '  The climb ')
          ..updateSeriesPart(1, description: 'Almost there')
          ..updateSeriesPartCover(2, const Duration(seconds: 13));

        final draft = container
            .read(videoEditorProvider.notifier)
            .getActiveDraft();

        expect(
          draft.maxOutputDuration,
          VideoEditorConstants.seriesMaxDuration,
        );
        expect(
          draft.seriesParts,
          equals(const {
            1: VideoSeriesPartDetails(
              title: 'The climb',
              description: 'Almost there',
            ),
            2: VideoSeriesPartDetails(coverTimestamp: Duration(seconds: 13)),
          }),
        );
      });

      test('carries where the user cut a 60s recording', () {
        container.read(clipManagerProvider.notifier)
          ..setMaxOutputDuration(VideoEditorConstants.seriesMaxDuration)
          ..setSeriesCuts(const [Duration(seconds: 4)]);

        final draft = container
            .read(videoEditorProvider.notifier)
            .getActiveDraft();

        expect(draft.seriesCuts, equals(const [Duration(seconds: 4)]));
      });

      test('leaves the parts out of a single post', () {
        container.read(clipManagerProvider.notifier).setSeriesCuts(const [
          Duration(seconds: 4),
        ]);
        container
            .read(videoEditorProvider.notifier)
            .updateSeriesPart(1, title: 'The climb');

        final draft = container
            .read(videoEditorProvider.notifier)
            .getActiveDraft();

        expect(draft.maxOutputDuration, isNull);
        expect(draft.seriesParts, isEmpty);
        expect(draft.seriesCuts, isEmpty);
      });
    });

    group('audio reuse', () {
      AudioEvent providerSound({required bool allowsDerivatives}) => AudioEvent(
        id: 'external_provider_sound',
        pubkey: AudioEvent.externalProviderMarker,
        createdAt: 1700000000,
        externalSource: AudioExternalSource(
          provider: 'sound-library',
          providerSoundId: '42',
          providerName: 'Sound library',
          sourceUrl: 'https://example.com/sounds/42',
          previewUrl: 'https://example.com/sounds/42.mp3',
          license: AudioLicenseMetadata(
            type: allowsDerivatives ? 'cc-by' : 'no-derivatives',
            name: allowsDerivatives ? 'CC BY 4.0' : 'No derivatives',
            url: 'https://example.com/terms',
            allowsCommercialUse: allowsDerivatives,
            allowsDerivatives: allowsDerivatives,
            requiresAttribution: true,
          ),
        ),
      );

      test('keeps the creator choice for a sound that allows derivatives', () {
        final notifier = container.read(videoEditorProvider.notifier)
          ..setAllowAudioReuse(true)
          ..selectSound(providerSound(allowsDerivatives: true));

        expect(notifier.getActiveDraft().allowAudioReuse, isTrue);
      });

      test('never offers the audio of a video whose sound forbids '
          'derivatives', () {
        final notifier = container.read(videoEditorProvider.notifier)
          ..setAllowAudioReuse(true)
          ..selectSound(providerSound(allowsDerivatives: false));

        expect(notifier.getActiveDraft().allowAudioReuse, isFalse);
      });
    });

    test('autosave should always use _clips even if '
        'finalRenderedClip were set', () {
      // Add clips to the clip manager
      container
          .read(clipManagerProvider.notifier)
          .addClip(
            limitClipDuration: false,
            video: EditorVideo.file('/docs/original.mp4'),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
            duration: const Duration(seconds: 2),
          );

      // Autosave should use _clips
      final autosaveDraft = container
          .read(videoEditorProvider.notifier)
          .getActiveDraft(isAutosave: true);

      expect(autosaveDraft.clips, hasLength(1));
      expect(autosaveDraft.id, equals(VideoEditorConstants.autoSaveId));
    });
  });

  group('initFromPublishedVideo', () {
    late ProviderContainer container;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
    });

    tearDown(() {
      container.dispose();
    });

    VideoEvent buildVideo({
      List<List<String>> nostrEventTags = const [],
      Map<String, String> rawTags = const {},
      String content = 'A published clip',
      List<String> hashtags = const [],
    }) {
      return VideoEvent(
        id: 'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd',
        pubkey:
            'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
        createdAt: 1778120201,
        content: content,
        timestamp: DateTime.utc(2026, 5, 7),
        title: 'Published clip',
        videoUrl: 'https://media.divine.video/published.mp4',
        nostrEventTags: nostrEventTags,
        rawTags: rawTags,
        hashtags: hashtags,
      );
    }

    test('seeds tags under the hashtag rules', () {
      container
          .read(videoEditorProvider.notifier)
          .initFromPublishedVideo(
            buildVideo(hashtags: ['Funny', 'VineHashtagsMasterList' * 10]),
          );

      expect(container.read(videoEditorProvider).tags, equals({'funny'}));
    });

    test(
      'keeps all legacy tags through metadata edits and explicit removals',
      () {
        final tags = {for (var i = 0; i < 15; i++) 'tag$i'};
        final notifier = container.read(videoEditorProvider.notifier)
          ..initFromPublishedVideo(buildVideo(hashtags: tags.toList()));
        expect(container.read(videoEditorProvider).tags, tags);

        notifier.updateMetadata(title: 'Retitled', description: 'New caption');
        expect(container.read(videoEditorProvider).tags, tags);

        final remaining = tags.difference({'tag0'});
        notifier.updateMetadata(tags: remaining);
        expect(container.read(videoEditorProvider).tags, remaining);

        notifier.updateMetadata(description: 'New caption #newtag');
        expect(container.read(videoEditorProvider).tags, remaining);

        final roomForOne = tags.skip(6).toSet();
        notifier.updateMetadata(tags: roomForOne);
        notifier.updateMetadata(tags: {...roomForOne, 'replacement'});
        expect(container.read(videoEditorProvider).tags, {
          ...roomForOne,
          'replacement',
        });
      },
    );

    test('keeps a legacy tag retyped one keystroke at a time (#11635)', () {
      final tags = {for (var i = 0; i < 15; i++) 'tag$i'};
      final notifier = container.read(videoEditorProvider.notifier)
        ..initFromPublishedVideo(
          buildVideo(content: 'meet #tag3', hashtags: tags.toList()),
        );

      notifier.updateMetadata(description: 'meet #tag');
      expect(
        container.read(videoEditorProvider).tags,
        tags.difference({'tag3'}),
      );

      notifier.updateMetadata(description: 'meet #tag3');
      expect(container.read(videoEditorProvider).tags, tags);
    });

    test('returns a published tag past the limit only beside the others', () {
      final tags = {for (var i = 0; i < 10; i++) 'tag$i'};
      final kept = tags.difference({'tag0'});
      container.read(videoEditorProvider.notifier)
        ..initFromPublishedVideo(buildVideo(hashtags: tags.toList()))
        ..updateMetadata(tags: {...kept, 'replacement'})
        ..updateMetadata(tags: {...kept, 'replacement', 'tag0'});

      // Eleven tags with one the video was not published with would be
      // refused on save.
      expect(container.read(videoEditorProvider).tags, {
        ...kept,
        'replacement',
      });
    });

    test('drops a mixed-case tag once the caption loses its hashtag', () {
      final notifier = container.read(videoEditorProvider.notifier)
        ..initFromPublishedVideo(
          buildVideo(content: 'meet #Funny', hashtags: ['Funny']),
        );

      notifier.updateMetadata(description: 'meet');

      expect(container.read(videoEditorProvider).tags, isEmpty);
    });

    test('keeps a tag the video had when the caption types through its '
        'hashtag', () {
      final notifier = container.read(videoEditorProvider.notifier)
        ..initFromPublishedVideo(
          buildVideo(content: 'meet #tag10', hashtags: ['tag1', 'tag10']),
        );

      notifier
        ..updateMetadata(description: 'meet #tag1')
        ..updateMetadata(description: 'meet #tag10');

      expect(container.read(videoEditorProvider).tags, {'tag1', 'tag10'});
    });

    test('seeds allowAudioReuse from live nostrEventTags', () {
      // rawTags is intentionally left empty so this isolates the live-tag
      // source: if the live-path scan regressed, there is no fallback to
      // mask it and the toggle would seed false.
      container
          .read(videoEditorProvider.notifier)
          .initFromPublishedVideo(
            buildVideo(
              nostrEventTags: const [
                ['allow_audio_reuse', 'true'],
              ],
            ),
          );

      expect(container.read(videoEditorProvider).allowAudioReuse, isTrue);
    });

    test('seeds allowAudioReuse from rawTags when the event was '
        'rehydrated from cache (nostrEventTags dropped)', () {
      container
          .read(videoEditorProvider.notifier)
          .initFromPublishedVideo(
            buildVideo(rawTags: const {'allow_audio_reuse': 'true'}),
          );

      // Regression (#6045): before the fix this seeded false because the
      // cache path drops nostrEventTags, so a save would strip the marker.
      expect(container.read(videoEditorProvider).allowAudioReuse, isTrue);
    });

    test('leaves allowAudioReuse off when the marker is absent', () {
      container
          .read(videoEditorProvider.notifier)
          .initFromPublishedVideo(buildVideo());

      expect(container.read(videoEditorProvider).allowAudioReuse, isFalse);
    });

    test('seeds allowVideoReuse from the published marker', () {
      container
          .read(videoEditorProvider.notifier)
          .initFromPublishedVideo(
            buildVideo(
              nostrEventTags: const [
                ['allow_video_reuse', 'true'],
              ],
            ),
          );

      expect(container.read(videoEditorProvider).allowVideoReuse, isTrue);
    });

    test('strips a trailing inspired-by line from the description', () {
      container
          .read(videoEditorProvider.notifier)
          .initFromPublishedVideo(
            buildVideo(
              content:
                  'A caption\n\nInspired by nostr:${normalizeToNpub('e' * 64)}',
            ),
          );

      expect(
        container.read(videoEditorProvider).description,
        equals('A caption'),
      );
    });

    test('strips the sound credit line along with the inspired-by line', () {
      const credit =
          '♪ Monkeys Spinning Monkeys – Kevin MacLeod (incompetech.com), '
          'CC BY 4.0 https://creativecommons.org/licenses/by/4.0/ (edited)';
      container
          .read(videoEditorProvider.notifier)
          .initFromPublishedVideo(
            buildVideo(
              content:
                  'A caption\n\n$credit\n\n'
                  'Inspired by nostr:${normalizeToNpub('e' * 64)}',
            ),
          );

      expect(
        container.read(videoEditorProvider).description,
        equals('A caption'),
      );
    });

    test('strips a whole-content inspired-by line (empty caption publish)', () {
      // Empty-caption publishes trim the leading newlines, so the
      // attribution line is the entire content. Before the fix the strip
      // required a '\n\n' prefix, seeding the edit form with the raw line
      // and duplicating it on every republish.
      container
          .read(videoEditorProvider.notifier)
          .initFromPublishedVideo(
            buildVideo(
              content: 'Inspired by nostr:${normalizeToNpub('e' * 64)}',
            ),
          );

      expect(container.read(videoEditorProvider).description, isEmpty);
    });

    test('seeds published video metadata and requires flash check when '
        'flashing-lights warning is present', () {
      final video = buildVideo().copyWith(
        contentWarningLabels: const ['flashing-lights'],
      );
      container
          .read(videoEditorProvider.notifier)
          .initFromPublishedVideo(video);

      final state = container.read(videoEditorProvider);
      expect(state.publishedVideoId, video.id);
      expect(state.publishedVideoUrl, video.videoUrl);
      expect(state.publishedHadFlashingLightsWarning, isTrue);
      expect(state.requiresFlashCheckToRemoveWarning, isTrue);
    });

    test(
      'checkPublishedVideoFlashes stores result on state and caches it',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final flashChecks = _FakeFlashCheckService()
          ..pending = (Completer<ClipFlashCheck?>()
            ..complete(const ClipFlashCheck(kind: FlashKind.general)));
        final scoped = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            flashCheckServiceProvider.overrideWithValue(flashChecks),
          ],
        );
        addTearDown(scoped.dispose);

        final video = buildVideo().copyWith(
          contentWarningLabels: const ['flashing-lights'],
        );
        final notifier = scoped.read(videoEditorProvider.notifier)
          ..initFromPublishedVideo(video);

        final first = await notifier.checkPublishedVideoFlashes();
        final second = await notifier.checkPublishedVideoFlashes();

        expect(first, const ClipFlashCheck(kind: FlashKind.general));
        expect(second, first);
        expect(flashChecks.measured, hasLength(1));
        expect(flashChecks.measured.single.networkUrl, video.videoUrl);
        final state = scoped.read(videoEditorProvider);
        expect(state.publishedFlashCheck, first);
        expect(state.measuredContentWarnings, {ContentLabel.flashingLights});
        expect(state.requiresFlashCheckToRemoveWarning, isFalse);
      },
    );

    test(
      'checkPublishedVideoFlashes discards stale result when a different '
      'published video is loaded mid-check',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final gate = Completer<ClipFlashCheck?>();
        final flashChecks = _FakeFlashCheckService()..pending = gate;
        final scoped = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            flashCheckServiceProvider.overrideWithValue(flashChecks),
          ],
        );
        addTearDown(scoped.dispose);

        final firstVideo = buildVideo().copyWith(
          id: 'a' * 64,
          videoUrl: 'https://cdn.example.com/first.mp4',
          contentWarningLabels: const ['flashing-lights'],
        );
        final secondVideo = buildVideo().copyWith(
          id: 'b' * 64,
          videoUrl: 'https://cdn.example.com/second.mp4',
          contentWarningLabels: const ['flashing-lights'],
        );
        final notifier = scoped.read(videoEditorProvider.notifier)
          ..initFromPublishedVideo(firstVideo);

        final checkFuture = notifier.checkPublishedVideoFlashes();
        notifier.initFromPublishedVideo(secondVideo);
        gate.complete(const ClipFlashCheck());

        expect(await checkFuture, isNull);
        final state = scoped.read(videoEditorProvider);
        expect(state.publishedVideoId, secondVideo.id);
        expect(state.publishedFlashCheck, isNull);
        expect(state.requiresFlashCheckToRemoveWarning, isTrue);
      },
    );

    test(
      'checkPublishedVideoFlashes discards stale result when editor resets '
      'mid-check',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final gate = Completer<ClipFlashCheck?>();
        final flashChecks = _FakeFlashCheckService()..pending = gate;
        final scoped = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            flashCheckServiceProvider.overrideWithValue(flashChecks),
          ],
        );
        addTearDown(scoped.dispose);

        final video = buildVideo().copyWith(
          contentWarningLabels: const ['flashing-lights'],
        );
        final notifier = scoped.read(videoEditorProvider.notifier)
          ..initFromPublishedVideo(video);

        final checkFuture = notifier.checkPublishedVideoFlashes();
        await notifier.reset();
        gate.complete(const ClipFlashCheck(kind: FlashKind.general));

        expect(await checkFuture, isNull);
        final state = scoped.read(videoEditorProvider);
        expect(state.publishedFlashCheck, isNull);
        expect(state.measuredContentWarnings, isEmpty);
      },
    );
  });

  group('VideoEditorProviderState', () {
    group('isValidToPost', () {
      test('returns false when finalRenderedClip is null', () {
        final state = VideoEditorProviderState();

        expect(state.finalRenderedClip, isNull);
        expect(state.isValidToPost, isFalse);
      });

      test('returns true when finalRenderedClip is set and not processing', () {
        final state = VideoEditorProviderState(
          finalRenderedClip: DivineVideoClip(
            id: 'rendered',
            video: EditorVideo.file('/docs/rendered.mp4'),
            duration: const Duration(seconds: 3),
            recordedAt: DateTime.now(),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          ),
        );

        expect(state.isValidToPost, isTrue);
      });

      test('returns false when metadataLimitReached even with clip', () {
        final state = VideoEditorProviderState(
          metadataLimitReached: true,
          finalRenderedClip: DivineVideoClip(
            id: 'rendered',
            video: EditorVideo.file('/docs/rendered.mp4'),
            duration: const Duration(seconds: 3),
            recordedAt: DateTime.now(),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          ),
        );

        expect(state.isValidToPost, isFalse);
      });

      test('returns false when isProcessing even with clip', () {
        final state = VideoEditorProviderState(
          isProcessing: true,
          finalRenderedClip: DivineVideoClip(
            id: 'rendered',
            video: EditorVideo.file('/docs/rendered.mp4'),
            duration: const Duration(seconds: 3),
            recordedAt: DateTime.now(),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          ),
        );

        expect(state.isValidToPost, isFalse);
      });
    });
  });

  group('getActiveDraft', () {
    late ProviderContainer container;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test('should use _clips when finalRenderedClip is null', () {
      // Add clips to the clip manager
      container
          .read(clipManagerProvider.notifier)
          .addClip(
            limitClipDuration: false,
            video: EditorVideo.file('/docs/original.mp4'),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
            duration: const Duration(seconds: 2),
          );

      container.read(videoEditorProvider.notifier).setDraftId('test-draft');

      // finalRenderedClip is null by default, so getActiveDraft should
      // use _clips for both autosave and non-autosave
      final draft = container
          .read(videoEditorProvider.notifier)
          .getActiveDraft();

      expect(draft.clips, hasLength(1));
      expect(draft.id, equals('test-draft'));
    });

    test('autosave should always use _clips even if '
        'finalRenderedClip were set', () {
      // Add clips to the clip manager
      container
          .read(clipManagerProvider.notifier)
          .addClip(
            limitClipDuration: false,
            video: EditorVideo.file('/docs/original.mp4'),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
            duration: const Duration(seconds: 2),
          );

      // Autosave should use _clips
      final autosaveDraft = container
          .read(videoEditorProvider.notifier)
          .getActiveDraft(isAutosave: true);

      expect(autosaveDraft.clips, hasLength(1));
      expect(autosaveDraft.id, equals(VideoEditorConstants.autoSaveId));
    });
  });

  group('VideoEditorProviderState', () {
    test('copyWith should preserve unchanged values', () {
      final original = VideoEditorProviderState(
        isProcessing: true,
        isSavingDraft: true,
        allowAudioReuse: true,
        title: 'Test',
        description: 'Desc',
        tags: const {'tag1'},
        metadataLimitReached: true,
      );

      final copied = original.copyWith();

      expect(copied.isProcessing, true);
      expect(copied.isSavingDraft, true);
      expect(copied.allowAudioReuse, true);
      expect(copied.title, 'Test');
      expect(copied.description, 'Desc');
      expect(copied.tags, equals({'tag1'}));
      expect(copied.metadataLimitReached, true);
    });

    test('copyWith should update only specified values', () {
      final original = VideoEditorProviderState(
        isProcessing: true,
        title: 'Original',
      );

      final copied = original.copyWith(isProcessing: false, title: 'Updated');

      expect(copied.isProcessing, false);
      expect(copied.title, 'Updated');
    });

    group('isValidToPost', () {
      test('returns false when finalRenderedClip is null', () {
        final state = VideoEditorProviderState();

        expect(state.finalRenderedClip, isNull);
        expect(state.isValidToPost, isFalse);
      });

      test('returns true when finalRenderedClip is set and not processing', () {
        final state = VideoEditorProviderState(
          finalRenderedClip: DivineVideoClip(
            id: 'rendered',
            video: EditorVideo.file('/docs/rendered.mp4'),
            duration: const Duration(seconds: 3),
            recordedAt: DateTime.now(),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          ),
        );

        expect(state.isValidToPost, isTrue);
      });

      test('returns false when metadataLimitReached even with clip', () {
        final state = VideoEditorProviderState(
          metadataLimitReached: true,
          finalRenderedClip: DivineVideoClip(
            id: 'rendered',
            video: EditorVideo.file('/docs/rendered.mp4'),
            duration: const Duration(seconds: 3),
            recordedAt: DateTime.now(),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          ),
        );

        expect(state.isValidToPost, isFalse);
      });

      test('returns false when isProcessing even with clip', () {
        final state = VideoEditorProviderState(
          isProcessing: true,
          finalRenderedClip: DivineVideoClip(
            id: 'rendered',
            video: EditorVideo.file('/docs/rendered.mp4'),
            duration: const Duration(seconds: 3),
            recordedAt: DateTime.now(),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          ),
        );

        expect(state.isValidToPost, isFalse);
      });
    });

    group('restoreDraft', () {
      late _MockDraftStorageService mockDraftStorage;
      late ProviderContainer container;
      late Directory tempDir;
      late String clipVideoPath;
      late String clipThumbnailPath;
      late MockAuthService mockAuthService;

      setUpAll(() {
        registerFallbackValue(
          DivineVideoDraft.create(
            id: 'fallback',
            clips: const [],
            title: '',
            description: '',
            hashtags: const {},
            selectedApproach: 'video',
          ),
        );
      });

      setUp(() async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        mockDraftStorage = _MockDraftStorageService();
        mockAuthService = createMockAuthService();
        final db = AppDatabase.test(NativeDatabase.memory());
        addTearDown(db.close);
        container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(db),
            sharedPreferencesProvider.overrideWithValue(prefs),
            draftStorageServiceProvider.overrideWithValue(mockDraftStorage),
            authServiceProvider.overrideWithValue(mockAuthService),
          ],
        );
        // A restorable clip must point at media that actually exists on disk;
        // restoreDraft drops clips whose source file is gone.
        tempDir = await Directory.systemTemp.createTemp('restore_draft_test');
        clipVideoPath = '${tempDir.path}/clip.mp4';
        clipThumbnailPath = '${tempDir.path}/clip_thumb.jpg';
        await File(clipVideoPath).writeAsBytes(const [0]);
        await File(clipThumbnailPath).writeAsBytes(const [0]);
      });

      tearDown(() async {
        container.dispose();
        if (tempDir.existsSync()) await tempDir.delete(recursive: true);
      });

      test('returns false when draft is not found', () async {
        when(
          () => mockDraftStorage.getDraftById(any()),
        ).thenAnswer((_) async => null);

        final result = await container
            .read(videoEditorProvider.notifier)
            .restoreDraft();

        expect(result, isFalse);
        verify(
          () => mockDraftStorage.getDraftById(VideoEditorConstants.autoSaveId),
        ).called(1);
      });

      test('returns false when draft is not found for custom id', () async {
        when(
          () => mockDraftStorage.getDraftById('custom-draft-id'),
        ).thenAnswer((_) async => null);

        final result = await container
            .read(videoEditorProvider.notifier)
            .restoreDraft('custom-draft-id');

        expect(result, isFalse);
        verify(
          () => mockDraftStorage.getDraftById('custom-draft-id'),
        ).called(1);
      });

      test('uses autoSaveId when no draftId is provided', () async {
        when(
          () => mockDraftStorage.getDraftById(any()),
        ).thenAnswer((_) async => null);

        await container.read(videoEditorProvider.notifier).restoreDraft();

        verify(
          () => mockDraftStorage.getDraftById(VideoEditorConstants.autoSaveId),
        ).called(1);
      });

      test(
        'removes the signed-in creator from restored collaborator state',
        () async {
          const creatorPubkey =
              'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
          const collaboratorPubkey =
              'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
          when(
            () => mockAuthService.currentPublicKeyHex,
          ).thenReturn(creatorPubkey);
          final draft = DivineVideoDraft.create(
            id: 'draft-1',
            clips: [
              DivineVideoClip(
                id: 'present',
                video: EditorVideo.file(clipVideoPath),
                thumbnailPath: clipThumbnailPath,
                duration: const Duration(seconds: 3),
                recordedAt: DateTime.now(),
                targetAspectRatio: .vertical,
                originalAspectRatio: 9 / 16,
              ),
            ],
            title: 'Title',
            description: '',
            hashtags: const {},
            selectedApproach: 'video',
            collaboratorPubkeys: {
              creatorPubkey.toUpperCase(),
              NostrKeyUtils.encodePubKey(creatorPubkey),
              collaboratorPubkey,
            },
          );
          when(
            () => mockDraftStorage.getDraftById('draft-1'),
          ).thenAnswer((_) async => draft);

          final result = await container
              .read(videoEditorProvider.notifier)
              .restoreDraft('draft-1');

          expect(result, isTrue);
          expect(
            container.read(videoEditorProvider).collaboratorPubkeys,
            {collaboratorPubkey},
          );
        },
      );

      test('keeps a published series edited as one video a video that is only '
          'saved, through the next autosave', () async {
        const edit = SeriesVideoEdit(watermarkText: 'creator');
        final draft = DivineVideoDraft.create(
          id: 'draft-1',
          clips: [
            DivineVideoClip(
              id: 'present',
              video: EditorVideo.file(clipVideoPath),
              thumbnailPath: clipThumbnailPath,
              duration: const Duration(seconds: 3),
              recordedAt: DateTime.now(),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
            ),
          ],
          title: 'Road trip',
          description: '',
          hashtags: const {},
          selectedApproach: 'video',
          localOnly: true,
          maxOutputDuration: const Duration(minutes: 2),
          seriesVideoEdit: edit,
        );
        when(
          () => mockDraftStorage.getDraftById('draft-1'),
        ).thenAnswer((_) async => draft);

        await container
            .read(videoEditorProvider.notifier)
            .restoreDraft('draft-1');

        final timeline = container.read(clipManagerProvider);
        expect(timeline.savesOnly, isTrue);
        expect(timeline.maxOutputDuration, const Duration(minutes: 2));
        final next = container
            .read(videoEditorProvider.notifier)
            .getActiveDraft();
        expect(next.seriesVideoEdit, edit);
        expect(next.maxOutputDuration, const Duration(minutes: 2));
        expect(next.isLocalOnly, isTrue);
      });

      group('series', () {
        DivineVideoDraft draftWith(VideoSeriesSelection? series) =>
            DivineVideoDraft.create(
              id: 'draft-series',
              clips: [
                DivineVideoClip(
                  id: 'present',
                  video: EditorVideo.file(clipVideoPath),
                  thumbnailPath: clipThumbnailPath,
                  duration: const Duration(seconds: 3),
                  recordedAt: DateTime.now(),
                  targetAspectRatio: .vertical,
                  originalAspectRatio: 9 / 16,
                ),
              ],
              title: 'Episode',
              description: '',
              hashtags: const {},
              selectedApproach: 'video',
              seriesSelection: series,
            );

        test('reopens a failed "Only me" upload as "Only me"', () async {
          when(
            () => mockDraftStorage.getDraftById('draft-series'),
          ).thenAnswer(
            (_) async => draftWith(
              null,
            ).asPrivatePost().copyWith(publishStatus: PublishStatus.failed),
          );

          final notifier = container.read(videoEditorProvider.notifier);
          expect(await notifier.restoreDraft('draft-series'), isTrue);

          expect(container.read(videoEditorProvider).localOnly, isTrue);
        });

        test(
          'restores a device-only draft until its creator changes audience',
          () async {
            when(
              () => mockDraftStorage.getDraftById('draft-series'),
            ).thenAnswer(
              (_) async =>
                  draftWith(null)
                      .copyWith(publishStatus: PublishStatus.localOnly),
            );

            final notifier = container.read(videoEditorProvider.notifier);
            expect(await notifier.restoreDraft('draft-series'), isTrue);
            expect(container.read(videoEditorProvider).localOnly, isTrue);
            expect(notifier.getActiveDraft().canPost, isFalse);

            notifier.setLocalOnly(value: false);
            expect(notifier.getActiveDraft().canPost, isTrue);
          },
        );

        test('restores the series the draft was saved with', () async {
          const series = NewVideoSeries(
            name: 'Meet the neighbors',
            description: 'One neighbor a day.',
          );
          when(
            () => mockDraftStorage.getDraftById('draft-series'),
          ).thenAnswer((_) async => draftWith(series));

          final restored = await container
              .read(videoEditorProvider.notifier)
              .restoreDraft('draft-series');

          expect(restored, isTrue);
          expect(container.read(videoEditorProvider).seriesSelection, series);
        });

        for (final (id, pending, published) in [
          ('draft-before-first-episode', false, 0),
          ('draft-series', false, 1),
          ('draft-series', true, 0),
          (VideoEditorConstants.autoSaveId, false, 1),
        ]) {
          test(
            'Save for Later keeps one series retry ($id, pending append: $pending)',
            () async {
              const six = Duration(seconds: 6);
              final series = ExistingVideoSeries(
                '30005:${testPubkeyFromSeed(1)}:travel',
              );
              final original = draftWith(series);
              final retry = original.copyWith(
                id: id,
                clips: [
                  original.clips.single.copyWith(
                    duration: const Duration(seconds: 12),
                  ),
                ],
                maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
                seriesPartsPublished: published,
                seriesEpisodeNotAdded: pending
                    ? '34236:${testPubkeyFromSeed(1)}:first'
                    : null,
                seriesPublishedUntil: pending || published > 0 ? six : null,
              );
              final drafts = {retry.id: retry};
              when(() => mockDraftStorage.getDraftById(retry.id))
                  .thenAnswer((_) async => drafts[retry.id]);
              when(
                () => mockDraftStorage.saveDraft(
                  any(),
                  deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
                  ownedFilesMemo: any(named: 'ownedFilesMemo'),
                ),
              ).thenAnswer((call) async {
                final draft =
                    call.positionalArguments.single as DivineVideoDraft;
                drafts[draft.id] = draft;
              });
              when(
                () => mockDraftStorage.moveSeriesAutosaveToDraft(
                  matches: any(named: 'matches'),
                ),
              ).thenAnswer((call) async {
                final source = drafts.remove(VideoEditorConstants.autoSaveId)!;
                const keptId = 'draft_kept';
                drafts[keptId] = source.copyWith(id: keptId);
                return keptId;
              });

              final notifier = container.read(videoEditorProvider.notifier);
              await notifier.initialize(draftId: retry.id);
              notifier.updateSeriesPart(1, title: 'Next stop');
              expect(
                await notifier.saveAsDraft(enforceCreateNewDraft: true),
                DraftSaveOutcome.saved,
              );

              expect(drafts, hasLength(1));
              final saved = drafts.values.single;
              expect(saved.id, isNot(VideoEditorConstants.autoSaveId));
              if (id != VideoEditorConstants.autoSaveId) expect(saved.id, id);
              expect(saved.seriesSelection, series);
              expect(saved.seriesEpisodeNotAdded, retry.seriesEpisodeNotAdded);
              expect(saved.remainingSeriesPlan, retry.remainingSeriesPlan);
              expect(saved.seriesParts[1]?.title, 'Next stop');
            },
          );
        }

        test(
          'Save for Later keeps a series the Library could not save',
          () async {
            final original = draftWith(null).copyWith(
              maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
            );
            final series = ExistingVideoSeries(
              '30005:${testPubkeyFromSeed(1)}:garden',
            );
            final pending = container.read(pendingRecordingSeriesProvider);
            var creates = 0;
            await pending.create(
              owner: mockDraftStorage.ownerPubkey,
              draftId: original.id,
              firstClipId: original.clips.first.id,
              automatic: true,
              request: NewVideoSeries(name: original.title),
              createSeries: (_) async {
                creates++;
                return series;
              },
            );
            when(() => mockDraftStorage.getDraftById(original.id))
                .thenAnswer((_) async => original);
            when(() => mockDraftStorage.saveDraft(any()))
                .thenAnswer((_) async {});
            when(mockDraftStorage.deleteAutosavedDraft)
                .thenAnswer((_) async => false);
            final notifier = container.read(videoEditorProvider.notifier);
            await notifier.initialize(draftId: original.id);
            expect(container.read(videoEditorProvider).seriesSelection, series);
            expect(
              await notifier.saveAsDraft(enforceCreateNewDraft: true),
              DraftSaveOutcome.saved,
            );
            final saved = verify(() => mockDraftStorage.saveDraft(captureAny()))
                .captured
                .cast<DivineVideoDraft>()
                .single;
            expect(saved.id, original.id);
            expect(saved.seriesSelection, series);
            expect(creates, 1);
            expect(
              pending.recover(
                owner: mockDraftStorage.ownerPubkey,
                draftId: original.id,
                firstClipId: original.clips.first.id,
                selection: null,
              ),
              isNull,
            );
          },
        );

        test(
          'retains the parked series identity and its original source',
          () async {
            final parked = draftWith(null).copyWith(
              id: '${VideoEditorConstants.publishPrefixId}_1',
              sourceDraftId: 'original',
              maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
            );
            when(() => mockDraftStorage.getDraftById(parked.id))
                .thenAnswer((_) async => parked);
            when(() => mockDraftStorage.draftExists('${parked.id}_part1'))
                .thenAnswer((_) async => false);
            when(() => mockDraftStorage.saveDraft(any()))
                .thenAnswer((_) async {});
            when(mockDraftStorage.deleteAutosavedDraft)
                .thenAnswer((_) async => false);
            final notifier = container.read(videoEditorProvider.notifier);
            await notifier.initialize(draftId: parked.id);

            expect(
              notifier.getActiveDraft(forPublish: true).sourceDraftId,
              'original',
            );
            expect(
              await notifier.saveAsDraft(enforceCreateNewDraft: true),
              DraftSaveOutcome.saved,
            );
            final saved = verify(() => mockDraftStorage.saveDraft(captureAny()))
                .captured
                .cast<DivineVideoDraft>()
                .single;
            expect(saved.id, parked.id);
            expect(saved.sourceDraftId, 'original');
          },
        );

        test(
          'a missing posted source invalidates the render on editor restore',
          () async {
            const six = Duration(seconds: 6);
            final draft = draftWith(null);
            final second = draft.clips.single.copyWith(duration: six);
            when(() => mockDraftStorage.getDraftById(draft.id)).thenAnswer(
              (_) async => draft.copyWith(
                clips: [
                  second.copyWith(
                    id: 'first',
                    video: EditorVideo.file('$clipVideoPath.gone'),
                  ),
                  second,
                ],
                finalRenderedClip: second.copyWith(
                  id: 'render',
                  duration: six * 2,
                ),
                maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
                seriesPartsPublished: 1,
                seriesPublishedUntil: six,
              ),
            );
            final notifier = container.read(videoEditorProvider.notifier);
            expect(await notifier.restoreDraft(draft.id), isTrue);
            final saved = notifier.getActiveDraft(isAutosave: true);
            expect(saved.clips.single.id, second.id);
            expect(saved.finalRenderedClip, isNull);
            expect(saved.seriesPublishedUntil, Duration.zero);
          },
        );

        test('posts episode text written before a render that ends '
            'early', () async {
          addTearDown(
            () => VideoEditorRenderService.renderVideoToClipOverride = null,
          );
          final draft = draftWith(null);
          final clip = draft.clips.single.copyWith(
            duration: const Duration(milliseconds: 12310),
          );
          when(() => mockDraftStorage.getDraftById(draft.id)).thenAnswer(
            (_) async => draft.copyWith(
              clips: [clip],
              maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
            ),
          );
          final render = Completer<(DivineVideoClip, String?)>();
          VideoEditorRenderService.renderVideoToClipOverride = ({
            required clips,
            required editorStateHistory,
            parameters,
            taskId,
            maxOutputDuration,
          }) => render.future;
          final notifier = container.read(videoEditorProvider.notifier);
          await notifier.restoreDraft(draft.id);

          final rendering = notifier.startRenderVideo();
          notifier.updateSeriesPart(2, title: 'The descent');
          render.complete((
            clip.copyWith(
              id: 'render',
              duration: const Duration(milliseconds: 12300),
            ),
            null,
          ));
          await rendering;

          when(() => mockDraftStorage.getDraftById(any()))
              .thenAnswer((_) async => null);
          when(() => mockDraftStorage.isDraftOwnedByAnotherAccount(any()))
              .thenAnswer((_) async => false);
          when(() => mockDraftStorage.draftExists(any()))
              .thenAnswer((_) async => false);
          when(() => mockDraftStorage.saveDraft(any()))
              .thenAnswer((_) async {});
          when(() => mockDraftStorage.deleteDraft(any()))
              .thenAnswer((_) async {});
          final posted = <String>[];
          final result =
              await SeriesPartsPublish(
                drafts: mockDraftStorage,
                onProgress: ({required draftId, required progress}) {},
                cut: (series, window, partId) async => (
                  clip: clip.copyWith(id: partId, duration: window.duration),
                  proofManifestJson: null,
                ),
              ).publish(notifier.getActiveDraft(forPublish: true), (
                part,
              ) async {
                posted.add(part.title);
                return const PublishSuccess();
              });

          expect(result, isA<PublishSuccess>());
          expect(posted, ['Episode', '', 'The descent']);
        });

        test('restores where a 60s draft was cut', () async {
          when(() => mockDraftStorage.getDraftById('draft-series')).thenAnswer(
            (_) async => draftWith(null).copyWith(
              maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
              seriesCuts: const [Duration(seconds: 2)],
            ),
          );

          await container
              .read(videoEditorProvider.notifier)
              .restoreDraft('draft-series');

          expect(
            container.read(clipManagerProvider).seriesCuts,
            equals(const [Duration(seconds: 2)]),
          );
        });

        test(
          'preview and autosave skip a posted clip moved to the end',
          () async {
            const six = Duration(seconds: 6);
            final original = draftWith(null);
            final first = original.clips.single.copyWith(duration: six);
            final next = first.copyWith(id: 'next');
            when(() => mockDraftStorage.getDraftById('draft-series'))
                .thenAnswer(
                  (_) async => original.copyWith(
                    clips: [first, next],
                    maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
                    seriesPartsPublished: 1,
                    seriesPublishedUntil: six,
                  ),
                );
            final notifier = container.read(videoEditorProvider.notifier);
            await notifier.restoreDraft('draft-series');
            container.read(clipManagerProvider.notifier).replaceClips(
              [next, first],
              autosave: false,
            );
            final preview = container
                .read(videoEditorProvider)
                .seriesPlanFor(
                  container.read(clipManagerProvider),
                );
            expect(preview.indexed, [
              (1, const VideoSeriesPartWindow(start: Duration.zero, end: six)),
            ]);
            final saved = notifier.getActiveDraft(isAutosave: true);
            expect(saved.remainingSeriesPlan, preview);
          },
        );

        for (final delete in [true, false]) {
          test(
            'repositions the checkpoint after ${delete ? 'deleting' : 'trimming'} the published clip',
            () async {
              final original = draftWith(null);
              final first = original.clips.single.copyWith(
                duration: const Duration(seconds: 6),
              );
              final next = first.copyWith(id: 'next');
              when(() => mockDraftStorage.getDraftById('draft-series'))
                  .thenAnswer(
                    (_) async => original.copyWith(
                      clips: [first, next],
                      maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
                      seriesPartsPublished: 1,
                      seriesPublishedUntil: const Duration(seconds: 6),
                    ),
                  );
              final notifier = container.read(videoEditorProvider.notifier);
              await notifier.restoreDraft('draft-series');
              container.read(clipManagerProvider.notifier).replaceClips([
                if (!delete)
                  first.copyWith(trimEnd: const Duration(seconds: 2)),
                next,
              ], autosave: false);
              final saved = notifier.getActiveDraft(isAutosave: true);
              expect(saved.seriesPartsPublished, 1);
              expect(
                saved.seriesPublishedUntil,
                Duration(seconds: delete ? 0 : 4),
              );
            },
          );
        }

        test('keeps the parts of a 60s draft already out', () async {
          when(() => mockDraftStorage.getDraftById('draft-series')).thenAnswer(
            (_) async => draftWith(null).copyWith(
              maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
              seriesPartsPublished: 2,
              seriesEpisodeNotAdded: '34236:owner:part-3',
              seriesPublishedUntil: const Duration(seconds: 18),
            ),
          );

          final notifier = container.read(videoEditorProvider.notifier);
          await notifier.restoreDraft('draft-series');

          final draft = notifier.getActiveDraft();
          expect(draft.seriesPartsPublished, 2);
          expect(draft.seriesEpisodeNotAdded, '34236:owner:part-3');
          expect(draft.seriesPublishedUntil, const Duration(seconds: 18));
        });

        test('drops a series chosen earlier when the draft has none', () async {
          final notifier = container.read(videoEditorProvider.notifier)
            ..setSeriesSelection(const NewVideoSeries(name: 'Earlier'));
          when(
            () => mockDraftStorage.getDraftById('draft-series'),
          ).thenAnswer((_) async => draftWith(null));

          final restored = await notifier.restoreDraft('draft-series');

          expect(restored, isTrue);
          expect(container.read(videoEditorProvider).seriesSelection, isNull);
        });
      });

      group('reply context', () {
        const replyContext = VideoReplyContext(
          rootEventId: '1111111111111111111111111111111111111111111111111111111111111111',
          rootEventKind: 34236,
          rootAuthorPubkey: '2222222222222222222222222222222222222222222222222222222222222222',
          parentCommentId: '3333333333333333333333333333333333333333333333333333333333333333',
          parentAuthorPubkey: '4444444444444444444444444444444444444444444444444444444444444444',
        );

        DivineVideoDraft draftWith({VideoReplyContext? videoReplyContext}) =>
            DivineVideoDraft.create(
              id: 'draft-1',
              clips: [
                DivineVideoClip(
                  id: 'present',
                  video: EditorVideo.file(clipVideoPath),
                  thumbnailPath: clipThumbnailPath,
                  duration: const Duration(seconds: 3),
                  recordedAt: DateTime.now(),
                  targetAspectRatio: .vertical,
                  originalAspectRatio: 9 / 16,
                ),
              ],
              title: 'Title',
              description: '',
              hashtags: const {},
              selectedApproach: 'video',
              videoReplyContext: videoReplyContext,
            );

        test('a reopened reply draft publishes as a reply again', () async {
          when(
            () => mockDraftStorage.getDraftById('draft-1'),
          ).thenAnswer((_) async => draftWith(videoReplyContext: replyContext));

          final notifier = container.read(videoEditorProvider.notifier);
          final result = await notifier.restoreDraft('draft-1');

          expect(result, isTrue);
          expect(container.read(videoReplyContextProvider), replyContext);
          expect(notifier.getActiveDraft().videoReplyContext, replyContext);
        });

        test(
          'a draft without a reply target drops the context left by an '
          'abandoned reply',
          () async {
            container
                .read(videoReplyContextProvider.notifier)
                .set(replyContext);
            when(
              () => mockDraftStorage.getDraftById('draft-1'),
            ).thenAnswer((_) async => draftWith());

            final notifier = container.read(videoEditorProvider.notifier);
            final result = await notifier.restoreDraft('draft-1');

            expect(result, isTrue);
            expect(container.read(videoReplyContextProvider), isNull);
            expect(notifier.getActiveDraft().videoReplyContext, isNull);
          },
        );
      });

      test('restores hashtags under the hashtag rules', () async {
        final draft = DivineVideoDraft.create(
          id: 'draft-1',
          clips: [
            DivineVideoClip(
              id: 'present',
              video: EditorVideo.file(clipVideoPath),
              thumbnailPath: clipThumbnailPath,
              duration: const Duration(seconds: 3),
              recordedAt: DateTime.now(),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
            ),
          ],
          title: 'Title',
          description: '',
          hashtags: {'Funny', 'VineHashtagsMasterList' * 10},
          selectedApproach: 'video',
        );
        when(
          () => mockDraftStorage.getDraftById('draft-1'),
        ).thenAnswer((_) async => draft);

        final result = await container
            .read(videoEditorProvider.notifier)
            .restoreDraft('draft-1');

        expect(result, isTrue);
        expect(container.read(videoEditorProvider).tags, equals({'funny'}));
      });

      test('drops a restored tag once the caption loses its hashtag', () async {
        final draft = DivineVideoDraft.create(
          id: 'draft-1',
          clips: [
            DivineVideoClip(
              id: 'present',
              video: EditorVideo.file(clipVideoPath),
              thumbnailPath: clipThumbnailPath,
              duration: const Duration(seconds: 3),
              recordedAt: DateTime.now(),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
            ),
          ],
          title: 'Title',
          description: 'meet #funny',
          hashtags: {'funny', 'manual'},
          selectedApproach: 'video',
        );
        when(
          () => mockDraftStorage.getDraftById('draft-1'),
        ).thenAnswer((_) async => draft);
        final notifier = container.read(videoEditorProvider.notifier);
        expect(await notifier.restoreDraft('draft-1'), isTrue);

        notifier.updateMetadata(description: 'meet');

        expect(container.read(videoEditorProvider).tags, {'manual'});
      });

      test(
        'drops clips whose source video file is missing on restore',
        () async {
          final draft = DivineVideoDraft.create(
            id: 'draft-1',
            clips: [
              DivineVideoClip(
                id: 'present',
                video: EditorVideo.file(clipVideoPath),
                thumbnailPath: clipThumbnailPath,
                duration: const Duration(seconds: 3),
                recordedAt: DateTime.now(),
                targetAspectRatio: .vertical,
                originalAspectRatio: 9 / 16,
              ),
              // This clip's media was deleted by FileCleanupService after it
              // was removed mid-session; the draft's undo history still carries
              // it. Restoring it would freeze the editor (COMPOSITION_ERROR).
              DivineVideoClip(
                id: 'orphan',
                video: EditorVideo.file('${tempDir.path}/deleted.mp4'),
                duration: const Duration(seconds: 3),
                recordedAt: DateTime.now(),
                targetAspectRatio: .vertical,
                originalAspectRatio: 9 / 16,
              ),
            ],
            title: 'Title',
            description: '',
            hashtags: const {},
            selectedApproach: 'video',
          );
          when(
            () => mockDraftStorage.getDraftById('draft-1'),
          ).thenAnswer((_) async => draft);

          final result = await container
              .read(videoEditorProvider.notifier)
              .restoreDraft('draft-1');

          expect(result, isTrue);
          final clips = container.read(clipManagerProvider).clips;
          expect(
            clips.map((c) => c.id),
            ['present'],
            reason:
                'the clip with a missing source file must be dropped, '
                'leaving only the clip whose media still exists',
          );
        },
      );

      test(
        'repairs a frames-only stop-motion clip thumbnail from its first still',
        () async {
          // A frames-only stop-motion draft with no rendered video and a
          // missing thumbnail must repair from its first still, not reach for
          // requireVideo (which throws on a video-less clip) and abort restore.
          final framePath = '${tempDir.path}/frame_a.jpg';
          await File(framePath).writeAsBytes(const [0]);
          final draft = DivineVideoDraft.create(
            id: 'sm-draft',
            clips: [
              DivineVideoClip(
                id: 'sm',
                stopMotionFrames: [
                  StopMotionClipFrame(
                    path: framePath,
                    duration: const Duration(milliseconds: 83),
                  ),
                ],
                duration: const Duration(milliseconds: 83),
                recordedAt: DateTime.now(),
                targetAspectRatio: .vertical,
                originalAspectRatio: 9 / 16,
              ),
            ],
            title: 'Title',
            description: '',
            hashtags: const {},
            selectedApproach: 'video',
          );
          when(
            () => mockDraftStorage.getDraftById('sm-draft'),
          ).thenAnswer((_) async => draft);

          final result = await container
              .read(videoEditorProvider.notifier)
              .restoreDraft('sm-draft');

          expect(result, isTrue);
          final clips = container.read(clipManagerProvider).clips;
          expect(clips, hasLength(1));
          expect(clips.single.thumbnailPath, framePath);
        },
      );

      test('returns false when every clip has a missing source file', () async {
        final draft = DivineVideoDraft.create(
          id: 'draft-1',
          clips: [
            DivineVideoClip(
              id: 'orphan',
              video: EditorVideo.file('${tempDir.path}/deleted.mp4'),
              duration: const Duration(seconds: 3),
              recordedAt: DateTime.now(),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
            ),
          ],
          title: 'Title',
          description: '',
          hashtags: const {},
          selectedApproach: 'video',
        );
        when(
          () => mockDraftStorage.getDraftById('draft-1'),
        ).thenAnswer((_) async => draft);

        final result = await container
            .read(videoEditorProvider.notifier)
            .restoreDraft('draft-1');

        expect(result, isFalse);
        expect(container.read(clipManagerProvider).clips, isEmpty);
      });

      test(
        'drops clip-source credits when the reused clip is deleted',
        () async {
          const sourceCreator =
              'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
          final draft = DivineVideoDraft.create(
            id: 'draft-1',
            clips: [
              DivineVideoClip(
                id: 'reused',
                video: EditorVideo.file(clipVideoPath),
                thumbnailPath: clipThumbnailPath,
                duration: const Duration(seconds: 3),
                recordedAt: DateTime.now(),
                targetAspectRatio: .vertical,
                originalAspectRatio: 9 / 16,
                sourceAuthorPubkey: sourceCreator,
                sourceAddressableId: '34236:$sourceCreator:reused-source',
                sourceRelayHint: 'wss://source.relay',
              ),
            ],
            title: 'Title',
            description: '',
            hashtags: const {},
            selectedApproach: 'video',
            clipSourceCredits: const [
              ClipSourceCredit(
                authorPubkey: sourceCreator,
                addressableId: '34236:$sourceCreator:reused-source',
                relayUrl: 'wss://source.relay',
              ),
            ],
          );
          when(
            () => mockDraftStorage.getDraftById('draft-1'),
          ).thenAnswer((_) async => draft);

          await container
              .read(videoEditorProvider.notifier)
              .restoreDraft('draft-1');
          container.read(clipManagerProvider.notifier).replaceClips([
            DivineVideoClip(
              id: 'local',
              video: EditorVideo.file(clipVideoPath),
              duration: const Duration(seconds: 3),
              recordedAt: DateTime.now(),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
            ),
          ], autosave: false);

          expect(
            container
                .read(videoEditorProvider.notifier)
                .getActiveDraft()
                .clipSourceCredits,
            isEmpty,
            reason:
                'a clip-source credit is a factual claim about footage in the '
                'video; deleting the reused clip must not leave the credit '
                'behind to be published and notify its creator',
          );
        },
      );

      test(
        'drops clip-source credits of a clip whose media went missing',
        () async {
          const sourceCreator =
              'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
          final draft = DivineVideoDraft.create(
            id: 'draft-1',
            clips: [
              DivineVideoClip(
                id: 'present',
                video: EditorVideo.file(clipVideoPath),
                thumbnailPath: clipThumbnailPath,
                duration: const Duration(seconds: 3),
                recordedAt: DateTime.now(),
                targetAspectRatio: .vertical,
                originalAspectRatio: 9 / 16,
              ),
              DivineVideoClip(
                id: 'orphan',
                video: EditorVideo.file('${tempDir.path}/deleted.mp4'),
                duration: const Duration(seconds: 3),
                recordedAt: DateTime.now(),
                targetAspectRatio: .vertical,
                originalAspectRatio: 9 / 16,
                sourceAuthorPubkey: sourceCreator,
                sourceAddressableId: '34236:$sourceCreator:reused-source',
                sourceRelayHint: 'wss://source.relay',
              ),
            ],
            title: 'Title',
            description: '',
            hashtags: const {},
            selectedApproach: 'video',
            clipSourceCredits: const [
              ClipSourceCredit(
                authorPubkey: sourceCreator,
                addressableId: '34236:$sourceCreator:reused-source',
                relayUrl: 'wss://source.relay',
              ),
            ],
          );
          when(
            () => mockDraftStorage.getDraftById('draft-1'),
          ).thenAnswer((_) async => draft);

          await container
              .read(videoEditorProvider.notifier)
              .restoreDraft('draft-1');

          expect(
            container
                .read(videoEditorProvider.notifier)
                .getActiveDraft()
                .clipSourceCredits,
            isEmpty,
            reason:
                'restore drops the orphaned clip, so its footage is no longer '
                'in the video and its credit must go with it',
          );
        },
      );

      test('restores the saved cover position onto state', () async {
        final draft = DivineVideoDraft.create(
          id: 'draft-1',
          clips: [
            DivineVideoClip(
              id: 'c1',
              video: EditorVideo.file(clipVideoPath),
              thumbnailPath: clipThumbnailPath,
              duration: const Duration(seconds: 3),
              recordedAt: DateTime.now(),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
            ),
          ],
          title: 'Title',
          description: '',
          hashtags: const {},
          selectedApproach: 'video',
          thumbnailTimestamp: const Duration(milliseconds: 900),
        );
        when(
          () => mockDraftStorage.getDraftById('draft-1'),
        ).thenAnswer((_) async => draft);

        final result = await container
            .read(videoEditorProvider.notifier)
            .restoreDraft('draft-1');

        expect(result, isTrue);
        expect(
          container.read(videoEditorProvider).thumbnailTimestamp,
          const Duration(milliseconds: 900),
          reason: 'reopening a draft must restore the selected cover position',
        );
      });

      test('restores the durable custom cover path onto state', () async {
        final draft = DivineVideoDraft.create(
          id: 'draft-1',
          clips: [
            DivineVideoClip(
              id: 'c1',
              video: EditorVideo.file(clipVideoPath),
              thumbnailPath: clipThumbnailPath,
              duration: const Duration(seconds: 3),
              recordedAt: DateTime.now(),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
            ),
          ],
          title: 'Title',
          description: '',
          hashtags: const {},
          selectedApproach: 'video',
          thumbnailTimestamp: const Duration(milliseconds: 900),
          customThumbnailPath: '/docs/cover.jpg',
        );
        when(
          () => mockDraftStorage.getDraftById('draft-1'),
        ).thenAnswer((_) async => draft);

        await container
            .read(videoEditorProvider.notifier)
            .restoreDraft('draft-1');

        expect(
          container.read(videoEditorProvider).customThumbnailPath,
          '/docs/cover.jpg',
          reason:
              'the selected cover image path must survive reopening a draft, '
              'independently of finalRenderedClip (#5181)',
        );
      });

      test(
        'restores a draft whose editorEditingParameters contain a sticker '
        'widget layer without crashing on the widgetLoader assertion',
        () async {
          const sticker = StickerData.network(
            'https://stickers.example.com/heart.png',
            description: LocalizedText({'en': 'Red heart'}),
            tags: ['heart'],
            packData: StickerPackData(
              packId: 'reactions',
              packName: 'Reactions',
            ),
          );
          final stickerLayer = WidgetLayer(
            width: 120,
            widget: const VideoEditorSticker(
              sticker: sticker,
              enableLimitCacheSize: false,
            ),
            meta: sticker.toJson(),
            exportConfigs: WidgetLayerExportConfigs(
              id: 'sticker-${sticker.description.fallback}',
              meta: sticker.toJson(),
            ),
          );
          final params = CompleteParameters(
            blur: 0,
            originalImageSize: const Size(1080, 1920),
            temporaryDecodedImageSize: const Size(1080, 1920),
            bodySize: const Size(400, 800),
            editorSize: const Size(400, 800),
            matrixFilterList: const [],
            matrixTuneAdjustmentsList: const [],
            startTime: null,
            endTime: null,
            cropWidth: null,
            cropHeight: null,
            rotateTurns: 0,
            cropX: null,
            cropY: null,
            flipX: false,
            flipY: false,
            image: Uint8List(0),
            isTransformed: false,
            layers: [stickerLayer],
          );

          // Mirror how a draft persists editorEditingParameters: the in-memory
          // CompleteParameters is serialized via toMap() and round-tripped
          // through JSON into storage.
          final persistedParameters =
              json.decode(json.encode(params.toMap())) as Map<String, dynamic>;

          final draft = DivineVideoDraft.create(
            id: 'draft-1',
            clips: [
              DivineVideoClip(
                id: 'c1',
                video: EditorVideo.file(clipVideoPath),
                thumbnailPath: clipThumbnailPath,
                duration: const Duration(seconds: 3),
                recordedAt: DateTime.now(),
                targetAspectRatio: .vertical,
                originalAspectRatio: 9 / 16,
              ),
            ],
            title: 'Title',
            description: '',
            hashtags: const {},
            selectedApproach: 'video',
            editorEditingParameters: persistedParameters,
          );
          when(
            () => mockDraftStorage.getDraftById('draft-1'),
          ).thenAnswer((_) async => draft);

          // restoreDraft rehydrates editorEditingParameters via
          // completeParametersFromDraftMap, which threads
          // videoEditorStickerWidgetLoader so the exported-by-id sticker layer
          // rebuilds into a VideoEditorSticker. Reverting that call site to a
          // bare CompleteParameters.fromMap would throw the widgetLoader
          // assertion here, surfacing as a thrown restore rather than a green
          // test (#5474).
          final result = await container
              .read(videoEditorProvider.notifier)
              .restoreDraft('draft-1');

          expect(result, isTrue);
        },
      );

      test(
        'viewing a draft is read-only: restore keeps the finalRenderedClip '
        'instead of invalidating it (#5956)',
        () async {
          final renderedPath = '${tempDir.path}/rendered.mp4';
          await File(renderedPath).writeAsBytes(const [0]);

          final draft = DivineVideoDraft.create(
            id: 'draft-1',
            clips: [
              DivineVideoClip(
                id: 'c1',
                video: EditorVideo.file(clipVideoPath),
                thumbnailPath: clipThumbnailPath,
                duration: const Duration(seconds: 3),
                recordedAt: DateTime.now(),
                targetAspectRatio: .vertical,
                originalAspectRatio: 9 / 16,
              ),
            ],
            title: 'Title',
            description: '',
            hashtags: const {},
            selectedApproach: 'video',
            finalRenderedClip: DivineVideoClip(
              id: 'rendered',
              video: EditorVideo.file(renderedPath),
              thumbnailPath: clipThumbnailPath,
              duration: const Duration(seconds: 3),
              recordedAt: DateTime.now(),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
            ),
          );
          when(
            () => mockDraftStorage.getDraftById('draft-1'),
          ).thenAnswer((_) async => draft);

          final result = await container
              .read(videoEditorProvider.notifier)
              .restoreDraft('draft-1');

          expect(result, isTrue);
          expect(
            container.read(videoEditorProvider).finalRenderedClip?.id,
            'rendered',
            reason:
                'restoring a draft to view it must not autosave: an autosave '
                'invalidates (and deletes) the restored finalRenderedClip and '
                'bumps lastModified, making the draft look freshly saved',
          );
        },
      );

      test('drops a final render cached by an older renderer', () async {
        final renderedPath = '${tempDir.path}/rendered.mp4';
        await File(renderedPath).writeAsBytes(const [0]);

        final draft = DivineVideoDraft.create(
          id: 'draft-1',
          clips: [
            DivineVideoClip(
              id: 'c1',
              video: EditorVideo.file(clipVideoPath),
              thumbnailPath: clipThumbnailPath,
              duration: const Duration(seconds: 3),
              recordedAt: DateTime.now(),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
            ),
          ],
          title: 'Title',
          description: '',
          hashtags: const {},
          selectedApproach: 'video',
          finalRenderedClip: DivineVideoClip(
            id: 'rendered',
            video: EditorVideo.file(renderedPath),
            thumbnailPath: clipThumbnailPath,
            duration: const Duration(seconds: 3),
            recordedAt: DateTime.now(),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          ),
        ).copyWith(finalRenderVersion: 0);
        when(
          () => mockDraftStorage.getDraftById('draft-1'),
        ).thenAnswer((_) async => draft);

        final result = await container
            .read(videoEditorProvider.notifier)
            .restoreDraft('draft-1');

        expect(result, isTrue);
        expect(
          container.read(videoEditorProvider).finalRenderedClip,
          isNull,
          reason:
              'a render cached before pro_video_editor 2.13.2 can carry '
              "another render's crop or filters, so Done must render again",
        );
      });

      test(
        'viewing a draft is read-only: no re-save fires once the autosave '
        'debounce elapses (#5956)',
        () {
          final renderedPath = '${tempDir.path}/rendered.mp4';
          File(renderedPath).writeAsBytesSync(const [0]);

          final draft = DivineVideoDraft.create(
            id: 'draft-1',
            clips: [
              DivineVideoClip(
                id: 'c1',
                video: EditorVideo.file(clipVideoPath),
                thumbnailPath: clipThumbnailPath,
                duration: const Duration(seconds: 3),
                recordedAt: DateTime.now(),
                targetAspectRatio: .vertical,
                originalAspectRatio: 9 / 16,
              ),
            ],
            title: 'Title',
            description: '',
            hashtags: const {},
            selectedApproach: 'video',
            finalRenderedClip: DivineVideoClip(
              id: 'rendered',
              video: EditorVideo.file(renderedPath),
              thumbnailPath: clipThumbnailPath,
              duration: const Duration(seconds: 3),
              recordedAt: DateTime.now(),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
            ),
          );
          when(
            () => mockDraftStorage.getDraftById('draft-1'),
          ).thenAnswer((_) async => draft);

          fakeAsync((async) {
            bool? result;
            unawaited(
              container
                  .read(videoEditorProvider.notifier)
                  .restoreDraft('draft-1')
                  .then((value) => result = value),
            );
            async.flushMicrotasks();
            expect(result, isTrue);

            // Elapse well past the autosave debounce; a restore that
            // re-triggers autosave would re-save the draft here, bumping
            // lastModified and reordering it to the top of the drafts list.
            async.elapse(const Duration(seconds: 10));

            verifyNever(
              () => mockDraftStorage.saveDraft(
                any(),
                deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
                ownedFilesMemo: any(named: 'ownedFilesMemo'),
              ),
            );
          });
        },
      );

      test(
        'saves over-64KB draft for editing, keeps Post blocked after restore '
        'in a fresh editor, and clears once shortened',
        () async {
          final renderedPath = '${tempDir.path}/rendered_over_limit.mp4';
          await File(renderedPath).writeAsBytes(const [0]);
          final overLimitDescription =
              'x' * (VideoEditorConstants.maxMetadataBytes + 128);
          final savedById = <String, DivineVideoDraft>{};

          when(
            () => mockDraftStorage.saveDraft(
              any(),
              deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
              ownedFilesMemo: any(named: 'ownedFilesMemo'),
            ),
          ).thenAnswer((invocation) async {
            final saved =
                invocation.positionalArguments.first as DivineVideoDraft;
            savedById[saved.id] = saved;
          });
          when(() => mockDraftStorage.deleteAutosavedDraft()).thenAnswer(
            (_) async => true,
          );
          when(() => mockDraftStorage.getDraftById(any())).thenAnswer(
            (invocation) async =>
                savedById[invocation.positionalArguments.first as String],
          );

          final clip = DivineVideoClip(
            id: 'clip-1',
            video: EditorVideo.file(clipVideoPath),
            thumbnailPath: clipThumbnailPath,
            duration: const Duration(seconds: 3),
            recordedAt: DateTime.now(),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          );
          final renderedClip = DivineVideoClip(
            id: 'rendered-1',
            video: EditorVideo.file(renderedPath),
            thumbnailPath: clipThumbnailPath,
            duration: const Duration(seconds: 3),
            recordedAt: DateTime.now(),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          );

          // 1. Authoring session pastes an over-64KB caption and explicitly
          // saves a local draft for later editing.
          container.read(clipManagerProvider.notifier).replaceClips(
            [clip],
            autosave: false,
          );
          final authorNotifier = container.read(videoEditorProvider.notifier)
            ..setDraftId('draft-over-limit')
            ..updateMetadata(
              title: 'Draft title',
              description: overLimitDescription,
            );
          expect(
            container.read(videoEditorProvider).metadataLimitReached,
            isTrue,
          );

          final outcome = await authorNotifier.saveAsDraft();
          expect(outcome, DraftSaveOutcome.saved);

          final savedDraft = savedById['draft-over-limit'];
          expect(savedDraft, isNotNull);
          expect(savedDraft!.description, overLimitDescription);

          // Attach a current rendered clip so only the 64KB bound blocks Post
          // after restore.
          savedById['draft-over-limit'] = savedDraft.copyWith(
            finalRenderedClip: renderedClip,
          );

          // 2. Fresh editor restores the over-64KB draft.
          SharedPreferences.setMockInitialValues({});
          final freshPrefs = await SharedPreferences.getInstance();
          final freshContainer = ProviderContainer(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(freshPrefs),
              draftStorageServiceProvider.overrideWithValue(mockDraftStorage),
              authServiceProvider.overrideWithValue(mockAuthService),
            ],
          );
          addTearDown(freshContainer.dispose);

          final freshNotifier = freshContainer.read(
            videoEditorProvider.notifier,
          );
          expect(
            await freshNotifier.restoreDraft('draft-over-limit'),
            isTrue,
          );

          final restoredState = freshContainer.read(videoEditorProvider);
          expect(restoredState.description, overLimitDescription);
          expect(restoredState.finalRenderedClip, isNotNull);
          expect(restoredState.metadataLimitReached, isTrue);
          expect(restoredState.isValidToPost, isFalse);

          // 3. Shortening back under 64KB clears the limit and re-enables Post.
          freshNotifier.updateMetadata(description: 'shortened caption');
          final recoveredState = freshContainer.read(videoEditorProvider);
          expect(recoveredState.metadataLimitReached, isFalse);
          expect(recoveredState.isValidToPost, isTrue);
        },
      );

      test(
        'marks metadataLimitReached on restore when caption plus Add Yours '
        'sticker hashtag in editorStateHistory exceeds 64KB',
        () async {
          final renderedPath = '${tempDir.path}/rendered_sticker_limit.mp4';
          await File(renderedPath).writeAsBytes(const [0]);
          final exactLimitCaption = 'x' * VideoEditorConstants.maxMetadataBytes;
          const sticker = SocialStickerData(
            kind: SocialStickerKind.addYours,
            prompt: 'Show your desk',
            hashtag: 'desksetup',
          );
          final draft = DivineVideoDraft.create(
            id: 'draft-sticker-limit',
            clips: [
              DivineVideoClip(
                id: 'clip-1',
                video: EditorVideo.file(clipVideoPath),
                thumbnailPath: clipThumbnailPath,
                duration: const Duration(seconds: 3),
                recordedAt: DateTime.now(),
                targetAspectRatio: .vertical,
                originalAspectRatio: 9 / 16,
              ),
            ],
            title: '',
            description: exactLimitCaption,
            hashtags: const {},
            selectedApproach: 'video',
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
            finalRenderedClip: DivineVideoClip(
              id: 'rendered-1',
              video: EditorVideo.file(renderedPath),
              thumbnailPath: clipThumbnailPath,
              duration: const Duration(seconds: 3),
              recordedAt: DateTime.now(),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
            ),
          );
          when(
            () => mockDraftStorage.getDraftById('draft-sticker-limit'),
          ).thenAnswer((_) async => draft);

          final notifier = container.read(videoEditorProvider.notifier);
          expect(await notifier.restoreDraft('draft-sticker-limit'), isTrue);

          final restoredState = container.read(videoEditorProvider);
          expect(restoredState.description, exactLimitCaption);
          expect(restoredState.stickerCredits.hashtags, {'desksetup'});
          expect(restoredState.metadataLimitReached, isTrue);
          expect(restoredState.isValidToPost, isFalse);

          notifier.updateMetadata(
            description: 'x' * (VideoEditorConstants.maxMetadataBytes - 9),
          );
          final recoveredState = container.read(videoEditorProvider);
          expect(recoveredState.metadataLimitReached, isFalse);
          expect(recoveredState.isValidToPost, isTrue);
        },
      );
    });
  });

  group('VideoEditorProviderState reusesExternalAudio', () {
    final sourceVideoId = 'b' * 64;

    CompleteParameters paramsWithTrack(AudioEvent track) =>
        CompleteParameters.fromMap(<String, dynamic>{}).copyWith(
          meta: {
            VideoEditorConstants.audioStateHistoryKey: [track.toJson()],
          },
        );

    AudioEvent sound({String? anchorClipId}) => AudioEvent(
      id: 'video_$sourceVideoId',
      pubkey: 'c' * 64,
      createdAt: 1700000000,
      anchorClipId: anchorClipId,
    );

    test('is false with no selected sound and no editor tracks', () {
      expect(VideoEditorProviderState().reusesExternalAudio, isFalse);
    });

    test("is true when another creator's reused sound is selected", () {
      final state = VideoEditorProviderState(selectedSound: sound());
      expect(state.reusesExternalAudio, isTrue);
    });

    test(
      "is true when the editor timeline has another creator's reused track",
      () {
        final state = VideoEditorProviderState(
          editorEditingParameters: paramsWithTrack(sound()),
        );
        expect(state.reusesExternalAudio, isTrue);
      },
    );

    test(
      "is false when the only track is the video's own clip-anchored sound",
      () {
        final state = VideoEditorProviderState(
          editorEditingParameters: paramsWithTrack(sound(anchorClipId: 'c1')),
        );
        expect(state.reusesExternalAudio, isFalse);
      },
    );

    test('is false when a bundled divine sound is selected', () {
      final state = VideoEditorProviderState(
        selectedSound: AudioEvent.fromBundledSound(
          VineSound(
            id: 'boom',
            title: 'Vine Boom',
            assetPath: 'assets/sounds/vine-boom.mp3',
            duration: const Duration(seconds: 1),
          ),
        ),
      );
      expect(state.reusesExternalAudio, isFalse);
    });

    test('is false when the added track is self-imported audio', () {
      final state = VideoEditorProviderState(
        editorEditingParameters: paramsWithTrack(
          AudioEvent.fromLocalImport(
            id: 'local_import_1700000000000',
            filePath: '/tmp/beat.mp3',
            createdAt: 1700000000,
            title: 'beat',
            mimeType: 'audio/mpeg',
          ),
        ),
      );
      expect(state.reusesExternalAudio, isFalse);
    });

    test('is false when the added track is a voice-over take', () {
      final state = VideoEditorProviderState(
        editorEditingParameters: paramsWithTrack(
          AudioEvent.fromLocalImport(
            id: 'local_import_voice_over_1700000000000',
            filePath: '/tmp/voice.m4a',
            createdAt: 1700000000,
            title: 'Take 1',
            mimeType: 'audio/mp4',
          ),
        ),
      );
      expect(state.reusesExternalAudio, isFalse);
    });
  });

  group('getActiveDraft audio attribution', () {
    late ProviderContainer container;

    // A reused original sound added through the editor's "add music" flow —
    // credited to the source creator, not the reusing user (#6057).
    final sourceVideoId = 'b' * 64;
    final sourceCreator = 'c' * 64;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      container
          .read(clipManagerProvider.notifier)
          .addClip(
            limitClipDuration: false,
            video: EditorVideo.file('/docs/original.mp4'),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
            duration: const Duration(seconds: 2),
          );
    });

    tearDown(() {
      container.dispose();
    });

    AudioEvent reusedOriginalSound({String? anchorClipId}) => AudioEvent(
      id: 'video_$sourceVideoId',
      pubkey: sourceCreator,
      createdAt: 1700000000,
      url: 'https://media.divine.video/abc',
      duration: 6,
      sourceVideoReference: '34236:$sourceCreator:vine-xyz',
      anchorClipId: anchorClipId,
    );

    void seedEditorAudioTrack(AudioEvent track) {
      final params = CompleteParameters.fromMap(<String, dynamic>{}).copyWith(
        meta: {
          VideoEditorConstants.audioStateHistoryKey: [track.toJson()],
        },
      );
      container
          .read(videoEditorProvider.notifier)
          .updateEditorEditingParameters(params);
    }

    DivineVideoClip timelineClip({
      String id = 'clip-1',
      String? sourceAuthorPubkey,
      String? sourceEventId,
      String? sourceAddressableId,
      String? sourceRelayHint,
    }) {
      return DivineVideoClip(
        id: id,
        video: EditorVideo.file('/docs/$id.mp4'),
        duration: const Duration(seconds: 2),
        recordedAt: DateTime(2026),
        targetAspectRatio: .vertical,
        originalAspectRatio: 9 / 16,
        sourceAuthorPubkey: sourceAuthorPubkey,
        sourceEventId: sourceEventId,
        sourceAddressableId: sourceAddressableId,
        sourceRelayHint: sourceRelayHint,
      );
    }

    test('credits a reused editor timeline sound in the publish draft', () {
      seedEditorAudioTrack(reusedOriginalSound());

      final draft = container
          .read(videoEditorProvider.notifier)
          .getActiveDraft();

      expect(draft.selectedSound?.id, equals('video_$sourceVideoId'));
      expect(draft.selectedSound?.pubkey, equals(sourceCreator));
      expect(
        draft.inspiredByVideo?.addressableId,
        equals('34236:$sourceCreator:vine-xyz'),
      );
    });

    test('does not derive editor-track attribution for autosave', () {
      seedEditorAudioTrack(reusedOriginalSound());

      final draft = container
          .read(videoEditorProvider.notifier)
          .getActiveDraft(isAutosave: true);

      expect(draft.selectedSound, isNull);
    });

    test("skips the video's own clip-anchored original sound", () {
      seedEditorAudioTrack(reusedOriginalSound(anchorClipId: 'clip-1'));

      final draft = container
          .read(videoEditorProvider.notifier)
          .getActiveDraft();

      expect(draft.selectedSound, isNull);
    });

    test('credits a single reused clip source in the publish draft', () {
      container.read(clipManagerProvider.notifier).replaceClips([
        timelineClip(
          sourceAddressableId: '34236:$sourceCreator:clip-source',
          sourceRelayHint: 'wss://source.relay',
        ),
      ], autosave: false);

      final draft = container
          .read(videoEditorProvider.notifier)
          .getActiveDraft();

      expect(
        draft.inspiredByVideo?.addressableId,
        equals('34236:$sourceCreator:clip-source'),
      );
      expect(draft.inspiredByVideo?.relayUrl, equals('wss://source.relay'));
    });

    test(
      'series defer clip inspiration but retain selected sound attribution',
      () {
        container.read(clipManagerProvider.notifier)
          ..setMaxOutputDuration(VideoEditorConstants.seriesMaxDuration)
          ..replaceClips([
            timelineClip(sourceAddressableId: '34236:${'d' * 64}:clip-source'),
          ], autosave: false);
        final editor = container.read(videoEditorProvider.notifier);
        expect(editor.getActiveDraft().inspiredByVideo, isNull);
        expect(editor.getActiveDraft(isAutosave: true).inspiredByVideo, isNull);
        seedEditorAudioTrack(reusedOriginalSound());
        expect(editor.getActiveDraft().selectedSound, isNull);
        expect(editor.getActiveDraft().inspiredByVideo, isNull);
        editor.selectSound(reusedOriginalSound());
        expect(
          editor.getActiveDraft().selectedSound?.sourceVideoReference,
          '34236:$sourceCreator:vine-xyz',
        );
        expect(editor.getActiveDraft().inspiredByVideo, isNull);
      },
    );

    test('keeps sound attribution ahead of reused clip attribution', () {
      container.read(clipManagerProvider.notifier).replaceClips([
        timelineClip(
          sourceAddressableId: '34236:${'d' * 64}:clip-source',
          sourceRelayHint: 'wss://clip.relay',
        ),
      ], autosave: false);
      container
          .read(videoEditorProvider.notifier)
          .selectSound(reusedOriginalSound());

      final draft = container
          .read(videoEditorProvider.notifier)
          .getActiveDraft();

      expect(
        draft.inspiredByVideo?.addressableId,
        equals('34236:$sourceCreator:vine-xyz'),
      );
      expect(draft.inspiredByVideo?.relayUrl, isNull);
    });

    test('credits one reused clip source mixed with local clips', () {
      container.read(clipManagerProvider.notifier).replaceClips([
        timelineClip(id: 'local-clip'),
        timelineClip(
          id: 'reused-clip',
          sourceAddressableId: '34236:$sourceCreator:clip-source',
          sourceRelayHint: 'wss://source.relay',
        ),
      ], autosave: false);

      final draft = container
          .read(videoEditorProvider.notifier)
          .getActiveDraft();

      expect(
        draft.inspiredByVideo?.addressableId,
        equals('34236:$sourceCreator:clip-source'),
      );
    });

    test('keeps all clip-source credits when reused sources disagree', () {
      container.read(clipManagerProvider.notifier).replaceClips([
        timelineClip(
          id: 'source-a',
          sourceAuthorPubkey: 'd' * 64,
          sourceAddressableId: '34236:${'d' * 64}:source-a',
          sourceRelayHint: 'wss://source-a.relay',
        ),
        timelineClip(
          id: 'source-b',
          sourceAuthorPubkey: 'e' * 64,
          sourceAddressableId: '34236:${'e' * 64}:source-b',
          sourceRelayHint: 'wss://source-b.relay',
        ),
      ], autosave: false);

      final draft = container
          .read(videoEditorProvider.notifier)
          .getActiveDraft();

      expect(draft.inspiredByVideo, isNull);
      expect(
        draft.clipSourceCredits.map((credit) => credit.addressableId),
        equals([
          '34236:${'d' * 64}:source-a',
          '34236:${'e' * 64}:source-b',
        ]),
      );
    });

    test('credits author-only reused clip provenance', () {
      container.read(clipManagerProvider.notifier).replaceClips([
        timelineClip(
          id: 'author-only',
          sourceAuthorPubkey: sourceCreator,
          sourceEventId: sourceVideoId,
          sourceRelayHint: 'wss://source.relay',
        ),
      ], autosave: false);

      final draft = container
          .read(videoEditorProvider.notifier)
          .getActiveDraft();

      expect(draft.inspiredByVideo, isNull);
      expect(draft.clipSourceCredits, hasLength(1));
      expect(draft.clipSourceCredits.single.authorPubkey, sourceCreator);
      expect(draft.clipSourceCredits.single.eventId, sourceVideoId);
      expect(draft.clipSourceCredits.single.relayUrl, 'wss://source.relay');
    });
  });

  group('a song picked in the camera', () {
    late ProviderContainer container;
    late VideoEditorNotifier notifier;
    final songEventId = 'b' * 64;
    final songCreator = testPubkeyFromSeed(1);

    final song = AudioEvent(
      id: songEventId,
      pubkey: songCreator,
      createdAt: 1700000000,
      url: 'https://media.divine.video/song',
      duration: 6,
      sourceVideoReference: '34236:$songCreator:song-video',
    );
    final otherSong = AudioEvent(
      id: '${'d' * 64}-1700000000001',
      pubkey: testPubkeyFromSeed(2),
      createdAt: 1700000000,
      url: 'https://media.divine.video/other-song',
      duration: 6,
    );

    /// The track the editor makes of [song] when it opens.
    final seededTrack = song.copyWith(
      id: '${song.id}-1700000000000',
      startTime: Duration.zero,
      endTime: const Duration(seconds: 2),
    );

    Map<String, dynamic> audioMeta(List<AudioEvent> tracks) => {
      VideoEditorConstants.audioStateHistoryKey: [
        for (final track in tracks) track.toJson(),
      ],
    };

    /// Persists the edits up to the current one, as the editor does on every
    /// change. It leaves out the entry the session started from.
    void storeHistory(List<List<AudioEvent>> edits) =>
        notifier.updateEditorStateHistory({
          'position': edits.length - 1,
          if (edits.isNotEmpty)
            'history': [
              for (final tracks in edits)
                {'layers': const <Object>[], 'meta': audioMeta(tracks)},
            ],
        });

    /// Hands over the edit, as the editor does on Next.
    void tapNext(List<AudioEvent> tracks) =>
        notifier.updateEditorEditingParameters(
          CompleteParameters.fromMap(
            const <String, dynamic>{},
          ).copyWith(meta: audioMeta(tracks)),
        );

    Future<List<String>> renderedSongUrls() async {
      CompleteParameters? rendered;
      VideoEditorRenderService.renderVideoToClipOverride =
          ({
            required clips,
            required editorStateHistory,
            parameters,
            taskId,
            maxOutputDuration,
          }) async {
            rendered = parameters;
            return (
              DivineVideoClip(
                id: 'rendered',
                video: EditorVideo.file('/docs/rendered.mp4'),
                duration: const Duration(seconds: 2),
                recordedAt: DateTime(2026),
                targetAspectRatio: .vertical,
                originalAspectRatio: 9 / 16,
              ),
              null,
            );
          };
      await notifier.startRenderVideo();
      return [
        for (final track in rendered!.audioTracks) ?track.audio.networkUrl,
      ];
    }

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      container
          .read(clipManagerProvider.notifier)
          .addClip(
            limitClipDuration: false,
            video: EditorVideo.file('/docs/original.mp4'),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
            duration: const Duration(seconds: 2),
          );
      notifier = container.read(videoEditorProvider.notifier)
        ..selectRecorderAudioTrack(song);
    });

    tearDown(() {
      VideoEditorRenderService.renderVideoToClipOverride = null;
      container.dispose();
    });

    test('plays and is credited while its track is on the timeline', () async {
      tapNext([seededTrack]);

      expect(await renderedSongUrls(), [song.url]);
      expect(notifier.getActiveDraft().selectedSound, song);
    });

    test('plays and is credited without a visit to the editor', () async {
      expect(await renderedSongUrls(), [song.url]);
      expect(notifier.getActiveDraft().selectedSound, song);
    });

    test('leaves the export and the credit when it is deleted', () async {
      storeHistory([const []]);
      tapNext(const []);

      expect(await renderedSongUrls(), isEmpty);
      final draft = notifier.getActiveDraft(forPublish: true);
      expect(draft.selectedSound, isNull);
      expect(draft.inspiredByVideo, isNull);
    });

    test('hands the credit to the song added after it was deleted', () async {
      storeHistory([
        const [],
        [otherSong],
      ]);
      tapNext([otherSong]);

      expect(await renderedSongUrls(), [otherSong.url]);
      expect(notifier.getActiveDraft().selectedSound?.id, otherSong.id);
    });

    test('comes back when the deletion is undone', () async {
      storeHistory([const []]);
      tapNext(const []);

      storeHistory(const []);
      expect(
        notifier.getActiveDraft().selectedSound,
        song,
        reason: 'a draft saved before the next Next keeps the song',
      );

      tapNext([seededTrack]);
      expect(await renderedSongUrls(), [song.url]);
      expect(notifier.getActiveDraft().selectedSound, song);
    });

    test('comes back when a swap after Next is undone before saving', () async {
      storeHistory([
        const [],
        [otherSong],
      ]);
      tapNext([otherSong]);

      storeHistory(const []);
      expect(
        notifier.getActiveDraft().selectedSound,
        song,
        reason:
            'undoing back to the start must ignore stale Next parameters '
            'from the undone swap',
      );
    });
  });

  group('updateEditorEditingParameters audio-only changes', () {
    late ProviderContainer container;
    final sourceVideoId = 'b' * 64;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
    });

    tearDown(() {
      container.dispose();
    });

    CompleteParameters paramsWithTracks(List<AudioEvent> tracks) =>
        CompleteParameters.fromMap(<String, dynamic>{}).copyWith(
          meta: {
            VideoEditorConstants.audioStateHistoryKey: tracks
                .map((t) => t.toJson())
                .toList(),
          },
        );

    AudioEvent reusedSound() => AudioEvent(
      id: 'video_$sourceVideoId',
      pubkey: 'c' * 64,
      createdAt: 1700000000,
    );

    test(
      'refreshes the snapshot when only the audio meta changes so the reuse '
      "toggle tracks add/remove of another creator's sound",
      () {
        final notifier = container.read(videoEditorProvider.notifier);

        notifier.updateEditorEditingParameters(
          paramsWithTracks([reusedSound()]),
        );
        expect(
          container.read(videoEditorProvider).reusesExternalAudio,
          isTrue,
          reason: 'adding a reused sound must update the snapshot',
        );

        // Remove the sound. The only change is the audio meta — every render
        // field CompleteParameters.diff compares (empty audioTracks field
        // included) is identical, so without the audio-meta check the update
        // is skipped and the snapshot stays stale.
        notifier.updateEditorEditingParameters(paramsWithTracks(const []));
        expect(
          container.read(videoEditorProvider).reusesExternalAudio,
          isFalse,
          reason:
              'removing the reused sound must refresh the snapshot even though '
              'diff() sees no change in the render-time audioTracks field',
        );
      },
    );

    test(
      'refreshes the snapshot when audio meta transitions between missing '
      'and empty list',
      () {
        final notifier = container.read(videoEditorProvider.notifier)
          ..selectRecorderAudioTrack(reusedSound());

        notifier.updateEditorEditingParameters(
          CompleteParameters.fromMap(const <String, dynamic>{}),
        );
        expect(
          container.read(videoEditorProvider).playedSelectedSound,
          isNotNull,
        );

        // Transitioning from missing audio key (null) to empty list ([]) must
        // not be treated as unchanged, or the deleted camera song stays active.
        notifier.updateEditorEditingParameters(paramsWithTracks(const []));
        expect(
          container.read(videoEditorProvider).playedSelectedSound,
          isNull,
        );

        // And transitioning back from empty list ([]) to missing audio key
        // (null) must restore the camera song.
        notifier.updateEditorEditingParameters(
          CompleteParameters.fromMap(const <String, dynamic>{}),
        );
        expect(
          container.read(videoEditorProvider).playedSelectedSound,
          isNotNull,
        );
      },
    );
  });

  group('updateEditorEditingParameters effect-only changes', () {
    late ProviderContainer container;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
    });

    tearDown(() {
      container.dispose();
    });

    CompleteParameters paramsWithEffects(List<VideoEffect> effects) =>
        CompleteParameters.fromMap(<String, dynamic>{}).copyWith(
          meta: {
            VideoEditorConstants.effectsStateHistoryKey: [
              for (final effect in effects) effect.toMap(),
            ],
          },
        );

    test('stores parameters whose only change is the effects, so the export '
        'renders the new effect', () {
      final notifier = container.read(videoEditorProvider.notifier);

      notifier.updateEditorEditingParameters(paramsWithEffects(const []));
      notifier.updateEditorEditingParameters(
        paramsWithEffects(const [VideoEffect.vhs(intensity: 0.4)]),
      );

      expect(
        container
            .read(videoEditorProvider)
            .editorEditingParameters
            ?.videoEffectsFromCompleteMeta,
        const [VideoEffect.vhs(intensity: 0.4)],
      );
    });

    test('stores parameters whose only change is an echo, so the export '
        'renders it', () {
      const echo = EditorVideoEffect.custom(
        id: 'echo-1',
        custom: CustomVideoEffect(
          id: echoVideoEffectId,
          params: {EditorVideoEffect.intensityParam: 0.6},
        ),
      );
      CompleteParameters paramsWithEntries(List<EditorVideoEffect> entries) =>
          CompleteParameters.fromMap(<String, dynamic>{}).copyWith(
            meta: {
              VideoEditorConstants.effectsStateHistoryKey: [
                for (final entry in entries) entry.toMap(),
              ],
            },
          );
      final notifier = container.read(videoEditorProvider.notifier);

      notifier.updateEditorEditingParameters(paramsWithEntries(const []));
      notifier.updateEditorEditingParameters(paramsWithEntries(const [echo]));

      expect(
        container
            .read(videoEditorProvider)
            .editorEditingParameters
            ?.customVideoEffectsFromCompleteMeta,
        [echo.custom],
      );
    });
  });

  group('cover thumbnail persistence', () {
    late ProviderContainer container;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test('getActiveDraft sources thumbnailTimestamp from the persisted '
        'cover position when finalRenderedClip is absent', () {
      final notifier = container.read(videoEditorProvider.notifier);

      container
          .read(clipManagerProvider.notifier)
          .addClip(
            limitClipDuration: false,
            video: EditorVideo.file('/docs/original.mp4'),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
            duration: const Duration(seconds: 2),
          );

      // The cover lives only on state, mirroring the window after invalidation
      // clears finalRenderedClip but before a re-render.
      notifier.state = notifier.state.copyWith(
        thumbnailTimestamp: const Duration(milliseconds: 1200),
        customThumbnailPath: '/docs/cover.jpg',
      );

      final draft = notifier.getActiveDraft();

      expect(
        draft.thumbnailTimestamp,
        const Duration(milliseconds: 1200),
        reason:
            'the published cover is derived from draft.thumbnailTimestamp, so '
            'it must reflect the selected position even without a rendered clip',
      );
      expect(
        draft.customThumbnailPath,
        '/docs/cover.jpg',
        reason:
            'the durable cover path must persist so the drafts list keeps '
            'showing the selected cover after finalRenderedClip is cleared',
      );
    });
  });

  group('saveAsDraft', () {
    late _MockDraftStorageService mockDraftStorage;
    late _RecordingAnalyticsSink analytics;
    late ProviderContainer container;

    setUpAll(() {
      registerFallbackValue(
        DivineVideoDraft.create(
          id: 'fallback',
          clips: const [],
          title: '',
          description: '',
          hashtags: const {},
          selectedApproach: 'video',
        ),
      );
    });

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      mockDraftStorage = _MockDraftStorageService();
      when(mockDraftStorage.deleteAutosavedDraft)
          .thenAnswer((_) async => false);
      analytics = _RecordingAnalyticsSink();
      container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          draftStorageServiceProvider.overrideWithValue(mockDraftStorage),
          analyticsEventSinkProvider.overrideWithValue(analytics),
        ],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test('returns saved and clears isSavingDraft on success', () async {
      when(() => mockDraftStorage.saveDraft(any())).thenAnswer((_) async {});

      final result = await container
          .read(videoEditorProvider.notifier)
          .saveAsDraft(enforceCreateNewDraft: true);

      expect(result, equals(DraftSaveOutcome.saved));
      expect(
        container.read(videoEditorProvider).isSavingDraft,
        isFalse,
        reason: 'a successful save must re-enable the save button',
      );
    });

    test('saving a named recording as local updates its existing row and leaves the camera slot alone', () async {
      when(() => mockDraftStorage.saveDraft(any())).thenAnswer((_) async {});
      final notifier = container.read(videoEditorProvider.notifier)
        ..setDraftId('draft-existing')
        ..setLocalOnly(value: true);
      expect(
        await notifier.saveDraftForLater(() async => true),
        DraftSaveOutcome.saved,
      );
      final saved =
          verify(() => mockDraftStorage.saveDraft(captureAny())).captured.single
              as DivineVideoDraft;
      expect(saved.id, 'draft-existing');
      expect(saved.isLocalOnly, isTrue);
      verifyNever(mockDraftStorage.deleteAutosavedDraft);
    });

    test(
      'saveDraftForLater saves a new draft after the gallery copy',
      () async {
        when(() => mockDraftStorage.saveDraft(any())).thenAnswer((_) async {});
        final notifier = container.read(videoEditorProvider.notifier);
        final copied = Completer<bool>();

        final saving = notifier.saveDraftForLater(() => copied.future);
        expect(container.read(videoEditorProvider).isSavingDraft, isTrue);
        expect(
          await notifier.saveDraftForLater(() async => true),
          equals(DraftSaveOutcome.alreadyInProgress),
        );
        copied.complete(true);

        expect(await saving, equals(DraftSaveOutcome.saved));
        final saved =
            verify(() => mockDraftStorage.saveDraft(captureAny()))
                    .captured
                    .single
                as DivineVideoDraft;
        expect(saved.id, isNot(VideoEditorConstants.autoSaveId));
        expect(container.read(videoEditorProvider).isSavingDraft, isFalse);
      },
    );

    test('saveDraftForLater reports the post details once saved', () async {
      when(() => mockDraftStorage.saveDraft(any())).thenAnswer((_) async {});
      final notifier = container.read(videoEditorProvider.notifier)
        ..updateMetadata(title: 'First ascent')
        ..setLocalOnly(value: true);

      await notifier.saveDraftForLater(() async => true);

      final reported = analytics.postDetails.single;
      expect(reported, containsPair('action', 'save_draft'));
      expect(reported, containsPair('has_only_me', 1));
      expect(reported, containsPair('has_title', 1));
      expect(reported, containsPair('has_description', 0));
    });

    test('saveDraftForLater reports nothing when the save fails', () async {
      when(
        () => mockDraftStorage.saveDraft(any()),
      ).thenThrow(Exception('Write failed'));

      expect(
        await container
            .read(videoEditorProvider.notifier)
            .saveDraftForLater(() async => true),
        DraftSaveOutcome.failed,
      );
      expect(analytics.postDetails, isEmpty);
    });

    test('clears isSavingDraft and returns timedOut when the write hangs', () {
      // Reproduces the dead "Save for later" button: a draft write that never
      // resolves must not leave isSavingDraft stuck true for the session.
      when(
        () => mockDraftStorage.saveDraft(any()),
      ).thenAnswer((_) => Completer<void>().future);

      fakeAsync((async) {
        final notifier = container.read(videoEditorProvider.notifier);
        DraftSaveOutcome? result;
        unawaited(
          notifier
              .saveAsDraft(enforceCreateNewDraft: true)
              .then((value) => result = value),
        );

        expect(
          container.read(videoEditorProvider).isSavingDraft,
          isTrue,
          reason: 'the button is disabled while a save is in flight',
        );

        async.elapse(
          VideoEditorConstants.draftSaveTimeout + const Duration(seconds: 1),
        );

        expect(
          result,
          equals(DraftSaveOutcome.timedOut),
          reason: 'a timed-out save reports failure',
        );
        expect(
          container.read(videoEditorProvider).isSavingDraft,
          isFalse,
          reason: 'a timed-out save must re-enable the save button',
        );
      });
    });

    test('returns failed and clears isSavingDraft when the write throws', () {
      // The cause of an unexpected write failure must surface (logged +
      // reported) instead of hiding behind a generic snackbar. Use a
      // SqliteException — the shape a real DB-lock / disk-full write actually
      // throws up from the Drift DAO — so the test exercises the production
      // failure mode rather than a StateError the cause will rarely be.
      when(() => mockDraftStorage.saveDraft(any())).thenThrow(
        SqliteException(extendedResultCode: 5, message: 'database is locked'),
      );

      fakeAsync((async) {
        final notifier = container.read(videoEditorProvider.notifier);
        DraftSaveOutcome? result;
        unawaited(
          notifier
              .saveAsDraft(enforceCreateNewDraft: true)
              .then((value) => result = value),
        );
        async.flushMicrotasks();

        expect(result, equals(DraftSaveOutcome.failed));
        expect(
          container.read(videoEditorProvider).isSavingDraft,
          isFalse,
          reason: 'a failed save must re-enable the save button',
        );
      });
    });

    test(
      'returns alreadyInProgress while a previous save is still in flight',
      () {
        when(
          () => mockDraftStorage.saveDraft(any()),
        ).thenAnswer((_) => Completer<void>().future);

        fakeAsync((async) {
          final notifier = container.read(videoEditorProvider.notifier);
          unawaited(notifier.saveAsDraft(enforceCreateNewDraft: true));
          async.flushMicrotasks();

          DraftSaveOutcome? secondResult;
          unawaited(
            notifier
                .saveAsDraft(enforceCreateNewDraft: true)
                .then((value) => secondResult = value),
          );
          async.flushMicrotasks();

          expect(
            secondResult,
            equals(DraftSaveOutcome.alreadyInProgress),
            reason: 'concurrent saves are rejected by the in-flight guard',
          );
        });
      },
    );

    test('does not abandon autosave cleanup after a successful draft save', () {
      // The autosave delete must run to completion: an abandoned delete could
      // later wipe a new session's recovery point. So a stalled cleanup keeps
      // isSavingDraft true and the save unresolved rather than being dropped.
      when(() => mockDraftStorage.saveDraft(any())).thenAnswer((_) async {});
      fakeAsync((async) {
        // Create the completer inside the fake zone so completing it later is
        // driven by `async.flushMicrotasks()` rather than the root zone.
        final cleanup = Completer<bool>();
        when(mockDraftStorage.deleteAutosavedDraft).thenAnswer(
          (_) => cleanup.future,
        );

        final notifier = container.read(videoEditorProvider.notifier);
        DraftSaveOutcome? result;
        unawaited(
          notifier
              .saveAsDraft(enforceCreateNewDraft: true)
              .then((value) => result = value),
        );

        // Let the write resolve so we are parked on the pending cleanup.
        async.flushMicrotasks();
        // Time passing must not abandon the cleanup.
        async.elapse(
          VideoEditorConstants.draftSaveTimeout + const Duration(seconds: 5),
        );

        expect(
          result,
          isNull,
          reason: 'the save stays in flight while the cleanup is pending',
        );
        expect(
          container.read(videoEditorProvider).isSavingDraft,
          isTrue,
          reason: 'the autosave cleanup is not abandoned on a timeout',
        );

        cleanup.complete(true);
        async.flushMicrotasks();

        expect(result, equals(DraftSaveOutcome.saved));
        expect(
          container.read(videoEditorProvider).isSavingDraft,
          isFalse,
          reason: 'the save resolves once the cleanup lands',
        );
      });
    });
  });

  group('flushPendingAutosave', () {
    late _MockDraftStorageService mockDraftStorage;
    late AppDatabase database;
    late ProviderContainer container;

    setUpAll(() {
      registerFallbackValue(
        DivineVideoDraft.create(
          id: 'fallback',
          clips: const [],
          title: '',
          description: '',
          hashtags: const {},
          selectedApproach: 'video',
        ),
      );
    });

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      mockDraftStorage = _MockDraftStorageService();
      database = AppDatabase.test(NativeDatabase.memory());
      when(mockDraftStorage.deleteAutosavedDraft)
          .thenAnswer((_) async => false);
      container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          draftStorageServiceProvider.overrideWithValue(mockDraftStorage),
          databaseProvider.overrideWithValue(database),
        ],
      );
    });

    tearDown(() async {
      container.dispose();
      await database.close();
    });

    void stubSuccessfulAutosave() {
      when(
        () => mockDraftStorage.saveDraft(
          any(),
          deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
          ownedFilesMemo: any(named: 'ownedFilesMemo'),
        ),
      ).thenAnswer((_) async {});
    }

    test('returns false without writing when no autosave is pending', () async {
      final result = await container
          .read(videoEditorProvider.notifier)
          .flushPendingAutosave();

      expect(result, isFalse);
      verifyNever(
        () => mockDraftStorage.saveDraft(
          any(),
          deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
          ownedFilesMemo: any(named: 'ownedFilesMemo'),
        ),
      );
    });

    test(
      'an earlier autosave cannot overwrite an explicit local save',
      () async {
        final started = Completer<void>();
        final finish = Completer<void>();
        final saved = <PublishStatus>[];
        when(
          () => mockDraftStorage.saveDraft(
            any(),
            deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
            ownedFilesMemo: any(named: 'ownedFilesMemo'),
          ),
        ).thenAnswer((call) async {
          final draft = call.positionalArguments.first as DivineVideoDraft;
          if (!started.isCompleted) {
            started.complete();
            await finish.future;
          }
          saved.add(draft.publishStatus);
        });
        final notifier = container.read(videoEditorProvider.notifier)
          ..setDraftId('draft-existing');
        container
            .read(clipManagerProvider.notifier)
            .addClip(
              limitClipDuration: false,
              video: EditorVideo.file('/path/to/video.mp4'),
              targetAspectRatio: AspectRatio.square,
              originalAspectRatio: 9 / 16,
              duration: const Duration(seconds: 6),
            );
        notifier.updateMetadata(title: 'Before');
        final autosave = notifier.flushPendingAutosave();
        await started.future;
        notifier.setLocalOnly(value: true);
        final save = notifier.saveDraftForLater(() async => true);
        await pumpEventQueue();
        expect(saved, isEmpty);
        finish.complete();
        expect(await autosave, isTrue);
        expect(await save, DraftSaveOutcome.saved);
        expect(saved, [PublishStatus.draft, PublishStatus.localOnly]);
        verifyNever(mockDraftStorage.deleteAutosavedDraft);
      },
    );

    test('persists pending autosave and prevents timer re-fire', () {
      stubSuccessfulAutosave();

      fakeAsync((async) {
        final notifier = container.read(videoEditorProvider.notifier);
        container
            .read(clipManagerProvider.notifier)
            .addClip(
              limitClipDuration: false,
              video: EditorVideo.file('/path/to/video.mp4'),
              targetAspectRatio: AspectRatio.square,
              originalAspectRatio: 9 / 16,
              duration: const Duration(seconds: 6),
            );
        notifier.updateMetadata(title: 'Almost lost');

        bool? result;
        unawaited(
          notifier.flushPendingAutosave().then((value) => result = value),
        );
        async.flushMicrotasks();

        expect(result, isTrue);
        final captured =
            verify(
                  () => mockDraftStorage.saveDraft(
                    captureAny(),
                    deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
                    ownedFilesMemo: any(named: 'ownedFilesMemo'),
                  ),
                ).captured.single
                as DivineVideoDraft;
        expect(captured.title, 'Almost lost');

        async.elapse(const Duration(milliseconds: 801));
        async.flushMicrotasks();

        verifyNoMoreInteractions(mockDraftStorage);
      });
    });

    test('settling waits for an autosave that is already being written, and '
        'writes the one still due', () async {
      final firstWrite = Completer<void>();
      final saved = <String>[];
      when(
        () => mockDraftStorage.saveDraft(
          any(),
          deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
          ownedFilesMemo: any(named: 'ownedFilesMemo'),
        ),
      ).thenAnswer((call) async {
        final draft = call.positionalArguments.first as DivineVideoDraft;
        if (saved.isEmpty) await firstWrite.future;
        saved.add(draft.title);
      });
      final notifier = container.read(videoEditorProvider.notifier);
      container
          .read(clipManagerProvider.notifier)
          .addClip(
            limitClipDuration: false,
            video: EditorVideo.file('/path/to/video.mp4'),
            targetAspectRatio: AspectRatio.square,
            originalAspectRatio: 9 / 16,
            duration: const Duration(seconds: 6),
          );
      notifier.updateMetadata(title: 'First');
      unawaited(notifier.flushPendingAutosave());
      await pumpEventQueue();
      notifier.updateMetadata(title: 'Last');

      var settled = false;
      final settling = notifier.settleAutosaves().then((_) => settled = true);
      await pumpEventQueue();
      expect(settled, isFalse);

      firstWrite.complete();
      await settling;

      expect(saved, ['First', 'Last']);
    });

    test('deletes autosave instead of persisting a zero-clip draft', () async {
      when(mockDraftStorage.deleteAutosavedDraft).thenAnswer((_) async => true);

      final result = await container
          .read(videoEditorProvider.notifier)
          .autosaveChanges();

      expect(result, isFalse);
      verify(mockDraftStorage.deleteAutosavedDraft).called(1);
      verifyNever(
        () => mockDraftStorage.saveDraft(
          any(),
          deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
          ownedFilesMemo: any(named: 'ownedFilesMemo'),
        ),
      );
    });

    test(
      'removeAutosavedDraft is a no-op when autosave is already gone',
      () async {
        await container
            .read(videoEditorProvider.notifier)
            .removeAutosavedDraft();

        verify(mockDraftStorage.deleteAutosavedDraft).called(1);
        verifyNever(() => mockDraftStorage.deleteDraft(any()));
      },
    );
  });

  group('keepAutosaveAsDraft', () {
    late _MockDraftStorageService mockDraftStorage;
    late AppDatabase database;
    late ProviderContainer container;

    final sessionClip = DivineVideoClip(
      id: 'earlier_session_clip',
      video: EditorVideo.file('/tmp/earlier_session_clip.mp4'),
      duration: const Duration(seconds: 6),
      recordedAt: DateTime.utc(2026),
      targetAspectRatio: AspectRatio.square,
      originalAspectRatio: 1,
    );

    DivineVideoDraft autosave({
      List<DivineVideoClip>? clips,
      String title = 'Half-finished idea',
    }) => DivineVideoDraft.create(
      clips: clips ?? [sessionClip],
      title: title,
      description: '',
      hashtags: const {},
      selectedApproach: 'native',
    ).copyWith(id: VideoEditorConstants.autoSaveId);

    void stubAutosaveRow(DivineVideoDraft? draft) {
      when(
        () => mockDraftStorage.draftExists(VideoEditorConstants.autoSaveId),
      ).thenAnswer((_) async => draft != null);
      when(
        () => mockDraftStorage.getDraftById(VideoEditorConstants.autoSaveId),
      ).thenAnswer((_) async => draft);
    }

    void stubSaveDraft() {
      when(
        () => mockDraftStorage.saveDraft(
          any(),
          deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
          ownedFilesMemo: any(named: 'ownedFilesMemo'),
        ),
      ).thenAnswer((_) async {});
      when(() => mockDraftStorage.saveDraft(any())).thenAnswer((_) async {});
    }

    List<DivineVideoDraft> keptDrafts() => verify(
      () => mockDraftStorage.saveDraft(captureAny()),
    ).captured.cast<DivineVideoDraft>();

    setUpAll(() {
      registerFallbackValue(autosave(clips: const []));
      registerFallbackValue(DraftOwnedFilesMemo());
    });

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      mockDraftStorage = _MockDraftStorageService();
      database = AppDatabase.test(NativeDatabase.memory());
      container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          draftStorageServiceProvider.overrideWithValue(mockDraftStorage),
          databaseProvider.overrideWithValue(database),
        ],
      );
    });

    tearDown(() async {
      container.dispose();
      await database.close();
    });

    test(
      "never autosaves a Together room part over the user's own work",
      () async {
        stubAutosaveRow(null);
        stubSaveDraft();
        container
            .read(collabRoomPartProvider.notifier)
            .set(
              const CollabRoomPartContext(roomId: 'room', cellAspectRatio: 1),
            );
        container
            .read(clipManagerProvider.notifier)
            .addClip(
              limitClipDuration: false,
              video: EditorVideo.file('/tmp/part.mp4'),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
              duration: const Duration(seconds: 2),
            );
        final notifier = container.read(videoEditorProvider.notifier);

        expect(await notifier.autosaveChanges(), isFalse);
        verifyNever(
          () => mockDraftStorage.saveDraft(
            any(),
            deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
            ownedFilesMemo: any(named: 'ownedFilesMemo'),
          ),
        );

        // Once the part flow ends, the session autosaves as usual.
        container.read(collabRoomPartProvider.notifier).finish();
        expect(await notifier.autosaveChanges(), isTrue);
      },
    );

    test('Save for Later updates an unposted named series in place', () async {
      stubSaveDraft();
      final editor = container.read(videoEditorProvider.notifier)
        ..setDraftId('draft_existing');
      container.read(clipManagerProvider.notifier)
        ..setMaxOutputDuration(VideoEditorConstants.seriesMaxDuration)
        ..replaceClips([sessionClip], autosave: false);
      expect(
        await editor.saveAsDraft(enforceCreateNewDraft: true),
        DraftSaveOutcome.saved,
      );
      expect(keptDrafts().single.id, 'draft_existing');
      verifyNever(mockDraftStorage.deleteAutosavedDraft);
    });

    test(
      'Save for Later waits for queued writes and never recreates the slot',
      () async {
        final started = Completer<void>();
        final release = Completer<void>();
        final writes = <DivineVideoDraft>[];
        when(
          () => mockDraftStorage.saveDraft(
            any(),
            deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
            ownedFilesMemo: any(named: 'ownedFilesMemo'),
          ),
        ).thenAnswer((call) async {
          writes.add(call.positionalArguments.single as DivineVideoDraft);
          if (!started.isCompleted) {
            started.complete();
            await release.future;
          }
        });
        final moving = Completer<void>();
        final finish = Completer<String?>();
        when(
          () => mockDraftStorage.moveSeriesAutosaveToDraft(
            matches: any(named: 'matches'),
          ),
        ).thenAnswer((call) async {
          final matches =
              call.namedArguments[#matches] as bool Function(DivineVideoDraft);
          expect(matches(writes.last), isTrue);
          expect(
            matches(
              writes.last.copyWith(
                clips: [sessionClip.copyWith(id: 'another')],
              ),
            ),
            isFalse,
          );
          moving.complete();
          return finish.future;
        });

        final editor = container.read(videoEditorProvider.notifier);
        container.read(clipManagerProvider.notifier)
          ..setMaxOutputDuration(VideoEditorConstants.seriesMaxDuration)
          ..replaceClips([sessionClip], autosave: false);
        final first = editor.autosaveChanges();
        await started.future;
        editor.updateMetadata(title: 'Keep this edit');
        final queued = editor.autosaveChanges();
        final saving = editor.saveAsDraft(enforceCreateNewDraft: true);
        expect(moving.isCompleted, isFalse);
        release.complete();
        expect(await first, isTrue);
        expect(await queued, isTrue);
        await moving.future.timeout(const Duration(seconds: 5));
        expect(writes.last.title, 'Keep this edit');
        expect(writes.last.id, VideoEditorConstants.autoSaveId);
        expect(await editor.autosaveChanges(), isFalse);
        finish.complete('draft_kept');
        expect(await saving, DraftSaveOutcome.saved);
        expect(editor.draftId, 'draft_kept');
        expect(await editor.flushPendingAutosave(), isFalse);
        expect(await editor.autosaveChanges(), isTrue);
        expect(writes.last.id, 'draft_kept');
        verifyNever(mockDraftStorage.deleteAutosavedDraft);
      },
    );

    test('a timed-out series write cannot promote the slot later', () {
      fakeAsync((async) {
        final release = Completer<void>();
        when(
          () => mockDraftStorage.saveDraft(
            any(),
            deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
            ownedFilesMemo: any(named: 'ownedFilesMemo'),
          ),
        ).thenAnswer((_) => release.future);
        final editor = container.read(videoEditorProvider.notifier);
        container.read(clipManagerProvider.notifier)
          ..setMaxOutputDuration(VideoEditorConstants.seriesMaxDuration)
          ..replaceClips([sessionClip], autosave: false);
        DraftSaveOutcome? result;
        unawaited(
          editor
              .saveAsDraft(enforceCreateNewDraft: true)
              .then((value) => result = value),
        );
        async.elapse(VideoEditorConstants.draftSaveTimeout);
        expect(result, DraftSaveOutcome.timedOut);
        release.complete();
        async.flushMicrotasks();
        verifyNever(
          () => mockDraftStorage.moveSeriesAutosaveToDraft(
            matches: any(named: 'matches'),
          ),
        );
        expect(editor.draftId, VideoEditorConstants.autoSaveId);
      });
    });

    test(
      'keeping an autosave preserves its series and retry checkpoint',
      () async {
        final existing = ExistingVideoSeries(
          '30005:${testPubkeyFromSeed(1)}:travel',
        );
        const pending = NewVideoSeries(
          name: 'Travel',
          address: (listId: 'travel', createdAt: 1798156800),
        );
        stubAutosaveRow(
          autosave().copyWith(
            maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
            seriesSelection: existing,
            pendingSeries: pending,
            seriesPartsPublished: 1,
            seriesPublishedUntil: const Duration(seconds: 6),
          ),
        );
        stubSaveDraft();
        await container
            .read(videoEditorProvider.notifier)
            .keepAutosaveAsDraft();
        final kept = keptDrafts().single;
        expect(kept.seriesSelection, existing);
        expect(kept.pendingSeries, pending);
        expect(kept.seriesPartsPublished, 1);
        expect(kept.seriesPublishedUntil, const Duration(seconds: 6));
      },
    );

    test('saves an autosave holding clips as a new draft', () async {
      stubAutosaveRow(autosave());
      stubSaveDraft();

      final keptId = await container
          .read(videoEditorProvider.notifier)
          .keepAutosaveAsDraft();

      final kept = keptDrafts().single;
      expect(keptId, kept.id);
      expect(kept.id, isNot(VideoEditorConstants.autoSaveId));
      expect(kept.clips.map((clip) => clip.id), [sessionClip.id]);
      expect(kept.title, 'Half-finished idea');
      verifyNever(() => mockDraftStorage.deleteDraft(any()));
    });

    test(
      'saving a Together post as a draft preserves the unrelated autosave',
      () async {
        stubSaveDraft();
        const roomId = '0123456789abcdef0123456789abcdef';
        container.read(collabRoomPostProvider.notifier).set(roomId);
        container.read(clipManagerProvider.notifier).replaceClips([
          sessionClip,
        ]);
        final notifier = container.read(videoEditorProvider.notifier);

        expect(
          await notifier.saveAsDraft(enforceCreateNewDraft: true),
          DraftSaveOutcome.saved,
        );
        final saved = keptDrafts().single;
        expect(saved.collabRoomId, roomId);
        verifyNever(() => mockDraftStorage.deleteDraft(any()));
        verifyNever(() => mockDraftStorage.deleteAutosavedDraft());
      },
    );

    test('does not copy a draft returned after its owner changes', () async {
      final lookup = Completer<DivineVideoDraft?>();
      final lookupStarted = Completer<void>();
      var isCurrent = true;
      stubAutosaveRow(autosave());
      stubSaveDraft();
      when(
        () => mockDraftStorage.getDraftById(VideoEditorConstants.autoSaveId),
      ).thenAnswer((_) {
        lookupStarted.complete();
        return lookup.future;
      });
      final notifier = container.read(videoEditorProvider.notifier);
      final keeping = notifier.keepAutosaveAsDraft(isCurrent: () => isCurrent);
      final result = expectLater(
        keeping,
        throwsA(isA<AutosaveSessionChangedException>()),
      );
      await lookupStarted.future;
      isCurrent = false;
      lookup.complete(autosave());
      await result;

      verifyNever(() => mockDraftStorage.saveDraft(any()));
      verifyNever(() => mockDraftStorage.deleteDraft(any()));
    });

    test('keeps the challenge and post time of the session', () async {
      final signer = SyntheticSigner();
      final challenge = ChallengeRecordingContext(
        owner: signer.pubkey,
        generation: 'generation',
        definition: NostrEvent.fromJson(signer.definition()),
        recordingId: 'recording',
        clientTags: const [],
      );
      final postTime = DateTime.utc(2026, 12, 24, 9, 30);
      stubAutosaveRow(
        autosave().copyWith(challengeContext: challenge, scheduledAt: postTime),
      );
      stubSaveDraft();

      await container.read(videoEditorProvider.notifier).keepAutosaveAsDraft();

      final kept = keptDrafts().single;
      expect(kept.challengeContext, same(challenge));
      expect(kept.scheduledAt, postTime);
      expect(kept.publishStatus, PublishStatus.draft);
    });

    test('writes nothing when there is no autosave', () async {
      stubAutosaveRow(null);

      final keptId = await container
          .read(videoEditorProvider.notifier)
          .keepAutosaveAsDraft();

      expect(keptId, isNull);

      verifyNever(() => mockDraftStorage.getDraftById(any()));
      verifyNever(() => mockDraftStorage.saveDraft(any()));
    });

    test('does not clear the autosave if moving a series fails', () async {
      when(mockDraftStorage.moveSeriesAutosaveToDraft)
          .thenThrow(StateError('full'));
      await expectLater(
        container
            .read(videoEditorProvider.notifier)
            .keepSeriesBeforeSingleVideo(),
        throwsStateError,
      );
      verifyNever(mockDraftStorage.deleteAutosavedDraft);
    });

    group('when the last autosave failed', () {
      setUp(() {
        when(
          () => mockDraftStorage.saveDraft(
            any(),
            deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
            ownedFilesMemo: any(named: 'ownedFilesMemo'),
          ),
        ).thenThrow(StateError('full'));
        when(mockDraftStorage.moveSeriesAutosaveToDraft)
            .thenAnswer((_) async => null);
      });

      Future<VideoEditorNotifier> failedAutosave(Duration duration) async {
        container.read(clipManagerProvider.notifier)
          ..setMaxOutputDuration(duration)
          ..replaceClips([sessionClip], autosave: false);
        final notifier = container.read(videoEditorProvider.notifier);
        expect(await notifier.autosaveChanges(), isFalse);
        return notifier;
      }

      test('the camera opens over a single video', () async {
        final notifier = await failedAutosave(VideoEditorConstants.maxDuration);

        await notifier.keepSeriesBeforeSingleVideo();

        verify(mockDraftStorage.moveSeriesAutosaveToDraft).called(1);
      });

      test('a reaction that cannot be kept opens the camera only over a '
          'single video', () async {
        Future<void> openCameraWith(Duration duration) async {
          final notifier = await failedAutosave(duration);
          Future<void> fail() async => throw StateError('no reaction');
          await expectLater(
            notifier.retainAbandonedReaction(fail),
            throwsStateError,
          );
          await notifier.keepSeriesBeforeSingleVideo();
        }

        await expectLater(
          openCameraWith(VideoEditorConstants.maxDuration),
          completes,
        );
        await expectLater(
          openCameraWith(VideoEditorConstants.seriesMaxDuration),
          throwsA(
            isA<StateError>().having(
              (error) => error.message,
              'message',
              'no reaction',
            ),
          ),
        );
      });

      test('the camera stays closed over a series', () async {
        final notifier = await failedAutosave(
          VideoEditorConstants.seriesMaxDuration,
        );

        await expectLater(
          notifier.keepSeriesBeforeSingleVideo(),
          throwsStateError,
        );
        verifyNever(mockDraftStorage.moveSeriesAutosaveToDraft);
      });
    });

    test('writes nothing when the autosave holds no clips', () async {
      stubAutosaveRow(autosave(clips: const []));

      final keptId = await container
          .read(videoEditorProvider.notifier)
          .keepAutosaveAsDraft();

      expect(keptId, isNull);

      verifyNever(() => mockDraftStorage.saveDraft(any()));
    });

    test('writes nothing when the session holds clips but no edits', () async {
      stubAutosaveRow(autosave(title: ''));

      final keptId = await container
          .read(videoEditorProvider.notifier)
          .keepAutosaveAsDraft();

      expect(keptId, isNull);

      verifyNever(() => mockDraftStorage.saveDraft(any()));
    });

    test('throws when the draft cannot be saved', () async {
      stubAutosaveRow(autosave());
      when(
        () => mockDraftStorage.saveDraft(any()),
      ).thenThrow(Exception('disk full'));

      await expectLater(
        container.read(videoEditorProvider.notifier).keepAutosaveAsDraft(),
        throwsException,
      );
      verifyNever(() => mockDraftStorage.deleteDraft(any()));
    });

    test('writes a pending autosave before it reads the row to copy', () {
      stubAutosaveRow(autosave());
      stubSaveDraft();

      fakeAsync((async) {
        final notifier = container.read(videoEditorProvider.notifier);
        container
            .read(clipManagerProvider.notifier)
            .addClip(
              limitClipDuration: false,
              video: EditorVideo.file('/path/to/video.mp4'),
              targetAspectRatio: AspectRatio.square,
              originalAspectRatio: 9 / 16,
              duration: const Duration(seconds: 6),
            );
        notifier.updateMetadata(title: 'Latest edit');

        var done = false;
        unawaited(notifier.keepAutosaveAsDraft().then((_) => done = true));
        async.flushMicrotasks();

        expect(done, isTrue);
        verifyInOrder([
          () => mockDraftStorage.saveDraft(
            any(
              that: isA<DivineVideoDraft>().having(
                (draft) => draft.title,
                'title',
                'Latest edit',
              ),
            ),
            deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
            ownedFilesMemo: any(named: 'ownedFilesMemo'),
          ),
          () => mockDraftStorage.getDraftById(VideoEditorConstants.autoSaveId),
        ]);
      });
    });
    for (final alreadyWriting in [false, true]) {
      test(
        'refuses a stale draft after an autosave write fails '
        '(alreadyWriting=$alreadyWriting) and retries the latest edit',
        () async {
          var stored = autosave(title: 'Older edit');
          final written = <DivineVideoDraft>[];
          final write = Completer<void>();
          var failAutosave = true;
          final failure = Exception('Autosave write refused');
          when(
            () => mockDraftStorage.draftExists(VideoEditorConstants.autoSaveId),
          ).thenAnswer((_) async => true);
          when(
            () =>
                mockDraftStorage.getDraftById(VideoEditorConstants.autoSaveId),
          ).thenAnswer((_) async => stored);
          when(
            () => mockDraftStorage.deleteDraft(any()),
          ).thenAnswer((_) async {});
          when(
            () => mockDraftStorage.saveDraft(
              any(),
              deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
              ownedFilesMemo: any(named: 'ownedFilesMemo'),
            ),
          ).thenAnswer((invocation) async {
            final draft =
                invocation.positionalArguments.single as DivineVideoDraft;
            if (draft.id != VideoEditorConstants.autoSaveId) {
              written.add(draft);
              return;
            }
            if (failAutosave) await write.future;
            stored = draft;
          });

          container.read(clipManagerProvider.notifier).replaceClips([
            sessionClip,
          ], autosave: false);
          final notifier = container.read(videoEditorProvider.notifier)
            ..updateMetadata(title: 'Latest edit');
          final running = alreadyWriting
              ? notifier.flushPendingAutosave()
              : null;
          final keep = notifier.keepAutosaveAsDraft();
          final failed = expectLater(keep, throwsA(same(failure)));
          await pumpEventQueue();
          write.completeError(failure);
          await failed;
          if (running != null) expect(await running, isFalse);
          expect(stored.title, 'Older edit');
          expect(written, isEmpty);
          expect(container.read(videoEditorProvider).title, 'Latest edit');
          verifyNever(() => mockDraftStorage.deleteDraft(any()));

          failAutosave = false;
          final kept = await notifier.keepAutosaveAsDraft();

          expect(written.single.id, kept);
          expect(written.single.title, 'Latest edit');
          expect(stored.title, 'Latest edit');
        },
      );
    }

    test(
      'a failed reaction retention protects the autosave until retry succeeds',
      () async {
        stubAutosaveRow(autosave());
        stubSaveDraft();
        when(mockDraftStorage.deleteAutosavedDraft)
            .thenAnswer((_) async => true);
        final notifier = container.read(videoEditorProvider.notifier);
        container.read(clipManagerProvider.notifier).replaceClips([
          sessionClip,
        ], autosave: false);
        notifier.updateMetadata(title: 'New project');
        final firstWrite = Completer<void>();
        var writes = 0;
        final firstAttempt = notifier.retainAbandonedReaction(
          () async {
            if (++writes == 1) await firstWrite.future;
          },
        );
        final failed = expectLater(firstAttempt, throwsException);

        final pendingRemoval = notifier.removeAutosavedDraft();
        final pendingOverwrite = notifier.flushPendingAutosave();
        await pumpEventQueue();
        verifyNever(mockDraftStorage.deleteAutosavedDraft);
        expect(writes, 1);

        firstWrite.completeError(Exception('Both destination writes refused'));
        await failed;
        await pendingRemoval;
        expect(await pendingOverwrite, isFalse);
        verifyNever(mockDraftStorage.deleteAutosavedDraft);
        verifyNever(
          () => mockDraftStorage.saveDraft(
            any(),
            deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
            ownedFilesMemo: any(named: 'ownedFilesMemo'),
          ),
        );

        await notifier.removeAutosavedDraft();
        expect(writes, 2);
        verify(mockDraftStorage.deleteAutosavedDraft).called(1);
      },
    );

    test('discardKeptDraft deletes only the kept draft', () async {
      when(() => mockDraftStorage.deleteDraft(any())).thenAnswer((_) async {});

      await container
          .read(videoEditorProvider.notifier)
          .discardKeptDraft('kept_draft');

      verify(() => mockDraftStorage.deleteDraft('kept_draft')).called(1);
      verifyNever(
        () => mockDraftStorage.deleteDraft(VideoEditorConstants.autoSaveId),
      );
    });

    test('discardKeptDraft does not throw when the delete fails', () async {
      when(
        () => mockDraftStorage.deleteDraft(any()),
      ).thenThrow(Exception('disk full'));

      await expectLater(
        container
            .read(videoEditorProvider.notifier)
            .discardKeptDraft('kept_draft'),
        completes,
      );
      verify(() => mockDraftStorage.deleteDraft('kept_draft')).called(1);
    });

    test('waits for an autosave in flight before it reads the row', () async {
      stubAutosaveRow(autosave());
      final write = Completer<void>();
      when(
        () => mockDraftStorage.saveDraft(
          any(),
          deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
          ownedFilesMemo: any(named: 'ownedFilesMemo'),
        ),
      ).thenAnswer((_) => write.future);
      final notifier = container.read(videoEditorProvider.notifier);
      container
          .read(clipManagerProvider.notifier)
          .addClip(
            limitClipDuration: false,
            video: EditorVideo.file('/path/to/video.mp4'),
            targetAspectRatio: AspectRatio.square,
            originalAspectRatio: 9 / 16,
            duration: const Duration(seconds: 6),
          );
      // Starts the save now and leaves no debounced one pending.
      final running = notifier.flushPendingAutosave();
      await pumpEventQueue();

      var done = false;
      final keep = notifier.keepAutosaveAsDraft().then((_) => done = true);
      await pumpEventQueue();

      expect(done, isFalse);
      verifyNever(
        () => mockDraftStorage.getDraftById(VideoEditorConstants.autoSaveId),
      );

      write.complete();
      await running;
      await keep;

      expect(done, isTrue);
      verify(
        () => mockDraftStorage.getDraftById(VideoEditorConstants.autoSaveId),
      ).called(1);
    });
  });

  group('keepSeriesProgressOfMerge', () {
    test('counts the posted footage of the merged clips as posted', () {
      DivineVideoClip clip(String id, int seconds) => DivineVideoClip(
        id: id,
        video: EditorVideo.file('/tmp/$id.mp4'),
        duration: Duration(seconds: seconds),
        recordedAt: DateTime(2026),
        targetAspectRatio: .vertical,
        originalAspectRatio: 9 / 16,
      );
      final clips = [clip('first', 12), clip('second', 12)];
      final merged = clip('merged', 24);
      const posted = Duration(seconds: 6);
      final container = ProviderContainer(
        overrides: [
          videoEditorProvider.overrideWith(
            () => _SeededEditor(
              VideoEditorProviderState(
                seriesCheckpoint: const SeriesCheckpoint().withPrefix(
                  clips,
                  posted,
                ),
              ),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      container
          .read(videoEditorProvider.notifier)
          .keepSeriesProgressOfMerge(merged, clips);

      expect(
        container.read(videoEditorProvider).seriesCheckpoint.publishedWindows([
          merged,
        ]),
        const [VideoSeriesPartWindow(start: Duration.zero, end: posted)],
      );
    });

    test('declines a merge too short to hold the merged clips', () {
      DivineVideoClip clip(String id, int seconds) => DivineVideoClip(
        id: id,
        video: EditorVideo.file('/tmp/$id.mp4'),
        duration: Duration(seconds: seconds),
        recordedAt: DateTime(2026),
        targetAspectRatio: .vertical,
        originalAspectRatio: 9 / 16,
      );
      final clips = [clip('first', 12), clip('second', 12)];
      final progress = const SeriesCheckpoint().withPrefix(
        clips,
        const Duration(seconds: 6),
      );
      final container = ProviderContainer(
        overrides: [
          videoEditorProvider.overrideWith(
            () => _SeededEditor(
              VideoEditorProviderState(seriesCheckpoint: progress),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      expect(
        container
            .read(videoEditorProvider.notifier)
            .keepSeriesProgressOfMerge(clip('merged', 20), clips),
        isFalse,
      );
      expect(progress.isEmpty, isFalse);
      expect(
        container.read(videoEditorProvider).seriesCheckpoint,
        progress,
      );
    });
  });

  group('createRequestedSeries', () {
    late _MockDraftStorageService mockDraftStorage;
    late AppDatabase database;
    late List<DivineVideoDraft> savedDrafts;
    late List<NewVideoSeries> requests;
    late List<SeriesCreationAddress?> addresses;
    late Completer<ExistingVideoSeries?> creation;
    final created = ExistingVideoSeries(
      '30005:${testPubkeyFromSeed(1)}:new-series-d-tag',
    );
    const requested = NewVideoSeries(
      name: 'Meet the neighbors',
      description: 'One neighbor a day.',
    );

    setUpAll(() {
      registerFallbackValue(
        DivineVideoDraft.create(
          id: 'fallback',
          clips: const [],
          title: '',
          description: '',
          hashtags: const {},
          selectedApproach: 'video',
        ),
      );
      registerFallbackValue(DraftOwnedFilesMemo());
    });

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      mockDraftStorage = _MockDraftStorageService();
      database = AppDatabase.test(NativeDatabase.memory());
      savedDrafts = [];
      requests = [];
      addresses = [];
      creation = Completer();
      when(
        () => mockDraftStorage.saveDraft(
          any(),
          deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
          ownedFilesMemo: any(named: 'ownedFilesMemo'),
        ),
      ).thenAnswer((invocation) async {
        savedDrafts.add(
          invocation.positionalArguments.single as DivineVideoDraft,
        );
      });
    });

    tearDown(() async {
      if (!creation.isCompleted) creation.complete(null);
      await database.close();
    });

    Future<ProviderContainer> containerFor({
      VideoEditorNotifier Function()? editor,
      VideoPublishNotifier Function()? publish,
      bool seriesEnabled = true,
      Duration clipDuration = const Duration(seconds: 6),
      FlashCheckService? flashChecks,
      AuthService? auth,
      AnalyticsEventSink? analytics,
      AccountLabelService? accountLabels,
    }) async {
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          draftStorageServiceProvider.overrideWithValue(mockDraftStorage),
          databaseProvider.overrideWithValue(database),
          if (seriesEnabled)
            createSeriesForPublishProvider.overrideWithValue((request) {
              requests.add(
                NewVideoSeries(
                  name: request.name,
                  description: request.description,
                  tags: request.tags,
                ),
              );
              addresses.add(request.address);
              return creation.future;
            })
          else
            isFeatureEnabledProvider(
              FeatureFlag.videoSeries,
            ).overrideWithValue(false),
          if (editor != null) videoEditorProvider.overrideWith(editor),
          if (publish != null) videoPublishProvider.overrideWith(publish),
          if (flashChecks != null)
            flashCheckServiceProvider.overrideWithValue(flashChecks),
          if (auth != null) authServiceProvider.overrideWithValue(auth),
          if (analytics != null)
            analyticsEventSinkProvider.overrideWithValue(analytics),
          if (accountLabels != null)
            accountLabelServiceProvider.overrideWithValue(accountLabels),
        ],
      );
      addTearDown(container.dispose);
      // A session ready to post keeps its render; adding a clip would drop it.
      if (editor == null) {
        container
            .read(clipManagerProvider.notifier)
            .addClip(
              limitClipDuration: false,
              video: EditorVideo.file('/path/to/video.mp4'),
              targetAspectRatio: AspectRatio.square,
              originalAspectRatio: 9 / 16,
              duration: clipDuration,
            );
      }
      return container;
    }

    test('creates no series for a 60s recording that is a reply', () async {
      final container = await containerFor(
        clipDuration: const Duration(seconds: 12),
      );
      container
          .read(clipManagerProvider.notifier)
          .setMaxOutputDuration(VideoEditorConstants.seriesMaxDuration);
      container
          .read(videoReplyContextProvider.notifier)
          .set(
            const VideoReplyContext(
              rootEventId: 'root',
              rootEventKind: 34236,
              rootAuthorPubkey: 'author',
            ),
          );
      creation.complete(created);

      await expectLater(
        container.read(videoEditorProvider.notifier).createRequestedSeries(),
        throwsA(isA<VideoSeriesNotCreatedException>()),
      );
      expect(requests, isEmpty);
    });

    test('creates no series for a 60s recording of a challenge', () async {
      final signer = SyntheticSigner();
      final container = await containerFor(
        auth: createMockAuthService(currentPublicKeyHex: signer.pubkey),
        clipDuration: const Duration(seconds: 12),
      );
      container
          .read(clipManagerProvider.notifier)
          .setMaxOutputDuration(VideoEditorConstants.seriesMaxDuration);
      final notifier = container.read(videoEditorProvider.notifier)
        ..attachChallengeContext(
          ChallengeRecordingContext(
            owner: signer.pubkey,
            generation: 'generation',
            definition: NostrEvent.fromJson(signer.definition()),
            recordingId: 'recording',
            clientTags: const [],
          ),
        );
      creation.complete(created);

      await expectLater(
        notifier.createRequestedSeries(),
        throwsA(isA<VideoSeriesNotCreatedException>()),
      );
      expect(requests, isEmpty);
    });

    test('rejects a trimmed sliver before creating a public series', () async {
      final container = await containerFor(
        clipDuration: const Duration(milliseconds: 250),
      );
      container
          .read(clipManagerProvider.notifier)
          .setMaxOutputDuration(
            VideoEditorConstants.seriesMaxDuration,
          );
      final notifier = container.read(videoEditorProvider.notifier);
      creation.complete(created);
      await expectLater(
        notifier.createRequestedSeries(),
        throwsA(isA<VideoSeriesPartTooShortException>()),
      );
      expect(requests, isEmpty);
      expect(savedDrafts, isEmpty);
    });

    test(
      'checks later metadata against custom cuts before creating a series',
      () async {
        final container = await containerFor();
        container.read(clipManagerProvider.notifier)
          ..setMaxOutputDuration(VideoEditorConstants.seriesMaxDuration)
          ..setSeriesCuts(const [Duration(seconds: 3)], autosave: false);
        final notifier = container.read(videoEditorProvider.notifier)
          ..setSeriesSelection(requested)
          ..updateSeriesPart(1, title: 'x' * 65537);
        creation.complete(created);
        await expectLater(
          notifier.createRequestedSeries(),
          throwsA(isA<VideoSeriesNotCreatedException>()),
        );
        expect(requests, isEmpty);
        expect(container.read(videoEditorProvider).seriesSelection, requested);
      },
    );

    test(
      'creates the series and points the post and its autosave at it',
      () async {
        final container = await containerFor();
        final notifier = container.read(videoEditorProvider.notifier)
          ..setSeriesSelection(requested);

        final creating = notifier.createRequestedSeries();
        creation.complete(created);
        await creating;

        expect(requests, [requested]);
        expect(container.read(videoEditorProvider).seriesSelection, created);
        expect(savedDrafts.last.seriesSelection, created);
      },
    );

    for (final (title, name) in [
      ('Road trip', 'Road trip'),
      (
        '',
        lookupAppLocalizations(const Locale('en')).videoSeriesNewSeries,
      ),
    ]) {
      test('creates the series an untouched 60s recording titled "$title" '
          'goes out in only once', () async {
        final container = await containerFor();
        container
            .read(clipManagerProvider.notifier)
            .setMaxOutputDuration(VideoEditorConstants.seriesMaxDuration);
        final notifier = container.read(videoEditorProvider.notifier)
          ..updateMetadata(title: title);
        creation.complete(created);

        await notifier.createRequestedSeries();
        // The post failed after the series was created.
        await notifier.createRequestedSeries();

        expect(requests, [NewVideoSeries(name: name)]);
        expect(container.read(videoEditorProvider).seriesSelection, created);
        expect(savedDrafts.last.seriesSelection, created);
      });
    }

    test('retrying an auto-named recording reuses the first series', () async {
      final container = await containerFor();
      container
          .read(clipManagerProvider.notifier)
          .setMaxOutputDuration(
            VideoEditorConstants.seriesMaxDuration,
          );
      final notifier = container.read(videoEditorProvider.notifier)
        ..updateMetadata(title: 'First ascent');
      creation.complete(created);

      // The publish copy can fail to save after the series is created.
      // Both taps must hand the same existing series to the publisher.
      await notifier.createRequestedSeries();
      final first = notifier.getActiveDraft(forPublish: true);
      await notifier.createRequestedSeries();
      final retry = notifier.getActiveDraft(forPublish: true);

      expect(requests, [const NewVideoSeries(name: 'First ascent')]);
      expect(first.seriesSelection, created);
      expect(retry.seriesSelection, created);
      expect(savedDrafts.last.seriesSelection, created);
    });

    test(
      'retries a failed recording autosave without creating another series',
      () async {
        final container = await containerFor();
        container
            .read(clipManagerProvider.notifier)
            .setMaxOutputDuration(
              VideoEditorConstants.seriesMaxDuration,
            );
        final notifier = container.read(videoEditorProvider.notifier)
          ..updateMetadata(title: 'First ascent');
        var writes = 0;
        when(
          () => mockDraftStorage.saveDraft(
            any(),
            deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
            ownedFilesMemo: any(named: 'ownedFilesMemo'),
          ),
        ).thenAnswer((invocation) async {
          // The address is saved before the series is created, then the
          // series itself.
          if (++writes == 2) throw Exception('Write failed');
          savedDrafts.add(
            invocation.positionalArguments.single as DivineVideoDraft,
          );
        });
        creation.complete(created);

        await expectLater(
          notifier.createRequestedSeries(),
          throwsA(isA<VideoSeriesNotCreatedException>()),
        );
        expect(container.read(videoEditorProvider).seriesSelection, created);
        await notifier.createRequestedSeries();

        expect(requests, hasLength(1));
        final restored = DivineVideoDraft.fromJson(
          savedDrafts.last.toJson(),
          '/docs',
        );
        expect(restored.seriesSelection, created);
      },
    );

    test(
      'Save for Later repairs a failed series autosave without reopening',
      () async {
        final container = await containerFor();
        container
            .read(clipManagerProvider.notifier)
            .setMaxOutputDuration(
              VideoEditorConstants.seriesMaxDuration,
            );
        final notifier = container.read(videoEditorProvider.notifier)
          ..setDraftId('draft_original')
          ..updateMetadata(title: 'First ascent');
        final posting = notifier.createRequestedSeries();
        await pumpEventQueue();
        expect(requests, hasLength(1));
        savedDrafts.clear();
        when(
          () => mockDraftStorage.saveDraft(
            any(),
            deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
            ownedFilesMemo: any(named: 'ownedFilesMemo'),
          ),
        ).thenThrow(Exception('Write failed'));
        creation.complete(created);
        await expectLater(
          posting,
          throwsA(isA<VideoSeriesNotCreatedException>()),
        );
        when(() => mockDraftStorage.saveDraft(any())).thenAnswer((call) async {
          savedDrafts.add(call.positionalArguments.single as DivineVideoDraft);
        });
        when(mockDraftStorage.deleteAutosavedDraft)
            .thenAnswer((_) async => false);
        expect(
          await notifier.saveAsDraft(enforceCreateNewDraft: true),
          DraftSaveOutcome.saved,
        );
        expect(savedDrafts.single.id, 'draft_original');
        expect(savedDrafts.single.seriesSelection, created);
        expect(requests, hasLength(1));
      },
    );

    for (final (error, reason) in <(Object, VideoSeriesNotCreatedReason)>[
      (
        const FileSystemException(
          'write',
          '/clip.jpg',
          OSError('No space left on device', 28),
        ),
        .storageFull,
      ),
      (Exception('SqliteException(13): while executing'), .storageFull),
      (Exception('Write failed'), .notSaved),
    ]) {
      test(
        'says ${reason.name} when saving the post fails with $error',
        () async {
          final container = await containerFor();
          container
              .read(clipManagerProvider.notifier)
              .setMaxOutputDuration(VideoEditorConstants.seriesMaxDuration);
          when(
            () => mockDraftStorage.saveDraft(
              any(),
              deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
              ownedFilesMemo: any(named: 'ownedFilesMemo'),
            ),
          ).thenThrow(error);

          await expectLater(
            container
                .read(videoEditorProvider.notifier)
                .createRequestedSeries(),
            throwsA(
              isA<VideoSeriesNotCreatedException>().having(
                (e) => e.reason,
                'reason',
                reason,
              ),
            ),
          );
          expect(requests, isEmpty);
        },
      );
    }

    test('a late series response cannot mutate the next draft', () async {
      final container = await containerFor();
      container
          .read(clipManagerProvider.notifier)
          .setMaxOutputDuration(
            VideoEditorConstants.seriesMaxDuration,
          );
      final editor = container.read(videoEditorProvider.notifier)
        ..setDraftId('draft_first')
        ..updateMetadata(title: 'First');
      final isCurrent = editor.currentDraftGuard();
      final posting = editor.createRequestedSeries();
      await pumpEventQueue();
      expect(requests, hasLength(1));
      savedDrafts.clear();
      editor
        ..setDraftId('draft_second')
        ..setPosting(value: true);
      creation.complete(created);
      await expectLater(
        posting,
        throwsA(isA<VideoSeriesNotCreatedException>()),
      );
      expect(isCurrent(), isFalse);
      expect(container.read(videoEditorProvider).isPosting, isTrue);
      expect(container.read(videoEditorProvider).seriesSelection, isNull);
      expect(savedDrafts, isEmpty);
    });

    test('throws and keeps the request when it was not created', () async {
      final container = await containerFor();
      final notifier = container.read(videoEditorProvider.notifier)
        ..setSeriesSelection(requested);

      final creating = notifier.createRequestedSeries();
      creation.complete(null);

      await expectLater(
        creating,
        throwsA(isA<VideoSeriesNotCreatedException>()),
      );
      expect(container.read(videoEditorProvider).seriesSelection, requested);
    });

    test(
      'a 60s recording whose series was not created names no save',
      () async {
        final container = await containerFor();
        container
            .read(clipManagerProvider.notifier)
            .setMaxOutputDuration(VideoEditorConstants.seriesMaxDuration);
        creation.complete(null);

        await expectLater(
          container.read(videoEditorProvider.notifier).createRequestedSeries(),
          throwsA(
            isA<VideoSeriesNotCreatedException>().having(
              (e) => e.reason,
              'reason',
              VideoSeriesNotCreatedReason.notCreated,
            ),
          ),
        );
      },
    );

    test('a second tap while it runs waits for the same creation', () async {
      final container = await containerFor();
      final notifier = container.read(videoEditorProvider.notifier)
        ..setSeriesSelection(requested);

      final first = notifier.createRequestedSeries();
      final second = notifier.createRequestedSeries();
      creation.complete(created);
      await (first, second).wait;

      expect(requests, hasLength(1));
      expect(container.read(videoEditorProvider).seriesSelection, created);
    });

    test('trying again after it was not created asks again', () async {
      final container = await containerFor();
      final notifier = container.read(videoEditorProvider.notifier)
        ..setSeriesSelection(requested);

      final failed = notifier.createRequestedSeries();
      creation.complete(null);
      await expectLater(
        failed,
        throwsA(isA<VideoSeriesNotCreatedException>()),
      );

      creation = Completer();
      final retry = notifier.createRequestedSeries();
      creation.complete(created);
      await retry;

      expect(requests, [requested, requested]);
      expect(container.read(videoEditorProvider).seriesSelection, created);
    });

    test('throws when the editor is gone before the series is made', () async {
      final container = await containerFor();
      final notifier = container.read(videoEditorProvider.notifier)
        ..setSeriesSelection(requested);

      final creating = notifier.createRequestedSeries();
      await pumpEventQueue();
      container.dispose();
      creation.complete(created);

      await expectLater(
        creating,
        throwsA(isA<VideoSeriesNotCreatedException>()),
      );
      expect(requests, [requested]);
    });

    group('keeps one address for the series of a 60s recording', () {
      Future<ProviderContainer> recording() async {
        final container = await containerFor();
        container
            .read(clipManagerProvider.notifier)
            .setMaxOutputDuration(VideoEditorConstants.seriesMaxDuration);
        container.read(videoEditorProvider.notifier)
          ..setDraftId('draft_original')
          ..updateMetadata(title: 'First ascent');
        return container;
      }

      Future<void> loseCreation(ProviderContainer container) async {
        final failed = container
            .read(videoEditorProvider.notifier)
            .createRequestedSeries();
        creation.complete(null);
        await expectLater(
          failed,
          throwsA(isA<VideoSeriesNotCreatedException>()),
        );
        creation = Completer()..complete(created);
      }

      test('and saves it before the series is asked for', () async {
        final container = await recording();

        final creating = container
            .read(videoEditorProvider.notifier)
            .createRequestedSeries();
        await pumpEventQueue();

        final saved = savedDrafts.single;
        expect(saved.id, 'draft_original');
        expect(saved.seriesSelection, isNull);
        expect(saved.pendingSeries?.address, isNotNull);
        expect(addresses, [saved.pendingSeries?.address]);

        creation.complete(created);
        await creating;
        expect(savedDrafts.last.seriesSelection, created);
        expect(savedDrafts.last.pendingSeries, isNull);
      });

      test('and asks for none while it cannot be saved', () async {
        final container = await recording();
        when(
          () => mockDraftStorage.saveDraft(
            any(),
            deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
            ownedFilesMemo: any(named: 'ownedFilesMemo'),
          ),
        ).thenThrow(Exception('Write failed'));
        creation.complete(created);

        await expectLater(
          container.read(videoEditorProvider.notifier).createRequestedSeries(),
          throwsA(isA<VideoSeriesNotCreatedException>()),
        );

        expect(requests, isEmpty);
      });

      test('when it is posted again', () async {
        final container = await recording();
        await loseCreation(container);

        await container
            .read(videoEditorProvider.notifier)
            .createRequestedSeries();

        expect(addresses, hasLength(2));
        expect(addresses.last, addresses.first);
      });

      test('when its title changes before it is posted again', () async {
        final container = await recording();
        await loseCreation(container);
        final notifier = container.read(videoEditorProvider.notifier)
          ..updateMetadata(title: 'Second ascent');

        await notifier.createRequestedSeries();

        expect(requests.last.name, 'Second ascent');
        expect(addresses, hasLength(2));
        expect(addresses.last?.listId, addresses.first?.listId);
      });

      test('when it is reopened after a restart', () async {
        await loseCreation(await recording());
        final documents = Directory.systemTemp.createTempSync('series_row');
        addTearDown(() => documents.deleteSync(recursive: true));
        File('${documents.path}/video.mp4').createSync();
        final row = DivineVideoDraft.fromJson(
          savedDrafts.last.toJson(),
          documents.path,
        );
        when(
          () => mockDraftStorage.getDraftById(row.id),
        ).thenAnswer((_) async => row);
        final restarted = await containerFor(
          editor: VideoEditorNotifier.new,
        );
        final notifier = restarted.read(videoEditorProvider.notifier);
        expect(await notifier.restoreDraft(row.id), isTrue);

        await notifier.createRequestedSeries();

        expect(addresses, hasLength(2));
        expect(addresses.last, addresses.first);
      });

      test('on one draft when it is saved for later', () async {
        final container = await recording();
        await loseCreation(container);
        savedDrafts.clear();
        when(() => mockDraftStorage.saveDraft(any())).thenAnswer((call) async {
          savedDrafts.add(call.positionalArguments.single as DivineVideoDraft);
        });
        when(mockDraftStorage.deleteAutosavedDraft)
            .thenAnswer((_) async => false);

        await container
            .read(videoEditorProvider.notifier)
            .saveAsDraft(enforceCreateNewDraft: true);

        expect(savedDrafts.single.id, 'draft_original');
        expect(savedDrafts.single.pendingSeries?.address, addresses.single);
      });
    });

    group('with a post time', () {
      final postTime = DateTime.utc(2030, 1, 1, 9);

      test('creates a new series for a scheduled episode', () async {
        final container = await containerFor();
        final notifier = container.read(videoEditorProvider.notifier)
          ..setSeriesSelection(requested)
          ..setScheduledAt(postTime);

        final creating = notifier.createRequestedSeries();
        creation.complete(created);
        await creating;

        expect(requests, [requested]);
        final state = container.read(videoEditorProvider);
        expect(state.seriesSelection, created);
        expect(state.scheduledAt, postTime);
      });

      for (final (selection, label) in <(VideoSeriesSelection?, String)>[
        (requested, 'a new series'),
        (created, 'a series it was posted into before'),
        (null, 'a series it has yet to name'),
      ]) {
        test('refuses a 60s recording in $label, creating nothing', () async {
          final container = await containerFor();
          container
              .read(clipManagerProvider.notifier)
              .setMaxOutputDuration(VideoEditorConstants.seriesMaxDuration);
          final notifier = container.read(videoEditorProvider.notifier)
            ..setSeriesSelection(selection)
            ..setScheduledAt(postTime);

          await expectLater(
            notifier.createRequestedSeries(),
            throwsA(isA<VideoSeriesScheduledException>()),
          );
          expect(requests, isEmpty);
        });
      }

      test('creates nothing for a kept series while series are off', () async {
        final container = await containerFor(seriesEnabled: false);
        final notifier = container.read(videoEditorProvider.notifier)
          ..setSeriesSelection(requested)
          ..setScheduledAt(postTime);

        await notifier.createRequestedSeries();

        expect(requests, isEmpty);
        expect(container.read(videoEditorProvider).seriesSelection, requested);
      });
    });

    test('creates nothing for an existing series or for none', () async {
      final container = await containerFor();
      final notifier = container.read(videoEditorProvider.notifier);

      await notifier.createRequestedSeries();
      notifier.setSeriesSelection(created);
      await notifier.createRequestedSeries();

      expect(requests, isEmpty);
    });

    testWidgets('a parked retry drains and fences editor autosaves', (
      tester,
    ) async {
      await tester.pumpWidget(const SizedBox());
      final context = tester.element(find.byType(SizedBox));
      await tester.runAsync(() async {
        final publish = _RecordingVideoPublishNotifier()
          ..handoff = Completer<void>();
        final container = await containerFor(
          editor: () => _ReadyToPostEditorNotifier(created),
          publish: () => publish,
        );
        container.read(clipManagerProvider.notifier)
          ..setMaxOutputDuration(VideoEditorConstants.seriesMaxDuration)
          ..replaceClips([
            container.read(videoEditorProvider).finalRenderedClip!,
          ], autosave: false);
        final editor = container.read(videoEditorProvider.notifier)
          ..setDraftId('${VideoEditorConstants.publishPrefixId}_parked')
          ..updateMetadata(description: 'Revised');
        final posting = editor.postVideo(context);
        await pumpEventQueue();
        try {
          expect(publish.published.single.description, 'Revised');
          expect(savedDrafts.single.id, publish.published.single.id);
          expect(await editor.autosaveChanges(), isFalse);
          expect(
            await editor.saveAsDraft(enforceCreateNewDraft: true),
            DraftSaveOutcome.alreadyInProgress,
          );
          expect(savedDrafts, hasLength(1));
        } finally {
          publish.handoff!.complete();
          await posting;
        }
      });
    });

    testWidgets('postVideo publishes only once the series exists, into it', (
      tester,
    ) async {
      await tester.pumpWidget(const SizedBox());
      final context = tester.element(find.byType(SizedBox));
      final publish = _RecordingVideoPublishNotifier();

      await tester.runAsync(() async {
        final container = await containerFor(
          editor: () => _ReadyToPostEditorNotifier(requested),
          publish: () => publish,
        );
        final posting = container
            .read(videoEditorProvider.notifier)
            .postVideo(context);
        await pumpEventQueue();

        expect(requests, [requested]);
        expect(publish.published, isEmpty);

        creation.complete(created);
        await posting;
      });

      expect(publish.published, hasLength(1));
      expect(publish.published.single.seriesSelection, created);
    });

    testWidgets('postVideo reports the post details the creator set', (
      tester,
    ) async {
      await tester.pumpWidget(const SizedBox());
      final context = tester.element(find.byType(SizedBox));
      final analytics = _RecordingAnalyticsSink();

      await tester.runAsync(() async {
        final container = await containerFor(
          editor: () => _ReadyToPostEditorNotifier(created),
          publish: _RecordingVideoPublishNotifier.new,
          analytics: analytics,
        );
        final notifier = container.read(videoEditorProvider.notifier)
          ..setExpiration(.oneWeek);
        await notifier.postVideo(context);
      });

      final reported = analytics.postDetails.single;
      expect(reported, containsPair('action', 'post'));
      expect(reported, containsPair('has_series', 1));
      expect(reported, containsPair('has_expiration', 1));
      expect(reported, containsPair('has_tags', 0));
    });

    testWidgets(
      'postVideo skips post details when retrying only a series membership',
      (tester) async {
        await tester.pumpWidget(const SizedBox());
        final context = tester.element(find.byType(SizedBox));
        final analytics = _RecordingAnalyticsSink();
        final publish = _RecordingVideoPublishNotifier();
        const total = Duration(seconds: 12);

        await tester.runAsync(() async {
          final container = await containerFor(
            editor: () => _ReadyToPostEditorNotifier(
              created,
              clipDuration: total,
              seriesEpisodeNotAdded: '34236:owner:part-2',
              seriesPublishedUntil: total,
            ),
            publish: () => publish,
            analytics: analytics,
          );
          container.read(clipManagerProvider.notifier)
            ..setMaxOutputDuration(VideoEditorConstants.seriesMaxDuration)
            ..addClip(
              limitClipDuration: false,
              video: EditorVideo.file('/path/to/video.mp4'),
              targetAspectRatio: AspectRatio.square,
              originalAspectRatio: 9 / 16,
              duration: total,
            );
          container.invalidate(videoEditorProvider);
          await container.read(videoEditorProvider.notifier).postVideo(context);
        });

        expect(publish.published, hasLength(1));
        expect(analytics.postDetails, isEmpty);
      },
    );

    testWidgets(
      'postVideo still reports post details when a series has episodes left',
      (tester) async {
        await tester.pumpWidget(const SizedBox());
        final context = tester.element(find.byType(SizedBox));
        final analytics = _RecordingAnalyticsSink();
        final publish = _RecordingVideoPublishNotifier();
        const total = Duration(seconds: 12);

        await tester.runAsync(() async {
          final container = await containerFor(
            editor: () => _ReadyToPostEditorNotifier(
              created,
              clipDuration: total,
              seriesEpisodeNotAdded: '34236:owner:part-1',
              seriesPublishedUntil: const Duration(seconds: 6),
            ),
            publish: () => publish,
            analytics: analytics,
          );
          container.read(clipManagerProvider.notifier)
            ..setMaxOutputDuration(VideoEditorConstants.seriesMaxDuration)
            ..addClip(
              limitClipDuration: false,
              video: EditorVideo.file('/path/to/video.mp4'),
              targetAspectRatio: AspectRatio.square,
              originalAspectRatio: 9 / 16,
              duration: total,
            );
          container.invalidate(videoEditorProvider);
          await container.read(videoEditorProvider.notifier).postVideo(context);
        });

        expect(publish.published, hasLength(1));
        expect(analytics.postDetails, hasLength(1));
        expect(analytics.postDetails.single, containsPair('action', 'post'));
        expect(analytics.postDetails.single.containsKey('has_series'), isFalse);
      },
    );

    testWidgets(
      'postVideo forwards reply context and account defaults to post details',
      (tester) async {
        await tester.pumpWidget(const SizedBox());
        final context = tester.element(find.byType(SizedBox));
        final analytics = _RecordingAnalyticsSink();
        final accountLabels = _MockAccountLabelService();
        when(
          () => accountLabels.defaultVideoLabels,
        ).thenReturn(const {ContentLabel.nudity});

        await tester.runAsync(() async {
          final container = await containerFor(
            editor: () => _ReadyToPostEditorNotifier(
              created,
              contentWarnings: const {ContentLabel.nudity},
            ),
            publish: _RecordingVideoPublishNotifier.new,
            analytics: analytics,
            accountLabels: accountLabels,
          );
          container
              .read(videoReplyContextProvider.notifier)
              .set(
                const VideoReplyContext(
                  rootEventId: 'root',
                  rootEventKind: 34236,
                  rootAuthorPubkey: 'author',
                ),
              );
          final notifier = container.read(videoEditorProvider.notifier)
            ..setShareReplyToFeed(true);
          await notifier.postVideo(context);
        });

        final reported = analytics.postDetails.single;
        expect(reported, containsPair('action', 'post'));
        expect(reported, containsPair('has_reply_in_feed', 1));
        expect(reported, containsPair('has_content_warning', 0));
        expect(reported.containsKey('has_only_me'), isFalse);
        expect(reported.containsKey('has_series'), isFalse);
      },
    );

    testWidgets('postVideo publishes nothing when the series was not created', (
      tester,
    ) async {
      await tester.pumpWidget(const SizedBox());
      final context = tester.element(find.byType(SizedBox));
      final publish = _RecordingVideoPublishNotifier();

      await tester.runAsync(() async {
        final container = await containerFor(
          editor: () => _ReadyToPostEditorNotifier(requested),
          publish: () => publish,
        );
        final posting = container
            .read(videoEditorProvider.notifier)
            .postVideo(context);
        creation.complete(null);

        await expectLater(
          posting,
          throwsA(isA<VideoSeriesNotCreatedException>()),
        );
      });

      expect(publish.published, isEmpty);
    });

    testWidgets('postVideo waits for a running flash check and posts its '
        'result', (tester) async {
      await tester.pumpWidget(const SizedBox());
      final context = tester.element(find.byType(SizedBox));
      final publish = _RecordingVideoPublishNotifier();
      const flagged = ClipFlashCheck(kind: FlashKind.red);

      await tester.runAsync(() async {
        // Made here, not in the test's fake-async zone, so completing it
        // resumes the post that waits on it.
        final flashChecks = _FakeFlashCheckService();
        final pending = flashChecks.pending = Completer();
        final container = await containerFor(
          editor: () => _ReadyToPostEditorNotifier(requested),
          publish: () => publish,
          seriesEnabled: false,
          flashChecks: flashChecks,
        );
        final notifier = container.read(videoEditorProvider.notifier);
        await notifier.startRenderVideo();
        final posting = notifier.postVideo(context);
        await pumpEventQueue();

        expect(publish.published, isEmpty);

        pending.complete(flagged);
        await posting;
      });

      final draft = publish.published.single;
      expect(draft.finalRenderedClip?.flashCheck, flagged);
      expect(
        draft.effectiveContentWarnings,
        contains(ContentLabel.flashingLights),
      );
    });

    testWidgets(
      'postVideo publishes without creating it while series are off',
      (
        tester,
      ) async {
        await tester.pumpWidget(const SizedBox());
        final context = tester.element(find.byType(SizedBox));
        final publish = _RecordingVideoPublishNotifier();

        await tester.runAsync(() async {
          final container = await containerFor(
            editor: () => _ReadyToPostEditorNotifier(requested),
            publish: () => publish,
            seriesEnabled: false,
          );
          await container.read(videoEditorProvider.notifier).postVideo(context);
        });

        expect(publish.published, hasLength(1));
        // Kept for the next time series are on; the publish ignores it.
        expect(publish.published.single.seriesSelection, requested);
      },
    );
  });

  group('autosaveChanges', () {
    late _MockDraftStorageService mockDraftStorage;
    late AppDatabase database;
    late ProviderContainer container;
    late List<Completer<void>> writes;
    late List<DivineVideoDraft> savedDrafts;
    late List<DraftOwnedFilesMemo?> savedMemos;

    setUpAll(() {
      registerFallbackValue(
        DivineVideoDraft.create(
          id: 'fallback',
          clips: const [],
          title: '',
          description: '',
          hashtags: const {},
          selectedApproach: 'video',
        ),
      );
      registerFallbackValue(DraftOwnedFilesMemo());
    });

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      mockDraftStorage = _MockDraftStorageService();
      database = AppDatabase.test(NativeDatabase.memory());
      writes = [];
      savedDrafts = [];
      savedMemos = [];
      when(
        () => mockDraftStorage.saveDraft(
          any(),
          deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
          ownedFilesMemo: any(named: 'ownedFilesMemo'),
        ),
      ).thenAnswer((invocation) {
        savedDrafts.add(
          invocation.positionalArguments.single as DivineVideoDraft,
        );
        savedMemos.add(
          invocation.namedArguments[#ownedFilesMemo] as DraftOwnedFilesMemo?,
        );
        final write = Completer<void>();
        writes.add(write);
        return write.future;
      });
      container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          draftStorageServiceProvider.overrideWithValue(mockDraftStorage),
          databaseProvider.overrideWithValue(database),
        ],
      );
      container
          .read(clipManagerProvider.notifier)
          .addClip(
            limitClipDuration: false,
            video: EditorVideo.file('/path/to/video.mp4'),
            targetAspectRatio: AspectRatio.square,
            originalAspectRatio: 9 / 16,
            duration: const Duration(seconds: 6),
          );
    });

    tearDown(() async {
      for (final write in writes) {
        if (!write.isCompleted) write.complete();
      }
      container.dispose();
      await database.close();
    });

    test('writes one autosave at a time', () async {
      final notifier = container.read(videoEditorProvider.notifier);

      final first = notifier.autosaveChanges();
      final second = notifier.autosaveChanges();
      final third = notifier.autosaveChanges();
      await pumpEventQueue();

      expect(writes, hasLength(1));

      writes.single.complete();
      await pumpEventQueue();

      expect(writes, hasLength(2), reason: 'both waiting requests share one');
      writes.last.complete();
      expect(await Future.wait([first, second, third]), [true, true, true]);
    });

    group('while Save for Later runs', () {
      late List<String> calls;

      setUp(() {
        calls = [];
        when(() => mockDraftStorage.saveDraft(any())).thenAnswer((_) async {
          calls.add('draft');
        });
        when(mockDraftStorage.deleteAutosavedDraft).thenAnswer((_) async {
          calls.add('delete autosave');
          return true;
        });
      });

      test('a pending autosave cannot bring the camera copy back', () {
        fakeAsync((async) {
          final notifier = container.read(videoEditorProvider.notifier)
            ..updateMetadata(title: 'Just edited');
          async.elapse(const Duration(milliseconds: 500));

          DraftSaveOutcome? outcome;
          unawaited(
            notifier
                .saveAsDraft(enforceCreateNewDraft: true)
                .then((value) => outcome = value),
          );
          async
            ..flushMicrotasks()
            ..elapse(const Duration(seconds: 2));

          expect(outcome, DraftSaveOutcome.saved);
          expect(calls, ['draft', 'delete autosave']);
          expect(writes, isEmpty, reason: 'the draft already has the edit');
        });
      });

      test('the camera copy goes after an autosave still writing', () async {
        final notifier = container.read(videoEditorProvider.notifier);
        unawaited(notifier.autosaveChanges());
        await pumpEventQueue();
        expect(writes, hasLength(1));

        final saved = notifier.saveAsDraft(enforceCreateNewDraft: true);
        await pumpEventQueue();
        expect(calls, ['draft']);

        writes.single.complete();
        expect(await saved, DraftSaveOutcome.saved);
        expect(calls, ['draft', 'delete autosave']);
      });

      test('a render finishing meanwhile does not autosave again', () async {
        final render = Completer<(DivineVideoClip, String?)>();
        VideoEditorRenderService.renderVideoToClipOverride = ({
          required clips,
          required editorStateHistory,
          parameters,
          taskId,
          maxOutputDuration,
        }) => render.future;
        addTearDown(
          () => VideoEditorRenderService.renderVideoToClipOverride = null,
        );
        final notifier = container.read(videoEditorProvider.notifier);
        final rendering = notifier.startRenderVideo();
        unawaited(notifier.autosaveChanges());
        await pumpEventQueue();
        final saved = notifier.saveAsDraft(enforceCreateNewDraft: true);
        await pumpEventQueue();
        expect(calls, ['draft']);

        render.complete((
          DivineVideoClip(
            id: 'rendered',
            video: EditorVideo.file('/docs/rendered.mp4'),
            duration: const Duration(seconds: 6),
            recordedAt: DateTime(2026),
            targetAspectRatio: .square,
            originalAspectRatio: 9 / 16,
          ),
          null,
        ));
        await pumpEventQueue();
        writes.single.complete();
        await pumpEventQueue();

        expect(writes, hasLength(1));
        expect(await saved, DraftSaveOutcome.saved);
        await rendering;
        expect(calls, ['draft', 'delete autosave']);
      });

      test("the next recording's autosave is left alone", () async {
        final notifier = container.read(videoEditorProvider.notifier);
        unawaited(notifier.autosaveChanges());
        await pumpEventQueue();

        final saved = notifier.saveAsDraft(enforceCreateNewDraft: true);
        await pumpEventQueue();
        expect(calls, ['draft']);
        await notifier.reset(keepAutosavedDraft: true);

        writes.single.complete();
        expect(await saved, DraftSaveOutcome.saved);
        expect(calls, ['draft']);
      });
    });

    test('the waiting autosave writes the state from when it starts', () async {
      final notifier = container.read(videoEditorProvider.notifier);

      unawaited(notifier.autosaveChanges());
      final waiting = notifier.autosaveChanges();
      notifier.updateMetadata(title: 'Written later');
      await pumpEventQueue();
      writes.single.complete();
      await pumpEventQueue();
      writes.last.complete();
      await waiting;

      expect(savedDrafts.last.title, 'Written later');
    });

    test('writes the chosen series into the autosave', () async {
      final series = ExistingVideoSeries(
        '30005:${testPubkeyFromSeed(2)}:series-dtag',
      );
      final notifier = container.read(videoEditorProvider.notifier)
        ..setSeriesSelection(series);

      // Choosing a series schedules an autosave; flushing writes it now.
      final saving = notifier.flushPendingAutosave();
      await pumpEventQueue();
      writes.single.complete();

      expect(await saving, isTrue);
      expect(savedDrafts.single.id, VideoEditorConstants.autoSaveId);
      expect(savedDrafts.single.seriesSelection, series);
    });

    test('hands every autosave the same owned-files memo', () async {
      final notifier = container.read(videoEditorProvider.notifier);

      final first = notifier.autosaveChanges();
      await pumpEventQueue();
      writes.single.complete();
      await first;
      final second = notifier.autosaveChanges();
      await pumpEventQueue();
      writes.last.complete();
      await second;

      expect(savedMemos, hasLength(2));
      expect(savedMemos.first, isNotNull);
      expect(savedMemos.last, same(savedMemos.first));
    });

    test('reset drops an autosave that has not started yet', () async {
      final notifier = container.read(videoEditorProvider.notifier);

      final running = notifier.autosaveChanges();
      final waiting = notifier.autosaveChanges();
      await pumpEventQueue();
      await notifier.reset(keepAutosavedDraft: true);
      writes.single.complete();

      expect(await running, isTrue);
      expect(await waiting, isFalse);
      expect(writes, hasLength(1));
    });

    test(
      'a new session can queue an autosave while the old save finishes',
      () async {
        final notifier = container.read(videoEditorProvider.notifier);

        final running = notifier.autosaveChanges();
        final oldWaiting = notifier.autosaveChanges();
        await pumpEventQueue();
        await notifier.reset(keepAutosavedDraft: true);
        notifier.updateMetadata(title: 'New session');
        final newWaiting = notifier.autosaveChanges();

        expect(writes, hasLength(1));
        writes.single.complete();
        await pumpEventQueue();

        expect(await running, isTrue);
        expect(await oldWaiting, isFalse);
        expect(writes, hasLength(2));
        expect(savedDrafts.last.title, 'New session');
        writes.last.complete();
        expect(await newWaiting, isTrue);
      },
    );
  });

  group('VideoEditorProvider deferred file cleanup', () {
    late _MockDraftStorageService mockDraftStorage;
    late AppDatabase database;
    late _MockDraftsDao draftsDao;
    late _MockClipsDao clipsDao;
    late SharedPreferences prefs;
    late ProviderContainer container;
    late Directory tempDir;
    late EditorBackgroundWork backgroundWork;
    // Restored by tearDown rather than addTearDown: addTearDown callbacks run
    // *before* the group tearDown, so restoring there would pull the stub out
    // from under the settle boundary that exists to drain proof generation.
    late void Function() restoreProofFileOverride;
    var containerDisposed = false;

    void disposeContainer() {
      if (containerDisposed) return;
      containerDisposed = true;
      container.dispose();
    }

    // Bounds every settle. The 20x pumpEventQueue poll this replaced bounded
    // itself and failed with its own reason string; a bare await on a wedged
    // operation instead hangs to the suite timeout with nothing naming editor
    // background work as the stuck party.
    Future<void> settleBackgroundWork() => backgroundWork.settle().timeout(
      const Duration(seconds: 10),
      onTimeout: () => fail('editor background work did not settle'),
    );

    void useMockCleanupDatabase() {
      disposeContainer();
      final mockDatabase = _MockAppDatabase();
      draftsDao = _MockDraftsDao();
      clipsDao = _MockClipsDao();
      when(() => mockDatabase.draftsDao).thenReturn(draftsDao);
      when(() => mockDatabase.clipsDao).thenReturn(clipsDao);
      when(
        () => clipsDao.referencedFilenames(any()),
      ).thenAnswer((_) async => const {});
      when(
        () => draftsDao.referencedDraftFilenames(any()),
      ).thenAnswer((_) async => const {});
      container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          draftStorageServiceProvider.overrideWithValue(mockDraftStorage),
          databaseProvider.overrideWithValue(mockDatabase),
        ],
      );
      containerDisposed = false;
      backgroundWork = container.read(editorBackgroundWorkProvider);
      container.read(videoEditorProvider.notifier);
    }

    setUpAll(() {
      registerFallbackValue(
        DivineVideoDraft.create(
          id: 'fallback',
          clips: const [],
          title: '',
          description: '',
          hashtags: const {},
          selectedApproach: 'video',
        ),
      );
    });

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      mockDraftStorage = _MockDraftStorageService();
      database = AppDatabase.test(NativeDatabase.memory());
      tempDir = Directory.systemTemp.createTempSync('editor_defer_test');
      containerDisposed = false;
      final originalProofFileOverride =
          NativeProofModeService.proofFileOverride;
      restoreProofFileOverride = () =>
          NativeProofModeService.proofFileOverride = originalProofFileOverride;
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
      when(
        () => mockDraftStorage.draftExists(any()),
      ).thenAnswer((_) async => false);
      container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          draftStorageServiceProvider.overrideWithValue(mockDraftStorage),
          databaseProvider.overrideWithValue(database),
        ],
      );
      // Captured here, not in tearDown: a test that disposes the container
      // itself must still get the settle boundary, and `container.read` throws
      // once the container is gone. Reading the notifier also installs its
      // onDispose cleanup before any test action.
      backgroundWork = container.read(editorBackgroundWorkProvider);
      container.read(videoEditorProvider.notifier);
    });

    tearDown(() async {
      try {
        // Unconditional: every test needs editor background work to stop
        // reading media and querying the DAOs before those resources are
        // destroyed. The old `if (!containerDisposed)` guard skipped the drain
        // entirely for the tests that dispose the container themselves.
        disposeContainer();
        await settleBackgroundWork();
      } finally {
        // The drain can throw — the reference check inside
        // `deleteFilesIfUnreferenced` is unguarded — and an open database or
        // a leftover temp dir would then outlive this suite in the merged
        // test isolate.
        await database.close();
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
        restoreProofFileOverride();
      }
    });

    // Stubs the next autosave to hand the named files to the deferral sink
    // instead of deleting them — the editor's undo history may still need
    // them — and returns the files it created on disk.
    List<File> stubDeferringAutosave([
      List<String> filenames = const ['orphan.mp4'],
    ]) {
      final orphans = filenames
          .map(
            (filename) =>
                File(p.join(tempDir.path, filename))
                  ..writeAsBytesSync(const [0, 1, 2, 3]),
          )
          .toList();
      when(
        () => mockDraftStorage.saveDraft(
          any(),
          deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
          ownedFilesMemo: any(named: 'ownedFilesMemo'),
        ),
      ).thenAnswer((invocation) async {
        final defer =
            invocation.namedArguments[#deferOrphanCleanup]
                as void Function(List<String?>)?;
        defer?.call(orphans.map((file) => file.path).toList());
      });
      return orphans;
    }

    void addTimelineClip() {
      final source = File(p.join(tempDir.path, 'source.mp4'))
        ..writeAsBytesSync(const [0, 1, 2, 3]);
      container
          .read(clipManagerProvider.notifier)
          .addClip(
            limitClipDuration: false,
            video: EditorVideo.file(source.path),
            targetAspectRatio: AspectRatio.square,
            originalAspectRatio: 9 / 16,
            duration: const Duration(seconds: 6),
          );
    }

    test('an autosave keeps its orphaned files alive', () async {
      final orphan = stubDeferringAutosave().single;
      addTimelineClip();
      final notifier = container.read(videoEditorProvider.notifier);

      expect(await notifier.autosaveChanges(), isTrue);

      expect(
        orphan.existsSync(),
        isTrue,
        reason:
            'a deferred orphan must survive the autosave so undo/redo can '
            'still resolve the clip it backs',
      );
      expect(notifier.deferredFileCleanupForTest, contains(orphan.path));
    });

    test('reset reaps deferred files at editor-session end', () async {
      final orphan = stubDeferringAutosave().single;
      addTimelineClip();
      final notifier = container.read(videoEditorProvider.notifier);
      expect(await notifier.autosaveChanges(), isTrue);
      expect(notifier.deferredFileCleanupForTest, contains(orphan.path));

      await notifier.reset(keepAutosavedDraft: true);
      await settleBackgroundWork();

      expect(
        orphan.existsSync(),
        isFalse,
        reason:
            'session end reaps a deferred file without waiting for container '
            'teardown',
      );
      expect(notifier.deferredFileCleanupForTest, isEmpty);
    });

    test('reset waits for an active autosave before reaping files', () async {
      final orphan = File(p.join(tempDir.path, 'in-flight-orphan.mp4'))
        ..writeAsBytesSync(const [0, 1, 2, 3]);
      final saveMayFinish = Completer<void>();
      when(
        () => mockDraftStorage.saveDraft(
          any(),
          deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
          ownedFilesMemo: any(named: 'ownedFilesMemo'),
        ),
      ).thenAnswer((invocation) async {
        await saveMayFinish.future;
        final defer =
            invocation.namedArguments[#deferOrphanCleanup]
                as void Function(List<String?>)?;
        defer?.call([orphan.path]);
      });
      addTimelineClip();
      final notifier = container.read(videoEditorProvider.notifier);

      final autosave = notifier.autosaveChanges();
      await notifier.reset(keepAutosavedDraft: true);
      saveMayFinish.complete();
      expect(await autosave, isTrue);
      await settleBackgroundWork();

      expect(
        orphan.existsSync(),
        isFalse,
        reason:
            'session cleanup must include paths deferred by an autosave that '
            'was already writing when reset began',
      );
      expect(notifier.deferredFileCleanupForTest, isEmpty);
    });

    test('debounce-fired autosave keeps reset cleanup pending', () {
      late Completer<void> saveMayFinish;
      when(
        () => mockDraftStorage.saveDraft(
          any(),
          deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
          ownedFilesMemo: any(named: 'ownedFilesMemo'),
        ),
      ).thenAnswer((_) => saveMayFinish.future);
      fakeAsync((async) {
        saveMayFinish = Completer<void>();
        // Create every tracked operation inside this fake-async zone so the
        // zone can drive the shared settle boundary to completion.
        addTimelineClip();
        final notifier = container.read(videoEditorProvider.notifier);
        notifier.triggerAutosave();

        async.elapse(const Duration(milliseconds: 800));
        async.flushMicrotasks();
        verify(
          () => mockDraftStorage.saveDraft(
            any(),
            deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
            ownedFilesMemo: any(named: 'ownedFilesMemo'),
          ),
        ).called(1);

        unawaited(notifier.reset(keepAutosavedDraft: true));
        var cleanupSettled = false;
        unawaited(backgroundWork.settle().then((_) => cleanupSettled = true));
        async.flushMicrotasks();
        expect(
          cleanupSettled,
          isFalse,
          reason:
              'reset cleanup must remain pending while the debounce-fired '
              'autosave is still writing',
        );

        saveMayFinish.complete();
        async.flushMicrotasks();
        expect(cleanupSettled, isTrue);
      });
    });

    test('failed cleanup stays queued without escaping the drain', () async {
      useMockCleanupDatabase();
      final orphan = File(p.join(tempDir.path, 'failed.mp4'))
        ..writeAsBytesSync(const [0, 1, 2, 3]);
      final notifier = container.read(videoEditorProvider.notifier);
      notifier.deferFileCleanup([orphan.path]);
      expect(notifier.deferredFileCleanupForTest, contains(orphan.path));
      when(
        () => clipsDao.referencedFilenames(any()),
      ).thenThrow(StateError('database closed'));

      await notifier.reset(keepAutosavedDraft: true);
      await settleBackgroundWork();

      expect(notifier.deferredFileCleanupForTest, {orphan.path});
      expect(orphan.existsSync(), isTrue);
    });

    test('a failed draft lookup keeps the whole batch queued', () async {
      useMockCleanupDatabase();
      final first = File(p.join(tempDir.path, 'first.mp4'))
        ..writeAsBytesSync(const [0, 1, 2, 3]);
      final second = File(p.join(tempDir.path, 'second.mp4'))
        ..writeAsBytesSync(const [0, 1, 2, 3]);
      final notifier = container.read(videoEditorProvider.notifier);
      notifier.deferFileCleanup([first.path, second.path]);
      expect(notifier.deferredFileCleanupForTest, isNotEmpty);
      when(
        () => draftsDao.referencedDraftFilenames(any()),
      ).thenThrow(StateError('database closed'));

      await notifier.reset(keepAutosavedDraft: true);
      await settleBackgroundWork();

      expect(notifier.deferredFileCleanupForTest, {first.path, second.path});
      expect(first.existsSync(), isTrue);
      expect(second.existsSync(), isTrue);
    });

    test('a retained cleanup path is retried successfully', () async {
      useMockCleanupDatabase();
      final orphan = File(p.join(tempDir.path, 'retry.mp4'))
        ..writeAsBytesSync(const [0, 1, 2, 3]);
      final notifier = container.read(videoEditorProvider.notifier);
      notifier.deferFileCleanup([orphan.path]);
      expect(notifier.deferredFileCleanupForTest, contains(orphan.path));
      when(
        () => clipsDao.referencedFilenames(any()),
      ).thenThrow(StateError('database closed'));
      await notifier.reset(keepAutosavedDraft: true);
      await settleBackgroundWork();
      expect(notifier.deferredFileCleanupForTest, {orphan.path});

      when(
        () => clipsDao.referencedFilenames(any()),
      ).thenAnswer((_) async => const {});
      await notifier.reset(keepAutosavedDraft: true);
      await settleBackgroundWork();

      expect(notifier.deferredFileCleanupForTest, isEmpty);
      expect(orphan.existsSync(), isFalse);
    });

    test('unexpected cleanup failure retains the batch and settles', () async {
      useMockCleanupDatabase();
      final orphan = File(p.join(tempDir.path, 'unexpected.mp4'))
        ..writeAsBytesSync(const [0, 1, 2, 3]);
      final notifier = container.read(videoEditorProvider.notifier);
      notifier.deferFileCleanup([orphan.path]);
      final referencedFilenames = _MockStringSet();
      when(
        () => clipsDao.referencedFilenames(any()),
      ).thenAnswer((_) async => referencedFilenames);
      when(
        () => referencedFilenames.contains(any()),
      ).thenThrow(StateError('unexpected set failure'));

      await notifier.reset(keepAutosavedDraft: true);
      await settleBackgroundWork();

      expect(notifier.deferredFileCleanupForTest, {orphan.path});
      expect(orphan.existsSync(), isTrue);
    });

    test('reset cleanup remains awaitable during container teardown', () async {
      final orphan = stubDeferringAutosave().single;
      addTimelineClip();
      final notifier = container.read(videoEditorProvider.notifier);
      expect(await notifier.autosaveChanges(), isTrue);
      expect(notifier.deferredFileCleanupForTest, contains(orphan.path));

      await notifier.reset(keepAutosavedDraft: true);
      // The precondition this test exists for: reset's flush is still in
      // flight here, so the reap below is the one reset started rather than
      // one onDispose ran. reset(keepAutosavedDraft: true) has no await after
      // it starts the flush, so it cannot have finished.
      expect(orphan.existsSync(), isTrue);
      disposeContainer();
      await settleBackgroundWork();

      expect(
        orphan.existsSync(),
        isFalse,
        reason: 'onDispose must not hide cleanup that reset already started',
      );
    });

    test('container teardown reaps deferred files as a safety net', () async {
      final orphan = stubDeferringAutosave().single;
      addTimelineClip();
      final notifier = container.read(videoEditorProvider.notifier);
      expect(await notifier.autosaveChanges(), isTrue);
      expect(notifier.deferredFileCleanupForTest, contains(orphan.path));
      expect(orphan.existsSync(), isTrue);

      disposeContainer();
      await settleBackgroundWork();

      expect(
        orphan.existsSync(),
        isFalse,
        reason: 'onDispose reaps deferred files left when reset never ran',
      );
    });

    test(
      'keeps a draft-referenced deferred file, reaping its peer',
      () async {
        final [kept, goner] = stubDeferringAutosave([
          'kept.mp4',
          'goner.mp4',
        ]);
        final timelineFile = File(p.join(tempDir.path, 'timeline.mp4'))
          ..writeAsBytesSync(const [4, 5, 6]);
        final realDraftStorage = DraftStorageService(
          draftsDao: database.draftsDao,
          clipsDao: database.clipsDao,
        );
        DivineVideoClip clip(String id, File file) => DivineVideoClip(
          id: id,
          video: EditorVideo.file(file.path),
          duration: const Duration(seconds: 6),
          recordedAt: DateTime(2026),
          targetAspectRatio: AspectRatio.square,
          originalAspectRatio: 9 / 16,
        );

        await realDraftStorage.saveDraft(
          DivineVideoDraft.create(
            id: 'survivor',
            clips: [clip('timeline', timelineFile)],
            title: '',
            description: '',
            hashtags: const {},
            selectedApproach: 'video',
            finalRenderedClip: clip('rendered', kept),
          ),
        );
        addTimelineClip();
        final notifier = container.read(videoEditorProvider.notifier);

        expect(await notifier.autosaveChanges(), isTrue);
        expect(
          notifier.deferredFileCleanupForTest,
          containsAll([kept.path, goner.path]),
        );
        expect(kept.existsSync(), isTrue);
        expect(goner.existsSync(), isTrue);
        expect(
          await database.draftsDao.isDraftFileReferenced('kept.mp4'),
          isTrue,
        );

        await notifier.reset(keepAutosavedDraft: true);
        await settleBackgroundWork();

        expect(
          kept.existsSync(),
          isTrue,
          reason: 'the surviving draft still references this rendered file',
        );
        expect(goner.existsSync(), isFalse);
      },
    );

    test(
      'discard reaps the files its deleted autosave row referenced',
      () async {
        // The deferred reference check asks the drafts table whether anything
        // still points at a path. On discard reset() deletes the autosave row,
        // so the check is only meaningful once that row is gone: run it first
        // and the row it is about to delete keeps the file, while the flush has
        // already emptied the deferral set so nothing retries it.
        final orphan = File(p.join(tempDir.path, 'discarded-orphan.mp4'))
          ..writeAsBytesSync(const [0, 1, 2, 3]);
        final realDraftStorage = DraftStorageService(
          draftsDao: database.draftsDao,
          clipsDao: database.clipsDao,
        );
        await realDraftStorage.saveDraft(
          DivineVideoDraft.create(
            id: VideoEditorConstants.autoSaveId,
            clips: [
              DivineVideoClip(
                id: 'discarded',
                video: EditorVideo.file(orphan.path),
                duration: const Duration(seconds: 6),
                recordedAt: DateTime(2025),
                targetAspectRatio: AspectRatio.square,
                originalAspectRatio: 9 / 16,
              ),
            ],
            title: '',
            description: '',
            hashtags: const {},
            selectedApproach: 'video',
          ),
        );
        when(mockDraftStorage.deleteAutosavedDraft).thenAnswer(
          (_) => realDraftStorage.deleteAutosavedDraft(),
        );

        final notifier = container.read(videoEditorProvider.notifier);
        notifier.deferFileCleanup([orphan.path]);
        expect(notifier.deferredFileCleanupForTest, contains(orphan.path));

        await container.read(videoPublishProvider.notifier).clearAll();
        await settleBackgroundWork();

        expect(
          await realDraftStorage.draftExists(VideoEditorConstants.autoSaveId),
          isFalse,
          reason: 'discard must have deleted the autosave row',
        );
        expect(
          orphan.existsSync(),
          isFalse,
          reason:
              'the discarded autosave row was the only thing referencing this '
              'file, so the same reset must reap it',
        );
        expect(notifier.deferredFileCleanupForTest, isEmpty);
      },
    );

    test('container teardown reaps a replaced final rendered file', () async {
      // Point the documents dir at this group's unique per-test temp dir
      // instead of the shared global `/tmp/documents`: the draft_storage suite
      // recursively wipes that path, and races these files away when
      // `flutter test` runs the suites concurrently.
      final documentsDir = tempDir;
      final originalPathProvider = PathProviderPlatform.instance;
      PathProviderPlatform.instance = MockPathProviderPlatform()
        ..setApplicationDocumentsPath(documentsDir.path);
      addTearDown(() => PathProviderPlatform.instance = originalPathProvider);

      final source = File(p.join(documentsDir.path, 'source.mp4'))
        ..writeAsBytesSync(const [1, 2, 3]);
      final oldRendered = File(
        p.join(documentsDir.path, 'old-rendered.mp4'),
      )..writeAsBytesSync(const [4, 5, 6]);
      final newRendered = File(
        p.join(documentsDir.path, 'new-rendered.mp4'),
      )..writeAsBytesSync(const [7, 8, 9]);
      final realDraftStorage = DraftStorageService(
        draftsDao: database.draftsDao,
        clipsDao: database.clipsDao,
      );

      DivineVideoClip timelineClip() => DivineVideoClip(
        id: 'timeline',
        video: EditorVideo.file(source.path),
        duration: const Duration(seconds: 6),
        recordedAt: DateTime(2025),
        targetAspectRatio: AspectRatio.square,
        originalAspectRatio: 9 / 16,
      );

      DivineVideoClip renderedClip(String id, File file) => DivineVideoClip(
        id: id,
        video: EditorVideo.file(file.path),
        duration: const Duration(seconds: 6),
        recordedAt: DateTime(2025),
        targetAspectRatio: AspectRatio.square,
        originalAspectRatio: 9 / 16,
      );

      await realDraftStorage.saveDraft(
        DivineVideoDraft.create(
          id: VideoEditorConstants.autoSaveId,
          clips: [timelineClip()],
          title: '',
          description: '',
          hashtags: const {},
          selectedApproach: 'video',
          finalRenderedClip: renderedClip('old-rendered', oldRendered),
        ),
      );

      when(
        () => mockDraftStorage.saveDraft(
          any(),
          deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
          ownedFilesMemo: any(named: 'ownedFilesMemo'),
        ),
      ).thenAnswer((invocation) async {
        await realDraftStorage.saveDraft(
          invocation.positionalArguments.first as DivineVideoDraft,
          deferOrphanCleanup:
              invocation.namedArguments[#deferOrphanCleanup]
                  as void Function(List<String?>)?,
        );
      });

      final notifier = container.read(videoEditorProvider.notifier);
      container
          .read(clipManagerProvider.notifier)
          .addClip(
            limitClipDuration: false,
            video: EditorVideo.file(source.path),
            targetAspectRatio: AspectRatio.square,
            originalAspectRatio: 9 / 16,
            duration: const Duration(seconds: 6),
          );
      notifier.state = notifier.state.copyWith(
        finalRenderedClip: renderedClip('new-rendered', newRendered),
      );

      expect(await notifier.autosaveChanges(), isTrue);
      expect(oldRendered.existsSync(), isTrue);
      expect(notifier.deferredFileCleanupForTest, contains(oldRendered.path));

      disposeContainer();
      await settleBackgroundWork();

      expect(
        oldRendered.existsSync(),
        isFalse,
        reason:
            'onDispose must reap a replaced rendered export once the new '
            'draft row no longer references it',
      );
      expect(newRendered.existsSync(), isTrue);
    });

    test(
      'teardown waits for clip proof to finish reading its source',
      () async {
        final proofStarted = Completer<void>();
        final allowProofRead = Completer<void>();
        final proofFinished = Completer<void>();
        bool? sourcePresentDuringProof;
        final originalProofFileOverride =
            NativeProofModeService.proofFileOverride;
        NativeProofModeService.proofFileOverride =
            (
              file, {
              required enableAdvancedCawgEmbedding,
              creatorBindingAssertion,
              cawgIdentityAssertion,
              verifiedIdentityBundle,
              clips,
              editorStateHistory,
              derivedFrom,
            }) async {
              proofStarted.complete();
              await allowProofRead.future;
              sourcePresentDuringProof = file.existsSync();
              proofFinished.complete();
              return null;
            };
        addTearDown(
          () => NativeProofModeService.proofFileOverride =
              originalProofFileOverride,
        );

        addTimelineClip();
        await proofStarted.future.timeout(
          const Duration(seconds: 10),
          onTimeout: () => fail('clip proof generation did not start'),
        );
        expect(backgroundWork.isNotEmptyForTest, isTrue);
        disposeContainer();

        final teardown = () async {
          await settleBackgroundWork();
          tempDir.deleteSync(recursive: true);
        }();
        allowProofRead.complete();
        await teardown;
        await proofFinished.future.timeout(
          const Duration(seconds: 10),
          onTimeout: () => fail('clip proof generation did not finish'),
        );

        expect(
          sourcePresentDuringProof,
          isTrue,
          reason: 'teardown deleted the media while proof generation read it',
        );
      },
    );
  });
}

class _SeededEditor extends VideoEditorNotifier {
  _SeededEditor(this._seed);

  final VideoEditorProviderState _seed;

  @override
  VideoEditorProviderState build() => _seed;
}
