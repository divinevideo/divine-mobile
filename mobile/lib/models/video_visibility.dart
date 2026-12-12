// ABOUTME: Whether the viewer's settings hide one video, and what explains it.
// ABOUTME: Lets a screen and its cubit agree on when an override applies.

import 'package:equatable/equatable.dart';
import 'package:openvine/models/content_label.dart';

/// Which preference or rule hides a video.
enum HiddenVideoReason {
  divineHostedOnly,
  verifiedOnly,
  otherContentFilter,

  /// The viewer's own choice about adult content, where the storefront keeps
  /// that setting on the website.
  adultPreferenceOnWebsite,

  /// The age gate, for a viewer who has not confirmed they are an adult.
  ageVerificationRequired,

  /// The age gate, for a protected minor.
  protectedMinor,

  /// A category Divine always filters.
  alwaysFiltered;

  /// Whether the viewer chose the filter and may override it for one video.
  bool get allowsOverride => switch (this) {
    divineHostedOnly || verifiedOnly || otherContentFilter => true,
    adultPreferenceOnWebsite ||
    ageVerificationRequired ||
    protectedMinor ||
    alwaysFiltered => false,
  };
}

/// What the viewer's current settings say about one video.
class VideoVisibility extends Equatable {
  const VideoVisibility({
    this.hiddenReason,
    this.hiddenLabels = const {},
    this.hiddenSources = const {},
    this.warnLabels = const [],
  });

  /// Why the settings hide the video, or null when none of them does.
  final HiddenVideoReason? hiddenReason;

  /// The content categories that hide it. Empty when only the hosting or
  /// camera-verified choice does.
  final Set<ContentLabel> hiddenLabels;

  /// Which of the hosting and camera-verified choices hide it, also when
  /// [hiddenReason] names something else.
  final Set<HiddenVideoReason> hiddenSources;

  /// The labels its content warning names when it plays.
  final List<String> warnLabels;

  /// Whether the viewer may see the video past what hides it.
  bool get allowsOverride => hiddenReason?.allowsOverride ?? false;

  @override
  List<Object?> get props => [
    hiddenReason,
    hiddenLabels,
    hiddenSources,
    warnLabels,
  ];
}
