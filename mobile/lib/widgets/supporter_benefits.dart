// ABOUTME: The three things a Divine Supporter membership pays for, shared by
// ABOUTME: the supporter settings screen and the profile's supporter lightbox.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:openvine/l10n/l10n.dart';

/// What a supporter membership pays for, as three icons with a line each.
class SupporterBenefits extends StatelessWidget {
  const SupporterBenefits({this.labelStyle, this.badgeColor, super.key});

  /// Style of the lines. Defaults to medium body text in the primary color.
  final TextStyle? labelStyle;

  /// Fill behind the icons. Defaults to the icon button fill.
  final Color? badgeColor;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        _SupporterBenefit(
          icon: DivineIconName.heart,
          label: l10n.supporterLightboxBenefitIndependent,
          labelStyle: labelStyle,
          badgeColor: badgeColor,
        ),
        _SupporterBenefit(
          icon: DivineIconName.users,
          label: l10n.supporterLightboxBenefitFeatures,
          labelStyle: labelStyle,
          badgeColor: badgeColor,
        ),
        _SupporterBenefit(
          icon: DivineIconName.paintBrush,
          label: l10n.supporterLightboxBenefitCommunity,
          labelStyle: labelStyle,
          badgeColor: badgeColor,
        ),
      ],
    );
  }
}

class _SupporterBenefit extends StatelessWidget {
  const _SupporterBenefit({
    required this.icon,
    required this.label,
    required this.labelStyle,
    required this.badgeColor,
  });

  final DivineIconName icon;
  final String label;
  final TextStyle? labelStyle;

  final Color? badgeColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return Expanded(
      child: MergeSemantics(
        child: Column(
          spacing: 12,
          children: [
            SupporterIconBadge(icon, color: badgeColor),
            Text(
              label,
              textAlign: TextAlign.center,
              style:
                  labelStyle ??
                  VineTheme.bodyMediumFont(color: colors.primaryText),
            ),
          ],
        ),
      ),
    );
  }
}

/// An icon in the filled circle the supporter view's benefits share.
class SupporterIconBadge extends StatelessWidget {
  const SupporterIconBadge(this.icon, {this.color, super.key});

  final DivineIconName icon;

  /// Fill of the circle. Defaults to the icon button fill.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color ?? colors.iconButton,
        shape: BoxShape.circle,
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: DivineIcon(icon: icon, color: colors.accentBrand),
      ),
    );
  }
}
