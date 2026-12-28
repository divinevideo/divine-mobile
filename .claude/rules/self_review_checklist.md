# Self-review checklist

Run through this list mentally at every gate. Most review comments on
this repo map directly to a rule that already exists — the failure mode
is forgetting to self-check, not missing information. Keep the list
flat and scannable; each bullet links to the detailed rule.

If a bullet applies and you are unsure, stop and read the linked rule
before continuing.

---

## Before touching an existing PR

Do this **first** — before reading the diff, running tests, or planning
a fix. See [`pr_takeover.md`](pr_takeover.md).

- [ ] **Whose PR is this?** `gh pr view <n> --json author,isCrossRepository,isDraft,maintainerCanModify`
  vs `gh api user --jq .login`. Your own PR, a same-repo takeover, and
  a fork PR each carry different gates. Treat `maintainerCanModify` as
  fork-only; same-repo PRs can report `false` even when mutable.
  Learning the answer from a GitHub API rejection means you skipped this
  and re-triage is required.
- [ ] If it's **your own** PR: you cannot review or approve it, and no
  reviewer is downstream to catch a red build. Blockers go in a regular
  issue comment, clearly labelled.
- [ ] If it's **someone else's**: every gate in `PR_REVIEW.md` clears
  before you push. Draft, feedback-only, private, report-only, no-edit or
  delegated review, or a maintainer hold ⇒ read-only.
