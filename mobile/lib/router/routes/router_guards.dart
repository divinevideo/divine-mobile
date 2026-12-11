// ABOUTME: Pure router helper functions shared between route modules and tests
// ABOUTME: Kept dependency-free of app_router.dart so route modules import them cycle-free

import 'package:openvine/router/auth_entry_redirect.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/auth/email_verification_screen.dart';
import 'package:openvine/screens/auth/welcome_screen.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/pending_verification_service.dart';
import 'package:openvine/utils/pending_verification_restore_policy.dart';

/// Rewrites a `/reset-password` deep link to the nested
/// [WelcomeScreen.resetPasswordPath] route, preserving `token` and
/// optional `email` query params.
///
/// Shared by the auth reset-password route redirect and the router-level
/// regression test so both paths produce the same output for the same
/// input. See issue #3156.
String rewriteResetPasswordDeepLink(Uri uri) {
  final token = uri.queryParameters[AuthQueryParameters.token] ?? '';
  final email = uri.queryParameters[AuthQueryParameters.email];
  final buffer = StringBuffer(WelcomeScreen.resetPasswordPath)
    ..write('?${AuthQueryParameters.token}=')
    ..write(Uri.encodeQueryComponent(token));
  if (email != null && email.isNotEmpty) {
    buffer
      ..write('&${AuthQueryParameters.email}=')
      ..write(Uri.encodeQueryComponent(email));
  }
  return buffer.toString();
}

/// Builds the verify-email restore location for a cold start that found an
/// unexpired pending email-verification record, or `null` when there is
/// nothing to restore.
///
/// Used by the app-bootstrap restore step in `main.dart` so a user who killed
/// the app to read their PIN lands back on the polling-mode verification
/// screen instead of Welcome. The `restored=true` flag tells the screen the
/// close / "Start over" affordance is an escape hatch that should clear the
/// persisted record.
String? pendingEmailVerificationRestoreLocation(PendingVerification? pending) {
  if (pending == null || pending.isExpired || pending.attemptId == null) {
    return null;
  }
  // Only the non-secret immutable identity travels here. A delayed screen
  // rehydrates that exact attempt, never a successor with the same email.
  return pendingEmailVerificationLocation(attemptId: pending.attemptId!);
}

/// Builds a route intent for verification backed by the persisted pending
/// record. OAuth credentials deliberately never travel in this location.
String pendingEmailVerificationLocation({required String attemptId}) {
  final encodedAttempt = Uri.encodeQueryComponent(attemptId);
  return '${EmailVerificationScreen.path}?${AuthQueryParameters.attempt}='
      '$encodedAttempt&${AuthQueryParameters.restored}=true';
}

/// Returns the secret-free verification location when a pending transaction
/// belongs to the startup identity and the router still shows where startup
/// routing put it.
///
/// That is Welcome, or for a signed-in identity the feed the router redirects
/// it to from Welcome: auth restore reports `authenticated` before the pending
/// record is read, so that redirect has always run by then. Any other location
/// was opened by something else, such as a deep link, and is kept.
String? pendingEmailVerificationStartupLocation({
  required PendingVerification? pending,
  required AuthState authState,
  required bool isAnonymous,
  required String? currentPublicKeyHex,
  required String currentPath,
}) {
  if (pending == null || pending.isExpired) return null;
  final atStartupLocation =
      currentPath == WelcomeScreen.path ||
      (authState == AuthState.authenticated &&
          isAuthEntryRedirectLanding(currentPath));
  if (!atStartupLocation) return null;
  if (!canRestorePendingEmailVerification(
    pending: pending,
    authState: authState,
    isAnonymous: isAnonymous,
    currentPublicKeyHex: currentPublicKeyHex,
  )) {
    return null;
  }

  return pendingEmailVerificationRestoreLocation(pending);
}

int homeInitialIndexFromPathParameters(Map<String, String> pathParameters) {
  final rawIndex = int.tryParse(pathParameters['index'] ?? '') ?? 0;
  return rawIndex < 0 ? 0 : rawIndex;
}
