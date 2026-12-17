import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/widgets/linkified_text/linkified_text_navigation.dart';
import 'package:openvine/widgets/linkified_text/linkified_text_span_builder.dart';
import 'package:openvine/widgets/linkified_text/linkified_text_support.dart';
import 'package:text_sanitizer/text_sanitizer.dart';

class LinkifiedText extends ConsumerStatefulWidget {
  const LinkifiedText({
    required this.text,
    super.key,
    this.style,
    this.linkStyle,
    this.mentionStyle,
    this.maxLines,
    this.overflow,
    this.onVideoStateChange,
    this.onUrlTap,
    this.mentionProfilePubkeys = const [],
    this.dismissModalBeforeNavigation = false,
    this.compactUrls = false,
    this.textWidthBasis,
    this.excludeNonLinkSemantics = false,
  });

  final String text;
  final TextStyle? style;
  final TextStyle? linkStyle;
  final TextStyle? mentionStyle;
  final int? maxLines;
  final TextOverflow? overflow;
  final VoidCallback? onVideoStateChange;
  final Future<void> Function(String rawUrl)? onUrlTap;
  final List<String> mentionProfilePubkeys;
  final bool dismissModalBeforeNavigation;

  /// Shows URLs without scheme or query string; taps still open the full URL.
  final bool compactUrls;

  /// How the text's width is measured; [TextWidthBasis.longestLine] lets a
  /// container hug wrapped text. Defaults to the [Text] default.
  final TextWidthBasis? textWidthBasis;

  /// Omits non-interactive runs when an ancestor labels the complete text.
  ///
  /// Links retain their own semantic labels, actions and on-screen bounds.
  final bool excludeNonLinkSemantics;

  @override
  ConsumerState<LinkifiedText> createState() => _LinkifiedTextState();
}

class _LinkifiedTextState extends ConsumerState<LinkifiedText> {
  List<InlineSpan> _currentSpans = const [];

  @override
  Widget build(BuildContext context) {
    // Unpaired surrogates in sender-controlled content crash the
    // paragraph builder during layout (#6111).
    final text = sanitizeUtf16(widget.text);
    if (text.isEmpty) {
      _replaceCurrentSpans(const []);
      return const SizedBox.shrink();
    }

    final defaultStyle =
        widget.style ??
        TextStyle(color: context.vineColors.onSurfaceVariant, fontSize: 14);
    final linkStyle =
        widget.linkStyle ??
        TextStyle(
          color: context.vineColors.link,
          fontSize: 14,
          fontWeight: FontWeight.w500,
          decoration: TextDecoration.underline,
          decorationColor: context.vineColors.link,
        );
    final mentionStyle =
        widget.mentionStyle ?? linkStyle.copyWith(fontWeight: FontWeight.w600);
    final builtSpans = LinkifiedTextSpanBuilder(
      text: text,
      defaultStyle: defaultStyle,
      linkStyle: linkStyle,
      mentionStyle: mentionStyle,
      videoLabel: Localizations.of<AppLocalizations>(
        context,
        AppLocalizations,
      )?.clickableTextViewVideoLink,
      profileLabelForHex: _profileDisplayText,
      profilePubkeyForMention: _profilePubkeyForMention,
      onHashtagTap: (hashtag) => _navigateToHashtagFeed(context, hashtag),
      onProfileTap: (hexPubkey) => _navigateToProfile(context, hexPubkey),
      onVideoTap: (routeReference) => _navigateToVideo(context, routeReference),
      onMentionTap: (username) => _navigateToMention(context, username),
      onUrlTap: _handleUrlTap,
      compactUrls: widget.compactUrls,
    ).build();
    // Keep the builder's actionable spans intact. Only its flat plain-text
    // and decorative emoji runs are silent beneath the ancestor's label.
    final spans = widget.excludeNonLinkSemantics
        ? [
            for (final span in builtSpans)
              switch (span) {
                TextSpan(
                  recognizer: null,
                  children: null,
                  :final text,
                  :final style,
                ) =>
                  TextSpan(
                    text: text,
                    style: style,
                    semanticsLabel: '',
                  ),
                WidgetSpan(:final child, :final alignment, :final baseline) =>
                  WidgetSpan(
                    alignment: alignment,
                    baseline: baseline,
                    child: ExcludeSemantics(child: child),
                  ),
                _ => span,
              },
          ]
        : builtSpans;

    if (!_hasClickableOrStylableToken(spans, defaultStyle)) {
      _replaceCurrentSpans(const []);
      return Text(
        text,
        style: widget.style,
        maxLines: widget.maxLines,
        overflow: widget.overflow,
        textWidthBasis: widget.textWidthBasis,
        semanticsLabel: widget.excludeNonLinkSemantics ? '' : null,
      );
    }

    _replaceCurrentSpans(spans);
    return Text.rich(
      TextSpan(children: _currentSpans),
      maxLines: widget.maxLines,
      overflow: widget.overflow,
      textWidthBasis: widget.textWidthBasis,
    );
  }