- [ ] When asked to review another org member's ready PR, clear, in-scope fixes
  are **pushed, not requested**: auto-merge off and the PR not in the merge
  queue first, then a handback that asks the author to review the commits and
  merge, adjust, or revert them. `REQUEST_CHANGES` is left for what needs a
  decision or what you may not or cannot push. See
  [`pr_takeover.md`](pr_takeover.md#submit-an-explicit-review-verdict).
- [ ] Pin `headRefOid`, fetch the PR head, and verify every cited path, line,
  identifier, and snippet against that exact commit. A `fatal:`/128 from the
  commit-object lookup stops the review — it's a broken lookup, not evidence.
  A `fatal:`/128 from the *path* lookup on a resolved commit is the opposite:
  real evidence the file was deleted, renamed, or moved. Check `mergedAt`
  before choosing a review state, and never submit `CHANGES_REQUESTED` after
  merge.
- [ ] Every review item sorted into fixed / escalated / declined —
  including inline threads fetched via GraphQL, and outdated ones.
- [ ] Unrequested changes called out separately from review fixes.
- [ ] **Completing a review means submitting a matching GitHub verdict** —
  `APPROVE`, `REQUEST_CHANGES`, or `COMMENT` — not just posting findings or a
  body saying "no actionable findings" as `COMMENTED`. The review request is
  itself the authorization to post it, so post by default rather than asking.
  An explicit instruction to keep the review private withholds it; one that
  holds a single verdict for a named owner still sends the conclusion as a
  non-approving review.
  Pick the verdict from the table in
  [`pr_takeover.md`](pr_takeover.md#submit-an-explicit-review-verdict), pin the
  reviewed SHA, and verify the saved review's `state`, `commit_id`, and
  `submitted_at` afterward.

---

## Before starting any task

Branch hygiene (see [`agent_workflow.md`](agent_workflow.md)):

- [ ] Working in a **new worktree branched from `origin/main`** — not on
  `main`, not in a stale worktree, not on a branch from local `main`.
  Did you `git fetch origin` first?
- [ ] One task per worktree. If the current worktree has unrelated WIP,
  it's not the right place to start new work.

---

## Before planning a feature

Architecture and ownership:

- [ ] Which layer owns each concern? UI → BLoC → Repository → Client.
  Any logic that filters, sorts, fetches conditionally, falls back, or
  composes data sources belongs **below** the UI. See
  [`architecture.md`](architecture.md).
- [ ] New storage/cache choices follow the data-foundation decision tree:
  `cache_sync` for remote-derived cacheable data, Drift for durable
  structured data, narrow `SharedPreferences`, and no new Hive boxes without
  explicit justification. See [`data_foundation.md`](data_foundation.md).
- [ ] A new or growing Drift table that accumulates a row per event/profile/
  item has a stated retention policy in its own doc comment — a row cap, a
  TTL, an orphan sweep against the table it derives from, or an explicit
  "unbounded on purpose" — not silence. See
  [`data_foundation.md`](data_foundation.md#retention-and-eviction-for-existing-stores).
- [ ] "Cache warming" and "pre-fetch" work belongs in the **repository**
  layer, not in a `BlocProvider` wrapper. BlocProviders are lazy — see
  [`state_management.md`](state_management.md#blocprovider-is-lazy-by-default).
- [ ] State that must survive route transitions (e.g. the active tab on
  a screen that can be briefly unmounted when the URL leaves the route)
  needs to live **outside** the widget — in a `StateProvider` keyed by a
  stable identifier. See
  [`state_management.md`](state_management.md#persisting-state-across-shell-route-transitions).

Routing and URL:

- [ ] Every navigable state should be expressible as a URL (go_router).
  See [`routing.md`](routing.md).

Localization and brand:

- [ ] Every user-facing string will come from `context.l10n` — plan ARB
  keys up front, not at commit time. See
  [`localization.md`](localization.md).
- [ ] Every ARB key this change **adds** is read through `context.l10n` in
  the same change. A key that lands ahead of its call site gets translated
  into 21 locales and never rendered; the orphan ratchet (#3630) fails CI on
  it, and `arb_consistency_test` will not — an orphan exists in all 22
  locales, so parity passes. See
  [`localization.md`](localization.md#orphaned-keys-never-add-a-key-ahead-of-its-call-site).
- [ ] Copy matches brand voice (`brand-guidelines/TONE_OF_VOICE.md`).
- [ ] If the change writes or edits a non-English ARB value, it follows the
  per-locale register, dialect, and locked-term decisions in
  [`mobile/docs/LOCALIZATION_STYLE_GUIDE.md`](../../mobile/docs/LOCALIZATION_STYLE_GUIDE.md).
  A green ARB parity guard proves the key exists, not that it reads like
  Divine in that language.

---

## While implementing

Design system (check `divine_ui` first — most review nits map here):

- [ ] No hardcoded `Color(0x...)` literals. Use `VineTheme.*` colors;
  apply transparency via `.withValues(alpha: x)` on a theme color.
- [ ] No inline `TextStyle(...)`. Use a `VineTheme.*Font()` helper.
  If the design needs a style that doesn't exist, **add it to
  `VineTheme`** with a matching test (see coverage note below). See
  [`ui_theming.md`](ui_theming.md).
- [ ] No raw `Image.network` / `NetworkImage`. Use `VineCachedImage`.
- [ ] No raw `Icons.*` / `SvgPicture.asset(...)`. Use `DivineIcon` or
  `DivineIconButton`. Icon colors are picked automatically from the
  button variant — never pass color manually to icon-in-button cases.
- [ ] Each icon shows what its control does. `sparkle` means AI and
  highlights, never "nothing else fits"; when no icon fits, draw
  candidates and propose a new one. See
  [`ui_theming.md`](ui_theming.md#choose-an-icon-for-what-the-control-does).
- [ ] Uniform gaps between children in a `Row`/`Column` → use
  `spacing: N`, not manual `SizedBox` spacers. `SizedBox` is fine when
  gaps differ.
- [ ] Interactive tap targets (`GestureDetector`, `InkWell`, custom) are
  wrapped in `Semantics(button: true, label: ...)`. Decorative images
  use `ExcludeSemantics`. See [`accessibility.md`](accessibility.md).
- [ ] Every text field sets `keyboardType`, `textCapitalization` and
  `textInputAction` deliberately. Single-line fields chain: the last one
  is `.done`, every earlier one `.next`; Flutter traverses focus unless
  `onEditingComplete` overrides that default. A multiline field is not in
  the chain — it sets `.multiline`, `newline`, and `maxLines > 1`, so a
  form ending in one has no `done` field. Plus `autocorrect: false` on
  identifiers. Credential fields share an `AutofillGroup`, and successful
  submission calls `TextInput.finishAutofillContext()`. Adding a field
  means re-checking the one above it.
  See [`ui_theming.md`](ui_theming.md#text-fields).

Composition and style:

- [ ] No methods returning `Widget`. Extract to a widget class (private
  `_Xxx` inside the same file is fine). See
  [`code_style.md`](code_style.md).
- [ ] No `Future.delayed()` for UI timing. Use `AnimatedSwitcher`,
  animation controllers, stream listeners.
- [ ] No discarded `Timer` settles a `Completer`, including through a named
  same-file callback. Hold and cancel the timer or use lifecycle-owned
  `AsyncScope`; `check_uncancellable_timer_wait.sh` freezes production sites at
  zero (#8457).
- [ ] Build methods stay small — a high-level composition of widget
  classes.
- [ ] Check `context.mounted` after every `await` before using
  `BuildContext`.

Nostr identifiers:

- [ ] No Nostr identifier is shortened on its way into a log, analytics or
  debug sink. Drop the `.substring(0, 8)`, the `preview` local, and the mask
  helper — the full value is in scope at every site this has ever fired on. UI
  shortening stays allowed, but prefer `maxLines` + `TextOverflow.ellipsis` to
  cutting the string. Frozen at zero by `check_nostr_id_log_truncation.sh`
  (#3372); see [`AGENTS.md`](../../AGENTS.md) → Nostr And Async Rules.
- [ ] Every pubkey reaching a log/debug sink goes through `pubkeyForLogs`, so
  the line carries the full npub **and** the full hex. Hex greps against relay
  and backend rows; npub is the only form a person can paste into a client, and
  a Zendesk report is one-way, so the log has to carry both. Pass `whenNull:`
  when the call site's own wording for an absent value is itself diagnostic,
  and map a collection rather than passing it. A count, boolean or joined
  string is not a pubkey and needs nothing. Frozen at zero by
  `check_pubkey_log_encoding.sh` (#8066).
- [ ] A **secret** — `nsec`, `ncryptsec`, a raw private key — is not logged at
  all, whole or shortened. Truncation is not a security control; omit or redact
  whole (`BugReportConfig.sensitivePatterns`, `sanitizeForCrashReport`).

Scroll and navigation:

- [ ] `NestedScrollView` with a pinned `SliverPersistentHeader` needs a
  `topInset` in the delegate when the outer layout is edge-to-edge (no
  `SafeArea`). See
  [`ui_theming.md`](ui_theming.md#nestedscrollview-edge-to-edge-and-pinned-headers).
- [ ] For a video-adjacent navigation, choose pause ownership by navigator and
  presentation type: root-navigator route lifecycle already pauses the feed,
  so an owner is not needed for the pause alone — but prefer a pause-aware
  helper over a raw `showDialog`, which `check_raw_dialog_ceiling.sh` fails.
  A page owner releases the neighbouring players; a sheet keeps them warm,
  and holding both owners at once loses that. See
  [`ui_theming.md`](ui_theming.md#video-aware-navigation-and-overlays).

State management:

- [ ] Every `BlocProvider<X>(create: ...)` has a descendant that reads
  `X` via `context.read/watch/select<X>`, `BlocBuilder<X,`,
  `BlocListener<X,`, `BlocConsumer<X,`, or `BlocSelector<X,`. If not,
  either add `lazy: false` with a justification or delete the wrapper
  entirely — side effects in `create:` never fire without a consumer.
- [ ] Inside every `BlocProvider<X>(create: ...)` factory, any
  Riverpod-provided dependency whose identity can change at runtime
  (auth flip, account switch, sign-out, explicit `ref.invalidate`) is
  read via `ref.watch` *and* the surrounding `BlocProvider` carries a
  `ValueKey` over the dependency tuple. `ref.read` here silently
  captures stale state on the next dep rebuild — see
  [`state_management.md`](state_management.md#bridging-riverpod-provided-dependencies-into-blocprovider).
- [ ] No `ConsumerStatefulWidget` constructs a bloc with
  `late final SomeBloc _bloc = SomeBloc(repo: ref.read(...Provider))`
  in `initState` capturing an identity-flippable Riverpod
  dependency. The preferred fix is the Page/View split — push bloc
  construction into a `ConsumerWidget` parent that wraps a stateful
  child via `BlocProvider`-keyed-on-identity (the existing rule
  then covers the parent). See
  [`state_management.md`](state_management.md#stateful-widgets-that-hold-the-captured-dep-bloc-directly).
- [ ] "Is this mine" is decided from
  `ref.watch(nostrSessionProvider.select((s) => s.signedInPubkey))`, never
  from `NostrClient.publicKey` read through `nostrServiceProvider`: that
  cache is `''` until the client's key refresh and filling it rebuilds
  nothing. A repository resolves its owner with `resolvePublicKey()` at use.
  Guarded by `check_nostr_client_public_key_reads.sh` (#8321); a new read is
  fixed, not baselined. See
  [`state_management.md`](state_management.md#is-this-mine-comes-from-the-session-not-the-client).
- [ ] Anything that signs or publishes through the app-wide `NostrClient`
  waits on `nostrSessionProvider` reaching `nostrReady`; relay-free
  signing such as REST NIP-98 watches a signer-capability signal such as
  `currentAuthRpcCapabilityProvider` before sampling
  `canPublishNostrWritesNow`. Auth state only says the pubkey is known;
  a Keycast signer with no local key arrives after it. See
  [`state_management.md`](state_management.md#signing-readiness-identity-known-is-not-signer-ready).
- [ ] Every `emit` / `add` reachable across a suspension point — an
  `await`, a stream callback, a timer, an unawaited future — is guarded.
  Use `emitIfOpen` / `addIfOpen` from `lib/blocs/close_guard.dart`, or
  return early on `isClosed` *after* the await. `close()` does not cancel
  in-flight work, and the resumed call throws `Cannot emit new states /
  add new events after calling close`. A guard *before* the await is the
  bug, not the fix. An `on<Event>` handler's own `emit` parameter is
  exempt — `Bloc.close()` cancels it. See
  [`state_management.md`](state_management.md#work-that-outlives-close-emitifopen--addifopen).
- [ ] Detached work uses `runDetached` only when the caller does not need its
  result; it still reports `ReportableError` and programming-invariant
  failures. Do not use it to silence a defect. See
  [`error_handling.md`](error_handling.md#detached-work).
- [ ] No error strings / exception objects in BLoC `state`. Use status
  enums + `addError`. See [`state_management.md`](state_management.md).
- [ ] No mutable instance variables on a BLoC class. All state lives in
  the state object.

Testing:

- [ ] Any widget test that pumps code calling `context.l10n` includes
  `localizationsDelegates: appLocalizationsDelegates` and
  `supportedLocales: AppLocalizations.supportedLocales` on its
  `MaterialApp` — the generated `AppLocalizations.localizationsDelegates`
  alone covers the framework's `MaterialLocalizations`, not `material_ui`'s
  (#8916), and loads asynchronously because every locale is deferred for the
  web build.
- [ ] New public method on a strict-coverage package has a matching test
  **in the same PR**. 30 of the 58 packages under `mobile/packages/` gate
  at 100%, not just `divine_ui` — see
  [`testing.md`](testing.md#strict-coverage-packages) for the list and the
  command that regenerates it.
- [ ] Every test you add can FAIL. No `expect(true, isTrue)`, no test body
  that asserts nothing it controls, and no `group` that declares no test.
  Frozen at zero by `check_placeholder_tests.sh` (#3340, #9146) — a
  construction smoke test asserts `expect(() => Foo(), returnsNormally)`, a
  lifecycle pump asserts `expect(tester.takeException(), isNull)`. See
  [`testing.md`](testing.md#a-test-must-be-able-to-fail).
- [ ] Every "unchanged" assertion — `final before = read(); act();
  expect(read(), before)` — pins its baseline (`expect(before, isNotNull)`,
  `greaterThan(0)`, `hasLength(n)`) or sits beside an in-test positive control.
  Both operands come from the state under test, so with the method inert the
  test compares null with null and passes. Frozen at zero when the pair is the
  test's only assertion by `check_unpinned_unchanged_assertions.sh` (#8617). See
  [`testing.md`](testing.md#an-unchanged-assertion-needs-a-pinned-baseline).
- [ ] No new `skip:` / `@Skip`. A failing test on your branch is caused by
  your branch — fix it, delete it, or quarantine it behind a tag, never
  silence it. Frozen per file by `check_skip_ceiling.sh`; a baselined file
  may only shrink. See
  [`agent_workflow.md`](agent_workflow.md#5-failing-tests-are-never-acceptable-and-always-your-fault).

---

## Before committing

Run the verification sequence from `mobile/`:

```
dart format <changed files>
flutter analyze lib test integration_test
flutter test <scoped tests for your change>
```

Then:

- [ ] No debug `print` / `developer.log` / red-background markers /
  emoji TODOs left behind.
- [ ] No unused imports, unused locals, dead code from a removed
  approach.
- [ ] Format, analyze, and scoped tests all pass locally. **Never push
  red** — assume any failing test on your branch is caused by your diff.
  In the rare case it genuinely isn't, prove it both ways and report
  rather than patch. See
  [`agent_workflow.md`](agent_workflow.md#5-failing-tests-are-never-acceptable-and-always-your-fault)
  and [when the failure is not yours](agent_workflow.md#when-the-failure-is-not-yours).
- [ ] Generated files (Riverpod, JSON, Mockito, Drift) are
  regenerated and staged if you touched inputs.
- [ ] `pubspec.lock` churn from a different SDK/pub-resolver run is
  **discarded**, not committed — only commit lockfile changes that come
  from an explicit `flutter pub get` tied to a `pubspec.yaml` change.
- [ ] Commit message explains the *why* (1–2 sentence body), not just
  the *what*.

---

## Before opening or updating a PR

- [ ] **Rebased onto fresh `origin/main`** before publishing or final
  handoff, and whenever GitHub reports merge conflicts
  (`git fetch origin && git rebase origin/main`), then pushed with
  `--force-with-lease=<branch>:<noted-sha>` — only if every commit on the
  branch is yours, on the remote too: `<noted-sha>` is what `git ls-remote`
  shows for it before the rebase, and
  `git merge-base --is-ancestor <noted-sha> HEAD` must succeed. A branch that
  was never published gets a normal push.
  With commits you did not write on it, merge `origin/main` in to resolve
  conflicts or a stale base, and push without force. During PR review, if
  GitHub reports no merge conflicts and the push only addresses review feedback, push normally
  without a history-refresh rebase. See
  [`agent_workflow.md`](agent_workflow.md#2-rebase-when-publishing-finalizing-or-resolving-conflicts).
- [ ] PR targets `main`. **Never `--base <other-branch>`** — if this
  work depends on another in-flight branch, combine them into one PR.
  See [`agent_workflow.md`](agent_workflow.md#3-never-stack-prs--combine-dependent-features-into-one-bigger-pr).
- [ ] PR description follows `pull_request_template.md` (use
  `/pr-summary` to regenerate from commits).
- [ ] No deferred work in the diff. No `// TODO` (except
  transitional-code TODOs with tracking issues), no `@Skip`, no
  commented-out code, no half-finished refactors. See
  [`agent_workflow.md`](agent_workflow.md#4-do-not-accumulate-technical-debt).
- [ ] Screenshots or screen recordings attached for UI changes.
- [ ] Manual test plan covers both own-profile and other-profile paths
  (or equivalent primary vs secondary code paths) where relevant.
- [ ] CI: `build / build` (divine_ui coverage), `Analyze`,
  `Tests (shard N/total)` for every shard, `Goldens`, aggregate
  `Mobile CI`, `Format`, `Generated Files`, `Guards` all green before requesting
  review — plus `iOS Native Tests` whenever the change touches `mobile/ios`,
  a package's `ios/` or `darwin/` directory, a `pubspec.yaml`/`pubspec.lock`
  that decides plugin registration, or the workflow and detector themselves,
  and `Android App Unit Tests` on the same terms for `mobile/android` and a
  package's `android/` directory. Both also run on any fail-open path — an API
  failure, a PR at the 300-file compare cap or over 3000 changed files. A red `Goldens` on a UI change is usually a real visual
  regression — download its `golden-failures` artifact and look at the
  diff before assuming drift.
- [ ] **Checks watched to completion after the push**
  (`gh pr checks <n> --watch`), not merely launched. The handback
  comment is written *after* reading the result — never alongside the
  push. Red ⇒ fix and push again until green. The only acceptable red
  handback names the breaking commit and the PR that unblocks it; see
  [`agent_workflow.md`](agent_workflow.md#when-the-failure-is-not-yours).

## Responding to review

- [ ] Fetch **all** unresolved threads (including `isOutdated`) via
  GraphQL before triaging — comments on outdated lines still need a
  reply and a resolve.
- [ ] Categorize: blocking / nit / superseded / deferred.
- [ ] Sort by complexity; batch related fixes into one commit per
  workstream; post one reply per thread citing the commit SHA.
- [ ] Leave a single summary comment on the review tagging the reviewer
  when all their blockers are addressed; don't expect them to
  reconstruct it from 20 inline replies.
- [ ] **Re-reviewing your own prior findings against a fixed head** (not
  the first triage above): give each one a disposition — **verified
  fixed** (commit and evidence), **withdrawn** (why it was wrong),
  **accepted as nonblocking**, or **still blocking / unverified** — never
  infer "fixed" from a "fixed" comment, a resolved thread, or green CI
  alone. Resolve a thread you raised only once its finding has one of the
  first three dispositions; leave another reviewer's threads to them.
- [ ] When the disposition is clear, submit a fresh `APPROVE` through the
  same GitHub identity that requested changes, to supersede your own
  `CHANGES_REQUESTED` — a "fixed" comment or a resolved thread does not
  clear it by itself. See
  [`pr_takeover.md`](pr_takeover.md#close-the-loop-on-requested-changes).
