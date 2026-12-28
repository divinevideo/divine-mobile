// ABOUTME: VerifiedAccountsRow — displays verified linked-account chips under
// ABOUTME: an optional "Linked accounts" heading on a profile.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/profile/verified_account_chip.dart';
import 'package:profile_repository/profile_repository.dart';

/// Horizontally scrolling row of [VerifiedAccountChip]s for a profile's
/// verified identity claims, optionally grouped under a "Linked accounts"
/// heading.
///
/// Renders nothing when [claims] is empty.
class VerifiedAccountsRow extends StatelessWidget {
  /// Creates a [VerifiedAccountsRow] for [claims].
  const VerifiedAccountsRow({
    required this.claims,
    this.padding = EdgeInsets.zero,
    this.center = false,
    this.showHeading = false,
    super.key,
  });

  /// The verified claims to render. Each becomes one [VerifiedAccountChip].
  final List<IdentityClaim> claims;

  /// Padding around the horizontally scrolling chip row.
  final EdgeInsetsGeometry padding;

  /// Whether to center the scroll view (and optional heading) in its parent.
  final bool center;

  /// Whether to display the "Linked accounts" label above the chips.
  final bool showHeading;

  @override
  Widget build(BuildContext context) {
    if (claims.isEmpty) return const SizedBox.shrink();
    final row = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(
        spacing: 8,
        children: [for (final c in claims) VerifiedAccountChip(claim: c)],
      ),
    );
    final alignedRow = center ? Center(child: row) : row;
    if (!showHeading) return alignedRow;

    final resolvedPadding = padding.resolve(Directionality.of(context));
    final headingPadding = EdgeInsets.only(
      left: resolvedPadding.left,
      right: resolvedPadding.right,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: center
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Padding(
          padding: headingPadding,
          child: Semantics(
            header: true,
            child: Text(
              context.l10n.profileLinkedAccountsHeading,
              style: VineTheme.labelSmallFont(
                color: context.vineColors.mutedText,
              ),
            ),
          ),
        ),
        alignedRow,
      ],
    );
  }
}
