import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/services/age_verification_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/services/effective_content_labels.dart';
import 'package:openvine/services/moderation_label_service.dart';
import 'package:openvine/utils/nsfw_storefront_policy.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/synced_viewer.dart';
import '../helpers/test_pubkeys.dart';

/// Fake exposing only the four lookup getters that
/// the effective-label resolvers consume; all other members are unused and
/// fall through to [noSuchMethod].
class _FakeModerationLabelService implements ModerationLabelService {
  _FakeModerationLabelService({
    Map<String, List<ModerationLabel>>? byAddressableId,
    Map<String, List<ModerationLabel>>? byEventId,
    Map<String, List<ModerationLabel>>? byHash,
    Map<String, List<ModerationLabel>>? byPubkey,
  }) : _byAddressableId = byAddressableId ?? const {},
       _byEventId = byEventId ?? const {},
       _byHash = byHash ?? const {},
       _byPubkey = byPubkey ?? const {};

  final Map<String, List<ModerationLabel>> _byAddressableId;
  final Map<String, List<ModerationLabel>> _byEventId;
  final Map<String, List<ModerationLabel>> _byHash;
  final Map<String, List<ModerationLabel>> _byPubkey;

  @override
  List<ModerationLabel> getContentWarningsByAddressableId(
    String addressableId,
  ) => _byAddressableId[addressableId] ?? const [];

  @override
  List<ModerationLabel> getContentWarnings(String eventId) =>
      _byEventId[eventId] ?? const [];

  @override
  List<ModerationLabel> getContentWarningsByHash(String sha256) =>
      _byHash[sha256] ?? const [];

