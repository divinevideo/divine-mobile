// ABOUTME: Welcome screen with returning-user variant and new-user variant
// ABOUTME: Page/View pattern with WelcomeBloc for state management
// DESIGN: https://www.figma.com/design/rp1DsDEUuCaicW0lk6I2aZ/UI-Design?node-id=6562-57240

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/social_sign_in/social_sign_in_cubit.dart';
import 'package:openvine/blocs/welcome/welcome_bloc.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/features/guest_classics/guest_classics_entry.dart';
import 'package:openvine/features/guest_classics/guest_classics_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/startup_performance_provider.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/routes/account_deletion_recovery_routes.dart';
import 'package:openvine/router/routes/auth_routes.dart';
import 'package:openvine/screens/minor_account_review_screen.dart';
import 'package:openvine/services/auth/account_activation_coordinator.dart';
import 'package:openvine/services/auth_service.dart' hide UserProfile;
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/widgets/auth/auth_hero_section.dart';
import 'package:openvine/widgets/auth/social_sign_in_buttons.dart';
import 'package:openvine/widgets/error_message.dart';
import 'package:openvine/widgets/recovery_support_button.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:url_launcher/url_launcher.dart';

/// Welcome screen — Page that provides [WelcomeBloc] and auth state.
class WelcomeScreen extends ConsumerWidget {
  /// Route name for this screen.
  static const routeName = 'welcome';

  /// Path for this route.
  static const String path = RoutePaths.welcome;

  /// Path for login options route.
  static const String loginOptionsPath = RoutePaths.welcomeLoginOptions;

  /// Path segment of the create account child route.
  static const createAccountSegment = 'create-account';

  /// Path segment of the sign-in child route.
  static const loginOptionsSegment = 'login-options';

  /// Path for create account route.
  static const createAccountPath = '$path/$createAccountSegment';

  /// Path for reset password route.
  static const String resetPasswordPath = RoutePaths.welcomeResetPassword;

  /// Build a login-options path with optional recovery context prefilled.
  static String loginOptionsPathWithRecovery({String? email, String? error}) {
    final queryParameters = <String, String>{};

    if (email != null && email.isNotEmpty) {
      queryParameters[AuthQueryParameters.email] = email;
    }
    if (error != null && error.isNotEmpty) {
      queryParameters[AuthQueryParameters.error] = error;
    }

    return Uri(
      path: loginOptionsPath,
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
    ).toString();
  }

  /// Only ordinary first launch uses this entry. Protected-link redirects and
  /// recovery flows retain the plain welcome route.
  static const guestEntryPath = '$path?guestClassics=1';

  const WelcomeScreen({
    this.initialSelectedPubkeyHex,
    this.guestEntry = false,
    super.key,
  });

  final bool guestEntry;

  /// Optional pubkey to pre-select on the welcome screen.
  final String? initialSelectedPubkeyHex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(currentAuthStateProvider);
    final authService = ref.watch(authServiceProvider);
    final db = ref.watch(databaseProvider);
    final preferences = ref.watch(sharedPreferencesProvider);
    final deletionPendingPubkeyHex = ref
        .watch(submittedAccountDeletionAttemptProvider)
        ?.pubkeyHex;

    final isAuthLoading =
        authState == AuthState.checking ||
        authState == AuthState.authenticating;

    return SocialSignInScope(
      child: BlocProvider(
        create: (_) =>
            WelcomeBloc(
              userProfilesDao: db.userProfilesDao,
              authService: authService,
              activationGate: AccountActivationCoordinator.forPreferences(
                preferences,
              ),
              deletionPendingPubkeyHex: deletionPendingPubkeyHex,
            )..add(
              WelcomeStarted(
                initialSelectedPubkeyHex: initialSelectedPubkeyHex,
              ),
            ),
        child: _WelcomeView(
          isAuthLoading: isAuthLoading,
          guestEntry:
              guestEntry &&
              initialSelectedPubkeyHex == null &&
              authState == AuthState.unauthenticated &&
              deletionPendingPubkeyHex == null &&
              authService.lastError == null &&
              ref.watch(guestClassicsBaseProvider) != null,
          cleanupRequired:
              authService.lastFailureReason ==
              AuthFailureReason.accountCleanupFailed,
          lastError:
              authService.lastFailureReason ==
                  AuthFailureReason.accountCleanupFailed
              ? context.l10n.authAccountCleanupFailed
              : authService.lastError,
        ),
      ),
    );
  }
}

