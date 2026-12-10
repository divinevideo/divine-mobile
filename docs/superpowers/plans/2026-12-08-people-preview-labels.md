# People preview label support implementation plan

> For agentic workers: use superpowers:executing-plans, implementing each task with regression tests and a final independent complete-diff review.

**Builder review rulings:** readiness must cover intended and relay-confirmed followed labelers, matching fully applied stored-events completion, age revisions, preview-specific evaluation, and explicit metadata bounds; these are acceptance requirements, not deferred work.

**Goal:** Retain discovery previews with current viewer warning preferences.

**Architecture:** Negotiate v2 safety metadata from the bounded API reader. A client cubit combines complete API metadata with existing trusted-labeler and content-filter state before media renders.

**Tech stack:** Rust/Axum/ClickHouse, Flutter/Dart/BLoC.

**Spec:** docs/superpowers/specs/2026-12-08-people-preview-labels-design.md

## Global constraints

Preserve v1 compatibility, default-off flags, account exclusions, archive suppression, full identifiers, existing query bounds, existing localized copy, and explicit preview navigation. No per-card relay read or decoder.

## Review focus

Unknown and bare warnings must not render uncovered media; account/label/filter changes must retire reveals; incomplete history must not mean no labels; a missing hash or coordinate must not skip trusted warning scopes; partial database reads must not attest completeness.

## Task 1: Negotiated API preview metadata

Files: Funnelcake crates/clickhouse/src/follow_suggestions.rs, crates/api/src/follow_suggestions.rs and follow_suggestion_tests.rs, associated storage fixtures and contract tests, canonical query-cost adapter, docs/follow-suggestions.md.

- [ ] Add failing API/storage regressions for v1 compatibility, v2 complete metadata and creator warning extraction, unknown/bare warnings, malformed identity/media, error propagation and version-bound cursors.
- [ ] Extend the narrow video row with safety tags and kind/d-tag from the same qualifying row; preserve six-ID batching and all existing limits.
- [ ] Add v2 negotiation, preview metadata and strict parsing; keep v1 avatar-only and archive claims off.
- [ ] Run affected storage/API tests and required local validation; measure exact prepared SQL with the canonical adapter and obtain independent performance evidence.
- [ ] Commit, publish a focused PR targeting main, request platform review and inspect checks.

## Task 2: Client safety models and policy state

Files: mobile/packages/models/lib/src/follow_suggestions.dart and tests, funnelcake_api_client source/test, mobile/lib/blocs/find_people/find_people_preview_cubit.dart and test, mobile/lib/services/find_people_preview_policy.dart and tests, existing ModerationLabelService plus an extracted helper module/tests, relevant fixtures.

- [ ] Add failing parser/API regressions for complete v2 metadata, malformed safety fields, wrong identity and old/malformed responses.
- [ ] Add tests for readiness, all label sources/scopes, live preference/label changes, unknown warnings, age gates and close/account retirement, delayed/unconfirmed followed lists, two-labeler reconciliation, reconnect EOSE, and age revocation without preference writes.
- [ ] Add strict preview model parsing; request/require policy v2.
- [ ] Expose label-cache readiness and change notifications without growing the existing service beyond its line ceiling; extract focused pure helpers as necessary. Do not create a second label cache or query path.
- [ ] Implement injected preview policy cubit with cancellable subscriptions and guarded emissions. Reuse effective content preference semantics; server warning labels participate in Warn as well as Hide.
- [ ] Run models/API/cubit/service tests and analysis; commit generated changes if inputs require regeneration.

## Task 3: Safe preview rendering and delivery

Files: mobile/lib/screens/find_people/widgets/find_people_recommendations.dart and a focused preview widget module, mobile/test/screens/find_people/find_people_video_cards_test.dart, mobile/docs/PEOPLE_DISCOVERY.md.

- [ ] Add failing widget regressions for Show/Warn/Hide, no hidden image/blurhash requests, delayed/partial metadata, reveal reset, filter changes, account changes, thumbnail failure and light/dark/large text.
- [ ] Wire policy state through a Page/View boundary. Paint only the safe state; use a compact opaque warning with explicit reveal and reset it when the preview's preference or warning set changes, not on unrelated policy revisions.
- [ ] Verify real rendered screenshots, relevant goldens/localization checks, affected tests and analyzer. Execute hot reload if a debug app is available; record the actual limitation otherwise.
- [ ] Update deployment/contract docs and the new mobile PR description (the preceding UI PR merged during implementation) around the final behavior, preserving agent provenance.
- [ ] Obtain fresh complete-diff review, commit and publish the new branch after rebase; request the mapped reviewers and inspect all checks before handoff.