  @override
  List<ModerationLabel> getLabelsForPubkey(String pubkey) =>
      _byPubkey[pubkey] ?? const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ModerationLabel _label(String value) => ModerationLabel(
  labelerPubkey: 'labeler-pubkey',
  labelValue: value,
  targetEventId: null,
);

VideoEvent _video({
  String id = 'event-id',
  String pubkey = 'author-pubkey',
  List<String> contentWarningLabels = const [],
  List<String> hashtags = const [],
  String? sha256,
  String? vineId,
  String? addressableDTag,
}) => VideoEvent(
  id: id,
  pubkey: pubkey,
  createdAt: 1700000000,
  content: 'content',
  timestamp: DateTime(2024, 6, 15),
  hashtags: hashtags,
  sha256: sha256,
  vineId: vineId,
  addressableDTag: addressableDTag ?? vineId,
  contentWarningLabels: contentWarningLabels,
);

void main() {
  group('normalizeModerationLabelValue', () {
    test('returns null for null, empty, or whitespace-only input', () {
      expect(normalizeModerationLabelValue(null), isNull);
      expect(normalizeModerationLabelValue(''), isNull);
      expect(normalizeModerationLabelValue('   '), isNull);
    });

    test('passes canonical labels through unchanged', () {
      expect(normalizeModerationLabelValue('nudity'), equals('nudity'));
      expect(normalizeModerationLabelValue('violence'), equals('violence'));
    });

    test('trims and lowercases', () {
      expect(normalizeModerationLabelValue('  Nudity  '), equals('nudity'));
    });

    test('resolves known aliases to their canonical value', () {
      expect(normalizeModerationLabelValue('NSFW'), equals('nudity'));
      expect(normalizeModerationLabelValue('gore'), equals('graphic-media'));
      expect(normalizeModerationLabelValue('pornography'), equals('porn'));
      expect(normalizeModerationLabelValue('explicit'), equals('porn'));
      expect(normalizeModerationLabelValue('hate-speech'), equals('hate'));
      expect(normalizeModerationLabelValue('weapon'), equals('violence'));
      expect(normalizeModerationLabelValue('sexual_content'), equals('sexual'));
    });

    test('preserves unknown labels (trimmed + lowercased)', () {
      expect(
        normalizeModerationLabelValue('Custom Label'),
        equals('custom label'),
      );
      expect(normalizeModerationLabelValue('  Banana '), equals('banana'));
    });
  });

  group('resolveEffectiveContentLabels', () {
    test('returns empty when there are no labels, service, or hashtags', () {
      expect(resolveEffectiveContentLabels(_video()), isEmpty);
    });

    test('preserves creator and trusted provenance before merging', () {
      final video = _video(
        id: 'source-aware',
        contentWarningLabels: ['profanity', 'violence'],
      );
      final service = _FakeModerationLabelService(
        byEventId: {
          'source-aware': [_label('violence'), _label('hate')],
        },
      );

      final sources = resolveEffectiveContentLabelSources(
        video,
        moderationLabelService: service,
      );

      expect(sources.creator, ['profanity', 'violence']);
      expect(sources.trusted, ['violence', 'hate']);
      expect(
        resolveEffectiveContentLabels(
          video,
          moderationLabelService: service,
        ),
        ['profanity', 'violence', 'hate'],
      );
    });

    group('creator self-labels', () {
      test('includes content-warning labels in order', () {
        final result = resolveEffectiveContentLabels(
          _video(contentWarningLabels: ['nudity', 'violence']),
        );
        expect(result, equals(['nudity', 'violence']));
      });

      test('normalizes self-labels via known aliases', () {
        expect(
          resolveEffectiveContentLabels(
            _video(contentWarningLabels: ['NSFW', 'GORE']),
          ),
          equals(['nudity', 'graphic-media']),
        );
      });

      test('preserves unknown self-labels', () {
        expect(
          resolveEffectiveContentLabels(
            _video(contentWarningLabels: ['Spicy Take']),
          ),
          equals(['spicy take']),
        );
      });

      test('skips empty and whitespace-only self-labels', () {
        expect(
          resolveEffectiveContentLabels(
            _video(contentWarningLabels: ['', '   ', 'nudity']),
          ),
          equals(['nudity']),
        );
      });

      test('de-duplicates after normalization', () {
        expect(
          resolveEffectiveContentLabels(
            _video(contentWarningLabels: ['nudity', 'NSFW', 'nudity']),
          ),
          equals(['nudity']),
        );
      });
    });

    group('hashtag fallback', () {
      test('maps #nsfw and #adult to nudity (case-insensitive)', () {
        expect(
          resolveEffectiveContentLabels(_video(hashtags: ['nsfw'])),
          equals(['nudity']),
        );
        expect(
          resolveEffectiveContentLabels(_video(hashtags: ['adult'])),
          equals(['nudity']),
        );
        expect(
          resolveEffectiveContentLabels(_video(hashtags: ['  NSFW '])),
          equals(['nudity']),
        );
      });

      test('ignores unrelated hashtags', () {
        expect(
          resolveEffectiveContentLabels(_video(hashtags: ['funny', 'cats'])),
          isEmpty,
        );
      });

      test('de-duplicates against an existing self-label', () {
        expect(
          resolveEffectiveContentLabels(
            _video(contentWarningLabels: ['nudity'], hashtags: ['nsfw']),
          ),
          equals(['nudity']),
        );
      });
    });

    group('moderation label service', () {
      test('includes labels matched by addressable id', () {
        final video = _video(vineId: 'vine-123');
        final service = _FakeModerationLabelService(
          byAddressableId: {
            video.addressableId!: [_label('sexual')],
          },
        );
        expect(
          resolveEffectiveContentLabels(video, moderationLabelService: service),
          equals(['sexual']),
        );
      });

      test('includes labels matched by event id', () {
        final video = _video(id: 'evt-xyz');
        final service = _FakeModerationLabelService(
          byEventId: {
            'evt-xyz': [_label('graphic-media')],
          },
        );
        expect(
          resolveEffectiveContentLabels(video, moderationLabelService: service),
          equals(['graphic-media']),
        );
      });

      test('includes labels matched by content hash', () {
        final video = _video(sha256: 'deadbeef');
        final service = _FakeModerationLabelService(
          byHash: {
            'deadbeef': [_label('violence')],
          },
        );
        expect(
          resolveEffectiveContentLabels(video, moderationLabelService: service),
          equals(['violence']),
        );
      });

      test('includes account-level labels matched by pubkey', () {
        final video = _video(pubkey: 'author-9');
        final service = _FakeModerationLabelService(
          byPubkey: {
            'author-9': [_label('hate')],
          },
        );
        expect(
          resolveEffectiveContentLabels(video, moderationLabelService: service),
          equals(['hate']),
        );
      });

      test('skips addressable and hash lookups when those ids are absent', () {
        // No vineId => addressableId is null; sha256 is null. Only event-id and
        // pubkey lookups should run.
        final video = _video(id: 'evt-1', pubkey: 'pk-1');
        final service = _FakeModerationLabelService(
          byAddressableId: {
            'unused': [_label('porn')],
          },
          byHash: {
            'unused': [_label('porn')],
          },
          byEventId: {
            'evt-1': [_label('violence')],
          },
          byPubkey: {
            'pk-1': [_label('hate')],
          },
        );
        expect(
          resolveEffectiveContentLabels(video, moderationLabelService: service),
          equals(['violence', 'hate']),
        );
      });

      test('skips the hash lookup when sha256 is empty', () {
        final video = _video(id: 'evt-2', sha256: '');
        final service = _FakeModerationLabelService(
          byHash: {
            '': [_label('porn')],
          },
        );
        expect(
          resolveEffectiveContentLabels(video, moderationLabelService: service),
          isEmpty,
        );
      });

      test('normalizes service label values', () {
        final video = _video(id: 'evt-3');
        final service = _FakeModerationLabelService(
          byEventId: {
            'evt-3': [_label('NSFW')],
          },
        );
        expect(
          resolveEffectiveContentLabels(video, moderationLabelService: service),
          equals(['nudity']),
        );
      });

      test('preserves unknown service label values', () {
        final video = _video(id: 'evt-4');
        final service = _FakeModerationLabelService(
          byEventId: {
            'evt-4': [_label('Experimental')],
          },
        );
        expect(
          resolveEffectiveContentLabels(video, moderationLabelService: service),
          equals(['experimental']),
        );
      });

      test('de-duplicates a service label against a self-label', () {
        final video = _video(
          pubkey: 'pk-dup',
          contentWarningLabels: ['nudity'],
        );
        final service = _FakeModerationLabelService(
          byPubkey: {
            'pk-dup': [_label('nudity')],
          },
        );
        expect(
          resolveEffectiveContentLabels(video, moderationLabelService: service),
          equals(['nudity']),
        );
      });

      test('merges all sources in priority order without duplicates', () {
        final video = _video(
          id: 'evt-merge',
          pubkey: 'pk-merge',
          sha256: 'hash-merge',
          vineId: 'vine-merge',
          contentWarningLabels: ['nudity'],
          hashtags: ['nsfw'], // also resolves to nudity -> deduped
        );
        final service = _FakeModerationLabelService(
          byAddressableId: {
            video.addressableId!: [_label('sexual')],
          },
          byEventId: {
            'evt-merge': [_label('violence')],
          },
          byHash: {
            'hash-merge': [_label('porn')],
          },
          byPubkey: {
            'pk-merge': [_label('hate')],
          },
        );
        expect(
          resolveEffectiveContentLabels(video, moderationLabelService: service),
          equals(['nudity', 'sexual', 'violence', 'porn', 'hate']),
        );
      });
    });
  });

  group('resolveEffectiveContentFilterDecision', () {
    late ContentFilterService contentFilterService;
    late AgeVerificationService ageVerification;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      ageVerification = AgeVerificationService(
        hasProtectedMinorClearance: () => true,
        preferences: preferences,
        currentPubkeyHex: () => syntheticTestPubkey,
      );
      await ageVerification.initialize();
      contentFilterService = ContentFilterService(
        ageVerificationService: ageVerification,
      );
      await contentFilterService.initialize();
    });

    EffectiveContentFilterDecision decide({
      List<String> creator = const [],
      List<String> trusted = const [],
      List<String> moderation = const [],
    }) => resolveEffectiveContentFilterDecision(
      sources: (creator: creator, trusted: trusted),
      moderationLabels: moderation,
      contentFilterService: contentFilterService,
      isOwner: false,
    );

    test('treats a video whose only warning Divine has no label for as '
        'nudity', () {
      expect(
        decide(creator: ['flashing images']).preference,
        equals(ContentFilterPreference.hide),
      );
    });

    test('warns as nudity for an adult who warns on nudity', () async {
      await ageVerification.setAdultContentVerified(true);
      await contentFilterService.setPreference(
        ContentLabel.nudity,
        ContentFilterPreference.warn,
      );

      final decision = decide(creator: ['flashing images']);

      expect(decision.preference, equals(ContentFilterPreference.warn));
      expect(decision.warnLabels, equals(['nudity']));
    });

    test('lets a label it knows decide beside one it does not', () {
      final decision = decide(creator: ['flashing images', 'flashing-lights']);

      expect(decision.preference, equals(ContentFilterPreference.warn));
      expect(decision.warnLabels, equals(['flashing-lights']));
    });

    test("treats a trusted labeler's unknown-only label as nudity", () {
      expect(
        decide(trusted: ['some-new-label']).preference,
        equals(ContentFilterPreference.hide),
      );
    });

    group("a trusted labeler's label for an adult who shows nudity", () {
      setUp(() async {
        await ageVerification.setAdultContentVerified(true);
        await contentFilterService.setPreference(
          ContentLabel.nudity,
          ContentFilterPreference.show,
        );
      });

      EffectiveContentFilterDecision decideLabeled(String value) {
        final sources = resolveEffectiveContentLabelSources(
          _video(sha256: 'hash'),
          moderationLabelService: _FakeModerationLabelService(
            byHash: {
              'hash': [_label(value)],
            },
          ),
        );
        return decide(creator: sources.creator, trusted: sources.trusted);
      }

      test('weapons counts as violence, which is always hidden', () {
        final decision = decideLabeled('weapons');

        expect(decision.hiddenLabels, equals({ContentLabel.violence}));
        expect(
          decision.hideReason,
          equals(ContentFilterHideReason.alwaysFiltered),
        );
      });

      test('medical counts as Sensitive Content, which warns', () {
        final decision = decideLabeled('medical');

        expect(decision.preference, equals(ContentFilterPreference.warn));
        expect(decision.warnLabels, equals([ContentLabel.other.value]));
      });
    });

    test('treats a reason-less creator warning as Sensitive Content, not '
        'nudity', () {
      final decision = decide(creator: ['content-warning']);

      expect(decision.preference, equals(ContentFilterPreference.warn));
      expect(decision.warnLabels, equals(['content-warning']));
    });

    test('ignores an unknown server moderation label', () {
      expect(
        decide(moderation: ['some-new-label']).preference,
        equals(ContentFilterPreference.show),
      );
    });
  });

  group('content filter hide reason', () {
    Future<ContentFilterService> filtersFor({
      bool protectedMinor = false,
      bool verifiedAdult = false,
    }) async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final age = AgeVerificationService(
        hasProtectedMinorClearance: () => true,
        preferences: preferences,
        currentPubkeyHex: () => syntheticTestPubkey,
        isProtectedMinor: () => protectedMinor,
      );
      await age.initialize();
      if (verifiedAdult) await age.setAdultContentVerified(true);
      final filters = ContentFilterService(ageVerificationService: age);
      addTearDown(filters.dispose);
      await filters.initialize();
      return filters;
    }

    ContentFilterHideReason reasonFor(
      ContentFilterService filters, {
      List<String> creator = const [],
      List<String> trusted = const [],
      List<String> moderation = const [],
      bool isOwner = false,
    }) => resolveEffectiveContentFilterDecision(
      sources: (creator: creator, trusted: trusted),
      moderationLabels: moderation,
      contentFilterService: filters,
      isOwner: isOwner,
    ).hideReason;

    test('is none when the labels do not hide the video', () async {
      final filters = await filtersFor();

      expect(reasonFor(filters), ContentFilterHideReason.none);
      expect(
        reasonFor(filters, creator: ['flashing-lights']),
        ContentFilterHideReason.none,
      );
    });

    test('asks an unverified viewer to verify their age for an adult '
        'label', () async {
      final filters = await filtersFor();

      expect(
        reasonFor(filters, creator: ['nudity']),
        ContentFilterHideReason.ageVerificationRequired,
      );
      expect(
        reasonFor(filters, trusted: ['sexual']),
        ContentFilterHideReason.ageVerificationRequired,
      );
      expect(
        reasonFor(filters, creator: ['flashing images']),
        ContentFilterHideReason.ageVerificationRequired,
      );
    });

    test('locks an adult label for a protected minor', () async {
      final filters = await filtersFor(protectedMinor: true);

      expect(
        reasonFor(filters, creator: ['nudity']),
        ContentFilterHideReason.protectedMinor,
      );
      expect(
        reasonFor(filters, creator: ['nudity'], isOwner: true),
        ContentFilterHideReason.protectedMinor,
      );
    });

    test("is the viewer's own choice for a verified adult who hides a "
        'label', () async {
      final filters = await filtersFor(verifiedAdult: true);
      await filters.setPreference(
        ContentLabel.flashingLights,
        ContentFilterPreference.hide,
      );

      // Nudity stays at its default hide until the adult opts in.
      expect(
        reasonFor(filters, creator: ['nudity']),
        ContentFilterHideReason.viewerPreference,
      );
      expect(
        reasonFor(filters, trusted: ['flashing-lights']),
        ContentFilterHideReason.viewerPreference,
      );
    });

    test(
      'is always filtered for every viewer, whatever else applies',
      () async {
        for (final filters in [
          await filtersFor(),
          await filtersFor(protectedMinor: true),
          await filtersFor(verifiedAdult: true),
        ]) {
          expect(
            reasonFor(filters, moderation: ['porn']),
            ContentFilterHideReason.alwaysFiltered,
          );
          expect(
            reasonFor(filters, creator: ['nudity'], trusted: ['violence']),
            ContentFilterHideReason.alwaysFiltered,
          );
          expect(
            reasonFor(filters, creator: ['violence'], trusted: ['nudity']),
            ContentFilterHideReason.alwaysFiltered,
          );
        }
      },
    );

    test('lets the age gate outrank a choice the viewer made', () async {
      final filters = await filtersFor();
      await filters.setPreference(
        ContentLabel.flashingLights,
        ContentFilterPreference.hide,
      );

      for (final creator in [
        ['flashing-lights', 'nudity'],
        ['nudity', 'flashing-lights'],
      ]) {
        expect(
          reasonFor(filters, creator: creator),
          ContentFilterHideReason.ageVerificationRequired,
        );
      }
    });

    group('where the website manages adult content settings', () {
      setUp(() {
        debugUsesWebOnlyNsfwControlsOverride = true;
        addTearDown(() => debugUsesWebOnlyNsfwControlsOverride = null);
      });

      Future<ContentFilterService> syncedFilters({
        bool verified = true,
        bool protectedMinor = false,
        Map<String, String> choices = const {},
      }) async {
        final viewer = await createSyncedViewer(
          pubkey: syntheticTestPubkey,
          protectedMinor: protectedMinor,
        );
        await viewer.receive({
          'adult_content_verified': verified,
          for (final MapEntry(:key, :value) in choices.entries)
            'content_filter/$key': value,
        });
        return viewer.filters;
      }

      for (final (name, creator, trusted, moderation) in const [
        ('a creator', ['nudity'], <String>[], <String>[]),
        ('a trusted', <String>[], ['sexual'], <String>[]),
        ('a server', <String>[], <String>[], ['nudity']),
        ('an unrecognized', ['flashing images'], <String>[], <String>[]),
      ]) {
        test('names the website for $name label in an adult category the '
            'viewer hides', () async {
          final filters = await syncedFilters();

          expect(
            reasonFor(
              filters,
              creator: creator,
              trusted: trusted,
              moderation: moderation,
            ),
            ContentFilterHideReason.adultPreferenceOnWebsite,
          );
        });
      }

      test('lets an adult category outrank another choice', () async {
        final filters = await syncedFilters(
          choices: {'flashing-lights': 'hide'},
        );

        for (final creator in [
          ['flashing-lights', 'nudity'],
          ['nudity', 'flashing-lights'],
        ]) {
          expect(
            reasonFor(filters, creator: creator),
            ContentFilterHideReason.adultPreferenceOnWebsite,
          );
        }
      });

      test("keeps a category outside adult content the viewer's own "
          'choice', () async {
        final filters = await syncedFilters(
          choices: {
            'flashing-lights': 'hide',
            'alcohol': 'hide',
            'nudity': 'show',
          },
        );

        for (final creator in [
          ['flashing-lights'],
          ['alcohol'],
          ['drugs'],
          // Shown, so it is not what hides the video.
          ['nudity', 'alcohol'],
        ]) {
          expect(
            reasonFor(filters, creator: creator),
            ContentFilterHideReason.viewerPreference,
          );
        }
      });

      test('does not outrank the age gate or an always-filtered '
          'label', () async {
        final unverified = await syncedFilters(verified: false);
        expect(
          reasonFor(unverified, creator: ['nudity']),
          ContentFilterHideReason.ageVerificationRequired,
        );
        final minor = await syncedFilters(protectedMinor: true);
        expect(
          reasonFor(minor, creator: ['nudity']),
          ContentFilterHideReason.protectedMinor,
        );
        final adult = await syncedFilters();
        expect(
          reasonFor(adult, creator: ['nudity'], trusted: ['violence']),
          ContentFilterHideReason.alwaysFiltered,
        );
        expect(
          reasonFor(adult, moderation: ['porn']),
          ContentFilterHideReason.alwaysFiltered,
        );
      });
    });

    test('names every category that hides the video', () async {
      final filters = await filtersFor(verifiedAdult: true);

      expect(
        resolveEffectiveContentFilterDecision(
          // Alcohol only warns a verified adult.
          sources: (creator: ['nudity', 'alcohol'], trusted: ['sexual']),
          moderationLabels: ['porn', 'nudity'],
          contentFilterService: filters,
          isOwner: false,
        ).hiddenLabels,
        {ContentLabel.nudity, ContentLabel.sexual, ContentLabel.porn},
      );
    });
  });
}
