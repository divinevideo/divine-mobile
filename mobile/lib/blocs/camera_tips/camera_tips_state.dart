// ABOUTME: State for CameraTipsCubit managing contextual 6-second How-To
// ABOUTME: tutorials and inline preview selection.

part of 'camera_tips_cubit.dart';

/// Lifecycle status for loading `@howtodivine` tutorials.
enum CameraTipsStatus { initial, loading, loaded, failure }

/// State for the contextual camera/editor 6-second tips sheet.
class CameraTipsState extends Equatable {
  const CameraTipsState({
    required this.tipsContext,
    this.status = CameraTipsStatus.initial,
    this.recommended = const [],
    this.more = const [],
    this.selectedVideo,
    this.isMuted = false,
  });

  /// Active camera mode or editor sub-tool used for ranking and quick tips.
  final CameraTipsContext tipsContext;

  /// Loading status for the live tutorial list.
  final CameraTipsStatus status;

  /// Tutorials whose tags directly match [tipsContext].
  final List<VideoEvent> recommended;

  /// Additional `@howtodivine` tutorials beyond [recommended].
  final List<VideoEvent> more;

  /// The tutorial currently open in the inline preview player, if any.
  final VideoEvent? selectedVideo;

  /// Whether inline preview playback is muted.
  final bool isMuted;

  /// All loaded tutorials in ranked display order.
  List<VideoEvent> get allVideos => [...recommended, ...more];

  /// Whether tutorials should be shown in two distinct sections ("For this
  /// tool" and "More 6-second tips").
  bool get hasSplitSections => recommended.isNotEmpty && more.isNotEmpty;

  CameraTipsState copyWith({
    CameraTipsContext? tipsContext,
    CameraTipsStatus? status,
    List<VideoEvent>? recommended,
    List<VideoEvent>? more,
    VideoEvent? selectedVideo,
    bool clearSelectedVideo = false,
    bool? isMuted,
  }) {
    return CameraTipsState(
      tipsContext: tipsContext ?? this.tipsContext,
      status: status ?? this.status,
      recommended: recommended ?? this.recommended,
      more: more ?? this.more,
      selectedVideo: clearSelectedVideo
          ? null
          : (selectedVideo ?? this.selectedVideo),
      isMuted: isMuted ?? this.isMuted,
    );
  }

  @override
  List<Object?> get props => [
    tipsContext,
    status,
    recommended,
    more,
    selectedVideo,
    isMuted,
  ];
}