/// Welcome screen — View that consumes [WelcomeBloc] state.
class _WelcomeView extends ConsumerWidget {
  const _WelcomeView({
    required this.isAuthLoading,
    required this.guestEntry,
    required this.lastError,
    required this.cleanupRequired,
  });

  final bool guestEntry;
  final bool cleanupRequired;

  /// Whether the global auth state is in a loading state.
  final bool isAuthLoading;

  /// Auth service error to display, if any.
  final String? lastError;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final guestLoader = guestEntry
        ? ref.watch(guestClassicsManifestProvider)
        : null;
    final guestObserver = guestEntry
        ? ref.watch(guestClassicsObserverProvider)
        : null;
    return BlocConsumer<WelcomeBloc, WelcomeState>(
      listenWhen: (prev, current) =>
          current.status == WelcomeStatus.navigatingToLoginOptions ||
          current.status == WelcomeStatus.navigatingToCreateAccount ||
          current.status == WelcomeStatus.navigatingToAccountDeletionRecovery ||
          current.status == WelcomeStatus.error ||
          current.status == WelcomeStatus.sessionExpired ||
          current.status == WelcomeStatus.accountRestoreFailed ||
          current.status == WelcomeStatus.accountCleanupFailed,
      listener: (context, state) {
        switch (state.status) {
          case WelcomeStatus.navigatingToCreateAccount:
            runDetached(
              const CreateAccountRouteData().push<void>(context),
              'open account creation',
              logName: 'WelcomeScreen',
              category: LogCategory.auth,
            );
          case WelcomeStatus.navigatingToLoginOptions:
            runDetached(
              const LoginOptionsRouteData().push<void>(context),
              'open sign-in options',
              logName: 'WelcomeScreen',
              category: LogCategory.auth,
            );
          case WelcomeStatus.navigatingToAccountDeletionRecovery:
            const AccountDeletionRecoveryRouteData().go(context);
          case WelcomeStatus.sessionExpired:
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(context.l10n.authSessionExpired),
                backgroundColor: VineTheme.error,
              ),
            );
          case WelcomeStatus.accountRestoreFailed:
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(context.l10n.authAccountRestoreFailed),
                backgroundColor: VineTheme.error,
              ),
            );
          case WelcomeStatus.accountCleanupFailed:
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(context.l10n.authAccountCleanupFailed),
                backgroundColor: VineTheme.error,
              ),
            );
          case WelcomeStatus.error:
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(context.l10n.authSignInFailed),
                backgroundColor: VineTheme.error,
              ),
            );
          default:
            break;
        }
      },
      builder: (context, state) {
        if (state.status == WelcomeStatus.loaded) {
          ref.read(startupPerformanceServiceProvider).markAuthShellReady();
        }

        final isLoading = isAuthLoading || state.isAccepting;
        final socialSignInBusy = context.select(
          (SocialSignInCubit cubit) => cubit.state.isBusy,
        );

        final isReturningUser = state.hasReturningUsers;
        Widget welcome(VoidCallback? openClassics) => Scaffold(
          backgroundColor: isReturningUser
              ? context.vineColors.nav
              : context.vineColors.background,
          appBar: isReturningUser
              ? DiVineAppBar(
                  title: '',
                  leadingIcon: SvgIconSource(DivineIconName.x.assetPath),
                  leadingActionSemanticLabel: context.l10n.commonClose,
                  onLeadingPressed: () {
                    // Closing signs an account in, which must not race a
                    // sign-in already under way.
                    if (isLoading || socialSignInBusy) return;
                    final bloc = context.read<WelcomeBloc>();
                    // If a specific account was pre-selected (account-switcher
                    // flow), cancel the switch and restore the previous account.
                    // Otherwise, sign back in with the default selected account.
                    if (bloc.state.selectedPubkeyHex != null) {
                      bloc.add(const WelcomeCancelSwitchRequested());
                    } else {
                      bloc.add(const WelcomeLogBackInRequested());
                    }
                  },
                )
              : null,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: isReturningUser
                  ? _ReturningUserLayout(
                      state: state,
                      isLoading: isLoading,
                      lastError: lastError,
                      cleanupRequired:
                          cleanupRequired ||
                          state.status == WelcomeStatus.accountCleanupFailed,
                    )
                  : _NewUserLayout(
                      openClassics: openClassics,
                      isLoading: isLoading,
                      lastError: lastError,
                      cleanupRequired:
                          cleanupRequired ||
                          state.status == WelcomeStatus.accountCleanupFailed,
                    ),
            ),
          ),
        );
        if (guestLoader != null &&
            state.status == WelcomeStatus.loaded &&
            !isReturningUser &&
            !state.hasRecoveryAnchor &&
            !cleanupRequired &&
            ModalRoute.isCurrentOf(context) == true) {
          return GuestClassicsEntry(
            acceptTerms: () => ref.read(authServiceProvider).acceptTerms(),
            load: guestLoader,
            now: DateTime.now,
            onObservation: guestObserver,
            welcome: welcome,
          );
        }
        return welcome(null);
      },
    );
  }
}

