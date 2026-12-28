// ABOUTME: Where the app reads Divine Confirmation access from, and the
// ABOUTME: developer settings that force an answer or simulate the requirement.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/blocs/verify/confirmation_requirement.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:profile_repository/profile_repository.dart';

/// SharedPreferences key holding the developer override's
/// [ConfirmationAccess.name].
///
/// It forces an answer about the signed-in account, so it is swept with the
/// account's other settings (`UserDataCleanupService.userSpecificKeys`) and
/// must not carry onto the next account.
const confirmationAccessOverrideKey = 'confirmation_access_override';

/// Whether this is a debug build, where the access override and the simulated
/// requirement apply without developer mode. A provider only so tests can run
/// as a release build.
@visibleForTesting
final confirmationAccessDebugBuildProvider = Provider<bool>(
  (ref) => kDebugMode,
);

/// The Confirmation answer a developer chose in developer options, or null
/// for the verifier's real answer.
///
/// Stored even while it doesn't apply: [confirmationAccessReaderProvider]
/// honours it only in a debug build or with developer mode on, so turning
/// developer mode off restores the real answer without clearing anything.
final confirmationAccessOverrideProvider =
    NotifierProvider<ConfirmationAccessOverrideNotifier, ConfirmationAccess?>(
      ConfirmationAccessOverrideNotifier.new,
    );

/// Holds and persists the developer's Confirmation override.
class ConfirmationAccessOverrideNotifier extends Notifier<ConfirmationAccess?> {
  @override
  ConfirmationAccess? build() {
    // Re-read on every auth change. A sign-out keeps this container, so
    // without it the in-memory answer would outlive the key the sign-out
    // swept and carry onto the next account. The sweep runs before the auth
    // state flips, so the re-read finds the key gone.
    ref.watch(currentAuthStateProvider);
    final stored = ref
        .watch(sharedPreferencesProvider)
        .getString(confirmationAccessOverrideKey);
    // A value this build doesn't recognise reads as no override.
    return ConfirmationAccess.values.asNameMap()[stored];
  }

  /// Forces [value], or restores the real answer when null.
  Future<void> set(ConfirmationAccess? value) async {
    state = value;
    final prefs = ref.read(sharedPreferencesProvider);
    if (value == null) {
      await prefs.remove(confirmationAccessOverrideKey);
    } else {
      await prefs.setString(confirmationAccessOverrideKey, value.name);
    }
  }
}

/// The developer override, or null when there is none or it doesn't apply.
///
/// It applies in a debug build, or in any build with developer mode on, so
/// testers can reach every state on a release build.
final _appliedConfirmationAccessOverrideProvider =
    Provider<ConfirmationAccess?>((ref) {
      final override = ref.watch(confirmationAccessOverrideProvider);
      final applies =
          ref.watch(confirmationAccessDebugBuildProvider) ||
          ref.watch(isDeveloperModeEnabledProvider);
      return applies ? override : null;
    });

/// Reads whether the signed-in user holds Divine Confirmation: the
/// developer override when it applies, otherwise the verifier's answer
/// through `IdentityClaimsRepository.confirmationAccess`.
final confirmationAccessReaderProvider = Provider<ConfirmationAccessReader>((
  ref,
) {
  final override = ref.watch(_appliedConfirmationAccessOverrideProvider);
  if (override != null) return ({bool refresh = false}) async => override;
  return ref.watch(identityClaimsRepositoryProvider).confirmationAccess;
});

/// Passively resolves whether the signed-in user currently holds Divine
/// Confirmation for profile display, without prompting external signers.
///
/// Re-evaluates automatically whenever [confirmationAccessReaderProvider]
/// changes (account switch, developer override), or when invalidated after a
/// Confirmation purchase/restore or a Supporter membership change.
final FutureProvider<ConfirmationAccess> ownConfirmationAccessProvider =
    FutureProvider.autoDispose<ConfirmationAccess>((ref) {
      final readAccess = ref.watch(confirmationAccessReaderProvider);
      return readAccess();
    });

final Map<ConfirmationAccessReader, Future<ConfirmationAccess>>
_inFlightConfirmationAccessRefreshes = {};

