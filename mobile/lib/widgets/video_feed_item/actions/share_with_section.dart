part of 'share_action_button.dart';

/// Placeholder rows shown (skeletonized) while the real contacts load, so the
/// shimmer has the same avatar + name shape it dissolves into — instead of a
/// spinner that pops. See #5391.
final List<ShareableUser> _skeletonContacts = List.generate(
  6,
  (_) => const ShareableUser(pubkey: '', displayName: 'Username'),
);
const ShareableUser _skeletonContact = ShareableUser(
  pubkey: '',
  displayName: 'Username',
);

// ---------------------------------------------------------------------------
// "Share with" horizontal contact row
// ---------------------------------------------------------------------------

class _ShareWithSection extends StatelessWidget {
  const _ShareWithSection({
    required this.contacts,
    required this.contactsLoaded,
    required this.selectedPubkeys,
    required this.onFindPeople,
    required this.onContactTapped,
    required this.onContactLongPressed,
    required this.disabledPubkeys,
    required this.isSending,
    required this.tapSends,
  });

  final List<ShareableUser> contacts;
  final bool contactsLoaded;
  final Set<String> disabledPubkeys;
  final bool isSending;

  /// Whether tapping a contact sends the video straight to them, rather than
  /// toggling them in an in-progress selection.
  final bool tapSends;
  final Set<String> selectedPubkeys;
  final VoidCallback onFindPeople;
  final ValueChanged<ShareableUser> onContactTapped;
  final ValueChanged<ShareableUser> onContactLongPressed;

  static const double _itemWidth = 72;
  static const double _avatarSize = 48;
  static const double _avatarRadius = _avatarSize * 0.286;
  static const double _rowHeight = 90;