/// Default layout for new users — AuthHeroSection with create/login buttons.
class _NewUserLayout extends StatelessWidget {
  const _NewUserLayout({
    required this.openClassics,
    required this.isLoading,
    required this.lastError,
    required this.cleanupRequired,
  });

  final VoidCallback? openClassics;
  final bool cleanupRequired;

  final bool isLoading;
  final String? lastError;

  @override
  Widget build(BuildContext context) {
    final socialSignInBusy = context.select(
      (SocialSignInCubit cubit) => cubit.state.isBusy,
    );
    final content = Column(
      children: [
        Expanded(
          child: openClassics == null
              ? const _FittedHero()
              : const Center(child: AuthHeroSection()),
        ),
        const SizedBox(height: 16),

        if (lastError != null) ...[
          ErrorMessage(message: lastError),
          const SizedBox(height: 16),
        ],

        if (cleanupRequired) ...[
          const RecoverySupportButton(),
          const SizedBox(height: 16),
        ],

        if (!isLoading) ...[
          Text(
            context.l10n.authMinAgeNotice,
            textAlign: TextAlign.center,
            style: VineTheme.bodyMediumFont(
              color: context.vineColors.primaryText,
            ),
          ),
          const SizedBox(height: 8),
          const _Under16Choices(),
          const SizedBox(height: 16),
          const _TermsNotice(),
          const SizedBox(height: 20),
          if (openClassics != null) ...[
            DivineButton(
              label: context.l10n.authWatchClassicsAsGuest,
              expanded: true,
              maxLines: 2,
              onPressed: socialSignInBusy ? null : openClassics,
            ),
            const SizedBox(height: 12),
          ],
          const SocialSignInButtons(),
          DivineButton(
            label: context.l10n.authCreateNewAccount,
            expanded: true,
            semanticIdentifier: SemanticIds.authCreateAccountButton,
            onPressed: socialSignInBusy
                ? null
                : () => context.read<WelcomeBloc>().add(
                    const WelcomeCreateAccountRequested(),
                  ),
          ),
          const SizedBox(height: 12),
          DivineButton(
            label: context.l10n.authSignInDifferentAccount,
            expanded: true,
            type: .secondary,
            semanticIdentifier: SemanticIds.authSignInButton,
            onPressed: socialSignInBusy
                ? null
                : () => context.read<WelcomeBloc>().add(
                    const WelcomeLoginOptionsRequested(),
                  ),
          ),
        ],

        const SizedBox(height: 32),
      ],
    );
    // Fills the screen while everything fits; scrolls when the actions alone
    // do not, such as at large text on a small phone.
    return CustomScrollView(
      slivers: [
        SliverFillRemaining(hasScrollBody: false, child: content),
      ],
    );
  }
}