  String _profileDisplayText(String hexPubkey) {
    return LinkifiedTextSupport.profileDisplayText(ref, hexPubkey);
  }

  String? _profilePubkeyForMention(String username) {
    return LinkifiedTextSupport.profilePubkeyForMention(
      ref,
      username,
      widget.mentionProfilePubkeys,
    );
  }

  void _navigateToHashtagFeed(BuildContext context, String hashtag) {
    if (widget.dismissModalBeforeNavigation) {
      LinkifiedTextNavigation.navigateToHashtagFeedFromModal(
        context,
        hashtag,
        beforeNavigate: widget.onVideoStateChange,
      );
      return;
    }

    LinkifiedTextNavigation.navigateToHashtagFeed(
      context,
      hashtag,
      beforeNavigate: widget.onVideoStateChange,
    );
  }

  void _navigateToProfile(BuildContext context, String hexPubkey) {
    if (widget.dismissModalBeforeNavigation) {
      LinkifiedTextNavigation.navigateToProfileFromModal(
        context,
        hexPubkey,
        beforeNavigate: widget.onVideoStateChange,
      );
      return;
    }

    LinkifiedTextNavigation.navigateToProfile(
      context,
      hexPubkey,
      beforeNavigate: widget.onVideoStateChange,
    );
  }

  void _navigateToVideo(BuildContext context, String routeReference) {
    if (widget.dismissModalBeforeNavigation) {
      LinkifiedTextNavigation.navigateToVideoFromModal(
        context,
        routeReference,
        beforeNavigate: widget.onVideoStateChange,
      );
      return;
    }

    LinkifiedTextNavigation.navigateToVideo(
      context,
      routeReference,
      beforeNavigate: widget.onVideoStateChange,
    );
  }

  void _navigateToMention(BuildContext context, String username) {
    unawaited(_resolveAndNavigateToMention(context, username));
  }

  Future<void> _resolveAndNavigateToMention(
    BuildContext context,
    String username,
  ) async {
    final resolvedPubkey = await _resolveMentionPubkey(username);
    if (!context.mounted) return;

    if (resolvedPubkey != null) {
      _navigateToProfile(context, resolvedPubkey);
      return;
    }

    if (widget.dismissModalBeforeNavigation) {
      LinkifiedTextNavigation.navigateToSearchFromModal(
        context,
        username,
        beforeNavigate: widget.onVideoStateChange,
      );
      return;
    }

    LinkifiedTextNavigation.navigateToSearch(
      context,
      username,
      beforeNavigate: widget.onVideoStateChange,
    );
  }

  Future<String?> _resolveMentionPubkey(String username) async {
    return LinkifiedTextSupport.resolveProfilePubkeyForMention(
      ref.read(profileRepositoryProvider),
      username,
    );
  }

  Future<void> _handleUrlTap(String rawUrl) async {
    await LinkifiedTextNavigation.handleUrlTap(
      rawUrl,
      context: context,
      dismissModalBeforeNavigation: widget.dismissModalBeforeNavigation,
      beforeNavigate: widget.onVideoStateChange,
      customHandler: widget.onUrlTap,
    );
  }

  /// A non-[TextSpan] — today a brand-green heart — cannot be painted by the
  /// plain `Text` fast path, so its presence alone forces the rich path.
  bool _hasClickableOrStylableToken(List<InlineSpan> spans, TextStyle style) =>
      spans.any(
        (span) =>
            span is! TextSpan || span.recognizer != null || span.style != style,
      );

  void _replaceCurrentSpans(List<InlineSpan> spans) {
    final previousSpans = _currentSpans;
    _currentSpans = spans;
    LinkifiedTextSupport.disposeSpans(previousSpans);
  }

  @override
  void dispose() {
    LinkifiedTextSupport.disposeSpans(_currentSpans);
    super.dispose();
  }
}
