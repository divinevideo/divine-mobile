# Accessibility

Divine is used by a diverse audience. Accessible UI is not optional — it ensures screen reader users, keyboard navigators, and users with visual or motor impairments can use every feature.

---

## Semantic Labels

### Interactive Elements Must Have Labels
Every interactive widget (button, tap target, slider) needs a semantic label that describes its **action**, not its appearance:

```dart
// Good — describes the action
IconButton(
  icon: const DivineIcon(icon: .share),
  tooltip: 'Share video',
  onPressed: _onShare,
)

// Bad — describes the icon
IconButton(
  icon: const DivineIcon(icon: .share),
  tooltip: 'Arrow icon',
  onPressed: _onShare,
)

// Bad — no label at all
IconButton(
  icon: const DivineIcon(icon: .share),
  onPressed: _onShare,
)
```

### Use `Semantics` for Custom Widgets
When a widget has no built-in semantic support, wrap it:

```dart
Semantics(
  label: 'Play video',
  button: true,
  child: GestureDetector(
    onTap: _onPlay,
    child: const PlayIcon(),
  ),
)
```

### Images and Thumbnails
Meaningful images need `semanticLabel`. Decorative images must be excluded:

```dart
// Meaningful — user content
VineCachedImage(
  imageUrl: thumbnailUrl,
  semanticLabel: 'Video thumbnail for $title',
)

// Decorative — background, gradients, dividers
ExcludeSemantics(
  child: Image.asset('assets/gradient_bg.png'),
)
```

### Semantic Identifiers for Testing
Use `Semantics(identifier: ...)` for integration test anchors. Use constants, not magic strings:

```dart
// Good — constant identifier
Semantics(
  identifier: SemanticIds.videoThumbnail(index),
  child: thumbnailWidget,
)

// Bad — inline magic string
Semantics(
  identifier: 'video_thumbnail_$index',
  child: thumbnailWidget,
)
```

---

## Dynamic Announcements

When the UI changes asynchronously (upload complete, error, navigation), announce the change to screen readers using `SemanticsService.sendAnnouncement`. Prefer it over the older 2-arg `SemanticsService.announce` — `announce` was deprecated in Flutter 3.27 in favor of the view-aware form. All in-repo precedents (`feed_auto_advance_cubit.dart`, `feed_settings_menu.dart`, `paused_video_play_overlay.dart`, `conversation_view.dart`) already use the newer API.

```dart
import 'package:flutter/semantics.dart';

// After async operation completes
SemanticsService.sendAnnouncement(
  View.of(context),
  'Video uploaded successfully',
  Directionality.of(context),
);

// After error — use Directionality.of(context) (not a hardcoded
// TextDirection.ltr) so RTL locales like ar get the correct
// reading direction.
SemanticsService.sendAnnouncement(
  View.of(context),
  'Upload failed. Please try again.',
  Directionality.of(context),
);
```

**When to announce:**
- After async operations that change visible content (uploads, deletes, fetches)
- When a snackbar or toast appears
- After navigation that doesn't move focus automatically
- When a list updates from a background event (e.g., new relay data)

**When NOT to announce:**
- Normal page transitions (Flutter handles these)
- Every BLoC state change (only announce user-relevant outcomes)

---

## Traversal Order

By default, Flutter reads the semantics tree top-to-bottom, left-to-right. Override only when the visual layout doesn't match the logical reading order:

```dart
// Custom sort order for a non-linear layout
Semantics(
  sortKey: const OrdinalSortKey(0), // Read first
  child: const HeaderWidget(),
)

Semantics(
  sortKey: const OrdinalSortKey(1), // Read second
  child: const ActionBar(),
)
```

Use sparingly — most layouts don't need custom sort keys.

---

## Merge and Exclude

### MergeSemantics
Combine related widgets into one screen reader node when they form a single logical unit:

```dart
// Good — "Username, 5 followers" read as one item
MergeSemantics(
  child: Column(
    children: [
      Text(username),
      Text('$followerCount followers'),
    ],
  ),
)
```

### ExcludeSemantics
Remove decorative or redundant elements from the semantics tree:

```dart
// Decorative background
ExcludeSemantics(
  child: AnimatedGradient(),
)

// Redundant — parent already has the label
ExcludeSemantics(
  child: Icon(Icons.check),
)
```

