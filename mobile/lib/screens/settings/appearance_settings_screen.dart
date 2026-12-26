import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/features/appearance/bloc/appearance_cubit.dart';
import 'package:openvine/features/appearance/models/appearance_mode.dart';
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
