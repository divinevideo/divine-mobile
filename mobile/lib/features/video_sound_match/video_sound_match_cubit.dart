// ABOUTME: Cubit for the sounds that fit the video being edited: looks at a
// ABOUTME: few of its frames on the device and finds sounds to match.

import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart' show AudioEvent;
import 'package:openvine/blocs/close_guard.dart';
import 'package:publishing_suggestions/publishing_suggestions.dart';
import 'package:sounds_repository/sounds_repository.dart';

enum VideoSoundMatchStatus {
  /// Nothing asked yet.
  initial,

  /// Looking at the frames or searching for sounds.
  loading,

  /// Found [VideoSoundMatchState.sounds].
  success,

  /// Nothing to suggest: the device could not label the frames, nothing it
  /// saw says what the video should sound like, or no sound matched.
  none,

  /// Loading the frames or searching failed.
  failure,
}

class VideoSoundMatchState extends Equatable {
  const VideoSoundMatchState({
    this.status = VideoSoundMatchStatus.initial,
    this.query,
    this.sounds = const [],
    this.usageCounts = const {},
  });

  final VideoSoundMatchStatus status;

  /// What the frames suggested, once they were looked at.
  final VideoSoundQuery? query;

  /// The sounds that fit the video, best first.
  final List<AudioEvent> sounds;

  /// Funnelcake's count of the videos using each of [sounds], by event id.
  final Map<String, int> usageCounts;

  @override
  List<Object?> get props => [status, query, sounds, usageCounts];
}

class VideoSoundMatchCubit extends Cubit<VideoSoundMatchState>
    with CloseGuardedEmit<VideoSoundMatchState> {
  VideoSoundMatchCubit({
    required FrameLabeler labeler,
    required SoundsRepository soundsRepository,
    required Future<VideoLook> Function(List<Uint8List> frames) readLook,
  }) : _labeler = labeler,
       _soundsRepository = soundsRepository,
       _readLook = readLook,
       super(const VideoSoundMatchState());

  final FrameLabeler _labeler;
  final SoundsRepository _soundsRepository;

  /// How the frames look, dark, plain or vivid.
  final Future<VideoLook> Function(List<Uint8List> frames) _readLook;

  /// Labels the frames [loadFrames] reads from the video on the device and
  /// lists sounds whose mood fits what it saw and how the frames look. Runs
  /// once; asking again does nothing.
  Future<void> suggest(Future<List<Uint8List>> Function() loadFrames) async {
    if (state.status != VideoSoundMatchStatus.initial) return;
    emit(const VideoSoundMatchState(status: VideoSoundMatchStatus.loading));
    try {
      final frames = await loadFrames();
      final labels = await _labeler.label(frames);
      final look = await _readLook(frames);
      final query = videoSoundQueryFor([
        for (final seen in labels)
          (label: seen.label, confidence: seen.confidence),
      ], look: look);
      if (query == null) {
        emitIfOpen(const VideoSoundMatchState(status: .none));
        return;
      }
      final matches = await _soundsRepository.fetchSoundsForVideo(query);
      emitIfOpen(
        VideoSoundMatchState(
          status: matches.sounds.isEmpty ? .none : .success,
          query: query,
          sounds: matches.sounds,
          usageCounts: matches.usageCounts,
        ),
      );
    } on Exception catch (e, stackTrace) {
      // Expected on a device that cannot read the clip or reach the search;
      // the picker just shows no matches, so this is not reportable.
      addError(e, stackTrace);
      emitIfOpen(const VideoSoundMatchState(status: .failure));
    }
  }
}