/// The hero at full width, scaled down only when the buttons below leave it
/// less height than it needs: a small phone, a long headline, or the Google
/// and Apple buttons. Where it fits it renders unscaled.
class _FittedHero extends StatelessWidget {
  const _FittedHero();

  /// The height the hero claims when the actions overflow. The scroll view
  /// sizes the column from intrinsic heights, which the LayoutBuilder below
  /// cannot report, so the hero reports this instead.
  static const double _minHeight = 120;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _minHeight,
      child: LayoutBuilder(
        builder: (context, constraints) => Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: constraints.maxWidth,
              child: const AuthHeroSection(),
            ),
          ),
        ),
      ),
    );
  }
}

/// Returning-user layout with profile info and log back in button.
class _ReturningUserLayout extends StatelessWidget {
  const _ReturningUserLayout({
    required this.state,
    required this.isLoading,
    required this.lastError,
    required this.cleanupRequired,
  });

  final bool cleanupRequired;
  final WelcomeState state;
  final bool isLoading;
  final String? lastError;

  @override
  Widget build(BuildContext context) {
    final account = state.selectedAccount;
    if (account == null) return const SizedBox.shrink();
    final socialSignInBusy = context.select(
      (SocialSignInCubit cubit) => cubit.state.isBusy,
    );
    final displayName =
        account.profile?.bestDisplayName ??
        UserProfile.defaultDisplayNameFor(account.pubkeyHex);

    return CustomScrollView(
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Column(
            children: [
              // Profile section
              _ReturningUserProfile(
                pubkeyHex: account.pubkeyHex,
                profile: account.profile,
              ),

              // Session-recovery banner: visible when sign-out left an anchor
              // so the welcome screen can explain where local drafts/clips
              // live before the user confirms a sign-in.
              if (state.hasRecoveryAnchor)
                _CrossAccountRecoveryBanner(
                  isSelectedAccountAnchor:
                      account.pubkeyHex == state.recoveryAnchorPubkeyHex,
                ),

              const Spacer(),

              if (lastError != null) ...[
                ErrorMessage(message: lastError),
                const SizedBox(height: 16),
              ],

              if (cleanupRequired) ...[
                const RecoverySupportButton(),
                const SizedBox(height: 16),
              ],

              const _TermsNotice(),

              const SizedBox(height: 20),

              // Continue with the selected local account.
              DivineButton(
                label: context.l10n.authContinueAs(displayName),
                isLoading: isLoading,
                expanded: true,
                semanticIdentifier: SemanticIds.authContinueAsButton,
                onPressed: socialSignInBusy
                    ? null
                    : () => context.read<WelcomeBloc>().add(
                        const WelcomeLogBackInRequested(),
                      ),
              ),

              const SizedBox(height: 12),

              // Sign in to another account with Apple or Google.
              SocialSignInButtons(enabled: !isLoading),

              // Login with another account.
              DivineButton(
                label: context.l10n.authUseAnotherAccount,
                expanded: true,
                type: .secondary,
                semanticIdentifier: SemanticIds.authUseAnotherAccountButton,
                onPressed: isLoading || socialSignInBusy
                    ? null
                    : () => context.read<WelcomeBloc>().add(
                        const WelcomeLoginOptionsRequested(),
                      ),
              ),

              const SizedBox(height: 12),

              // Create a separate account.
              DivineButton(
                label: context.l10n.authCreateNewAccountShort,
                expanded: true,
                type: .secondary,
                semanticIdentifier: SemanticIds.authCreateAccountButton,
                onPressed: isLoading || socialSignInBusy
                    ? null
                    : () => context.read<WelcomeBloc>().add(
                        const WelcomeCreateAccountRequested(),
                      ),
              ),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ],
    );
  }
}

/// Contextual banner shown when sign-out left a session-recovery anchor.
///
/// When [isSelectedAccountAnchor] is true the selected account IS the anchor
/// account (the safe default), so the banner reassures the user that their
/// local drafts/clips belong here. When false, the user has explicitly switched
/// the dropdown to a different account, and the banner warns that those
/// drafts/clips will be hidden after sign-in.
class _CrossAccountRecoveryBanner extends StatefulWidget {
  const _CrossAccountRecoveryBanner({required this.isSelectedAccountAnchor});

