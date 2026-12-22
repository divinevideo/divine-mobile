// ABOUTME: One in-memory set of erased accounts for every profile repository.
// ABOUTME: A vanish one repository records then hides the account in all.

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The in-memory mirror of the durable `vanished_profiles` table, shared by
/// the signing and the read-only `ProfileRepository`.
///
/// The home feed batches profiles through one of them while profile screens
/// read through the other. With a set each, a vanish one recorded stayed
/// invisible to the other, so the feed could keep showing an erased account's
/// old profile from the relays (#12329). The table outlives sign-out and
/// account switches, so the mirror lives as long as the app.
final vanishedPubkeysMirrorProvider = Provider<Set<String>>(
  (ref) => <String>{},
);
