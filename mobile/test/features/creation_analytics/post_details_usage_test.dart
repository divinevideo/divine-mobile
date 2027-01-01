// ABOUTME: Tests which post details count as the creator's own choice, and
// ABOUTME: which fields are left out because the screen did not offer them.

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/features/creation_analytics/post_details_usage.dart';
import 'package:openvine/models/caption_mention.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/video_editor/video_editor_provider_state.dart';
import 'package:openvine/models/video_series_selection.dart';

import '../../helpers/test_pubkeys.dart';

void main() {
  group('postDetailsUsage', () {
    Map<String, Object> usageOf(
      VideoEditorProviderState state, {
      bool isReply = false,
      bool isCollabRoomPost = false,
      bool postsAsSeries = false,
      bool canPostIntoSeries = true,
      bool audioReuseByDefault = false,
      Set<ContentLabel> accountContentWarnings = const {},
    }) => postDetailsUsage(
      state,
      isReply: isReply,
      isCollabRoomPost: isCollabRoomPost,
      postsAsSeries: postsAsSeries,
      canPostIntoSeries: canPostIntoSeries,
      audioReuseByDefault: audioReuseByDefault,
      accountContentWarnings: accountContentWarnings,
    );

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
          type: 'cc',
          name: 'CC',
          url: 'https://creativecommons.org/licenses/',
          allowsCommercialUse: true,
          allowsDerivatives: allowsDerivatives,
          requiresAttribution: true,
        ),
      ),
    );

    group('counting', () {
      test('reports every offered field of an untouched post as 0', () {
        expect(usageOf(VideoEditorProviderState()), {
          'has_only_me': 0,
          'has_cover': 0,
          'has_title': 0,
          'has_description': 0,
          'has_mentions': 0,
          'has_text_hashtags': 0,
          'has_tags': 0,
          'has_series': 0,
          'has_expiration': 0,
          'has_post_time': 0,
          'has_collaborators': 0,
          'has_inspired_by': 0,
          'has_content_warning': 0,
          'changed_audio_reuse': 0,
          'changed_video_reuse': 0,
        });
      });

      test('reports everything the creator set as 1', () {
        final usage = usageOf(
          VideoEditorProviderState(
            thumbnailTimestamp: const Duration(seconds: 2),
            title: 'First ascent',
            description: 'With @alice #climbing',
            captionMentions: [
              CaptionMention(
                display: '@alice',
                pubkey: testPubkeyFromSeed(1),
              ),
            ],
            tags: const {'climbing', 'alps'},
            captionTags: const {'climbing'},
            seriesSelection: const NewVideoSeries(name: 'Peaks'),
            expiration: .oneWeek,
            scheduledAt: DateTime.utc(2030),
            collaboratorPubkeys: {testPubkeyFromSeed(2)},
            inspiredByNpubs: const ['npub'],
            contentWarnings: const {ContentLabel.violence},
            allowAudioReuse: true,
            allowVideoReuse: false,
          ),
        );

        expect(usage.remove('has_only_me'), 0);
        expect(usage, hasLength(14));
        expect(usage.values, everyElement(1));
      });

      test('fits the 25 parameters Firebase takes per event', () {
        // `mode` and `action` are sent along.
        final usage = usageOf(VideoEditorProviderState(), isReply: true);
        expect(
          {...usage, ...usageOf(VideoEditorProviderState())}.length + 2,
          lessThanOrEqualTo(25),
        );
      });
    });

    group('what the app fills in', () {
      test('tags from the text or the series are not Tags field use', () {
        final usage = usageOf(
          VideoEditorProviderState(
            description: '#climbing',
            tags: const {'climbing', 'peaks'},
            captionTags: const {'climbing'},
            seriesTags: const {'peaks'},
          ),
        );

        expect(usage, containsPair('has_tags', 0));
        expect(usage, containsPair('has_text_hashtags', 1));
      });

      test('the default cover of a restored draft is not a picked one', () {
        final usage = usageOf(
          VideoEditorProviderState(
            thumbnailTimestamp:
                VideoEditorConstants.defaultThumbnailExtractTime,
            customThumbnailPath: '/docs/cover.jpg',
          ),
        );

        expect(usage, containsPair('has_cover', 0));
      });

      test('an inspiration credited from a sound or clip does not count', () {
        final usage = usageOf(
          VideoEditorProviderState(
            inspiredByVideo: InspiredByInfo(
              addressableId: '34236:${testPubkeyFromSeed(1)}:video',
            ),
          ),
        );

        expect(usage, containsPair('has_inspired_by', 0));
      });

      test("only warnings beyond the account's own count", () {
        const account = {ContentLabel.nudity};

        expect(
          usageOf(
            VideoEditorProviderState(contentWarnings: account),
            accountContentWarnings: account,
          ),
          containsPair('has_content_warning', 0),
        );
        expect(
          usageOf(
            VideoEditorProviderState(
              contentWarnings: const {...account, ContentLabel.violence},
            ),
            accountContentWarnings: account,
          ),
          containsPair('has_content_warning', 1),
        );
      });

      test('audio reuse counts only when it differs from the setting', () {
        final state = VideoEditorProviderState(allowAudioReuse: true);

        expect(
          usageOf(state, audioReuseByDefault: true),
          containsPair('changed_audio_reuse', 0),
        );
        expect(usageOf(state), containsPair('changed_audio_reuse', 1));
      });
    });

    group('fields the screen does not offer', () {
      Set<String> missing(Map<String, Object> usage) =>
          usageOf(VideoEditorProviderState()).keys.toSet().difference(
            usage.keys.toSet(),
          );

      test('"Only me" leaves out what needs an audience', () {
        final usage = usageOf(VideoEditorProviderState(localOnly: true));

        expect(usage, containsPair('has_only_me', 1));
        expect(missing(usage), {
          'has_series',
          'has_expiration',
          'has_post_time',
          'has_collaborators',
          'changed_audio_reuse',
          'changed_video_reuse',
        });
      });

      test('a reply offers its feed switch instead of the post fields', () {
        final usage = usageOf(
          VideoEditorProviderState(shareReplyToFeed: true),
          isReply: true,
        );

        expect(usage, containsPair('has_reply_in_feed', 1));
        expect(missing(usage), {'has_only_me', 'has_series', 'has_post_time'});
      });

      test('a Together post leaves out the collaborators it starts with', () {
        final usage = usageOf(
          VideoEditorProviderState(
            collaboratorPubkeys: {testPubkeyFromSeed(1)},
          ),
          isCollabRoomPost: true,
        );

        expect(missing(usage), {
          'has_only_me',
          'has_series',
          'has_post_time',
          'has_collaborators',
        });
      });

      test('a 60s recording leaves out the series it always gets', () {
        expect(
          missing(usageOf(VideoEditorProviderState(), postsAsSeries: true)),
          {'has_series', 'has_post_time'},
        );
      });

      test('no series field while series are off', () {
        expect(
          missing(
            usageOf(VideoEditorProviderState(), canPostIntoSeries: false),
          ),
          {'has_series'},
        );
      });

      test('a sound without derivatives leaves out both reuse switches', () {
        expect(
          missing(
            usageOf(
              VideoEditorProviderState(
                selectedSound: providerSound(allowsDerivatives: false),
              ),
            ),
          ),
          {'changed_audio_reuse', 'changed_video_reuse'},
        );
        expect(
          missing(
            usageOf(
              VideoEditorProviderState(
                selectedSound: providerSound(allowsDerivatives: true),
              ),
            ),
          ),
          isEmpty,
        );
      });
    });
  });
}
