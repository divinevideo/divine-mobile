// ABOUTME: Keeps discovery media behind current complete content policy.
// ABOUTME: Only explicit reveal or Show can create thumbnail/blurhash widgets.
import 'dart:async';
import 'dart:convert';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' hide AspectRatio;
import 'package:openvine/blocs/find_people/find_people_preview_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/auth_state.dart';
import 'package:openvine/models/content_filter_preference.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/find_people_preview_decision.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/widgets/blurhash_display.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:openvine/widgets/video_feed_item/content_warning_helpers.dart';
import 'package:openvine/widgets/video_thumbnail_widget.dart';

class FindPeopleCreatorPreview extends ConsumerWidget {
  const FindPeopleCreatorPreview({
    required this.suggestion,
    required this.name,
    required this.onProfile,
    super.key,
  });
  final FollowSuggestion suggestion;
  final String name;
  final VoidCallback onProfile;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preview = suggestion.videoPreview;
    if (preview == null) {
      return _CreatorAvatarFallback(
        suggestion: suggestion,
        name: name,
        onProfile: onProfile,
      );
    }
    final filters = ref.watch(contentFilterServiceProvider);
    final labels = ref.watch(moderationLabelServiceProvider);
    final follows = ref.watch(followRepositoryProvider);
    final auth = ref.watch(authServiceProvider);
    final owner = auth.currentPublicKeyHex;
    final authState = ref.watch(currentAuthStateProvider);
    final session = ref.watch(nostrSessionProvider);
    final client = ref.watch(nostrServiceProvider);
    final sessionReady =
        session.isReadyForActiveClient &&
        session.pubkey == owner &&
        identical(session.client, client);
    final ageRevision = ref.watch(adultContentVerificationVersionProvider);
    final protectedMinor = ref.watch(isProtectedMinorProvider);
    return BlocProvider(
      key: ValueKey((
        filters,
        labels,
        follows,
        owner,
        authState,
        session,
        client,
        ageRevision,
        protectedMinor,
      )),
      create: (_) => FindPeoplePreviewCubit(
        filters: filters,
        labels: labels,
        followRepository: follows,
        viewerPubkey: owner,
        isCurrent: () =>
            sessionReady &&
            authState == AuthState.authenticated &&
            owner != null &&
            owner == auth.currentPublicKeyHex,
      ),
      child: BlocBuilder<FindPeoplePreviewCubit, FindPeoplePreviewState>(
        builder: (context, state) {
          final decision = context.read<FindPeoplePreviewCubit>().decisionFor(
            suggestion,
          );
          return _PreviewContent(
            // A label for another video cannot retire this card's reveal.
            // JSON preserves distinct raw warnings without delimiter collisions.
            key: ValueKey((
              preview,
              decision.preference,
              jsonEncode(decision.rawWarnLabels),
            )),
            suggestion: suggestion,
            name: name,
            onProfile: onProfile,
            decision: decision,
          );
        },
      ),
    );
  }
}

class _PreviewContent extends StatefulWidget {
  const _PreviewContent({
    required this.suggestion,
    required this.name,
    required this.onProfile,
    required this.decision,
    super.key,
  });
  final FollowSuggestion suggestion;
  final String name;
  final VoidCallback onProfile;
  final FindPeoplePreviewDecision decision;
  @override
  State<_PreviewContent> createState() => _PreviewContentState();
}

class _PreviewContentState extends State<_PreviewContent> {
  bool _revealed = false;
  @override
  Widget build(BuildContext context) {
    if (widget.decision.preference == ContentFilterPreference.hide) {
      return _CreatorAvatarFallback(
        suggestion: widget.suggestion,
        name: widget.name,
        onProfile: widget.onProfile,
      );
    }
    if (widget.decision.preference == ContentFilterPreference.warn &&
        !_revealed) {
      return _PreviewWarning(
        labels: widget.decision.warnLabels,
        onReveal: () => setState(() => _revealed = true),
      );
    }
    return _PreviewMedia(
      suggestion: widget.suggestion,
      name: widget.name,
      onProfile: widget.onProfile,
    );
  }
}

class _PreviewWarning extends StatelessWidget {
  const _PreviewWarning({required this.labels, required this.onReveal});
  final List<String> labels;
  final VoidCallback onReveal;
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.vineColors.surfaceContainerHigh,
    child: LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxHeight < 80) {
          // Too short for a button, so the whole cover is the reveal control.
          return Semantics(
            button: true,
            child: InkWell(
              onTap: onReveal,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          context.l10n.contentWarningSensitiveContent,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: VineTheme.bodySmallFont(
                            color: context.vineColors.primaryText,
                          ),
                        ),
                      ),
                      Flexible(
                        child: Text(
                          context.l10n.contentWarningViewAnyway,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: VineTheme.labelMediumFont(
                            color: context.vineColors.primaryText,
                          ).copyWith(decoration: TextDecoration.underline),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }
        // An unknown warning already reads as the heading; do not repeat it.
        final details = labels
            .where((label) => label != ContentLabel.other.value)
            .map((label) => humanizeContentLabel(context, label));
        return Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: Text(
                    [
                      context.l10n.contentWarningSensitiveContent,
                      if (details.isNotEmpty) details.join(', '),
                    ].join('\n'),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: VineTheme.bodySmallFont(
                      color: context.vineColors.primaryText,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              DivineButton(
                label: context.l10n.contentWarningViewAnyway,
                type: DivineButtonType.secondary,
                size: DivineButtonSize.small,
                onPressed: onReveal,
              ),
            ],
          ),
        );
      },
    ),
  );
}

class _CreatorAvatarFallback extends StatelessWidget {
  const _CreatorAvatarFallback({
    required this.suggestion,
    required this.name,
    required this.onProfile,
  });
  final FollowSuggestion suggestion;
  final String name;
  final VoidCallback onProfile;
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.vineColors.surfaceContainerHigh,
    child: Center(
      child: UserAvatar(
        imageUrl: suggestion.profile.picture,
        name: name,
        size: 64,
        placeholderSeed: suggestion.pubkey,
        semanticLabel: name,
        onTap: onProfile,
      ),
    ),
  );
}

class _PreviewMedia extends StatelessWidget {
  const _PreviewMedia({
    required this.suggestion,
    required this.name,
    required this.onProfile,
  });

  final FollowSuggestion suggestion;
  final String name;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    final preview = suggestion.videoPreview;
    if (preview == null) {
      return _CreatorAvatarFallback(
        suggestion: suggestion,
        name: name,
        onProfile: onProfile,
      );
    }

    return Semantics(
      button: true,
      label: context.l10n.videoPlayerPlayVideo,
      child: InkWell(
        key: ValueKey('creator-preview:${suggestion.pubkey}'),
        onTap: () => unawaited(
          VideoDetailRouteData(
            id: preview.id,
            author: suggestion.pubkey,
          ).push<void>(context),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            BlurhashDisplay(blurhash: preview.blurhash),
            PassiveAuthThumbnailImage(
              url: preview.thumbnailUrl,
              videoId: preview.id,
              alignment: Alignment.center,
              errorWidget: (_, _, _) =>
                  BlurhashDisplay(blurhash: preview.blurhash),
            ),
            const Center(
              child: SizedBox.square(
                dimension: 48,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: VineTheme.scrim56,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: DivineIcon(
                      icon: DivineIconName.play,
                      color: VineTheme.whiteText,
                      size: 32,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