## Execution and final review record

The earlier mobile UI PR merged during implementation. This extension now uses a new branch from fresh `origin/main` (`3c54dc40eb740e96f395f33bfb9a5b292df69605`) and will have its own PR; no merged branch is updated.

The fresh private whole-diff reviewer examined staged tree `caf9998ed2235789ce776e698968db52fdb5d579` and requested changes. One regression-backed fix pass addresses its Critical/Important findings:

- Bare NIP-36 warnings retain a Warn floor; unknown/Other Show cannot uncover them.
- History paging consumes the SDK's cap/network evidence. Saturated timestamp gaps preserve partial warnings but never attest completeness; explicit exhaustive completion can prove a full bucket.
- Readiness requires every serving relay and a matching uncapped stored-events phase whose delivered callbacks have all applied. Socket loss, replay, account/client teardown and stale callbacks retire media/reveals.
- Replay uses a fixed generation floor while draining. A controlled advancing-floor mutant failed the 20-minute newest-first replay regression by dropping the older Hide warning; the fixed implementation was restored.
- FollowRepository publishes the exact relay-confirmed owner/event/membership snapshot independently of optimistic changes. Same-membership confirmation emits; pending/failed unfollows retain the old confirmed trust set.
- A successful saved-filter load is separate from legacy initialized-with-defaults recovery. Reload publishes unavailable/loaded readiness transitions.
- Aggregate raw label bytes are counted before normalization across both arrays.
- The compact feed warning retains visible localized text and creates no media widgets.

Final: Ruling: the compact warning finding is Important because an icon alone does not give a sighted user a visible warning; include it in this fix pass. Cost if wrong: extra UI scope and one widget regression.
Final: Ruling: backend completeness and cost remain in the separate backend PR and independent review, with both feature defaults off. Cost if wrong: the client could ship without a matching deployed policy; rollout remains gated on contract verification.
Final: Ruling: screenshots/native execution were attempted but blocked by the active Xcode's Swift 6.2.3 versus the pinned package's Swift 6.3 requirement; the alternate Xcode has an unaccepted license. Use rendered widget behavior, goldens and hosted validation, recording this limitation. Cost if wrong: native visual defects can escape until platform validation.
Final: Ruling: no creator-owner exception is added because the recommendations repository excludes the viewer's own key. Cost if wrong: an unexpected self suggestion would apply the existing shared owner's policy.

The paired backend review added strict adult warning spellings. Regression tests reproduced uncovered age-restriction handling for `#adult`, `#NSFW` and `age-restricted`. The preview policy now applies canonical adult-category preferences to the known aliases and the existing combined adult playback restriction to generic age restrictions. Every source, protected-minor transitions, and mixed adult-category preferences are covered. Unknown warning categories retain their Warn floor.

No deferred minor findings. Validation evidence and final tested commits are recorded in the PRs. The existing flags remain disabled; this task does not deploy, merge or approve a release.


## External review follow-up

The subsequent review at client head `3b81658488117942c44b6d44527be8d1855c1483`
identified five remaining coverage and recovery gaps. This focused fix pass:

- Removes the shared tail's aggregate 500-event limit, retaining later feed warnings.
- Exposes immutable per-relay coverage and invalidates it on CLOSED, authentication,
  disconnect and request revisions; outstanding terminal responses cannot certify
  a newer request. Delivered callbacks must finish applying before readiness.
- Allows an empty reconnect EOSE to complete its own current generation.
- Retains untrimmed history pages and chooses the next cursor from each relay's
  network summary. Saturated seconds remain incomplete; ignored cursors stop
  without losing collected warnings.
- Recovers expired replay and newly required relay history automatically with
  bounded coalesced retries, preserving known warnings throughout recovery.

Regression coverage includes 501 stored warnings, partial and late CLOSED,
authentication response ordering, empty reconnect, silent replay expiry, new relay
cohorts, unequal relay page caps, ignored cursors and fresh tail identities.
Current validation and final tested commit are recorded in the PR after checks.
