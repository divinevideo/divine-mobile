// ABOUTME: Recap sound takedown check for tests that are not about takedowns.

import 'package:funnelcake_api_client/funnelcake_api_client.dart'
    show AudioReusePolicy;
import 'package:models/models.dart' show AudioEvent;
import 'package:openvine/features/year_in_review/year_in_review_sound_takedowns.dart';

import 'test_pubkeys.dart';

/// The address of a synthetic source video.
final recapAudioSource = '34236:${testPubkeyFromSeed(1)}:synthetic-video';

/// Knows every sound and finds none of them taken down.
YearInReviewSoundTakedowns noSoundTakedowns() => YearInReviewSoundTakedowns(
  loadSound: (id) async =>
      AudioEvent(id: id, pubkey: testPubkeyFromSeed(1), createdAt: 1),
  refreshPolicies: (addresses) async => {
    for (final address in addresses)
      address: const AudioReusePolicy(allowAudioReuse: true),
  },
);
