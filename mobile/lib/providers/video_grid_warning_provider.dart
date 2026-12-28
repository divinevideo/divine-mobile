// ABOUTME: Resolves grid preview warnings from the viewer's content preferences.
// ABOUTME: Shares trusted-label updates across mounted tiles.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/services/moderation_label_service.dart';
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

/// Snapshot of the moderation-label service paired with its change generation
/// so grid tiles can select a pure, ref-free per-video label signature without
/// rebuilding unrelated tiles on every label stream emission.
final Provider<({ModerationLabelService service, int generation})>
videoGridLabelSnapshotProvider = Provider.autoDispose((ref) {
  final generation = ref.watch(_labelChangesProvider).value ?? 0;
  return (
    service: ref.watch(moderationLabelServiceProvider),
    generation: generation,
  );
});

/// Pure, ref-free signature of moderation labels currently targeting [video].
/// Safe to call inside a Riverpod `.select(...)` callback.
String moderationLabelSignatureForVideo(
  ModerationLabelService service,
  VideoEvent video,
) {
  final buffer = StringBuffer();
  void append(List<ModerationLabel> labels) {
    for (final label in labels) {
      buffer
        ..write(label.labelValue)
        ..write('\x1f')
        ..write(label.labelerPubkey)
        ..write('\x1e');
    }
  }

  append(service.getContentWarnings(video.id));
  if (video.addressableId case final addressableId?
      when addressableId.isNotEmpty) {
    append(service.getContentWarningsByAddressableId(addressableId));
  }
  if (video.sha256 case final sha256? when sha256.isNotEmpty) {
    append(service.getContentWarningsByHash(sha256));
  }
  append(service.getLabelsForPubkey(video.pubkey));
  return buffer.toString();
}

/// Resolves grid preview warnings for a video using current viewer content
/// preferences and cached moderation labels without subscribing directly to
/// every moderation-label stream emission (tiles select per-video label
/// signatures via [videoGridLabelSnapshotProvider]).
final Provider<List<String> Function(VideoEvent)>
videoGridWarningResolverProvider = Provider.autoDispose((ref) {
  ref
    ..watch(contentFilterVersionProvider)
    ..watch(adultContentVerificationVersionProvider);
  final viewer = ref.watch(
    nostrSessionProvider.select((session) => session.signedInPubkey),
  );
  return createNsfwReviewLabels(
    ref.watch(contentFilterServiceProvider),
    moderationLabelService: ref.read(moderationLabelServiceProvider),
    viewerPubkey: () => viewer,
  );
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