  @override
  Widget build(BuildContext context) {
    // While loading, render placeholder rows so the shimmer matches the real
    // avatar + name layout it will dissolve into.
    final displayContacts = contactsLoaded ? contacts : _skeletonContacts;
    final showGestureHint =
        tapSends &&
        contacts.any(
          (user) =>
              user.hasVisibleIdentity && !disabledPubkeys.contains(user.pubkey),
        );

    return Semantics(
      identifier: SemanticIds.shareWithSection,
      child: Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    context.l10n.shareWithTitle,
                    style: TextStyle(
                      color: context.vineColors.primaryText,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (showGestureHint)
                    Text(
                      context.l10n.shareRecipientGestureHint,
                      style: VineTheme.bodySmallFont(
                        color: context.vineColors.secondaryText,
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(
              height: _rowHeight,
              // Skeleton contacts shimmer, then dissolve into the real list when
              // it loads (enableSwitchAnimation), instead of a spinner that pops.
              child: IdentitySkeletonizer(
                isLoading: !contactsLoaded,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  // +1 for the always-present "Find people" entry.
                  itemCount: displayContacts.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      // Keep "Find people" solid + tappable during the shimmer.
                      return Skeleton.keep(
                        child: _FindPeopleItem(onTap: onFindPeople),
                      );
                    }

                    return _ShareContactSlot(
                      contact: displayContacts[index - 1],
                      index: index - 1,
                      contactsLoaded: contactsLoaded,
                      disabledPubkeys: disabledPubkeys,
                      selectedPubkeys: selectedPubkeys,
                      isSending: isSending,
                      tapSends: tapSends,
                      onTapped: onContactTapped,
                      onLongPressed: onContactLongPressed,
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The contact at [index] of a "Share with" row: the person, a placeholder
/// while they load, or an empty slot when they can no longer be sent to.
class _ShareContactSlot extends StatelessWidget {
  const _ShareContactSlot({
    required this.contact,
    required this.index,
    required this.contactsLoaded,
    required this.disabledPubkeys,
    required this.selectedPubkeys,
    required this.isSending,
    required this.tapSends,
    required this.onTapped,
    required this.onLongPressed,
  });

  final ShareableUser contact;
  final int index;
  final bool contactsLoaded;
  final Set<String> disabledPubkeys;
  final Set<String> selectedPubkeys;
  final bool isSending;
  final bool tapSends;
  final ValueChanged<ShareableUser> onTapped;
  final ValueChanged<ShareableUser> onLongPressed;

  @override
  Widget build(BuildContext context) {
    final isPendingIdentity = !contactsLoaded || !contact.hasVisibleIdentity;
    if (isPendingIdentity && disabledPubkeys.contains(contact.pubkey)) {
      return const SizedBox(width: _ShareWithSection._itemWidth);
    }
    if (isPendingIdentity) {
      // Placeholder bone — not interactive, excluded from a11y.
      return IgnorePointer(
        child: ExcludeSemantics(
          child: IdentitySkeletonizer(
            isLoading: true,
            child: _ContactItem(
              user: _skeletonContact,
              isSelected: false,
              onTap: (_) {},
              enabled: false,
            ),
          ),
        ),
      );
    }

    return _ContactItem(
      user: contact,
      isSelected: selectedPubkeys.contains(contact.pubkey),
      enabled: !disabledPubkeys.contains(contact.pubkey) && !isSending,
      tapSends: tapSends,
      semanticIdentifier: SemanticIds.shareContact(index),
      onTap: onTapped,
      onLongPress: onLongPressed,
    );
  }
}

class _FindPeopleItem extends StatelessWidget {
  const _FindPeopleItem({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: context.l10n.shareFindPeople,
      child: InkWell(
        borderRadius: BorderRadius.circular(_ShareWithSection._avatarRadius),
        onTap: onTap,
        child: SizedBox(
          width: _ShareWithSection._itemWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Container(
                width: _ShareWithSection._avatarSize,
                height: _ShareWithSection._avatarSize,
                decoration: BoxDecoration(
                  color: VineTheme.vineGreen.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(
                    _ShareWithSection._avatarRadius,
                  ),
                ),
                child: Center(
                  child: DivineIcon(
                    icon: DivineIconName.search,
                    color: context.vineColors.accentPositive,
                  ),
                ),
              ),
              Text(
                context.l10n.shareFindPeopleMultiline,
                style: TextStyle(
                  color: context.vineColors.secondaryText,
                  fontSize: 11,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One contact in the "Share with" row.
///
/// The row is a DM send target — a tap sends the video to this person, and a
/// long-press selects them to add a message or more recipients — so it
/// resolves its peer through the same chain the inbox rows use, and hands the
/// *resolved* [ShareableUser] to [onTap] and [onLongPress] so the selection
/// chip, the screen-reader announcement and the success snackbar all name the
/// same account (#8421).
class _ContactItem extends ConsumerWidget {
  const _ContactItem({
    required this.user,
    required this.isSelected,
    required this.onTap,
    this.onLongPress,
    this.enabled = true,
    this.tapSends = false,
    this.semanticIdentifier,
  });

  final ShareableUser user;
  final bool isSelected;
  final bool enabled;
  final bool tapSends;
  final String? semanticIdentifier;
  final ValueChanged<ShareableUser> onTap;
  final ValueChanged<ShareableUser>? onLongPress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isVanished = ref.watch(profileVanishedProvider(user.pubkey));
    // `dmPeerName` rather than the `profile:`-shaped wrapper: a
    // [ShareableUser] already carries the step-4 value (it is built from
    // `UserProfile.bestDisplayName`), and it is NOT a `displayNameOverride` —
    // that step outranks moderation, which would let the moderation account's
    // own kind-0 name win over the shared label.
    final moderation = ref.watch(moderationPresentationProvider(user.pubkey));
    final displayName = dmPeerName(
      pubkeyHex: user.pubkey,
      isVanished: isVanished,
      moderation: moderation,
      labels: dmPeerLabels(context),
      profileName: user.displayName,
    );
    final avatar = dmPeerAvatar(
      isVanished: isVanished,
      moderation: moderation,
      pictureUrl: user.picture,
    );
    final resolved = ShareableUser(
      pubkey: user.pubkey,
      displayName: displayName,
      handle: dmPeerHandle(
        isVanished: isVanished,
        moderation: moderation,
        handle: user.handle,
      ),
      picture: avatar.imageUrl,
    );

    final longPress = onLongPress;
    final select = enabled && longPress != null
        ? () => longPress(resolved)
        : null;
    final opensComposer = tapSends && select != null;
    final isIOS = defaultTargetPlatform == TargetPlatform.iOS;
    return Semantics(
      // The iOS bridge retains old custom actions on reused nodes when the
      // new action list is empty. Recreate the node when the action changes.
      key: isIOS ? ValueKey(opensComposer) : null,
      identifier: semanticIdentifier,
      button: true,
      selected: isSelected,
      enabled: enabled,
      label: tapSends
          ? context.l10n.shareRecipientSendTo(displayName)
          : displayName,
      onLongPressHint: opensComposer ? context.l10n.shareMessageHint : null,
      // VoiceOver ignores long-press hint overrides.
      customSemanticsActions: opensComposer && isIOS
          ? {
              CustomSemanticsAction(label: context.l10n.shareMessageHint):
                  select,
            }
          : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(_ShareWithSection._avatarRadius),
        onTap: enabled ? () => onTap(resolved) : null,
        onLongPress: select,
        // The row's own label names the action, so the avatar and name
        // below would only repeat it to a screen reader.
        child: ExcludeSemantics(
          child: SizedBox(
            width: _ShareWithSection._itemWidth,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                Stack(
                  children: [
                    UserAvatar(
                      pubkey: user.pubkey,
                      imageUrl: avatar.imageUrl,
                      name: displayName,
                      size: _ShareWithSection._avatarSize,
                      contentOverride: avatar.contentOverride,
                    ),
                    if (isSelected)
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: const BoxDecoration(
                            color: VineTheme.vineGreen,
                            shape: BoxShape.circle,
                          ),
                          child: const DivineIcon(
                            icon: DivineIconName.check,
                            size: 14,
                            color: VineTheme.onPrimary,
                          ),
                        ),
                      ),
                  ],
                ),
                Text(
                  displayName,
                  style: TextStyle(
                    color: isSelected
                        ? context.vineColors.accentPositive
                        : context.vineColors.secondaryText,
                    fontSize: 11,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
