// ABOUTME: Resolves grid preview warnings from the viewer's content preferences.
// ABOUTME: Shares trusted-label updates across mounted tiles.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/services/nsfw_content_filter.dart';

// Share one subscription across the grid, including tiles restored before
// labels have arrived. Reading labelChanges does not initiate relay checks.
// Each change carries a new count: Riverpod drops an update equal to the
// previous value, so repeated void events would notify only once.
final StreamProvider<int> _labelChangesProvider = StreamProvider.autoDispose((
  ref,
) {
  var changes = 0;
  return ref
      .watch(moderationLabelServiceProvider)
      .labelChanges
      .map((_) => ++changes);
});

/// Snapshots deliberately omit computed warnings. Apply the same decision as
/// the replies page to the surviving creator, hashtag and moderation inputs.
final Provider<List<String> Function(VideoEvent)> videoGridWarningsProvider =
    Provider.autoDispose((ref) {
      ref
        ..watch(_labelChangesProvider)
        ..watch(contentFilterVersionProvider)
        ..watch(adultContentVerificationVersionProvider);
      final viewer = ref.watch(
        nostrSessionProvider.select((session) => session.signedInPubkey),
      );
      return createNsfwReviewLabels(
        ref.watch(contentFilterServiceProvider),
        moderationLabelService: ref.watch(moderationLabelServiceProvider),
        viewerPubkey: () => viewer,
      );
    });
