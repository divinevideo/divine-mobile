import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/settings_search/settings_search_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/settings/search/settings_search_availability.dart';
import 'package:openvine/screens/settings/search/settings_search_item.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:unified_logger/unified_logger.dart';

/// Adds local search to Settings, offering only items whose requirement holds.
class SettingsSearchBody extends ConsumerStatefulWidget {
  const SettingsSearchBody({
    required this.child,
    this.enabled = true,
    super.key,
  });
  final Widget child;

  /// When false, renders [child] alone, as the account-only Settings does.
  final bool enabled;

  @override
  ConsumerState<SettingsSearchBody> createState() => _SettingsSearchBodyState();
}

class _SettingsSearchBodyState extends ConsumerState<SettingsSearchBody> {
  bool _searching = false;

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    final available = _searching
        ? ref.watch(settingsSearchAvailabilityProvider)
        : const <SettingsSearchRequirement>{};
    return SettingsSearchView(
      entries: SettingsSearchItem.values
          .where((item) => available.contains(item.requirement))
          .map((item) => item.entry(context.l10n))
          .toList(),
      onSearchingChanged: (searching) {
        if (_searching != searching) setState(() => _searching = searching);
      },
      child: widget.child,
    );
  }
}

/// Search stays mounted while a result is pushed, preserving its query on back.
class SettingsSearchView extends StatefulWidget {
  const SettingsSearchView({
    required this.entries,
    required this.child,
    this.onSearchingChanged,
    super.key,
  });
  final ValueChanged<bool>? onSearchingChanged;
  final List<SettingsSearchEntry> entries;
  final Widget child;

  @override
  State<SettingsSearchView> createState() => _SettingsSearchViewState();
}

class _SettingsSearchViewState extends State<SettingsSearchView> {
  final _controller = TextEditingController();
  late final _cubit = SettingsSearchCubit()..updateEntries(widget.entries);

  @override
  void didUpdateWidget(SettingsSearchView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _cubit.updateEntries(widget.entries);
  }

  @override
  void dispose() {
    _controller.dispose();
    runDetached(
      _cubit.close(),
      'close settings search',
      logName: 'SettingsSearchView',
      category: LogCategory.ui,
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<SettingsSearchCubit, SettingsSearchState>(
        bloc: _cubit,
        builder: (context, state) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: DivineSearchBar(
                controller: _controller,
                hintText: context.l10n.settingsSearchHint,
                onChanged: (query) {
                  _cubit.search(query);
                  widget.onSearchingChanged?.call(_cubit.state.isSearching);
                },
                suffixIcon: state.query.isEmpty
                    ? null
                    : DivineIconButton(
                        semanticLabel:
                            context.l10n.userPickerClearSearchSemantics,
                        type: DivineIconButtonType.ghostSecondary,
                        icon: DivineIconName.x,
                        onPressed: () {
                          _controller.clear();
                          _cubit.search('');
                          widget.onSearchingChanged?.call(false);
                        },
                      ),
              ),
            ),
            Expanded(
              child: !state.isSearching || !state.hasEntries
                  ? widget.child
                  : state.results.isEmpty
                  ? Center(
                      child: Semantics(
                        liveRegion: true,
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            context.l10n.settingsSearchNoResults,
                            style: VineTheme.bodyLargeFont(
                              color: context.vineColors.primaryText,
                            ),
                          ),
                        ),
                      ),
                    )
                  : ListView.builder(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      itemCount: state.results.length,
                      itemBuilder: (context, index) {
                        final entry = state.results[index];
                        return DivineListTile(
                          key: ValueKey(entry.id),
                          title: entry.title,
                          subtitle: entry.breadcrumb,
                          onTap: () {
                            FocusScope.of(context).unfocus();
                            final item = SettingsSearchItem.values.byName(
                              entry.id,
                            );
                            runDetached(
                              context.push<void>(item.location),
                              'open settings search result',
                              logName: 'SettingsSearchView',
                              category: LogCategory.ui,
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      );
}