/// Re-reads Divine Confirmation access past the repository's short in-memory
/// cache and invalidates [ownConfirmationAccessProvider] so the profile header
/// reflects a newly acquired or lapsed Supporter membership immediately.
///
/// Coalesces concurrent refreshes for the same [ConfirmationAccessReader]
/// instance (for example when multiple Supporter scopes react to one
/// transition) and skips invalidation if the widget unmounted or the active
/// reader changed while refreshing.
///
/// No-ops when [confirmationAccessReaderProvider] has never been initialized in
/// this container (nothing has cached a prior answer yet).
Future<void> refreshOwnConfirmationAccess(WidgetRef ref) async {
  if (!ref.exists(confirmationAccessReaderProvider)) return;
  final readAccess = ref.read(confirmationAccessReaderProvider);
  final existing = _inFlightConfirmationAccessRefreshes[readAccess];
  if (existing != null) {
    await existing;
  } else {
    final inFlight = readAccess(refresh: true);
    _inFlightConfirmationAccessRefreshes[readAccess] = inFlight;
    try {
      await inFlight;
    } finally {
      if (identical(
        _inFlightConfirmationAccessRefreshes[readAccess],
        inFlight,
      )) {
        unawaited(_inFlightConfirmationAccessRefreshes.remove(readAccess));
      }
    }
  }
  if (!ref.context.mounted) return;
  if (!identical(ref.read(confirmationAccessReaderProvider), readAccess)) {
    return;
  }
  ref.invalidate(ownConfirmationAccessProvider);
}

/// Asks afresh whether the signed-in user holds Divine Confirmation, for a
/// check they started: the signer may ask them to approve it.
///
/// The developer override applies as in [confirmationAccessReaderProvider],
/// except a forced [ConfirmationAccess.hasNot]. Buying opens the store on this
/// answer, so a forced one could charge someone who already holds it. The
/// verifier is asked instead; the screens still show the forced answer.
final confirmationAccessCheckProvider = Provider<ConfirmationAccessCheck>((
  ref,
) {
  final override = ref.watch(_appliedConfirmationAccessOverrideProvider);
  if (override != null && override != ConfirmationAccess.hasNot) {
    return () async => override;
  }
  final repository = ref.watch(identityClaimsRepositoryProvider);
  return () => repository.confirmationAccess(allowPrompt: true);
});

/// SharedPreferences key holding whether the developer setting that simulates
/// the verifier's Confirmation requirement is on.
///
/// Device-wide, unlike [confirmationAccessOverrideKey]: it stands in for the
/// verifier's answer, which is the same for every account, so it is not swept
/// on sign-out.
const confirmationRequirementSimulatedKey =
    'confirmation_requirement_simulated';

/// Whether a developer turned on "Act as if Confirmation is required" in
/// developer options.
///
/// Stored even while it doesn't apply:
/// [simulateConfirmationRequirementProvider] honours it only in a debug build
/// or with developer mode on.
final confirmationRequirementSimulatedProvider =
    NotifierProvider<ConfirmationRequirementSimulatedNotifier, bool>(
      ConfirmationRequirementSimulatedNotifier.new,
    );

/// Holds and persists the developer setting that simulates the requirement.
class ConfirmationRequirementSimulatedNotifier extends Notifier<bool> {
  /// Kept across account switches, as [confirmationRequirementSimulatedKey]
  /// explains.
  static const List<String> deviceScopedPrefsKeys = [
    confirmationRequirementSimulatedKey,
  ];

  @override
  bool build() =>
      ref
          .watch(sharedPreferencesProvider)
          .getBool(confirmationRequirementSimulatedKey) ??
      false;

  /// Turns the simulation on or off. Off removes the stored key.
  Future<void> set({required bool on}) async {
    state = on;
    final prefs = ref.read(sharedPreferencesProvider);
    if (on) {
      await prefs.setBool(confirmationRequirementSimulatedKey, true);
    } else {
      await prefs.remove(confirmationRequirementSimulatedKey);
    }
  }
}

/// Whether the Verify screens mark every platform whose sign-in is on as
/// needing Divine Confirmation ([withSimulatedConfirmationRequirement]), so a
/// tester can see the Confirmation screens against a verifier with its
/// requirement off. The offer then follows [confirmationSignInRequired] and
/// [showsConfirmationUpsell].
///
/// Applies where the access override does: a debug build, or developer mode
/// on. The verifier still approves sign-ins as before. With the
/// `confirmationSignIn` flag on and no access override applying, the app also
/// signs, without prompting, and sends the access check it otherwise skips.
final simulateConfirmationRequirementProvider = Provider<bool>((ref) {
  final applies =
      ref.watch(confirmationAccessDebugBuildProvider) ||
      ref.watch(isDeveloperModeEnabledProvider);
  return applies && ref.watch(confirmationRequirementSimulatedProvider);
});
