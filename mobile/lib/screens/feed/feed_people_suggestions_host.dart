// ABOUTME: Preloads recommendations before arming one non-video Home feed page.
// ABOUTME: Reuses account-scoped discovery state and never inserts behind a viewer.
import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/find_people/find_people_cubit.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/find_people_providers.dart';
import 'package:openvine/screens/feed/feed_people_interstitial_cubit.dart';
import 'package:openvine/screens/find_people/widgets/find_people_recommendations.dart';

/// The optional page and its visibility/index callbacks for the native feed.
class FeedPeopleSlot {
  const FeedPeopleSlot({
    this.boundary = FeedPeopleInterstitialCubit.insertBeforeIndex,
    this.builder,
    this.onVisibilityChanged,
    this.onVideoChanged,
  });

  final int boundary;
  final WidgetBuilder? builder;
  final ValueChanged<bool>? onVisibilityChanged;
  final ValueChanged<int>? onVideoChanged;
  int? get index => builder == null ? null : boundary;
}

class FeedPeopleSuggestionsHost extends ConsumerWidget {
  const FeedPeopleSuggestionsHost({
    required this.builder,
    required this.sessionKey,
    required this.currentVideoIndex,
    required this.isFeedActive,
    required this.onContinue,
    this.boundary = FeedPeopleInterstitialCubit.insertBeforeIndex,
    super.key,
  });

  final Widget Function(BuildContext, FeedPeopleSlot) builder;
  final Object sessionKey;
  final int Function() currentVideoIndex;
  final bool isFeedActive;
  final int boundary;

  /// Resume at the card's actual slot, which stays fixed while it is visible.
  final ValueChanged<int> onContinue;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled =
        ref.watch(isFeatureEnabledProvider(FeatureFlag.findPeople)) &&
        ref.watch(isFeatureEnabledProvider(FeatureFlag.feedPeopleSuggestions));
    if (!enabled) return builder(context, const FeedPeopleSlot());
    final repository = ref.watch(findPeopleRepositoryProvider);
    final follows = ref.watch(followRepositoryProvider);
    return _PeopleSession(
      key: ValueKey((repository, follows)),
      configuration: this,
      createCubit: () {
        final cubit = FindPeopleCubit(
          repository: repository,
          followRepository: follows,
        );
        unawaited(cubit.load(limit: 3));
        return cubit;
      },
    );
  }
}

class _PeopleSession extends StatefulWidget {
  const _PeopleSession({
    required this.configuration,
    required this.createCubit,
    super.key,
  });

  final FeedPeopleSuggestionsHost configuration;
  final FindPeopleCubit Function() createCubit;

  @override
  State<_PeopleSession> createState() => _PeopleSessionState();
}

class _PeopleSessionState extends State<_PeopleSession> {
  late final FindPeopleCubit _people;
  late final FeedPeopleInterstitialCubit _policy;
  final ValueNotifier<bool> _cardVisible = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    _policy = FeedPeopleInterstitialCubit(
      boundary: widget.configuration.boundary,
      initialVideoIndex: widget.configuration.currentVideoIndex(),
    );
    _people = widget.createCubit();
  }

  @override
  void didUpdateWidget(_PeopleSession oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.configuration.sessionKey != widget.configuration.sessionKey) {
      _cardVisible.value = false;
      _policy.reset(
        initialVideoIndex: widget.configuration.currentVideoIndex(),
        boundary: widget.configuration.boundary,
      );
      if (_people.state.policyUnavailable) {
        _policy.clearForPolicy();
      } else {
        _policy.availabilityChanged(_people.state.suggestions.isNotEmpty);
      }
    } else if (oldWidget.configuration.boundary !=
            widget.configuration.boundary &&
        !_cardVisible.value) {
      _policy.boundaryChanged(
        widget.configuration.boundary,
        currentVideoIndex: widget.configuration.currentVideoIndex(),
      );
    }
  }

  @override
  void dispose() {
    unawaited(_people.close());
    unawaited(_policy.close());
    _cardVisible.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final slot = _policy.state;
    return BlocListener<FindPeopleCubit, FindPeopleState>(
      bloc: _people,
      listenWhen: (before, after) =>
          before.suggestions != after.suggestions ||
          before.policyUnavailable != after.policyUnavailable,
      listener: (_, state) {
        if (state.policyUnavailable) {
          _policy.clearForPolicy();
        } else {
          _policy.availabilityChanged(
            state.suggestions.isNotEmpty,
            cardVisible: _cardVisible.value,
          );
        }
      },
      child:
          BlocListener<
            FeedPeopleInterstitialCubit,
            FeedPeopleInterstitialState
          >(
            bloc: _policy,
            listenWhen: (before, after) =>
                before.armed != after.armed ||
                before.boundary != after.boundary,
            listener: (_, _) => setState(() {}),
            child: widget.configuration.builder(
              context,
              FeedPeopleSlot(
                boundary: slot.boundary,
                builder: slot.armed
                    ? (context) => _FeedPeopleCard(
                        people: _people,
                        cardVisible: _cardVisible,
                        isFeedActive: widget.configuration.isFeedActive,
                        onContinue: () =>
                            widget.configuration.onContinue(slot.boundary),
                      )
                    : null,
                onVisibilityChanged: (visible) => _cardVisible.value = visible,
                onVideoChanged: _policy.videoChanged,
              ),
            ),
          ),
    );
  }
}

class _FeedPeopleCard extends StatelessWidget {
  const _FeedPeopleCard({
    required this.people,
    required this.cardVisible,
    required this.isFeedActive,
    required this.onContinue,
  });

  final FindPeopleCubit people;
  final ValueNotifier<bool> cardVisible;
  final bool isFeedActive;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.vineColors.surface,
    child: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 64, 16, 20),
        child: Column(
          children: [
            Text(
              context.l10n.findPeopleTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: VineTheme.titleLargeFont(
                color: context.vineColors.primaryText,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => Center(
                  child: ValueListenableBuilder<bool>(
                    valueListenable: cardVisible,
                    builder: (context, visible, _) => FindPeopleRecommendations(
                      cubit: people,
                      isActive: visible && isFeedActive,
                      maxCarouselHeight: constraints.maxHeight,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            DivineButton(
              label: context.l10n.findPeopleContinueWatching,
              onPressed: onContinue,
            ),
          ],
        ),
      ),
    ),
  );
}
