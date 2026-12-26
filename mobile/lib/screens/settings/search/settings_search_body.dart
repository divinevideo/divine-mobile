import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/settings_search/settings_search_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/settings/search/settings_search_availability.dart';
import 'package:openvine/screens/settings/search/settings_search_item.dart';
import 'package:openvine/screens/settings/search/settings_search_target.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:unified_logger/unified_logger.dart';

/// Adds local search to Settings, offering only items whose requirement holds.
class SettingsSearchBody extends ConsumerStatefulWidget {
  const SettingsSearchBody({
    required this.children,
    this.enabled = true,
    super.key,
  });

  /// The Settings rows shown while nothing is searched.
  final List<Widget> children;

  /// When false, renders [children] alone, as the account-only Settings does.
  ///
  /// Only that list can be opened at a search destination, so only it needs
  /// [SettingsSearchList] to mount its offscreen rows.
  final bool enabled;

  @override
  ConsumerState<SettingsSearchBody> createState() => _SettingsSearchBodyState();
}

class _SettingsSearchBodyState extends ConsumerState<SettingsSearchBody> {
  bool _searching = false;

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return SettingsSearchList(children: widget.children);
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
      children: widget.children,
    );
  }
}

/// Search stays mounted while a result is pushed, preserving its query on back.
///
/// The search bar floats: it scrolls away with the rows and slides back in as
/// soon as the list is scrolled back up.
class SettingsSearchView extends StatefulWidget {
  const SettingsSearchView({
    required this.entries,
    required this.children,
    this.onSearchingChanged,
    super.key,
  });
  final ValueChanged<bool>? onSearchingChanged;
  final List<SettingsSearchEntry> entries;

  /// The rows shown while nothing is searched.
  final List<Widget> children;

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

  void _search(String query) {
    _cubit.search(query);
    widget.onSearchingChanged?.call(_cubit.state.isSearching);
  }

  void _clear() {
    _controller.clear();
    _search('');
  }

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<SettingsSearchCubit, SettingsSearchState>(
        bloc: _cubit,
        // Rows and results share one scroll view, so each opens at its top.
        listenWhen: (previous, current) =>
            previous.isSearching != current.isSearching,
        listener: (context, _) {
          final controller = PrimaryScrollController.maybeOf(context);
          if (controller != null && controller.hasClients) {
            controller.jumpTo(0);
          }
        },
        builder: (context, state) => CustomScrollView(
          // Primary, so a status-bar tap on iOS scrolls Settings to the top.
          primary: true,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverFloatingHeader(
              child: _SearchHeader(
                controller: _controller,
                canClear: state.query.isNotEmpty,
                onChanged: _search,
                onClear: _clear,
              ),
            ),
            if (!state.isSearching || !state.hasEntries)
              SliverList.list(children: widget.children)
            else if (state.results.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: _NoResults(),
              )
            else
              SliverList.builder(
                itemCount: state.results.length,
                itemBuilder: (context, index) {
                  final entry = state.results[index];
                  return _ResultTile(key: ValueKey(entry.id), entry: entry);
                },
              ),
            const SliverBottomSafeArea(),
          ],
        ),
      );
}

class _SearchHeader extends StatelessWidget {
  const _SearchHeader({
    required this.controller,
    required this.canClear,
    required this.onChanged,
    required this.onClear,
  });
  final TextEditingController controller;
  final bool canClear;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => ColoredBox(
    // Matches the content panel Settings sits on, so rows pass under the
    // floating bar.
    color: context.vineColors.surfaceContainerHigh,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: DivineSearchBar(
        controller: controller,
        hintText: context.l10n.settingsSearchHint,
        onChanged: onChanged,
        suffixIcon: canClear
            ? DivineIconButton(
                semanticLabel: context.l10n.userPickerClearSearchSemantics,
                type: DivineIconButtonType.ghostSecondary,
                icon: DivineIconName.x,
                onPressed: onClear,
              )
            : null,
      ),
    ),
  );
}

class _NoResults extends StatelessWidget {
  const _NoResults();

  @override
  Widget build(BuildContext context) => Center(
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
  );
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.entry, super.key});
  final SettingsSearchEntry entry;

  @override
  Widget build(BuildContext context) => DivineListTile(
    title: entry.title,
    subtitle: entry.breadcrumb,
    onTap: () {
      FocusScope.of(context).unfocus();
      final item = SettingsSearchItem.values.byName(entry.id);
      runDetached(
        context.push<void>(item.location),
        'open settings search result',
        logName: 'SettingsSearchView',
        category: LogCategory.ui,
      );
    },
  );
}
