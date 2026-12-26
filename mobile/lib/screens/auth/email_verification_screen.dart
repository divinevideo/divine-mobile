// ABOUTME: Screen to handle email verification via polling or token
// ABOUTME: Supports polling mode (after registration) and token mode (from deep link)
// ABOUTME: Supports auto-login on cold start via persisted verification data

import 'dart:async';
import 'dart:math';

import 'package:android_intent_plus/android_intent.dart';
import 'package:android_intent_plus/flag.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart' show SemanticsService;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/email_confirmation/email_confirmation_cubit.dart';
import 'package:openvine/blocs/email_verification/email_verification_cubit.dart';
import 'package:openvine/l10n/email_verification_error_l10n.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/auth/welcome_screen.dart';
import 'package:openvine/screens/explore/explore_screen.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/classics_warmup.dart';
import 'package:openvine/services/pending_verification_service.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/pending_verification_restore_policy.dart';
import 'package:openvine/utils/sensitive_uri_for_logs.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:url_launcher/url_launcher.dart';

class EmailVerificationScreen extends ConsumerStatefulWidget {
  /// Route name for navigation
  static const String routeName = 'verify-email';

  /// Path for navigation
  static const String path = RoutePaths.emailVerification;

  const EmailVerificationScreen({
    super.key,
    this.attemptId,
    this.token,
    this.deviceCode,
    this.verifier,
    this.email,
    this.restored = false,
  });

  /// Token from deep link (token mode)
  final String? token;

  /// Non-secret immutable identity selected before this screen was opened.
  final String? attemptId;

  /// Device code from registration (polling mode)
  final String? deviceCode;

  /// PKCE verifier from registration (polling mode)
  final String? verifier;

  /// User's email address (polling mode)
  final String? email;

  /// Whether the screen was restored on a cold start from the persisted
  /// pending-verification record (see `pendingEmailVerificationRestoreLocation`
  /// in the router). When true, the close / "Start over" affordance is treated
  /// as an escape hatch: it clears the persisted record so the user can
  /// register or log in as a different user without being restored back here.
  final bool restored;

  /// Check if this is polling mode
  bool get isPollingMode =>
      deviceCode != null && deviceCode!.isNotEmpty && verifier != null;

  /// Check if this is token mode
  bool get isTokenMode => token != null && token!.isNotEmpty;

