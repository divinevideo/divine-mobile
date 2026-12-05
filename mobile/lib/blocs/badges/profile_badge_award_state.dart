part of 'profile_badge_award_cubit.dart';

/// Loading status of the viewer's badge list.
enum ProfileBadgeAwardStatus {
  /// Nothing has been requested yet.
  initial,

  /// The badge list is loading.
  loading,

  /// The badge list loaded.
  loaded,

  /// The badge list could not be loaded.
  failure,
}

/// Status of the most recent award.
enum ProfileBadgeAwardActionStatus {
  /// No award has been started.
  idle,

  /// An award is publishing.
  awarding,

  /// The last award was published.
  completed,

  /// The last award could not be published.
  failure,
}

/// State for the [ProfileBadgeAwardCubit].
class ProfileBadgeAwardState extends Equatable {
  /// Creates the state.
  const ProfileBadgeAwardState({
    this.status = ProfileBadgeAwardStatus.initial,
    this.actionStatus = ProfileBadgeAwardActionStatus.idle,
    this.badges = const [],
    this.awardedCoordinates = const {},
    this.actionCoordinate,
  });

  /// Loading status of [badges].
  final ProfileBadgeAwardStatus status;

  /// Status of the most recent award.
  final ProfileBadgeAwardActionStatus actionStatus;

  /// Badges the viewer created, newest first.
  final List<CreatedBadgeViewData> badges;

  /// Coordinates of the badges the recipient already holds from the viewer,
  /// including the ones awarded on this screen.
  final Set<String> awardedCoordinates;

  /// Coordinate of the badge the most recent award targets.
  final String? actionCoordinate;

  /// Whether an award is publishing.
  bool get isAwarding => actionStatus == ProfileBadgeAwardActionStatus.awarding;

  /// Returns a copy with the given fields replaced.
  ProfileBadgeAwardState copyWith({
    ProfileBadgeAwardStatus? status,
    ProfileBadgeAwardActionStatus? actionStatus,
    List<CreatedBadgeViewData>? badges,
    Set<String>? awardedCoordinates,
    String? actionCoordinate,
  }) {
    return ProfileBadgeAwardState(
      status: status ?? this.status,
      actionStatus: actionStatus ?? this.actionStatus,
      badges: badges ?? this.badges,
      awardedCoordinates: awardedCoordinates ?? this.awardedCoordinates,
      actionCoordinate: actionCoordinate ?? this.actionCoordinate,
    );
  }

  @override
  List<Object?> get props => [
    status,
    actionStatus,
    badges,
    awardedCoordinates,
    actionCoordinate,
  ];
}
