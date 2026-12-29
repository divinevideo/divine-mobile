// ABOUTME: Tests when "Only me" uploads a recording instead of keeping a draft.
// ABOUTME: Anything that would show it to others first must stay a draft.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/challenge_recording_context.dart';
import 'package:openvine/models/clip_manager_state.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/models/video_editor/video_editor_provider_state.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/only_me_uploads_provider.dart';
import 'package:openvine/providers/private_videos_providers.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/repositories/private_videos_repository.dart';
import 'package:poll_repository/poll_repository.dart' show Poll;
import 'package:rsvp_repository/rsvp_repository.dart' show CalendarEvent;

class _MockRepository extends Mock implements PrivateVideosRepository {}

class _MockChallenge extends Mock implements ChallengeRecordingContext {}

class _Editor extends VideoEditorNotifier {
  _Editor(this._state, this.challengeContext);

  final VideoEditorProviderState _state;

  @override
  final ChallengeRecordingContext? challengeContext;

  @override
  VideoEditorProviderState build() => _state;
}

class _Clips extends ClipManagerNotifier {
  _Clips(this._state);

  final ClipManagerState _state;

  @override
  ClipManagerState build() => _state;
}

class _WithStickers extends VideoEditorProviderState {
  _WithStickers(this._credits);

  final SocialStickerCredits _credits;

  @override
  SocialStickerCredits get stickerCredits => _credits;
}

void main() {
  group('onlyMeUploadsProvider', () {
    bool uploads({
      bool isAvailable = true,
      Duration length = VideoEditorConstants.maxDuration,
      SocialStickerCredits credits = const SocialStickerCredits(),
      ChallengeRecordingContext? challenge,
    }) {
      final container = ProviderContainer(
        overrides: [
          privateVideosRepositoryProvider.overrideWithValue(
            isAvailable ? _MockRepository() : null,
          ),
          clipManagerProvider.overrideWith(
            () => _Clips(ClipManagerState(maxOutputDuration: length)),
          ),
          videoEditorProvider.overrideWith(
            () => _Editor(_WithStickers(credits), challenge),
          ),
        ],
      );
      addTearDown(container.dispose);
      return container.read(onlyMeUploadsProvider);
    }

    test('needs private videos and a single post', () {
      expect(uploads(), isTrue);
      expect(uploads(isAvailable: false), isFalse);
      expect(
        uploads(
          length: VideoEditorConstants.maxDuration + const Duration(seconds: 1),
        ),
        isFalse,
      );
    });

    test('is off for a challenge entry, which is made for others', () {
      expect(uploads(challenge: _MockChallenge()), isFalse);
    });

    test('is off for stickers that are posted on their own', () {
      expect(
        uploads(credits: const SocialStickerCredits(hashtags: {'rain'})),
        isTrue,
      );
      expect(
        uploads(
          credits: const SocialStickerCredits(
            poll: Poll(question: 'Sun?', options: []),
          ),
        ),
        isFalse,
      );
      expect(
        uploads(
          credits: SocialStickerCredits(
            calendarEvent: CalendarEvent(
              id: 'picnic',
              title: 'Picnic',
              start: DateTime.utc(2027),
            ),
          ),
        ),
        isFalse,
      );
    });
  });
}
