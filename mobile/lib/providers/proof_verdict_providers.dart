// ABOUTME: The app-wide cache of the backend's proof verdicts for relay videos,
// ABOUTME: shared by the feed service and the video visibility policy.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/services/proof_verdict_gate.dart';

/// The backend's proof verdicts for relay videos, asked for while "verified
/// only" is on. Bulk stats are where a relay video's verdict comes from.
final proofVerdictGateProvider = Provider<ProofVerdictGate>((ref) {
  final provenanceFilter = ref.watch(videoProvenanceFilterServiceProvider);
  final gate = ProofVerdictGate(
    verifiedOnly: () => provenanceFilter.showVerifiedOnly,
    lookUpVerdicts: (ids) async {
      final client = ref.read(funnelcakeApiClientProvider);
      if (!client.isAvailable) throw const ProofVerdictsUnavailable();
      final response = await client.getBulkVideoStats(ids);
      return {
        for (final MapEntry(:key, :value) in response.stats.entries)
          key: ?value.proofSummary,
      };
    },
  );
  // Turning "verified only" off frees what the gate holds at once, rather
  // than once the backend can be asked.
  provenanceFilter.addListener(gate.handBackIfNotWaiting);
  ref.onDispose(() {
    provenanceFilter.removeListener(gate.handBackIfNotWaiting);
    gate.dispose();
  });
  return gate;
});
