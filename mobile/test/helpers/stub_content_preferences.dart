// ABOUTME: Puts the real content filter behind a mocked VideosRepository.
// ABOUTME: A test passes only the settings and deletions it is about.

import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:videos_repository/videos_repository.dart';

class _UnusedNostrClient extends Fake implements NostrClient {}

/// Has the mocked [repository] filter loaded videos as the real one does.
///
/// Without a [visibilityPolicy] the viewer hides nothing, and only the rules
/// that follow no setting apply, such as expiry.
void stubContentPreferences(
  VideosRepository repository, {
  VideoVisibilityPolicy visibilityPolicy = const VideoVisibilityPolicy(),
  DeletedVideoFilter? deletedFilter,
}) {
  final filter = VideosRepository(
    nostrClient: _UnusedNostrClient(),
    visibilityPolicy: visibilityPolicy,
    deletedFilter: deletedFilter,
  );
  when(
    () => repository.applyContentPreferences(
      any(),
      includeFeedShape: any(named: 'includeFeedShape'),
      includeReplyOnly: any(named: 'includeReplyOnly'),
      includeUnavailable: any(named: 'includeUnavailable'),
    ),
  ).thenAnswer(
    (call) => filter.applyContentPreferences(
      call.positionalArguments.single as List<VideoEvent>,
      includeFeedShape: call.namedArguments[#includeFeedShape] as bool,
      includeReplyOnly: call.namedArguments[#includeReplyOnly] as bool,
      includeUnavailable: call.namedArguments[#includeUnavailable] as bool,
    ),
  );
}
