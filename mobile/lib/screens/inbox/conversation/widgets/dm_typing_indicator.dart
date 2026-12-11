// ABOUTME: The "Typing…" line above a one-to-one DM's composer, and the slot
// ABOUTME: that builds its bloc only while the chat may show typing (#11817).

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nostr_sdk/nip19/pubkeys_equal.dart';
import 'package:openvine/blocs/dm/conversation/conversation_typing_bloc.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';

/// Where the typing indicator goes in a conversation, empty when it cannot
/// show.
///
/// It builds a [ConversationTypingBloc] only for a one-to-one that is not a
/// note to yourself, while no opaque page covers the chat, and someone is
/// signed in, shares typing and has typing indicators at all
/// ([dmTypingAvailableProvider]). App backgrounding (`hidden`/`paused`) is
/// gated synchronously inside `DmTypingReceiver` so the read closes without
/// waiting for a widget frame and survives transient `inactive` overlays. Each
/// preference/session input is watched here so a change closes the bloc's
/// signal read and starts a fresh one; the repository otherwise re-reads them
/// only when the conversation, the audience (blocks, mutes and follows),
/// activity or the session changes.
class DmTypingIndicatorSlot extends ConsumerWidget {
  /// Creates the slot for [conversationId] with [participantPubkeys], the
  /// conversation's members other than the viewer.
  const DmTypingIndicatorSlot({
    required this.conversationId,
    required this.participantPubkeys,
    super.key,
  });

  /// The conversation whose messages clear the indicator.
  final String conversationId;

  /// The conversation's members, the viewer excluded.
  final List<String> participantPubkeys;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (participantPubkeys.length != 1 || _coveredByPage(context)) {
      return const SizedBox.shrink();
    }
    final peerPubkey = participantPubkeys.single;
    final ownerPubkey = ref.watch(
      nostrSessionProvider.select((session) => session.signedInPubkey),
    );
    if (ownerPubkey == null ||
        ownerPubkey.isEmpty ||
        peerPubkey.isEmpty ||
        pubkeysEqual(peerPubkey, ownerPubkey)) {
      return const SizedBox.shrink();
    }
    final sharesTyping = ref.watch(dmShareTypingProvider);
    final available = ref.watch(dmTypingAvailableProvider);
    if (!sharesTyping || !available) return const SizedBox.shrink();
    final dmRepository = ref.watch(dmRepositoryProvider);

    return BlocProvider<ConversationTypingBloc>(
      key: ValueKey((
        conversationId,
        peerPubkey,
        dmRepository,
        ownerPubkey,
        sharesTyping,
        available,
      )),
      create: (_) => ConversationTypingBloc(
        dmRepository: dmRepository,
        conversationId: conversationId,
        peerPubkey: peerPubkey,
      )..add(const ConversationTypingStarted()),
      child: const DmTypingIndicator(),
    );
  }

  // Sheets and dialogs must not close the read: the overlay mutes this route's
  // own TickerMode only under an opaque page. Reading the nearest TickerMode's
  // `enabled` flag ignores app-wide TickerMode mutes (such as mobile `inactive`
  // under the notification shade) while `TickerMode.valuesOf` keeps the
  // inherited dependency registered so opaque-route changes rebuild the slot.
  // That assumes the overlay entry's TickerMode is the nearest one: another
  // TickerMode between the route and the slot would hide the covering page.
  static bool _coveredByPage(BuildContext context) {
    TickerMode.valuesOf(context);
    final routeTickerEnabled =
        context.findAncestorWidgetOfExactType<TickerMode>()?.enabled ?? true;
    return ModalRoute.isCurrentOf(context) == false && !routeTickerEnabled;
  }
}

/// "Typing…" with three pulsing dots while the peer is typing; nothing
/// otherwise.
class DmTypingIndicator extends StatelessWidget {
  /// Reads [ConversationTypingBloc] from the tree.
  const DmTypingIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    final isTyping = context.select(
      (ConversationTypingBloc bloc) => bloc.state.isTyping,
    );
    if (!isTyping) return const SizedBox.shrink();
    return const _TypingLine();
  }
}

class _TypingLine extends StatelessWidget {
  const _TypingLine();

  @override
  Widget build(BuildContext context) {
    final label = context.l10n.dmConversationTyping;
    final color = context.vineColors.secondaryText;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(24, 8, 24, 0),
      child: Semantics(
        liveRegion: true,
        label: label,
        excludeSemantics: true,
        child: Row(
          spacing: 6,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: VineTheme.bodySmallFont(color: color),
              ),
            ),
            _TypingDots(color: color),
          ],
        ),
      ),
    );
  }
}

class _TypingDots extends StatefulWidget {
  const _TypingDots({required this.color});

  final Color color;

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  static const _cycle = Duration(milliseconds: 1200);

  /// Where the dots rest under reduced motion: the middle one lit, its
  /// neighbours half faded, which reads as the same three dots.
  static const _restFrame = 0.5;
  static const _dotCount = 3;
  static const _phaseStep = 0.2;
  static const _pulseSpan = 0.6;
  static const _dimOpacity = 0.3;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _cycle,
  );

  late final List<Animation<double>> _opacities = [
    for (var dot = 0; dot < _dotCount; dot++)
      TweenSequence<double>([
        TweenSequenceItem(
          tween: Tween(begin: _dimOpacity, end: 1),
          weight: 1,
        ),
        TweenSequenceItem(
          tween: Tween(begin: 1, end: _dimOpacity),
          weight: 1,
        ),
      ]).animate(
        CurvedAnimation(
          parent: _controller,
          curve: Interval(dot * _phaseStep, dot * _phaseStep + _pulseSpan),
        ),
      ),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.reduceMotion) {
      _controller
        ..stop()
        ..value = _restFrame;
      return;
    }
    if (!_controller.isAnimating) _controller.repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 3,
      children: [
        for (final opacity in _opacities)
          _TypingDot(opacity: opacity, color: widget.color),
      ],
    );
  }
}

class _TypingDot extends StatelessWidget {
  const _TypingDot({required this.opacity, required this.color});

  final Animation<double> opacity;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: opacity,
      child: SizedBox.square(
        dimension: 4,
        child: DecoratedBox(
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      ),
    );
  }
}