---

## Touch Targets

Standalone controls — buttons, icon buttons, toggles, chips, list rows, and any other standalone tap target — require an effective hit area of at least **48x48 dp** (Divine's standard minimum; see [Compact standalone rows and buttons](#compact-standalone-rows-and-buttons) for the only compact-layout fallback). Use `ConstrainedBox` or Material's built-in sizing when the layout box itself can be 48x48 dp:

```dart
// Good — guaranteed minimum size for a control
ConstrainedBox(
  constraints: const BoxConstraints(
    minWidth: 48,
    minHeight: 48,
  ),
  child: IconButton(
    icon: const DivineIcon(icon: .close),
    onPressed: _onClose,
  ),
)
```

### Inline text links are exempt

A text link inside a sentence or block of running text — or one whose height is constrained by the line height of non-target text around it — keeps its natural size. A link inside a legal notice (like `AuthTermsNotice`) or a licence link inside a credit line is an inline link, not a control. For web context, WCAG 2.2 AA success criterion 2.5.8 (Target Size, Minimum) sets a 24x24 CSS px baseline with exceptions including inline targets and spacing, while WCAG 2.2 AAA success criterion 2.5.5 (Target Size, Enhanced) sets 44x44 CSS px and exempts only targets in a sentence or block of text.

Do not enlarge an inline text link's layout to reach 48 dp: no `ConstrainedBox(minHeight: 48)`, `SizedBox`, or extra `Padding` around it. That breaks the surrounding text layout, and neither Divine's policy nor WCAG 2.2 AA (SC 2.5.8) asks for it. If you want a bigger hit area, it must not change the layout; otherwise leave the inline link at its natural size.

```dart
// Good — inline text link keeps the surrounding sentence's line height
Text.rich(
  TextSpan(
    style: VineTheme.bodySmallFont(color: colors.secondaryText),
    children: [
      TextSpan(text: context.l10n.authTermsPrefix),
      TextSpan(
        text: context.l10n.authTermsOfService,
        style: linkStyle,
        recognizer: _termsRecognizer,
      ),
    ],
  ),
)

// Bad — forces an inline text link to 48 dp tall and pushes surrounding text apart
ConstrainedBox(
  constraints: const BoxConstraints(minHeight: 48),
  child: GestureDetector(
    onTap: _openTerms,
    child: Text(context.l10n.authTermsOfService, style: linkStyle),
  ),
)
```

### Compact standalone rows and buttons

A standalone row button — such as a tappable `Row` combining an avatar and byline (`ListAuthorByline`) or a compact badge button beside a display name — is **not** an inline text link. It is a standalone tap target, so Divine's **48x48 dp** effective hit area minimum still applies.

When a compact standalone control cannot grow its layout box to 48x48 dp without pushing neighbours apart, expand its hit area invisibly so it overhangs adjacent non-interactive space rather than adding visible padding (see `_Overhang` in `mobile/lib/widgets/profile/profile_header_identity.dart`).

**Compact exception:** If invisible expansion genuinely cannot reach 48x48 dp without overlapping an adjacent interactive target, keep the effective hit area as large as non-overlapping space permits and never below Divine's **24x24 dp** hard floor (a Divine dp floor defined independently of WCAG 2.2 AA SC 2.5.8's 24x24 CSS px web criterion, which includes spacing and other exceptions).

---

## Font Size Responsiveness

Never use fixed heights on text-bearing widgets. Use `minHeight` so containers grow with system font scaling:

```dart
// Good — grows with large font
ConstrainedBox(
  constraints: const BoxConstraints(minHeight: 48),
  child: TextField(...),
)

// Bad — clips at large font sizes
SizedBox(
  height: 48,
  child: TextField(...),
)
```

### Fixed Overlay Badges
Small badges overlaid on images (e.g. video count, duration) should **not** scale with system text size — scaling breaks the fixed layout. Wrap badge content with `MediaQuery.withNoTextScaling`:

```dart
// Good — badge stays fixed size regardless of system text scale
MediaQuery.withNoTextScaling(
  child: DecoratedBox(
    decoration: BoxDecoration(...),
    child: Text('3', style: VineTheme.labelSmallFont()),
  ),
)

// Bad — badge grows with system font size, overflows container
DecoratedBox(
  decoration: BoxDecoration(...),
  child: Text('3', style: VineTheme.labelSmallFont()),
)
```

