// ABOUTME: Tests which sounds an edit left on the timeline, and whether the
// ABOUTME: song picked in the camera is still one of them.

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' show AudioEvent;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/edited_audio_tracks.dart';
import 'package:openvine/models/divine_video_draft.dart';

const String _audioKey = VideoEditorConstants.audioStateHistoryKey;

/// A song without an event of its own, so only its address tells it apart.
final AudioEvent _song = AudioEvent(
  id: 'bundled_song',
  pubkey: AudioEvent.bundledMarker,
  createdAt: 0,
  url: 'asset://assets/sounds/song.mp3',
  duration: 6,
);
final AudioEvent _otherSong = _song.copyWith(
  id: 'bundled_other-1700000000000',
  url: 'asset://assets/sounds/other.mp3',
);

/// The track the editor makes of [_song] when it opens.
final AudioEvent _track = _song.copyWith(id: 'bundled_song-1700000000000');

Map<String, dynamic> _meta(List<AudioEvent> tracks) => {
  _audioKey: [for (final track in tracks) track.toJson()],
};

DivineVideoDraft _draft({
  Map<String, dynamic>? activeMeta,
  Map<String, dynamic>? editorStateHistory,
  Map<String, dynamic>? parametersMeta,
}) => DivineVideoDraft.create(
  clips: const [],
  title: '',
  description: '',
  hashtags: const {},
  selectedApproach: 'video',
  selectedSound: _song,
  editorStateHistory:
      editorStateHistory ??
      (activeMeta == null
          ? null
          : {
              'position': 0,
              'history': [
                {'meta': activeMeta},
              ],
            }),
  editorEditingParameters: parametersMeta == null
      ? null
      : {'meta': parametersMeta},
);

void main() {
  group('storedAudioTracks', () {
    test('tells deleted sounds from none ever stored', () {
      expect(storedAudioTracks(const {}), isNull);
      expect(storedAudioTracks(const {_audioKey: <Object>[]}), isEmpty);
      expect(storedAudioTracks(_meta([_track]))!.single.id, _track.id);
    });

    test('reads a broken list as none stored', () {
      expect(storedAudioTracks(const {_audioKey: 'not-a-list'}), isNull);
      expect(
        storedAudioTracks(const {
          _audioKey: ['not-a-map'],
        }),
        isNull,
      );
    });
  });

  group('DraftEditedAudioTracks', () {
    group('playedSelectedSound', () {
      test('is the camera song of a draft never opened in the editor', () {
        expect(_draft().playedSelectedSound, _song);
      });

      test('is the camera song of an edit that stores no sounds', () {
        // Restored before its first edit, the song never got a track.
        final draft = _draft(
          activeMeta: const {VideoEditorConstants.clipsStateHistoryKey: []},
        );

        expect(draft.playedSelectedSound, _song);
      });

      test('is the camera song while its track is on the timeline', () {
        final draft = _draft(activeMeta: _meta([_otherSong, _track]));

        expect(draft.playedSelectedSound, _song);
      });

      test('is the camera song when a voice effect plays a new file', () {
        final draft = _draft(
          activeMeta: _meta([
            _track.copyWith(
              id: '${_track.id}_fx1',
              url: '/docs/processed.wav',
              originalUrl: _song.url,
            ),
          ]),
        );

        expect(draft.playedSelectedSound, _song);
      });

      test('is nothing once the song is deleted', () {
        expect(_draft(activeMeta: _meta([])).playedSelectedSound, isNull);
      });

      test('is nothing once another song took its place', () {
        expect(
          _draft(activeMeta: _meta([_otherSong])).playedSelectedSound,
          isNull,
        );
      });

      test('is the camera song again once every edit is undone', () {
        // Undone after a Next, whose edit had the song deleted.
        final draft = _draft(
          editorStateHistory: const {'position': -1},
          parametersMeta: _meta([]),
        );

        expect(draft.playedSelectedSound, _song);
      });

      test('is the camera song again once a swap after Next is undone', () {
        // Undone after a Next, whose edit replaced the song with another.
        final draft = _draft(
          editorStateHistory: const {'position': -1},
          parametersMeta: _meta([_otherSong]),
        );

        expect(draft.timelineAudioTracks, isNull);
        expect(draft.playedSelectedSound, _song);
      });
    });
  });
}
