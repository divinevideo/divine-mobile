// ABOUTME: Puts the real visibility checks behind a mocked VideosRepository.
// ABOUTME: A test passes only the settings and deletions it is about.

import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:videos_repository/videos_repository.dart';

class _UnusedNostrClient extends Fake implements NostrClient {}

class _AnyVideo extends Fake implements VideoEvent {}

/// Has the mocked [repository] judge videos as the real one does.
///
/// Without a [visibilityPolicy] the viewer hides nothing, and only the rules
/// that follow no setting apply, such as expiry.
void stubVideoVisibility(
  VideosRepository repository, {
  VideoVisibilityPolicy visibilityPolicy = const VideoVisibilityPolicy(),
  DeletedVideoFilter? deletedFilter,
}) {
  registerFallbackValue(_AnyVideo());
  final judge = VideosRepository(
    nostrClient: _UnusedNostrClient(),
    visibilityPolicy: visibilityPolicy,
    deletedFilter: deletedFilter,
  );
  when(
    () => repository.applyContentPreferences(
      any(),
      includeReplacementWarnings: any(named: 'includeReplacementWarnings'),
      includeFeedShape: any(named: 'includeFeedShape'),
      includeReplyOnly: any(named: 'includeReplyOnly'),
      includeUnavailable: any(named: 'includeUnavailable'),
      onHidden: any(named: 'onHidden'),
    ),
  ).thenAnswer(
    (call) => judge.applyContentPreferences(
      call.positionalArguments.single as List<VideoEvent>,
      includeReplacementWarnings:
          call.namedArguments[#includeReplacementWarnings] as bool,
      includeFeedShape: call.namedArguments[#includeFeedShape] as bool,
      includeReplyOnly: call.namedArguments[#includeReplyOnly] as bool,
      includeUnavailable: call.namedArguments[#includeUnavailable] as bool,
      onHidden:
          call.namedArguments[#onHidden] as void Function(FeedHiddenReason)?,
    ),
  );
  registerFallbackValue(VideoVisibilityRule.source);
  when(() => repository.hiddenReasonFor(any(), any())).thenAnswer(
    (call) => judge.hiddenReasonFor(
      call.positionalArguments.first as VideoEvent,
      call.positionalArguments.last as VideoVisibilityRule,
    ),
  );
  when(() => repository.isBlocked(any())).thenAnswer(
    (call) => judge.isBlocked(call.positionalArguments.single as VideoEvent),
  );
  when(() => repository.isBlockedOrSourceHidden(any())).thenAnswer(
    (call) => judge.isBlockedOrSourceHidden(
      call.positionalArguments.single as VideoEvent,
    ),
  );
  when(() => repository.isVideoKnownDeleted(any())).thenAnswer(
    (call) => judge.isVideoKnownDeleted(
      call.positionalArguments.single as VideoEvent,
    ),
  );
  when(
    () => repository.removedVideoIds,
  ).thenAnswer((_) => judge.removedVideoIds);
}