---

## Motion and Animations

Respect the user's reduced-motion preference:

```dart
final reduceMotion = MediaQuery.of(context).disableAnimations;

// Skip or shorten animations
AnimatedContainer(
  duration: reduceMotion
      ? Duration.zero
      : const Duration(milliseconds: 300),
  // ...
)
```

For hero animations, video auto-play, and parallax effects — check `disableAnimations` and provide a static alternative.

Read the preference through `MediaQuery`, never from `PlatformDispatcher.accessibilityFeatures`. Flutter sets `disableAnimations` only from Android's Remove animations; iOS reports Reduce Motion as `AccessibilityFeatures.reduceMotion`, and `PlatformReduceMotion` (`mobile/lib/ui/platform_reduce_motion.dart`) folds it into `MediaQuery.disableAnimations` at the app root (#11667). A read of the raw engine flag misses iOS.

---

## Color Contrast

- **Normal text (< 18pt):** Minimum **4.5:1** contrast ratio against background
- **Large text (≥ 18pt or 14pt bold):** Minimum **3:1** contrast ratio
- **Interactive elements:** Minimum **3:1** contrast ratio against adjacent colors

Divine ships both appearances, so verify contrast against **both** `VineTheme.darkColors` and `VineTheme.lightColors`. A token pair can clear the bar in dark and fail in light — `vineGreenLight` was 15:1 on the dark container and 1.01:1 on the light one. Don't rely on Material defaults — custom overlays and gradients on video content need manual checking.

---

## Testing Accessibility

### Widget Tests
Assert that semantic labels exist on interactive elements:

```dart
testWidgets('share button has semantic label', (tester) async {
  await tester.pumpWidget(buildTestWidget());

  final semantics = tester.getSemantics(
    find.byType(ShareButton),
  );
  expect(semantics.label, equals('Share video'));
});
```

### Integration Tests
Use `find.bySemanticsIdentifier()` for stable test anchors instead of fragile widget finders:

```dart
// Good — survives refactors
await tester.tap(find.bySemanticsIdentifier('share_button'));

// Fragile — breaks when widget tree changes
await tester.tap(find.byType(ShareButton));
```

### Manual Testing Checklist
Before shipping UI changes:
1. Enable TalkBack (Android) or VoiceOver (iOS) and navigate the changed screen
2. Verify all interactive elements are reachable and announced
3. Increase system font size to largest and verify no clipping
4. Verify focus order follows logical reading order

---

## Code Review Checklist (Agent-Enforceable)

When writing or reviewing code, flag these accessibility issues.

### Must Fix
- **Interactive element (button, tap target, slider) without any label or tooltip** — completely invisible to screen readers
- **`GestureDetector` or `InkWell` without `Semantics` wrapper** — tap target with no screen reader context

### Should Fix
- **Meaningful image or thumbnail without `semanticLabel`** — screen reader announces nothing useful
- **Decorative image not wrapped in `ExcludeSemantics`** — clutters the semantics tree
- **Fixed `SizedBox(height:)` around text-bearing widget** → suggest `ConstrainedBox(minHeight:)` for font scaling
- **Missing `SemanticsService.sendAnnouncement()` after async state change** that updates visible content (upload, delete, error)
- **Semantic identifier as inline magic string** → suggest constant from `SemanticIds`

### Nitpick
- **Related widgets that could be grouped with `MergeSemantics`** — cleaner screen reader experience
- **Custom layout without `OrdinalSortKey`** where reading order doesn't match visual order
- **Animation without `disableAnimations` check** — reduced-motion preference ignored

### Do Not Flag
- **An inline text link in running text smaller than 48x48 dp** — links inside a sentence or constrained by surrounding non-target line height are exempt from the control minimum (see [Touch Targets](#touch-targets)); do not ask for, or add, a `ConstrainedBox(minHeight: 48)` around one. Standalone rows and buttons are not inline links: require a **48x48 dp** effective hit area (expanding invisibly via an overhang such as `_Overhang` when visual spacing must stay compact), and allow a smaller effective hit area down to Divine's **24x24 dp** hard floor only when invisible expansion cannot reach 48x48 dp without overlapping an adjacent interactive target
