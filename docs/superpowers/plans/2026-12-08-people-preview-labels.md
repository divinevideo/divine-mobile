# People preview label support implementation plan

> For agentic workers: use superpowers:executing-plans, implementing each task with regression tests and a final independent complete-diff review.

**Goal:** Retain discovery previews with current viewer warning preferences.

**Architecture:** Negotiate v2 safety metadata from the bounded API reader. A client cubit combines complete API metadata with existing trusted-labeler and content-filter state before media renders.

**Tech stack:** Rust/Axum/ClickHouse, Flutter/Dart/BLoC.

**Spec:** docs/superpowers/specs/2026-12-08-people-preview-labels-design.md

## Global constraints

Preserve v1 compatibility, default-off flags, account exclusions, archive suppression, full identifiers, existing query bounds, existing localized copy, and explicit preview navigation. No per-card relay read or decoder.

## Review focus

Unknown and bare warnings must not render uncovered media; account/label/filter changes must retire reveals; incomplete history must not mean no labels; a missing hash or coordinate must not skip trusted warning scopes; partial database reads must not attest completeness.

## Task 1: Negotiated API preview metadata

Files: Funnelcake crates/clickhouse/src/follow_suggestions.rs, crates/api/src/follow_suggestions.rs and follow_suggestion_tests.rs, associated storage fixtures and integration tests, canonical query-cost adapter, docs/follow-suggestions.md.

- [ ] Add failing API/storage regressions for v1 compatibility, v2 complete metadata and creator warning extraction, unknown/bare warnings, malformed identity/media, error propagation and version-bound cursors.
- [ ] Extend the narrow video row with safety tags and kind/d-tag from the same qualifying row; preserve six-ID batching and all existing limits.
- [ ] Add v2 negotiation, preview metadata and strict parsing; keep v1 avatar-only and archive claims off.
- [ ] Run affected storage/API tests and required local validation; measure exact prepared SQL with the canonical adapter and obtain independent performance evidence.
- [ ] Commit, publish a focused PR targeting main, request platform review and inspect checks.

## Task 2: Client safety models and policy state

Files: mobile/packages/models/lib/src/follow_suggestions.dart and tests, funnelcake_api_client source/test, mobile/lib/blocs/find_people/find_people_preview_cubit.dart and test, existing ModerationLabelService plus an extracted helper module/tests, relevant fixtures.

- [ ] Add failing parser/API regressions for complete v2 metadata, malformed safety fields, wrong identity and old/malformed responses.
- [ ] Add tests for readiness, all label sources/scopes, live preference/label changes, unknown warnings, age gates and close/account retirement.
- [ ] Add strict preview model parsing; request/require policy v2.
- [ ] Expose label-cache readiness and change notifications without growing the existing service beyond its line ceiling; extract focused pure helpers as necessary. Do not create a second label cache or query path.
- [ ] Implement injected preview policy cubit with cancellable subscriptions and guarded emissions. Reuse effective content preference semantics; server warning labels participate in Warn as well as Hide.
- [ ] Run models/API/cubit/service tests and analysis; commit generated changes if inputs require regeneration.

## Task 3: Safe preview rendering and delivery

Files: mobile/lib/screens/find_people/widgets/find_people_recommendations.dart and a focused preview widget module, mobile/test/screens/find_people/find_people_video_cards_test.dart, mobile/docs/PEOPLE_DISCOVERY.md.

- [ ] Add failing widget regressions for Show/Warn/Hide, no hidden image/blurhash requests, delayed/partial metadata, reveal reset, filter changes, account changes, thumbnail failure and light/dark/large text.
- [ ] Wire policy state through a Page/View boundary. Paint only the safe state; use a compact opaque warning with explicit reveal and reset it on every policy revision.
- [ ] Verify real rendered screenshots, relevant goldens/localization checks, affected tests and analyzer. Execute hot reload if a debug app is available; record the actual limitation otherwise.
- [ ] Update deployment/contract docs and the existing mobile PR description around the final behavior, preserving agent provenance.
- [ ] Obtain fresh complete-diff review, commit and push with the lease pinned to the previously observed remote head after rebase; re-request the stale reviewer and inspect all checks before handoff.
