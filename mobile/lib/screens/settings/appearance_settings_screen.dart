import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/features/appearance/bloc/appearance_cubit.dart';
import 'package:openvine/features/appearance/bloc/text_size_cubit.dart';
import 'package:openvine/features/appearance/models/appearance_mode.dart';
import 'package:openvine/features/appearance/models/text_size.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/settings/search/settings_search_item.dart';
import 'package:openvine/screens/settings/search/settings_search_target.dart';
import 'package:openvine/widgets/rounded_content_panel.dart';

class AppearanceSettingsScreen extends StatelessWidget {
  static const routeName = 'appearance-settings';
  static const String path = RoutePaths.appearanceSettings;

  const AppearanceSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.vineColors.nav,
      appBar: DiVineAppBar(
        title: context.l10n.appearanceSettingsTitle,
        showBackButton: true,
        onBackPressed: context.pop,
      ),
      body: RoundedContentPanel(
        child: BlocBuilder<AppearanceCubit, AppearanceMode>(
          builder: (context, mode) => SettingsSearchList(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                child: Text(
                  context.l10n.appearanceSettingsSubtitle,
                  style: VineTheme.bodyMediumFont(
                    color: context.vineColors.secondaryText,
                  ),
                ),
              ),
              SettingsSearchTarget(
                id: SettingsSearchItem.appearanceSettingsSystem.name,
                child: _ModeTile(
                  title: SettingsSearchItem.appearanceSettingsSystem.title(
                    context.l10n,
                  ),
                  value: AppearanceMode.system,
                  selected: mode,
                ),
              ),
              SettingsSearchTarget(
                id: SettingsSearchItem.appearanceSettingsLight.name,
                child: _ModeTile(
                  title: SettingsSearchItem.appearanceSettingsLight.title(
                    context.l10n,
                  ),
                  value: AppearanceMode.light,
                  selected: mode,
                ),
              ),
              SettingsSearchTarget(
                id: SettingsSearchItem.appearanceSettingsDark.name,
                child: _ModeTile(
                  title: SettingsSearchItem.appearanceSettingsDark.title(
                    context.l10n,
                  ),
                  value: AppearanceMode.dark,
                  selected: mode,
                ),
              ),
              SettingsSearchTarget(
                id: SettingsSearchItem.appearanceSettingsTextSize.name,
                child: const _TextSizeSection(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.title,
    required this.value,
    required this.selected,
  });

  final String title;
  final AppearanceMode value;
  final AppearanceMode selected;

  @override
  Widget build(BuildContext context) {
    return DivineSelectableRow(
      title: title,
      isSelected: value == selected,
      onTap: () => context.read<AppearanceCubit>().setMode(value),
    );
  }
}

class _TextSizeSection extends StatelessWidget {
  const _TextSizeSection();

  @override
  Widget build(BuildContext context) {
    final selected = context.watch<TextSizeCubit>().state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DivineSectionHeader(
          SettingsSearchItem.appearanceSettingsTextSize.title(context.l10n),
        ),
        for (final size in TextSize.values)
          _TextSizeTile(size: size, isSelected: size == selected),
      ],
    );
  }
}

/// One text size, drawn at that size so it previews what tapping it does.
class _TextSizeTile extends StatelessWidget {
  const _TextSizeTile({required this.size, required this.isSelected});

  final TextSize size;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scaleFactor = size.scaleFactor;
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        // The view still reports the device's own size, which the size chosen
        // here has replaced everywhere else.
        textScaler: scaleFactor == null
            ? MediaQueryData.fromView(View.of(context)).textScaler
            : TextScaler.linear(scaleFactor),
      ),
      child: DivineSelectableRow(
        title: switch (size) {
          TextSize.system => l10n.appearanceSettingsSystem,
          TextSize.small => l10n.appearanceSettingsTextSizeSmall,
          TextSize.medium => l10n.appearanceSettingsTextSizeMedium,
          TextSize.large => l10n.appearanceSettingsTextSizeLarge,
          TextSize.extraLarge => l10n.appearanceSettingsTextSizeExtraLarge,
        },
        subtitle: size == TextSize.system
            ? l10n.appearanceSettingsTextSizeSystemSubtitle
            : null,
        isSelected: isSelected,
        onTap: () => context.read<TextSizeCubit>().setSize(size),
      ),
    );
  }
}
