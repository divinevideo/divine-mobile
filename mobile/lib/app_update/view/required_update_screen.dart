import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/app_update/bloc/app_update_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/support_contact_action.dart';
import 'package:unified_logger/unified_logger.dart';

/// Takes the place of the whole app while the installed version is too old to
/// keep running.
///
/// It has no way back into the app. It leaves by updating, or by itself once
/// the requirement is lifted.
class RequiredUpdateScreen extends StatefulWidget {
  /// Creates a [RequiredUpdateScreen].
  const RequiredUpdateScreen({required this.hasUpdate, super.key});

  /// Whether there is an update for this device. Without one, the screen says
  /// so and that deleting the app would lose drafts and clips.
  final bool hasUpdate;

  @override
  State<RequiredUpdateScreen> createState() => _RequiredUpdateScreenState();
}

class _RequiredUpdateScreenState extends State<RequiredUpdateScreen> {
  @override
  void initState() {
    super.initState();
    // It can replace a screen the user was on, which moves no focus.
    WidgetsBinding.instance.addPostFrameCallback((_) => _announce());
  }

  @override
  void didUpdateWidget(RequiredUpdateScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // An update that turns up changes what the person can do.
    if (widget.hasUpdate != oldWidget.hasUpdate) _announce();
  }

  String _title(AppLocalizations l10n) => widget.hasUpdate
      ? l10n.requiredUpdateTitle
      : l10n.requiredUpdateUnavailableTitle;

  void _announce() {
    if (!mounted) return;
    runDetached(
      SemanticsService.sendAnnouncement(
        View.of(context),
        _title(context.l10n),
        Directionality.of(context),
      ),
      'announce the required update',
      logName: 'RequiredUpdateScreen',
      category: LogCategory.ui,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const ExcludeSemantics(
                    child: DivineSticker(sticker: DivineStickerName.alert),
                  ),
                  const SizedBox(height: 24),
                  Semantics(
                    header: true,
                    child: Text(
                      _title(l10n),
                      textAlign: TextAlign.center,
                      style: VineTheme.headlineSmallFont(
                        color: colors.primaryText,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.hasUpdate
                        ? l10n.requiredUpdateBody
                        : l10n.requiredUpdateUnavailableBody,
                    textAlign: TextAlign.center,
                    style: VineTheme.bodyLargeFont(color: colors.secondaryText),
                  ),
                  const SizedBox(height: 32),
                  DivineButton(
                    label: l10n.updateAction,
                    // Announces it as a button, not only as text.
                    semanticLabel: l10n.updateAction,
                    expanded: true,
                    maxLines: 2,
                    onPressed: () => context.read<AppUpdateBloc>().add(
                      const AppUpdateStartRequested(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SupportContactAction(
                    builder: (context, isOpening, openSupport) => DivineButton(
                      label: l10n.authContactSupport,
                      semanticLabel: l10n.authContactSupport,
                      type: DivineButtonType.link,
                      expanded: true,
                      maxLines: 2,
                      isLoading: isOpening,
                      onPressed: openSupport,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