  final bool isSelectedAccountAnchor;

  @override
  State<_CrossAccountRecoveryBanner> createState() =>
      _CrossAccountRecoveryBannerState();
}

class _CrossAccountRecoveryBannerState
    extends State<_CrossAccountRecoveryBanner> {
  String? _announcedMessage;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final message = _message(context);
    if (_announcedMessage == message) return;
    _announcedMessage = message;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      runDetached(
        SemanticsService.sendAnnouncement(
          View.of(context),
          message,
          Directionality.of(context),
        ),
        'announce account recovery state',
        logName: 'WelcomeScreen',
        category: LogCategory.auth,
      );
    });
  }

  String _message(BuildContext context) {
    return widget.isSelectedAccountAnchor
        ? context.l10n.authRecoveryDraftsOwner
        : context.l10n.authRecoveryOtherAccountWarning;
  }

  @override
  Widget build(BuildContext context) {
    final message = _message(context);
    final chip = context.vineColors.accentChipYellow;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: chip.container,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          spacing: 8,
          children: [
            ExcludeSemantics(
              child: DivineIcon(
                icon: DivineIconName.warningCircle,
                size: 16,
                color: chip.onContainer,
              ),
            ),
            Expanded(
              child: Text(
                message,
                style: VineTheme.bodySmallFont(color: chip.onContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Displays the returning user's avatar, display name, identifier, and auth
/// source badge.
class _ReturningUserProfile extends StatelessWidget {
  const _ReturningUserProfile({required this.pubkeyHex, required this.profile});

  final String pubkeyHex;
  final UserProfile? profile;

  @override
  Widget build(BuildContext context) {
    final displayName =
        profile?.bestDisplayName ??
        UserProfile.defaultDisplayNameFor(pubkeyHex);

    final identifier =
        profile?.shortDisplayNip05 ?? NostrKeyUtils.truncateNpub(pubkeyHex);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _AvatarWithSwitchButton(
          imageUrl: profile?.picture,
          displayName: displayName,
          pubkeyHex: pubkeyHex,
        ),
        const SizedBox(height: 16),
        Text(
          displayName,
          style: VineTheme.headlineSmallFont(
            color: context.vineColors.onSurface,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        Text(
          identifier,
          style: VineTheme.bodyMediumFont(
            color: context.vineColors.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _AvatarWithSwitchButton extends StatelessWidget {
  const _AvatarWithSwitchButton({
    required this.imageUrl,
    required this.displayName,
    required this.pubkeyHex,
  });

  final String? imageUrl;
  final String displayName;
  final String pubkeyHex;

  static const double _avatarSize = 144;

  @override
  Widget build(BuildContext context) {
    return UserAvatar(
      imageUrl: imageUrl,
      name: displayName,
      placeholderSeed: pubkeyHex,
      size: _avatarSize,
    );
  }
}

/// Passive terms notice text with clickable links.
class _TermsNotice extends StatefulWidget {
  const _TermsNotice();

  @override
  State<_TermsNotice> createState() => _TermsNoticeState();
}

class _TermsNoticeState extends State<_TermsNotice> {
  late final TapGestureRecognizer _termsRecognizer;
  late final TapGestureRecognizer _privacyRecognizer;
  late final TapGestureRecognizer _safetyRecognizer;
  late final TapGestureRecognizer _ageAuthorizationRecognizer;

  Future<void> _openUrl(String urlString) async {
    final uri = Uri.parse(urlString);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  void initState() {
    super.initState();
    _termsRecognizer = TapGestureRecognizer()
      ..onTap = () => _openUrl('https://divine.video/terms');
    _privacyRecognizer = TapGestureRecognizer()
      ..onTap = () => _openUrl('https://divine.video/privacy');
    _safetyRecognizer = TapGestureRecognizer()
      ..onTap = () => _openUrl('https://divine.video/safety');
    _ageAuthorizationRecognizer = TapGestureRecognizer()
      ..onTap = () => context.push(MinorAccountReviewScreen.pathFor());
  }

  @override
  void dispose() {
    _termsRecognizer.dispose();
    _privacyRecognizer.dispose();
    _safetyRecognizer.dispose();
    _ageAuthorizationRecognizer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final linkStyle = TextStyle(
      color: context.vineColors.primaryText,
      decoration: TextDecoration.underline,
      decorationColor: context.vineColors.accentPositive,
    );

    return RichText(
      textAlign: TextAlign.center,
      textScaler: MediaQuery.textScalerOf(context),
      text: TextSpan(
        style: VineTheme.bodySmallFont(color: context.vineColors.secondaryText),
        children: [
          TextSpan(text: context.l10n.authTermsPrefix),
          TextSpan(
            text: context.l10n.authTermsAgeAuthorizationCta,
            style: linkStyle,
            recognizer: _ageAuthorizationRecognizer,
          ),
          TextSpan(text: context.l10n.authTermsAfterAgeAuthorization),
          TextSpan(
            text: context.l10n.authTermsOfService,
            style: linkStyle,
            recognizer: _termsRecognizer,
          ),
          const TextSpan(text: ', '),
          TextSpan(
            text: context.l10n.authPrivacyPolicy,
            style: linkStyle,
            recognizer: _privacyRecognizer,
          ),
          TextSpan(text: context.l10n.authTermsAnd),
          TextSpan(
            text: context.l10n.authSafetyStandards,
            style: linkStyle,
            recognizer: _safetyRecognizer,
          ),
          const TextSpan(text: '.'),
        ],
      ),
    );
  }
}

/// Inline link that lets under-16 users discover the family-guidance flow.
///
/// Renders "Not 16 yet? That's OK." in white, followed by the tappable
/// "Here are your choices." call-to-action in `accentPositive`.
class _Under16Choices extends StatefulWidget {
  const _Under16Choices();

  @override
  State<_Under16Choices> createState() => _Under16ChoicesState();
}

class _Under16ChoicesState extends State<_Under16Choices> {
  late final TapGestureRecognizer _ctaRecognizer;

  @override
  void initState() {
    super.initState();
    _ctaRecognizer = TapGestureRecognizer()
      ..onTap = () => context.push(MinorAccountReviewScreen.pathFor());
  }

  @override
  void dispose() {
    _ctaRecognizer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label:
          context.l10n.authUnder16Prefix + context.l10n.authUnder16ChoicesCta,
      child: RichText(
        textAlign: TextAlign.center,
        textScaler: MediaQuery.textScalerOf(context),
        text: TextSpan(
          style: VineTheme.bodyMediumFont(
            color: context.vineColors.primaryText,
          ),
          children: [
            TextSpan(text: context.l10n.authUnder16Prefix),
            TextSpan(
              text: context.l10n.authUnder16ChoicesCta,
              style: VineTheme.bodyMediumFont(
                color: context.vineColors.accentPositive,
              ),
              recognizer: _ctaRecognizer,
            ),
          ],
        ),
      ),
    );
  }
}