  @override
  ConsumerState<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState
    extends ConsumerState<EmailVerificationScreen> {
  /// Offset of the floating close button from the top-start corner.
  static const double _closeButtonInset = 16;

  /// Clears the floating close button: its inset plus the box a small
  /// [DivineIconButton] occupies. That box is `scaleSize(48)`, so it grows
  /// with the icon text scale and a fixed 64 would let the button sit on the
  /// content at large accessibility sizes.
  double _contentTopPadding(BuildContext context) =>
      _closeButtonInset + DivineIcon.scaleSize(context, 48);

  bool _isTokenMode = false;
  StreamSubscription<AuthState>? _authSubscription;
  late final EmailVerificationCubit _cubit;
  late final Future<PendingVerification?> _pendingAtEntry;

  /// True once this screen has committed to leaving verification.
  ///
  /// Four independent signals can each decide to navigate away — the
  /// auth-state listener, a Bloc success transition, and the user's own
  /// Cancel / Start Over / Sign In Instead taps — and `mounted` alone
  /// doesn't stop two of them firing together: `context.go`/`context.pop`
  /// don't unmount this widget until the next frame, so a second handler
  /// resuming from its own `await` in that same frame still reads
  /// `mounted == true`. See [_claimLeavingVerification].
  bool _hasLeftVerification = false;

  /// Claims the one-time transition away from this screen.
  ///
  /// Returns `false` when another handler already claimed it, so the
  /// caller should do nothing further.
  bool _claimLeavingVerification() {
    if (_hasLeftVerification) return false;
    _hasLeftVerification = true;
    return true;
  }

  @override
  void initState() {
    super.initState();
    _cubit = context.read<EmailVerificationCubit>();
    // Keep the attempt this screen opened with. Reloading on completion or
    // cancellation can adopt and erase a newer tab's registration.
    final pendingService = ref.read(pendingVerificationServiceProvider);
    final attemptId = widget.attemptId;
    if (attemptId != null) {
      _pendingAtEntry = pendingService.loadAttempt(attemptId);
    } else if (widget.restored ||
        (!widget.isPollingMode && !widget.isTokenMode)) {
      // An old restored URL has no immutable identity, even if it names an
      // email. It cannot authorize adopting whichever attempt is current.
      _pendingAtEntry = Future.value();
    } else {
      // A token-only external intent explicitly selects the device's latest
      // pending attempt once. Legacy polling URLs must match both credentials;
      // they may never fall back to a different registration.
      final polling = widget.isPollingMode;
      final deviceCode = widget.deviceCode;
      final verifier = widget.verifier;
      _pendingAtEntry = pendingService.load().then((pending) {
        if (!polling) return pending;
        return pending?.deviceCode == deviceCode &&
                pending?.verifier == verifier
            ? pending
            : null;
      });
    }

    // Clear any stale state from a previous verification (e.g., User A
    // verified successfully, now User B's deep link opens this screen).
    _cubit.reset();

    // Use post-frame callback to access context safely
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _listenForAuthState();
      if (!_hasLeftVerification) _initializeVerification();
    });
  }

  /// Listen for auth state changes and navigate away when authenticated.
  ///
  /// GoRouter's `refreshListenable` redirect is unreliable for navigating
  /// away from this screen after sign-in completes. This listener provides
  /// an explicit, reliable navigation path.
  void _listenForAuthState() {
    final authService = ref.read(authServiceProvider);
    void onAuthState(AuthState authState) {
      if (authState == AuthState.authenticated &&
          !authService.isAnonymous &&
          mounted) {
        runDetached(
          _handleAuthenticated(),
          'handle authenticated state',
          logName: 'EmailVerificationScreen',
          category: LogCategory.auth,
        );
      }
    }

    _authSubscription = authService.authStateStream.listen(onAuthState);
    // Account-scoped providers can remount this screen after the stream event
    // has already fired (#9727). Subscribe first, then inspect current state.
    // An authenticated anonymous account may still need email verification
    // while it is being secured, so it must remain on this screen.
    // An incoming token still needs to be verified even if already signed in.
    if (!widget.isTokenMode) onAuthState(authService.authState);
  }

  Future<void> _handleAuthenticated() async {
    if (!_claimLeavingVerification()) return;
    Log.info(
      'Auth state became authenticated, leaving verification '
      '(cubit=${_cubit.hashCode})',
      name: 'EmailVerificationScreen',
      category: LogCategory.auth,
    );
    _cubit.stopPolling();
    final viewer = ref.read(authServiceProvider).currentPublicKeyHex;
    final prefs = ref.read(sharedPreferencesProvider);
    final enrolled = ClassicsWarmup.isEnrolled(prefs, viewer);
    final pendingService = ref.read(pendingVerificationServiceProvider);
    final pending = enrolled && !widget.isPollingMode
        ? await _pendingAtEntry
        : null;
    if (!mounted) return;
    final newRegistration =
        widget.isPollingMode ||
        (pending != null && pending.ownerPublicKeyHex == null);
    context.go(
      enrolled && newRegistration
          ? RoutePaths.videoFeedForIndex(0)
          : ExploreScreen.pathForTab('popular'),
    );
    final completedAttempt = pending ?? await _pendingAtEntry;
    if (completedAttempt != null) {
      await pendingService.clearAttempt(completedAttempt);
    }
  }

  void _initializeVerification() {
    // Start the appropriate verification mode
    if (widget.isPollingMode) {
      runDetached(
        _pollSavedRegistration(),
        'start polling verification',
        logName: 'EmailVerificationScreen',
        category: LogCategory.auth,
      );
    } else if (!widget.isTokenMode &&
        (widget.restored || widget.attemptId != null)) {
      // Cold-start restore: the URL deliberately carries no deviceCode /
      // verifier (they are secrets), so rehydrate the full context from the
      // persisted record.
      Log.info(
        'Restoring verification from persisted record (cubit=${_cubit.hashCode})',
        name: 'EmailVerificationScreen',
        category: LogCategory.auth,
      );
      runDetached(
        _restoreFromPersistedRecord(),
        'restore pending verification',
        logName: 'EmailVerificationScreen',
        category: LogCategory.auth,
      );
    } else if (widget.isTokenMode) {
      _startTokenMode();
    } else {
      Log.warning(
        'EmailVerificationScreen opened without token or deviceCode',
        name: 'EmailVerificationScreen',
        category: LogCategory.auth,
      );
    }
  }

  /// Token mode - check for persisted verification data for auto-login.
  void _startTokenMode() {
    _isTokenMode = true;
    runDetached(
      _initTokenModeWithPersistenceCheck(),
      'initialize token verification',
      logName: 'EmailVerificationScreen',
      category: LogCategory.auth,
    );
  }

  /// Polls only for the codes this device saved when it registered, since a
  /// location can carry any codes (#10936). Every in-app entry saves the
  /// record before it navigates here. Codes that do not match fall back to
  /// the location's token, then to this device's own registration, and
  /// otherwise to the expired-link error.
  Future<void> _pollSavedRegistration() async {
    final deviceCode = widget.deviceCode;
    final verifier = widget.verifier;
    final hasToken = widget.isTokenMode;
    final pending = await _pendingAtEntry;
    if (!mounted || _hasLeftVerification) return;
    if (pending != null &&
        pending.deviceCode == deviceCode &&
        pending.verifier == verifier) {
      _startPollingSaved(pending);
      return;
    }
    Log.warning(
      'Polling codes do not match the saved registration',
      name: 'EmailVerificationScreen',
      category: LogCategory.auth,
    );
    if (hasToken) {
      _startTokenMode();
      return;
    }
    final authService = ref.read(authServiceProvider);
    if (pending != null &&
        canRestorePendingEmailVerification(
          pending: pending,
          authState: authService.authState,
          isAnonymous: authService.isAnonymous,
          currentPublicKeyHex: authService.currentPublicKeyHex,
        )) {
      _startPollingSaved(pending);
      return;
    }
    _cubit.emitFailure(EmailVerificationError.verificationLinkExpired);
  }

  void _startPollingSaved(PendingVerification pending) {
    if (!mounted || _hasLeftVerification) return;
    Log.info(
      'Starting polling mode verification (cubit=${_cubit.hashCode})',
      name: 'EmailVerificationScreen',
      category: LogCategory.auth,
    );
    _cubit.startPolling(
      deviceCode: pending.deviceCode,
      verifier: pending.verifier,
      email: pending.email,
      newlyRegistered: pending.ownerPublicKeyHex == null,
    );
  }

  /// Rehydrates the full verification context from the persisted record and
  /// starts polling, for the cold-start restore path whose URL carries no
  /// secrets (deviceCode / verifier). If no record survives, there is nothing
  /// to restore — leave the screen so the user can use the escape hatch.
  Future<void> _restoreFromPersistedRecord() async {
    final pending = await _pendingAtEntry;
    if (!mounted) return;
    if (pending == null) {
      Log.warning(
        'Cold-start restore found no pending record',
        name: 'EmailVerificationScreen',
        category: LogCategory.auth,
      );
      _cubit.emitFailure(EmailVerificationError.verificationLinkExpired);
      return;
    }
    final authService = ref.read(authServiceProvider);
    if (!canRestorePendingEmailVerification(
      pending: pending,
      authState: authService.authState,
      isAnonymous: authService.isAnonymous,
      currentPublicKeyHex: authService.currentPublicKeyHex,
    )) {
      Log.warning(
        'Cold-start restore rejected for the active identity',
        name: 'EmailVerificationScreen',
        category: LogCategory.auth,
      );
      return;
    }
    _startPollingSaved(pending);
  }

  /// Initialize token mode, checking for persisted data for auto-login.
  ///
  /// If persisted verification data exists (from a previous registration),
  /// we can verify the email and then complete the OAuth flow automatically
  /// instead of requiring the user to log in manually.
  Future<void> _initTokenModeWithPersistenceCheck() async {
    final pending = await _pendingAtEntry;
    if (!mounted) {
      return;
    }

    if (pending != null) {
      Log.info(
        'Found persisted verification data for '
        '${redactEmailForLogs(pending.email)}, '
        'attempting auto-login flow',
        name: 'EmailVerificationScreen',
        category: LogCategory.auth,
      );

      // Verify the email first, then start polling to complete login.
      final result = await _verifyEmailToken(
        widget.token!,
        pendingEmail: pending.email,
      );
      if (!mounted || !result.isSuccess) {
        return;
      }

      // This route now completes via the auth listener, like restored polling.
      _isTokenMode = false;
      _startPollingSaved(pending);
    } else {
      Log.info(
        'No persisted verification data, using standard token mode',
        name: 'EmailVerificationScreen',
        category: LogCategory.auth,
      );
      await _verifyWithToken(widget.token!);
    }
  }

  Future<EmailTokenVerificationResult> _verifyEmailToken(
    String token, {
    String? pendingEmail,
    bool keepPollingOnTransient = false,
  }) async {
    final result = await _cubit.verifyEmailToken(
      token: token,
      pendingEmail: pendingEmail,
      keepPollingOnTransient: keepPollingOnTransient,
    );
    if (!mounted) {
      return result;
    }

    if (result.errorCode == EmailVerificationError.emailAlreadyRegistered) {
      await _clearPendingVerification();
    }
    return result;
  }

  /// Verify email with token (standalone token mode without polling)
  Future<void> _verifyWithToken(String token) async {
    Log.info(
      'Verifying email with token',
      name: 'EmailVerificationScreen',
      category: LogCategory.auth,
    );

    final result = await _verifyEmailToken(token);
    if (!mounted) {
      return;
    }

    if (result.isSuccess) {
      Log.info(
        'Email verification successful (token mode)',
        name: 'EmailVerificationScreen',
        category: LogCategory.auth,
      );
      // In token mode without polling, redirect to login
      await _handleTokenModeSuccess();
    }
  }

  Future<void> _verifyDeepLinkToken() async {
    final token = widget.token;
    if (token == null || token.isEmpty) {
      return;
    }

    final pending = await _pendingAtEntry;
    if (!mounted || _hasLeftVerification) return;

    final result = await _verifyEmailToken(
      token,
      pendingEmail: pending?.email ?? widget.email ?? _cubit.state.pendingEmail,
      keepPollingOnTransient: true,
    );
    if (!mounted || !result.isSuccess) {
      return;
    }

    // A late link click after the 15-minute poll window: re-arm polling so it
    // auto-completes instead of waiting on manual PIN entry. No-ops unless the
    // cubit is in pollingTimedOut with retained context.
    _cubit.resumePollingAfterTimeout();

    Log.info(
      'Email verification successful from token update',
      name: 'EmailVerificationScreen',
      category: LogCategory.auth,
    );
  }

  @override
  void didUpdateWidget(EmailVerificationScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Re-verify when token changes (polling->token OR token->token update).
    // This marks the email as verified on the server, allowing in-progress
    // polling to complete.
    final tokenChanged = widget.token != oldWidget.token;
    if (widget.isTokenMode && tokenChanged) {
      Log.info(
        'Token received via deep link, calling verifyEmail',
        name: 'EmailVerificationScreen',
        category: LogCategory.auth,
      );
      runDetached(
        _verifyDeepLinkToken(),
        'verify deep-link token',
        logName: 'EmailVerificationScreen',
        category: LogCategory.auth,
      );
    }
  }

  @override
  void dispose() {
    runDetached(
      _authSubscription?.cancel() ?? Future<void>.value(),
      'cancel auth subscription',
      logName: 'EmailVerificationScreen',
      category: LogCategory.auth,
    );
    // Stop polling when the screen is disposed (e.g., router redirect after
    // auth). The cubit is app-level so we don't close() it, but we must stop
    // its timers to prevent zombie polling.
    _cubit.stopPolling();
    super.dispose();
  }

  Future<void> _handleSuccess() async {
    if (_hasLeftVerification) return;
    final authService = ref.read(authServiceProvider);
    if (!_isTokenMode &&
        authService.authState == AuthState.authenticated &&
        !authService.isAnonymous) {
      await _handleAuthenticated();
      return;
    }
    if (_isTokenMode) {
      await _handleTokenModeSuccess();
      return;
    }
    // Keep the signup or upgrade record until the auth listener handles
    // sign-in. Polling can report verification success before activating it.
    Log.info(
      'Email verification succeeded, waiting for sign-in',
      name: 'EmailVerificationScreen',
      category: LogCategory.auth,
    );
  }

  /// Says what the link did once the signed-in account has been re-checked.
  ///
  /// The link names no account, and it may have confirmed someone else's
  /// address, so announce an unlock only if the same account moves from
  /// unconfirmed to confirmed.
  static Future<void> _announceLinkConfirmation(
    EmailConfirmationCubit? confirmation,
    ScaffoldMessengerState messenger,
    AppLocalizations l10n,
  ) async {
    final before = confirmation?.state;
    await confirmation?.refresh();
    if (!messenger.mounted) return;
    final after = confirmation?.state;
    final unlocked =
        before?.isUnconfirmed == true &&
        before?.account != null &&
        before?.account == after?.account &&
        after?.status == EmailConfirmationStatus.confirmed;
    messenger.showSnackBar(
      DivineSnackbarContainer.snackBar(
        unlocked
            ? l10n.emailConfirmationDone
            : l10n.emailConfirmationLinkConfirmed,
      ),
    );
  }

  Future<void> _handleTokenModeSuccess() async {
    if (!_claimLeavingVerification()) return;
    await _clearPendingVerification();
    if (!mounted) return;
    // An account that signed in before confirming is already in: confirming
    // only unlocks what was waiting on it, so stay signed in.
    final authService = ref.read(authServiceProvider);
    if (authService.authState == AuthState.authenticated &&
        !authService.isAnonymous) {
      final confirmation = context.read<EmailConfirmationCubit?>();
      final messenger = ScaffoldMessenger.of(context);
      final l10n = context.l10n;
      context.go(ExploreScreen.pathForTab('popular'));
      runDetached(
        _announceLinkConfirmation(confirmation, messenger, l10n),
        'announce email confirmation after link',
        logName: 'EmailVerificationScreen',
        category: LogCategory.auth,
      );
      return;
    }
    // Show feedback message before redirecting to login
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.authEmailVerifiedLogin),
        backgroundColor: VineTheme.vineGreen,
        duration: const Duration(seconds: 3),
      ),
    );
    // Redirect to login screen
    context.go(WelcomeScreen.loginOptionsPath);
  }

  Future<void> _handleCancel() async {
    if (!_claimLeavingVerification()) return;
    _cubit.stopPolling();
    // On a normal post-registration cancel, don't clear pending verification
    // data — the user may still verify via the email link or PIN later. Data is
    // cleared on successful login, logout, or expiration (24h verify window).
    // On a cold-start restore, closing is the escape hatch ("register / log in
    // as a different user"), so clear the record to avoid restoring back here.
    await _maybeClearRestoredRecord();
    if (!mounted) return;
    // Go back to previous screen (registration form)
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(RoutePaths.root);
    }
  }

  Future<void> _handleStartOver() async {
    if (!_claimLeavingVerification()) return;
    // Start Over is a terminal exit: verification failed and the persisted
    // record is unusable, so clear it unconditionally (not just in restored
    // mode) so a later cold start doesn't restore the user into a dead flow.
    await _clearPendingVerification();
    if (!mounted) return;
    context.go(RoutePaths.root);
  }

  Future<void> _handleSignInRecovery(
    String? email,
    EmailVerificationError errorCode,
  ) async {
    if (!_claimLeavingVerification()) return;
    _cubit.stopPolling();
    await _clearPendingVerification();
    if (!mounted) return;
    context.go(
      WelcomeScreen.loginOptionsPathWithRecovery(
        email: email,
        error: context.l10n.emailVerificationErrorMessage(errorCode),
      ),
    );
  }

  /// Clears the persisted pending-verification record when this screen was
  /// restored on a cold start, so leaving it doesn't trap the user back here.
  Future<void> _maybeClearRestoredRecord() async {
    if (!widget.restored) return;
    await _clearPendingVerification();
  }

  /// Clearing this screen's attempt is best-effort and never changes the
  /// shared pointer, which may already name another tab's registration.
  Future<void> _clearPendingVerification() async {
    final service = ref.read(pendingVerificationServiceProvider);
    final pending = await _pendingAtEntry;
    if (pending != null) await service.clearAttempt(pending);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.vineColors.background,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        // Each listener is edge-triggered on its own field. One listener over
        // the union of fields re-fires every announcement that happens to be
        // true whenever any single field moves, so a resend after polling had
        // already stopped would repeat "we stopped checking" and interrupt
        // itself.
        child: MultiBlocListener(
          listeners: [
            BlocListener<EmailVerificationCubit, EmailVerificationState>(
              listenWhen: (previous, current) =>
                  previous.status != current.status &&
                  current.status == EmailVerificationStatus.success,
              listener: (context, state) => runDetached(
                _handleSuccess(),
                'handle verification success',
                logName: 'EmailVerificationScreen',
                category: LogCategory.auth,
              ),
            ),
            BlocListener<EmailVerificationCubit, EmailVerificationState>(
              listenWhen: (previous, current) =>
                  previous.status != current.status &&
                  current.status == EmailVerificationStatus.pollingTimedOut,
              listener: (context, state) => SemanticsService.sendAnnouncement(
                View.of(context),
                context.l10n.authVerificationPollingStopped,
                Directionality.of(context),
              ),
            ),
            BlocListener<EmailVerificationCubit, EmailVerificationState>(
              listenWhen: (previous, current) =>
                  previous.resendStatus != current.resendStatus &&
                  current.resendStatus == ResendStatus.unavailable,
              listener: (context, state) => SemanticsService.sendAnnouncement(
                View.of(context),
                context.l10n.authVerificationResendUnavailable,
                Directionality.of(context),
              ),
            ),
            BlocListener<EmailVerificationCubit, EmailVerificationState>(
              listenWhen: (previous, current) =>
                  previous.resendStatus != current.resendStatus &&
                  current.resendStatus == ResendStatus.failure,
              listener: (context, state) => SemanticsService.sendAnnouncement(
                View.of(context),
                context.l10n.authVerificationResendFailed,
                Directionality.of(context),
              ),
            ),
            BlocListener<EmailVerificationCubit, EmailVerificationState>(
              listenWhen: (previous, current) =>
                  previous.resendStatus != current.resendStatus &&
                  current.resendStatus == ResendStatus.expired,
              listener: (context, state) => SemanticsService.sendAnnouncement(
                View.of(context),
                context.l10n.authVerificationResendExpired,
                Directionality.of(context),
              ),
            ),
            BlocListener<EmailVerificationCubit, EmailVerificationState>(
              listenWhen: (previous, current) =>
                  (previous.pinStatus != current.pinStatus ||
                      previous.pinErrorCode != current.pinErrorCode) &&
                  current.pinStatus == PinSubmissionStatus.failure,
              listener: (context, state) => SemanticsService.sendAnnouncement(
                View.of(context),
                context.l10n.emailVerificationErrorMessage(
                  state.pinErrorCode ?? EmailVerificationError.pinFailed,
                ),
                Directionality.of(context),
              ),
            ),
          ],
          child: BlocBuilder<EmailVerificationCubit, EmailVerificationState>(
            builder: (context, state) {
              final showCloseButton =
                  state.status != EmailVerificationStatus.success;
              final startsOver =
                  state.status == EmailVerificationStatus.failure;
              return Stack(
                children: [
                  // Main content. The keyboard is not resized away
                  // (`resizeToAvoidBottomInset: false`), so shrink the scroll
                  // viewport by the inset instead: PIN entry and its submit
                  // button stay reachable while the keyboard is up.
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    // Focus dismissal is not an accessibility action; exclude
                    // this detector so it does not make the whole screen tap.
                    excludeFromSemantics: true,
                    onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
                    child: Padding(
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.viewInsetsOf(context).bottom,
                      ),
                      child: CustomScrollView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        slivers: [
                          // Fills the viewport so the content's `Spacer`s can
                          // center it, and scrolls once it no longer fits.
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(
                                24,
                                _contentTopPadding(context),
                                24,
                                32,
                              ),
                              child: switch (state.status) {
                                EmailVerificationStatus.initial =>
                                  _PollingContent(
                                    email: null,
                                    isPollingMode:
                                        widget.isPollingMode || !_isTokenMode,
                                  ),
                                EmailVerificationStatus.polling =>
                                  _PollingContent(
                                    email: state.pendingEmail,
                                    isPollingMode:
                                        widget.isPollingMode || !_isTokenMode,
                                  ),
                                EmailVerificationStatus.pollingTimedOut =>
                                  _PollingContent(
                                    email: state.pendingEmail,
                                    isPollingMode:
                                        widget.isPollingMode || !_isTokenMode,
                                    isActivelyPolling: false,
                                  ),
                                EmailVerificationStatus.success =>
                                  const _SuccessContent(),
                                EmailVerificationStatus.failure =>
                                  _ErrorContent(
                                    errorCode: state.errorCode,
                                    onStartOver: () => runDetached(
                                      _handleStartOver(),
                                      'start verification over',
                                      logName: 'EmailVerificationScreen',
                                      category: LogCategory.auth,
                                    ),
                                    onSignInInstead:
                                        state.errorCode ==
                                            EmailVerificationError
                                                .emailAlreadyRegistered
                                        ? () => runDetached(
                                            _handleSignInRecovery(
                                              state.pendingEmail,
                                              state.errorCode!,
                                            ),
                                            'recover through sign in',
                                            logName: 'EmailVerificationScreen',
                                            category: LogCategory.auth,
                                          )
                                        : null,
                                  ),
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Close affordance (hidden on success), floating above the
                  // scrolling content so it never shifts with it.
                  if (showCloseButton)
                    PositionedDirectional(
                      top: _closeButtonInset,
                      start: _closeButtonInset,
                      child: DivineIconButton(
                        type: .secondary,
                        onPressed: () => runDetached(
                          startsOver ? _handleStartOver() : _handleCancel(),
                          'leave verification',
                          logName: 'EmailVerificationScreen',
                          category: LogCategory.auth,
                        ),
                        size: .small,
                        icon: .x,
                        semanticLabel: startsOver
                            ? context.l10n.authStartOver
                            : context.l10n.commonClose,
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Status button with a spinner (non-interactive).
class _StatusButton extends StatelessWidget {
  const _StatusButton({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        border: Border.all(
          color: VineTheme.vineGreenDark.withValues(alpha: 0.5),
          width: 1.5,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: DivineCircularProgressIndicator(
              strokeWidth: 2,
              color: VineTheme.vineGreenDark.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: context.vineColors.primaryText,
            ),
          ),
        ],
      ),
    );
  }
}

/// Polling/loading content shown while waiting for email verification.
class _PollingContent extends StatelessWidget {
  const _PollingContent({
    required this.email,
    required this.isPollingMode,
    this.isActivelyPolling = true,
  });

  final String? email;
  final bool isPollingMode;

  /// Whether the poll loop is still running. When the 15-minute window
  /// elapses this becomes false: the spinner is dropped but PIN entry / resend
  /// stay available instead of a terminal failure screen.
  final bool isActivelyPolling;

  Future<void> _openEmailApp() async {
    Log.info(
      'Opening email app (platform=${defaultTargetPlatform.name})',
      name: 'EmailVerification',
      category: LogCategory.auth,
    );

    try {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        // Use AndroidIntent to fire ACTION_MAIN + APP_EMAIL which opens
        // the default email app's inbox (not compose).
        const intent = AndroidIntent(
          action: 'android.intent.action.MAIN',
          category: 'android.intent.category.APP_EMAIL',
          flags: <int>[Flag.FLAG_ACTIVITY_NEW_TASK],
        );
        await intent.launch();
        Log.info(
          'Android email intent launched successfully',
          name: 'EmailVerification',
          category: LogCategory.auth,
        );
      } else {
        // iOS: 'message://' opens the Mail inbox directly
        final launched = await launchUrl(
          Uri.parse('message://'),
          mode: LaunchMode.externalApplication,
        );
        Log.info(
          'iOS message:// launch result: $launched',
          name: 'EmailVerification',
          category: LogCategory.auth,
        );
      }
    } catch (e) {
      Log.warning(
        'Primary email launch failed: $e',
        name: 'EmailVerification',
        category: LogCategory.auth,
      );
      // Fallback: mailto: opens the email app (compose view)
      try {
        await launchUrl(
          Uri(scheme: 'mailto'),
          mode: LaunchMode.externalApplication,
        );
        Log.info(
          'Fallback mailto: launched',
          name: 'EmailVerification',
          category: LogCategory.auth,
        );
      } catch (fallbackError) {
        Log.warning(
          'Fallback mailto: also failed: $fallbackError',
          name: 'EmailVerification',
          category: LogCategory.auth,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Spacer(),

        // Email sticker
        Transform.rotate(
          angle: -8 * pi / 180,
          child: const DivineSticker(
            sticker: DivineStickerName.email,
            size: 120,
          ),
        ),
        const SizedBox(height: 32),

        // Title
        Text(
          isPollingMode
              ? context.l10n.authCompleteRegistration
              : context.l10n.authVerifying,
          style: TextStyle(
            fontFamily: VineTheme.fontFamilyBricolage,
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: context.vineColors.primaryText,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),

        if (isPollingMode && email != null && email!.isNotEmpty) ...[
          Text(
            context.l10n.authVerificationLinkSent,
            style: TextStyle(
              fontSize: 16,
              color: context.vineColors.secondaryText,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            email!,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: context.vineColors.primaryText,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            context.l10n.authClickVerificationLink,
            style: TextStyle(
              fontSize: 14,
              color: context.vineColors.secondaryText,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
        ] else ...[
          Text(
            context.l10n.authPleaseWaitVerifying,
            style: TextStyle(
              fontSize: 16,
              color: context.vineColors.secondaryText,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
        ],

        const Spacer(),

        // Status + action buttons at bottom
        Padding(
          padding: const EdgeInsets.only(top: 32),
          child: Column(
            children: [
              if (isPollingMode) ...[
                const _PinEntrySection(),
                const SizedBox(height: 20),
              ],
              if (isActivelyPolling)
                _StatusButton(label: context.l10n.authWaitingForVerification)
              else
                Text(
                  context.l10n.authVerificationPollingStopped,
                  style: VineTheme.bodySmallFont(
                    color: context.vineColors.secondaryText,
                  ),
                  textAlign: TextAlign.center,
                ),
              if (isPollingMode) ...[
                const SizedBox(height: 20),
                DivineButton(
                  expanded: true,
                  type: DivineButtonType.secondary,
                  label: context.l10n.authOpenEmailApp,
                  onPressed: _openEmailApp,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// In-app PIN entry: a 6-digit code field the user reads from the verification
/// email, submitted to keycast as a fallback when the email link / poll never
/// completes (e.g. sandboxed in-app browsers). Additive — shown alongside the
/// link/poll affordances, never replacing them.
class _PinEntrySection extends StatefulWidget {
  const _PinEntrySection();

  @override
  State<_PinEntrySection> createState() => _PinEntrySectionState();
}

class _PinEntrySectionState extends State<_PinEntrySection> {
  static const _pinLength = 6;
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_controller.text.length != _pinLength) return;
    if (context.read<EmailVerificationCubit>().state.pinStatus ==
        PinSubmissionStatus.submitting) {
      return;
    }
    unawaited(_submitPin());
  }

  Future<void> _submitPin() async {
    try {
      await context.read<EmailVerificationCubit>().submitPin(_controller.text);
    } catch (error, stackTrace) {
      Log.error(
        'Failed to submit email verification PIN: $error',
        name: 'EmailVerificationScreen',
        category: LogCategory.auth,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pinStatus = context.select(
      (EmailVerificationCubit c) => c.state.pinStatus,
    );
    final pinErrorCode = context.select(
      (EmailVerificationCubit c) => c.state.pinErrorCode,
    );
    final submitting = pinStatus == PinSubmissionStatus.submitting;
    final errorText = pinStatus == PinSubmissionStatus.failure
        ? l10n.emailVerificationErrorMessage(
            pinErrorCode ?? EmailVerificationError.pinFailed,
          )
        : null;
    final canSubmit = _controller.text.length == _pinLength && !submitting;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.authVerificationPinPrompt,
          style: VineTheme.bodyMediumFont(
            color: context.vineColors.secondaryText,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        // Material wrap keeps the field's ink / overlay layer stable across the
        // verification screen's route transitions.
        Material(
          type: MaterialType.transparency,
          child: DivineAuthTextField(
            label: l10n.authVerificationPinFieldLabel,
            controller: _controller,
            enabled: !submitting,
            autocorrect: false,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(_pinLength),
            ],
            errorText: errorText,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _submit(),
          ),
        ),
        const SizedBox(height: 16),
        DivineButton(
          expanded: true,
          label: l10n.authVerificationPinSubmit,
          isLoading: submitting,
          onPressed: canSubmit ? _submit : null,
        ),
        const SizedBox(height: 12),
        const _ResendRow(),
      ],
    );
  }
}

/// Resend-verification affordance with the 5-minute cooldown surfaced.
class _ResendRow extends StatelessWidget {
  const _ResendRow();

  static String _formatCooldown(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final resendStatus = context.select(
      (EmailVerificationCubit c) => c.state.resendStatus,
    );
    final cooldownSeconds = context.select(
      (EmailVerificationCubit c) => c.state.resendCooldownSeconds,
    );
    // `unavailable` stays tappable: the only cause is a server build without
    // the resend-pin route, so a session spanning that deploy should be able
    // to tap again and have it work. A repeat tap before then just re-shows
    // the same message.
    final disabled =
        resendStatus == ResendStatus.sending ||
        resendStatus == ResendStatus.cooldown ||
        resendStatus == ResendStatus.expired;
    final label = resendStatus == ResendStatus.cooldown
        ? l10n.authVerificationResendCooldown(_formatCooldown(cooldownSeconds))
        : l10n.authVerificationResend;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              l10n.authVerificationResendPrompt,
              style: VineTheme.bodyMediumFont(
                color: context.vineColors.secondaryText,
              ),
            ),
            const SizedBox(width: 4),
            Semantics(
              button: true,
              enabled: !disabled,
              label: label,
              // `ExcludeSemantics` sits inside the detector, not around it:
              // wrapping the detector drops its own `SemanticsAction.tap`
              // along with the subtree, leaving a node that announces a
              // button VoiceOver cannot activate.
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: disabled
                    ? null
                    : () => context
                          .read<EmailVerificationCubit>()
                          .resendVerification(),
                child: ExcludeSemantics(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    child: Center(
                      child: Text(
                        label,
                        style: VineTheme.labelLargeFont(
                          color: disabled
                              ? context.vineColors.secondaryText
                              : context.vineColors.accentPositive,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (resendStatus == ResendStatus.failure) ...[
          const SizedBox(height: 4),
          Text(
            l10n.authVerificationResendFailed,
            style: VineTheme.bodySmallFont(color: VineTheme.error),
            textAlign: TextAlign.center,
          ),
        ] else if (resendStatus == ResendStatus.expired) ...[
          const SizedBox(height: 4),
          Text(
            l10n.authVerificationResendExpired,
            style: VineTheme.bodySmallFont(color: VineTheme.error),
            textAlign: TextAlign.center,
          ),
        ] else if (resendStatus == ResendStatus.unavailable) ...[
          const SizedBox(height: 4),
          Text(
            l10n.authVerificationResendUnavailable,
            style: VineTheme.bodySmallFont(
              color: context.vineColors.secondaryText,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }
}

/// Success content shown briefly when email is verified.
class _SuccessContent extends StatelessWidget {
  const _SuccessContent();

  @override
  Widget build(BuildContext context) {
    // Navigation happens automatically via BlocConsumer listener
    // This UI is shown briefly during the transition
    return Column(
      children: [
        const Spacer(),

        // Shaka sticker (celebration)
        const DivineSticker(sticker: DivineStickerName.hangLoose, size: 120),
        const SizedBox(height: 32),

        Text(
          context.l10n.authWelcomeToDivine,
          style: TextStyle(
            fontFamily: VineTheme.fontFamilyBricolage,
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: context.vineColors.primaryText,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Text(
          context.l10n.authEmailVerified,
          style: TextStyle(
            fontSize: 16,
            color: context.vineColors.secondaryText,
            height: 1.4,
          ),
          textAlign: TextAlign.center,
        ),

        const Spacer(),

        // Signing you in status button
        _StatusButton(label: context.l10n.authSigningYouIn),
      ],
    );
  }
}

/// Error content shown when verification fails.
class _ErrorContent extends StatelessWidget {
  const _ErrorContent({
    required this.onStartOver,
    required this.errorCode,
    this.onSignInInstead,
  });

  final VoidCallback onStartOver;
  final EmailVerificationError? errorCode;
  final VoidCallback? onSignInInstead;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final message = errorCode == null
        ? l10n.authVerificationFailed
        : l10n.emailVerificationErrorMessage(errorCode!);
    return Column(
      children: [
        const Spacer(),

        // Siren sticker
        const DivineSticker(sticker: DivineStickerName.policeSiren, size: 120),
        const SizedBox(height: 32),

        Text(
          l10n.authErrorTitle,
          style: TextStyle(
            fontFamily: VineTheme.fontFamilyBricolage,
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: context.vineColors.primaryText,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Text(
          message,
          style: TextStyle(
            fontSize: 16,
            color: context.vineColors.secondaryText,
            height: 1.4,
          ),
          textAlign: TextAlign.center,
        ),

        const Spacer(),

        // Start over button
        DivineButton(
          expanded: true,
          label: onSignInInstead != null
              ? l10n.authSignInButton
              : l10n.authStartOver,
          onPressed: onSignInInstead ?? onStartOver,
        ),
      ],
    );
  }
}
