# Fast Video Sharing and DM Push Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal.** Send a video to a frequent recipient in two taps and give the sender accurate delivery status. Alert people to new DMs from contacts they already know, never from strangers, and open the exact message.

**Architecture.** Part A keeps the existing share sheet, account-owned NIP-17 outbox and playback routes. A single local transaction queues the eligible recipients, and an app-shell cubit observes delivery after the sheet closes. Part B proposes opt-in DM alerts through divine-push-service after the relay has stored the recipient wrap. A registered push ticket authorizes the alert, which says only **New message**. The notification path leaves the DM sealed for normal app ingestion. The owner's [Part B decisions](#part-b-decisions-owner-2026-12-06) settle who may alert and what revokes a ticket. One question on blocks and mutes across devices is still open there.

**Tech stack.** Flutter, BLoC, Drift, SharedPreferences, GoRouter, NIP-17/NIP-59, Funnelcake relay (Rust, ClickHouse), divine-push-service (Rust, Redis), FCM and APNs.

**Reviewed source revisions.** Divine Mobile `246bc6f7cdecf1ac6a5eaf5c92e34e68e3061eef`, divine-push-service `e408cd2460b5ead5e498b10e4300303552535231`, Funnelcake `a2b0afaf82300839e8af80a831f0a12e0a685929` (Part B checked against `dfbe2525d3ab9345e0789510679b87d37ae22b59`), and GitOps `96a93fda96d3c4444219143897e12137513d1c97`. These are source revisions, with deployed state and performance measured during execution.

**Spec.** The [product behavior](#product-behavior) and [timing targets](#timing-targets) below. Task numbers identify workstreams. Follow the [release order](#release-order) for dependencies.

**Revision note.** The [traceability table](#review-traceability) retains the original review findings. This revision defines the evidence for **Sent**, records the mixed-version opt-in behavior, and records the owner's 2026-11-28 choice of push tickets with a wrap-key proof. The owner rejected the alternative, where the phone decides, for battery cost.

## Implementation status

| Task | State |
| --- | --- |
| A1 | Pending. Capture a physical-device baseline and implement the analytics contract and tracker. |
| A2–A4 | Merged in [#11462](https://github.com/divinevideo/divine-mobile/pull/11462), with the quick-send interaction updated in [#11576](https://github.com/divinevideo/divine-mobile/pull/11576). |
| A5 | Merged in [#11464](https://github.com/divinevideo/divine-mobile/pull/11464). |
| A6–A7 | Merged in [#11465](https://github.com/divinevideo/divine-mobile/pull/11465). |
| B3a | Merged in [divine-push-service#99](https://github.com/divinevideo/divine-push-service/pull/99). Confirm deployment before end-to-end staging. |
| B0 | Decided 2026-11-28: push tickets |
| B1 | Merged in [divine-funnelcake#1623](https://github.com/divinevideo/divine-funnelcake/pull/1623). Enable after its staging gate. |
| B2 | In review in [divine-funnelcake#1702](https://github.com/divinevideo/divine-funnelcake/pull/1702). |
| B3b | In review in [divine-push-service#102](https://github.com/divinevideo/divine-push-service/pull/102). |
| B4a–B4c | In review in [#11842](https://github.com/divinevideo/divine-mobile/pull/11842). |
| K1 | In review in [keycast#475](https://github.com/divinevideo/keycast/pull/475). |
| B5 | Pending staging and pilot. |

The A2–A7 and B3a checklists retain the original implementation steps for reference. Use the merged code for current behavior.

## Product behavior

- Tap **Share** to see up to six eligible recent recipients on the first frame when their display identities are warm.
  - In quick-send mode, tap a person's avatar to send or long-press it to open the composer with that person selected. In the composer, tap to change the selection.
  - The keyboard opens only on **Add a message**. Each person appears once. Visible rows keep their positions, and a recipient who becomes ineligible is disabled in place.
- Send responds immediately with a pressed state. Once the eligible recipients are durably queued, give one light haptic, close the sheet and restore the video’s prior playback state. If zero recipients are queued, keep the sheet open, preserve the note and report the failure. A partial result names the recipients who were refused.
  - An app-level snackbar shows **Sending…** with **View chat** when there is one queued conversation. It becomes **Sent** when the configured recipient delivery route accepts the wrap. This is a relay acknowledgment, with storage guaranteed only on relays that explicitly provide that guarantee. Read and play are separate events.
  - After 20 s with unresolved delivery, show **Will send when {name} is reachable** only for a held inbox lookup. Use neutral queued copy for offline or unconfirmed attempts. Show **Couldn't send yet** for a failed attempt, with **View chat** for an existing queued conversation.
- **Copy link** and **Share via** hand off immediately with a cached short link when available and the canonical link otherwise. Both complete independently of network work.
- Received shares render a stable play card while metadata loads. The inbox preview reads **Shared a video**, with any note kept. Play opens the clip and Back restores the conversation and reply context.
- DM push is opt-in.
  - The initial rollout targets a generic **New message** alert for eligible 1:1 and group DMs accepted by the configured Divine notify relay. A DM delivered solely through a third-party inbox relay still arrives through normal ingest. The alert carries no sender or content.
  - Unknown contacts should land in **Message requests** without an alert. After a reply makes a contact eligible, alerts still require successful ticket delivery and active registration. A group message alerts only when its sender holds the recipient's ticket, and a ticket a contact passes on alerts like their own ([Part B decisions](#part-b-decisions-owner-2026-12-06)).
  - The target is at most one alert per contact per 30 s. The proposed server control coalesces per ticket.
  - The alert opens Messages and focuses the verified inbound message. If the message is unavailable, the tap lands in Messages with a defined fallback and a bounded wait.

## Global constraints

- Keep NIP-17 gift wraps, the structured video citation (`q` tag plus `nostr:` URI), the canonical URL fallback, `skipNip04Fallback: true`, and account-owned retries keyed by rumor id.
- Apply message requests, blocks, applicable mute rules, protected-minor restrictions and media safety rules at every entry point. A push is an untrusted navigation hint.
- Share and DM push analytics carry no sender, recipient, thread, wrap, rumor or content identifiers, including through common event envelopes and existing share-attributed playback hooks. Honor the existing analytics consent gate.
- Use the current generic DM push payload during rollout. Its seven application fields are `type`, `eventId`, `receiverPubkey`, `receiverNpub`, `eventKind`, `title` and `body`. The delivery layer also includes `deliveryTtlSeconds`, and APNs places `title` and `body` in `aps.alert`. Send and retain only the operational metadata needed by the approved privacy model.
- User DM push stays off until the B0 staging proof and B5 matrix are complete.
- Localize new copy and semantic labels. Cover touch targets, focus order, screen-reader announcements, dark and light appearance, and reduced motion. Run Flutter commands from `mobile/` unless a package directory is specified. Run Drift and typed route generation for their respective source changes and commit the generated files during implementation.

## Review focus

| Case | Required behavior | Owning test |
| --- | --- | --- |
| App killed during a multi-recipient send | All eligible rows survive, or none do and the sheet never confirms | A3 |
| Block or account switch while the sheet is open | Recheck at send time, disable rows in place and prevent cross-account sends or feedback | A2–A4 |
| Sender history sync or legacy relay acknowledgment arrives | A self-copy cannot turn a queued share into **Sent**. Only the configured recipient route’s acknowledgment advances status | A4 |
| A tap addresses a reaction, deletion, second wrap, request or switched account | Route only after verified, owner-scoped ingest. Terminal cases settle immediately and unknown wraps have a bounded wait | A6–A7 |
| Missing preferences, a legacy device, a stranger without a ticket, or simultaneous reposts of a wrap | Absent consent, capability or registered ticket suppresses delivery. Retries and duplicate submissions consume at most one eligible notification decision | B2–B3b |

---

## Part A — Mobile sharing and notification navigation

### Task A1: Baseline and privacy-safe measurement

**Files:**
- Modify: `mobile/lib/features/consumption_analytics/consumption_analytics_tracker.dart`
- Modify (separate PR in Divine Context): `analytics/event-contract.yaml`, plus regenerated artifacts
- Test: `mobile/test/features/consumption_analytics/consumption_analytics_tracker_test.dart`

**Interfaces:**
- Produces:
  - `Future<void> shareEnqueued({required int recipientCount, required Duration tapToDurable})`
  - `Object sharedVideoOpened()` returns an opaque local token for a play-card open. Its metric is asynchronous and independent of playback.
  - `Future<void> sharedVideoFirstPlay({required Object openToken})` records the first rendered frame, once, for the matching open. Measure from the open timestamp using the tracker clock.
  - The open token lives only in memory. The governed analytics event schema and common envelope exclude content and DM identifiers. A push tap that only focuses a message emits no video open or play event.

- [ ] **Step 1: Record the device baseline before adding analytics.** On one mid-range Android and one iPhone, warm and cold, use Flutter DevTools timeline traces of the current sharing flow. For a before-and-after comparison with A2–A5, also measure a build from before those PRs merged. Record the p50 and p95 of:
  - Share tap → first sheet frame with contacts
  - Send tap → sheet’s local queue confirmation
  - Copy tap → clipboard write
  - Share via tap → platform sheet
  - Card tap → first video frame

  Record build SHA, device, network, sample count and p50/p95. Repeat on a throttled network and in airplane mode. Mark unavailable paths separately from latency samples and save the results under [Baseline](#baseline). Capture staged push-to-focus timing once A7 and B3a are deployed there.
- [ ] **Step 2: Land the contract change in Divine Context as its own PR**, and regenerate the mobile analytics artifacts once it merges. Steps 3–6 wait on this; Tasks A2–A5 do not.
- [ ] **Step 3: Write failing tracker tests.**
  - `sharedVideoFirstPlay is recorded once per open when the player fires twice`: open, two first-frame callbacks, one recorded event.
  - `abandoned open records zero plays`: open with no frame, zero `sharedVideoFirstPlay`.
  - `share analytics omit DM and content identifiers`: assert the complete serialized events and their common envelope omit the identifier fields. Assert the existing playback hook emits no content-attributed event for this DM entry.
- [ ] **Step 4: Implement.** Add per-open attribution state in the tracker, keyed by an in-memory open token, with timings bucketed to 100 ms. Reuse existing labels through the governed schema only where the event remains identifier-free. Pass the local open token through the A5 card-to-player path so concurrent opens and stale frame callbacks cannot mix.
- [ ] **Step 5: Run** `cd mobile && flutter test test/features/consumption_analytics/`. Expected: PASS.
- [ ] **Step 6: Commit** `feat(analytics): measure share enqueue and shared-video plays without content ids`.

### Task A2: Account-scoped recents on the first frame, and a stable, gated sheet

**Files:**
- Create: `mobile/lib/services/share_recents_store.dart`
- Modify:
  - `mobile/lib/services/video_sharing_service.dart` (drop `_recentlySharedWith` and `_shareHistory`)
  - `mobile/lib/providers/video_providers.dart` and its generated part where wiring changes
  - `mobile/lib/services/user_data_cleanup_service.dart` and `mobile/lib/startup/app_side_effects.dart`
  - `mobile/lib/blocs/share_sheet/share_sheet_{bloc,event,state}.dart`
  - `mobile/lib/widgets/video_feed_item/actions/{share_action_button,share_with_section}.dart`
  - `mobile/lib/l10n/app_*.arb`
- Test:
  - `mobile/test/services/share_recents_store_test.dart` and `mobile/test/services/user_data_cleanup_service_test.dart`
  - `mobile/test/blocs/share_sheet/share_sheet_bloc_test.dart`
  - `mobile/test/widgets/video_feed_item/actions/share_action_button_test.dart`

**Interfaces:**
- Produces `ShareRecentsStore` (SharedPreferences-backed, `pubkey-scoped` under `.claude/rules/data_foundation.md`):
  - Key `share_recents_v1_<ownerPubkeyHex>`, holding a JSON list of at most 6 lowercase hex pubkeys, newest first.
  - `List<ShareableUser> snapshot(String ownerPubkey)` returns a synchronous, in-memory snapshot of resolved identities.
  - `Future<void> warm(String ownerPubkey)` loads preferences and cached profiles off the share path.
  - `Future<void> recordQueued(String ownerPubkey, Iterable<String> recipients)` records the recipients of a committed enqueue. Preference writes are serialized per owner and failure leaves the queued DM intact.
  - `Future<void> clearFor(String ownerPubkey)`
- Produces `ShareSheetState.contacts`, populated in the bloc constructor from `snapshot(currentUserPubkey)`. The snapshot already holds display identities because the existing local profile lookup is asynchronous. Filter it through `_isSupportedRecipient` and `isEligible`; start with no recents if warming is still pending and append later.
- Produces `ShareSheetSendRequested({String? message, ShareableUser? only})`. There is one event class, so the single `droppable()` transformer covers both the per-row Send and the composer Send.
- Produces `ShareSheetState.disabledPubkeys` (`Set<String>`).
- Consumes `UserRankingSignalsLoader.isEligible` (`user_ranking_signals_loader.dart:59-64`) and `ContentBlocklistRepository.changes` (`content_blocklist_repository.dart:248`).

- [ ] **Step 1: Write failing store tests.**
  - `snapshot is empty for an account that never shared`.
  - `account B never sees account A's recents`: record for A, assert `snapshot(B)` is empty.
  - `recordQueued dedups and caps at 6`.
  - `clearFor removes only that owner's key`: race it with a pending warm and record, then verify neither repopulates the removed account.
- [ ] **Step 2: Write failing bloc tests.**
  - `initial state already contains eligible cached recents` (the loader futures are held open).
  - `self, retired and blocked recents are excluded from the initial state`.
  - `rows keep their index after ranking resolves`: assert the index of every initial pubkey is unchanged.
  - `a block arriving while open disables the row in place`: index unchanged, pubkey in `disabledPubkeys`.
  - `send refuses a recipient blocked after selection`: block after toggle, then send. The service is never called for that pubkey, and the result lists them as not sent. Cover an ineligible picker result and an account switch during a pending load.
  - `a second send while one is in flight is dropped and the in-flight send still completes once`.
- [ ] **Step 3: Write failing widget tests.**
  - `per-row Send dispatches exactly one send for that recipient only`.
  - `selecting an avatar dispatches zero sends`.
  - `per-row Send is hidden while any recipient is selected or the message box has text`.
  - `all Send controls show a busy state and ignore taps while isSending`.
  - `keyboard opens only on Add a message`.
- [ ] **Step 4: Run them.** Expected: FAIL.
- [ ] **Step 5. Implement the store.** Warm it from the app-shell auth listener when identity is known. Let asynchronous contact loading join that same warm operation and append any late recents by identity. Discard stale results on sign-out or owner change.
- [ ] **Step 6: Add the store's removal cleanup.** Clean up from the account-removal path and from `sweepRowsOfUnknownAccounts()` (`user_data_cleanup_service.dart:146`) for pubkeys no longer known. Do not clear on an account switch.
- [ ] **Step 7: Implement the bloc changes.**
  - Ranked contacts only append below the frozen first-frame rows; `mergeVisibleContacts` keeps the first-frame order.
  - The send handler uses `[only]` when `only` is present, or a snapshot of `selectedRecipients` for composer send. Recheck `_isSupportedRecipient` and `isEligible`. Preserve newly refused selections in the attempted outcome even if the live selection has already been disabled.
  - The bloc subscribes to `changes` and adds blocked pubkeys to `disabledPubkeys`.
  - Keep Find People selections in the composer’s selected-recipient area and append new contacts below the frozen rows. An ineligibility update also invalidates the selection. Run the existing repository send policy again at enqueue and publish.
- [ ] **Step 8: Run** `flutter test test/services/share_recents_store_test.dart test/blocs/share_sheet test/widgets/video_feed_item/actions/share_action_button_test.dart`. Expected: PASS.
- [ ] **Step 9. Run** `flutter test test/l10n/arb_consistency_test.dart test/services/user_data_cleanup_service_test.dart`, then `bash scripts/check_orphaned_arb_key_floor.sh`, `bash scripts/check_prefs_key_classification.sh` and `bash scripts/check_untested_services_floor.sh` from `mobile/`. Regenerate provider outputs if their source inputs changed.
- [ ] **Step 10: Commit** `feat(share): show account-scoped recents instantly with a stable per-row send`.

### Task A3: Enqueue every recipient of a share in one transaction

**Files:**
- Modify:
  - `mobile/packages/db_client/lib/src/database/daos/outgoing_dms_dao.dart`
  - `mobile/packages/dm_repository/lib/src/dm_repository.dart` (`_prepareAndEnqueueSend` around L7300-7440, `sendSharedVideo` at L8001)
  - `mobile/lib/services/video_sharing_service.dart`, `mobile/lib/blocs/share_sheet/share_sheet_bloc.dart` and `mobile/lib/blocs/share_sheet/share_sheet_state.dart`
- Test:
  - `mobile/packages/db_client/test/src/database/daos/outgoing_dms_dao_test.dart`
  - `mobile/packages/dm_repository/test/src/dm_share_fanout_test.dart` (new)
  - `mobile/test/blocs/share_sheet/share_sheet_durable_send_test.dart`

**Interfaces:**
- Produces `Future<void> OutgoingDmsDao.enqueueAll(List<OutgoingDm> rows, {required bool Function() isCurrent})`: one transaction, plain `insert` (`InsertMode.insert`) per row. Batch rumors are freshly minted, so a primary-key collision is a bug and must roll the whole batch back. `insertOrIgnore` would hide it.
- Produces `Future<Map<String, ShareEnqueueOutcome>> DmRepository.enqueueSharedVideoBatch({required List<String> recipientPubkeys, required String baseContent, required int videoKind, required String videoAuthorPubkey, String? videoDTag, String? videoEventId, String? relayHint})`.
  - Normalize and deduplicate recipient keys. Capture owner and environment once. Extract side-effect-free row preparation from `_prepareAndEnqueueSend` and reuse the existing citation builder from `sendSharedVideo`. Share preparation yields a row or a typed refusal and requires an outbox DAO.
  - Recheck the captured account and generation immediately before and within the enqueue transaction so a switch during insertion can roll it back. After commit, hand the rows to the same per-rumor recovery locks and retry signaling as `enqueueSend`. If the account switched after commit, leave the rows for the original account’s recovery sweep.
  - `ShareEnqueueOutcome` is a sealed type: `queued(String rumorId, String conversationId)`, `blocked`, `tooLong`, `refused(String reason)`.
- Changes `ShareDelivery` to `{ queued, notSent }`: `queued` carries `rumorId` and `conversationId`, and the old `sent` and `retrying` are removed. `VideoSharingService.shareVideoWithMultipleUsers` delegates to the batch call.

- [ ] **Step 1: Write the failing DAO test** `enqueueAll inserts nothing when the transaction throws`: pass two rows with the same `id`, expect a throw, and assert zero rows remain.
- [ ] **Step 2: Write the failing repository tests.**
  - `three recipients produce three queue rows with distinct rumor ids and one transaction`.
  - `a refused recipient gets no row while the others are queued`.
  - `a throw before enqueueAll leaves zero rows`. Cover duplicate input, a missing DAO and an account switch during policy checks and during the transaction.
  - `background delivery starts only after enqueueAll completes`, using a gated fake transport.
  - `restart replays queued rows with their original rumor ids`, re-driven by `OutgoingDmRetryService` with real Drift.
- [ ] **Step 3: Extend `share_sheet_durable_send_test.dart`.**
  - The sheet confirms only after the batch returns.
  - It shows only queue confirmation while transport is held, and keeps the sheet and note when all recipients are refused.
  - Results for one accepted and one refused recipient name both.
- [ ] **Step 4: Run them.** Expected: FAIL.
- [ ] **Step 5: Implement**, keeping `sendMessage`'s single-recipient behavior byte-for-byte for its other callers.
- [ ] **Step 6: Run the tests.**
  - `cd mobile/packages/dm_repository && flutter test test/src/dm_share_fanout_test.dart test/src/dm_enqueue_send_test.dart test/src/dm_background_delivery_test.dart`
  - `cd mobile/packages/db_client && flutter test test/src/database/daos/outgoing_dms_dao_test.dart`
  - `cd mobile && flutter test test/blocs/share_sheet test/services/video_sharing_service_test.dart`

  Expected: PASS, with package coverage floors unchanged.
- [ ] **Step 7: Commit** `fix(dm): enqueue every recipient of a share in one transaction`.

### Task A4: Delivery-state stream and app-shell status

**Files**
- Modify `mobile/packages/dm_repository/lib/src/dm_repository.dart`, `mobile/packages/db_client/lib/src/database/tables.dart`, its migrations and the outgoing/message DAOs, `mobile/lib/router/app_shell.dart`, the share sheet action widget and `mobile/lib/l10n/app_*.arb`.
- Add `mobile/lib/blocs/share_delivery/share_delivery_cubit.dart`, plus `dm_delivery_state_test.dart` under the DM repository tests, `mobile/test/blocs/share_delivery/share_delivery_cubit_test.dart` and `mobile/test/router/app_shell_share_delivery_test.dart`.

**Interfaces**
- `enum DmDeliveryState { queued, held, accepted, failed, cancelled }` and `Stream<DmDeliveryState> DmRepository.watchDeliveryState({required String ownerPubkey, required String rumorId})` observes a single consistent Drift snapshot of both tables. Use the same owner/environment isolation as the outbox and emit only changes.
- Add a nullable local `recipientAcceptedEnvironment` marker on sent message rows. Set it to the captured environment only in the same transaction that finalizes a recipient publish in the initial and recovery paths. An existing sender history row may need an in-place update because the message insert can be ignored. Historical and synced rows without the marker supply no acceptance evidence.
- `ShareDeliveryCubit.track({required String ownerPubkey, required List<ShareDeliveryRecipient> recipients})` takes the display name and typed enqueue outcome for each attempted recipient. Queued outcomes carry the rumor and conversation ids. The cubit owns timers and subscriptions, stops them on close or identity change, and updates the current snackbar without stacking one per state transition.

| Observed evidence | State |
| --- | --- |
| Outgoing row blocked or stopped | `cancelled` |
| Recipient wrap status sent, or a visible own message with the local `recipientAcceptedEnvironment` matching the active environment | `accepted` |
| Pending or failed row for which `_heldPoolWrapId` is set | `held` |
| Other failed recipient attempts, including when automatic retries are exhausted | `failed` |
| Other pending recipient attempts, including an unconfirmed wrap | `queued` |
| No qualifying outgoing or accepted message evidence | `cancelled` |

The repository already distinguishes `found`, `absent` and `unreadable` kind-10050 lookups. A positive OK from the configured recipient route counts in the first two cases, including the fallback pool when absence is established. An OK from the pool while the lookup is unreadable remains held. A stored sender self-copy and a success for the self-wrap alone supply no evidence of recipient acceptance.

- [ ] **Step 1. Write failing Drift integration tests.** Cover each table row above, a self-copy synced before recipient ACK, partial success with the self-wrap still retrying, both wraps completing and the outgoing row disappearing atomically, and recovery accepting an unreadable inbox’s held wrap only after the repository confirms the delivery route. Apply the migration to an older DB fixture.
- [ ] **Step 2. Write failing cubit and shell tests.** Cover Sending → Sent, 20 s → held or offline copy, failure followed by successful retry, mixed outcomes, two overlapping shares and an account switch. **View chat** uses `ConversationRouteData` for the one queued conversation and reads the current DM restriction before navigating.
- [ ] **Step 3. Implement.** Send the per-recipient outcomes to a shell-owned scope reachable from the sheet’s navigator. Hold feedback through dismissal, preserve partial results, and route delivery updates only for the captured owner. Give the haptic once after a nonempty successful commit.
- [ ] **Step 4. Verify.** Run the three new suites, the A3 regressions and `bash scripts/check_post_close_emit_ceiling.sh`. Generate Drift outputs and migration fixtures, run `test/drift/app_database/migration_test.dart` from `mobile/packages/db_client`, then run analyzer and localization checks, and verify on device that an offline share survives reconnect and the previous playback state is restored.
- [ ] **Step 5. Commit** `feat(share): report share delivery after the sheet closes`.

### Task A5: Network-free Copy link and Share via, plus the received-share card

**Files:**
- Modify:
  - `mobile/lib/services/short_link_client.dart`
  - `mobile/lib/services/video_sharing_service.dart`
  - `mobile/lib/blocs/share_sheet/share_sheet_bloc.dart` (`_onCopyLinkRequested`, `_onShareViaRequested`)
  - `mobile/lib/screens/inbox/widgets/conversation_tile.dart` and the owning conversation preview state/mapper
  - `mobile/lib/l10n/app_*.arb`
  - `mobile/lib/screens/inbox/conversation/widgets/{message_bubble,video_link_preview_cubit}.dart`
- Test:
  - `mobile/test/services/short_link_client_test.dart`
  - `mobile/test/blocs/share_sheet/share_sheet_bloc_test.dart`
  - `mobile/test/screens/inbox/widgets/conversation_tile_test.dart`
  - `mobile/test/screens/inbox/conversation/widgets/{message_bubble_test,video_link_preview_cubit_test}.dart`

**Interfaces**
- `String? ShortLinkClient.cachedShortUrl(String canonicalUrl)` reads the current in-memory cache. The first explicit external-share action uses the canonical URL on a miss and starts the existing deduplicated `shorten` call independently for a later action. Opening Share or sending a private DM does not call the shortener.
- The system share sheet uses an attachment only if a usable local file path is already available. Any optional local cache preparation or copy finishes independently of the handoff. Web uses the link and title.

- [ ] **Step 1: Write failing tests.**
  - `copy emits the canonical URL while the shortener future never completes`.
  - `copy emits the short URL when prefetch has resolved`.
  - `share via emits before any HTTP or thumbnail future completes`.
  - `share via attaches a ready local thumbnail and omits a pending or failed lookup`.
  - `opening Share and sending to Messages make zero shortener requests`; two external taps deduplicate an in-flight cache fill.
- [ ] **Step 2. Implement.** Reuse `ShortLinkClient.shorten` for background cache fill after explicit external sharing. Start clipboard or share-sheet handoff before any asynchronous cache work.
- [ ] **Step 3: Write failing card and preview tests** in `conversation_tile_test.dart`, `video_link_preview_cubit_test.dart` and the message-bubble widget tests:
  - untitled share, note, hidden preview, ordinary URL;
  - first-frame card geometry;
  - cache hit, slow resolver, unavailable clip;
  - one canonical resolution in flight per target.
- [ ] **Step 4: Implement** the inbox **Shared a video** preview and the stable-size play card.
  - Use the structured citation already exposed by `MessageBubble`. For inbox summaries, derive the same share classification from the latest visible message or its local snapshot, with a migration-compatible fallback to recognized legacy Divine share URLs. Handle a deleted latest message and ordinary notes containing a URL. Resolve the canonical video through the same safe playback path.
  - Share the canonical resolution with playback, and prioritize the tapped clip over cosmetic metadata refresh.
  - Route removed, blocked or unavailable content through the existing safety and unavailable UI.
  - Play keeps a way back to the conversation and its reply context.
  - Keep unread styling and message-request treatment.
- [ ] **Step 5. Run** `flutter test test/services/short_link_client_test.dart test/blocs/share_sheet test/screens/inbox test/router/short_link_routing_test.dart test/l10n/arb_consistency_test.dart`.
- [ ] **Step 6: Run** `bash mobile/scripts/golden.sh verify` from the repository root.
- [ ] **Step 7: Smoke-test** short and canonical links signed out in a browser and in installed iOS and Android.
- [ ] **Step 8: Commit** `feat(share): hand off links instantly and render shared videos sooner`.

### Task A6: Resolve an exact inbound message from its wrap

**Files**
- Modify `mobile/packages/db_client/lib/src/database/daos/{direct_messages_dao,processed_gift_wraps_dao}.dart`, `mobile/packages/db_client/lib/src/database/tables.dart` and its migrations, `mobile/packages/dm_repository/lib/src/dm_repository.dart`, `mobile/lib/router/routes/messaging_routes.dart` and `mobile/lib/screens/inbox/conversation/{conversation_page,conversation_view}.dart`.
- Test in `mobile/packages/db_client/test/src/database/daos/direct_messages_dao_test.dart`, `mobile/packages/dm_repository/test/src/dm_message_lookup_test.dart` and `mobile/test/screens/inbox/conversation/conversation_focus_test.dart`.

**Interfaces**
- `Stream<DmWrapLookup> DmRepository.watchWrapLookup({required String ownerPubkey, required String giftWrapId})` watches the owner’s verified message, wrap ledger, and current conversation eligibility in one consistent view.
  - `found(String conversationId, String messageId, bool isRequest)` only for a verified visible inbound message.
  - `notInbound` for a sender-side row, `suppressed` for a terminal ledger outcome or an ineligible conversation, `deleted` for a deleted target or a verified alias whose target is gone, and `pending` while no owner-scoped evidence exists.
- Add an optional `messageId` query parameter to `ConversationRouteData` annotated `@TypedQueryParameter(name: 'messageId')`. The request route continues to use the existing request preview and its DM restrictions.

- [ ] **Step 1. Write failing lookup tests.** Cover two owners on one device, legacy unowned ledger rows, a reaction, a wrapped deletion, blocked/removed conversations, a request, and a soft-deleted row. A second verified wrap for the same inbound rumor resolves to the same visible message after the ingest transaction. A legacy ledger row with no message mapping settles as suppressed immediately.
- [ ] **Step 2. Implement the lookup.** The existing ingress records a second wrap as terminal in the ledger even when its message insert is ignored. On an exact rumor-id match in the same owner and conversation, record an optional message id on that ledger row after normal decrypt, signature, participant and content checks. Store the verified mapping in the same transaction as the lookup of the existing target. Keep existing terminal dedup for other cases. The tap lookup accepts only explicitly owner-scoped rows for navigation and rechecks visibility when a result is used. If the only match is a legacy ledger row with no owner or mapping, settle generically without exposing a conversation. An unprocessed wrap remains pending until verified ingest or A7’s timeout.
- [ ] **Step 3. Write failing focus tests.** Use the reversed lazy conversation list with 200+ mixed-height messages, including a near-edge target and a newer insertion while focusing. Verify visible highlight once, unavailable-target fallback and Back restoring context. Verify request routing at A7.
- [ ] **Step 4. Implement index-based materialization and focus.** Use an index-addressable scroll path for the existing lazy list, preserving reversed order, pagination behavior, scroll anchoring, unread and reply affordances. Select the concrete scroll approach against the real widget during the focus regression before committing it. Completion means the correct bubble is visible, with a bounded fallback if it vanished.
- [ ] **Step 5. Verify.** Run the three suites and `test/drift/app_database/migration_test.dart` from `mobile/packages/db_client`. Regenerate Drift outputs and run `cd mobile && dart run build_runner build --delete-conflicting-outputs` for the typed route, then inspect and commit generated changes.
- [ ] **Step 6. Commit** `feat(dm): focus a verified inbound message from its wrap`.

### Task A7: DM push routing, opt-in, and device capability

**Files:**
- Modify:
  - `mobile/lib/services/notification_helpers.dart` (`parseFcmPayload`, L165)
  - `mobile/lib/notifications/{notification_tap_router,routing/notification_tap_target}.dart`
  - `mobile/lib/models/notification_preferences.dart`
  - `mobile/lib/services/notification_preferences_service.dart` (`publishedKindsSchemaVersion` at L556)
  - `mobile/lib/services/push_device_metadata.dart` and `mobile/lib/services/push_notification_service.dart`
  - `mobile/lib/services/notification_service.dart` and `mobile/lib/startup/startup_coordinator_factory.dart`
  - `mobile/lib/screens/notification_settings_screen.dart`
  - `mobile/lib/l10n/app_*.arb`
- Test:
  - `mobile/test/notifications/notification_tap_routing_test.dart`
  - `mobile/test/models/notification_preferences_test.dart`
  - `mobile/test/services/notification_preferences_service_test.dart`
  - `mobile/test/services/push_device_metadata_test.dart`

**Interfaces:**
- Produces `OpenDirectMessageTarget({required String receiverPubkey, required String giftWrapId})`, resolved before the video-target walk when `type == 'directMessage'`.
- Produces `NotificationPreferences.directMessagesEnabled`, which maps to kind `1059` and defaults to off. `publishedKindsSchemaVersion` becomes `2`.
- Produces the boolean `directMessageRouting: true` in the kind-3079 token payload for supported native installs. Publish an updated token registration when an existing install upgrades. Place the boolean alongside the string-valued metadata map in the registration payload builder.
- Consumes `DmRepository.watchWrapLookup` from Task A6.

Tap behavior:
1. Process `directMessage` before video targeting. Validate the 64-hex receiver and wrap id, and propagate the receiver through FCM, the local payload writer and reader, and cold-start replay. Malformed DM taps fall back to Messages.
2. Use the existing Messages entry and protected-minor gate. For the active owner, start one bounded lookup keyed by owner and wrap. On cold start, hand off once the router and account are ready and include DM initialization in the 10 s lookup budget. A `found` request opens the request preview and a regular message opens the conversation with `messageId`. Terminal results show a one-line notice immediately. Unknown wraps may wait up to 10 s. Use normal DM ingest and cancel on sign-out, owner change, route departure or superseding tap.
3. For a different known account, prompt and resume only after the confirmed switch and DM authorization. Declining, an unknown account, or an unavailable DM gate settles to Messages or the existing protected-minor landing. Any counter records only the coarse outcome.

- [ ] **Step 1: Write failing tests.**
  - The `directMessage` payload yields `OpenDirectMessageTarget` and never calls the video resolver.
  - The local and initial-launch payloads round-trip `receiverPubkey`. An old client does not advertise routing, which is covered by the push-service mixed-device regression in B3a.
  - Cases for:
    - warm and cold-start sync;
    - two taps on the same wrap, giving one navigation;
    - malformed `eventId`;
    - another known account;
    - an unknown account, which lands in Messages without a lookup;
    - a request thread;
    - a deleted message;
    - local-notification and terminated-launch payloads carrying `receiverPubkey`.
  - Preferences: a fresh or migrated account defaults off, explicit opt-in includes `1059`, and failed republish retries. The encrypted 3079 payload includes `directMessageRouting: true` as a boolean and upgrades an existing registration with the same FCM token.
- [ ] **Step 2. Implement.** Suppress a foreground alert only when the verified target is already visible for the active owner. Otherwise use the generic alert subject to the existing OS permission and current DM notification preference. Keep in-app mute and request rules. The merged settings copy describes the generic alert. Any copy explaining which contacts can alert must match the approved Part B eligibility rules.
- [ ] **Step 3: Run** `flutter test test/notifications test/models/notification_preferences_test.dart test/services/notification_preferences_service_test.dart test/services/push_device_metadata_test.dart test/services/push_notification_service_test.dart test/services/notification_helpers_test.dart test/services/notification_service_test.dart test/features/app/startup/startup_coordinator_test.dart test/l10n/arb_consistency_test.dart`.
- [ ] **Step 4: Commit** `feat(notifications): route DM pushes to the exact message on capable devices`.

**A7 release gate.** Deploy B3a first. Staging can then use the existing `moderation_notice` hook to verify tap routing and explicit consent before enabling any user DM producer. The existing classified hook uses the same kind-1059 preference as user DM alerts.

---

## Part B — Private DM push

### Task B0: Decide how a DM alert can be authorized

**Status.** The owner chose the push-ticket approach on 2026-11-28 and recorded the mobile decisions on 2026-12-06 (see [Part B decisions](#part-b-decisions-owner-2026-12-06)). The mobile payload cap is defined. On 2026-12-08 the owner approved permanent server retention of up to 2,400 revocations, with contact DM alerts stopped when that limit is reached; ordinary messages continue. That server change must be validated before enablement.

**Rejected alternative: the recipient's phone decides.** The server would wake every opted-in device for every gift wrap, spam and self-copies included, and the phone would decrypt each one to decide whether to alert. The owner rejected it because:
- every spam DM and every sent message would cost a background wake and a decrypt;
- reliable iOS alerts would need the account's key inside the notification extension;
- it would need Apple's notification-filtering entitlement.

**Owner requirement.** Alert on new DMs of every kind, 1:1 and group, but only from people the recipient has already messaged or follows. Show the alert without saying what the message says, and fetch it when the user opens the app. Spend no battery on DMs that will not alert. Never alert on a DM from a stranger: Divine has a DM spam problem. No server may learn who sent a given DM.

**Proposed design.**
1. **Tickets.** Each account gives a private *push ticket* (32 random bytes, one per contact) to everyone allowed to wake its phone.
   - Alice's client attaches her ticket for Bob, as the tag `["dm_push_ticket", <64-hex>, <exact notify URL>]`, to every encrypted 1:1 rumor she sends him (Task B4a).
   - After the initial DM history drain, which starts at launch while ticket issuance is allowed, and whenever needed after that, Alice's client sends the ticket in a hidden handoff (Task B4c) to eligible existing 1:1 peers and followed accounts. This covers a contact who writes first. The ticket is scoped to a contact, while the inbox classifies whole conversations.
2. **Registration.** Alice's client registers a hash of each ticket she has issued in her NIP-44-encrypted kind-3083 preferences (`dmTicketHashes`).
   - The hash is the unpadded base64url encoding of the first 16 bytes of SHA-256(ticket).
   - The list leaves out anyone she blocks or mutes.
   - The draft merges local tickets with the hashes in the latest 3083 to preserve tickets missing from partial local history. Concurrent writes and revocations need the reconciliation rule below.
3. **Proof.** When Bob's client builds a wrap for Alice, it also signs a NIP-98 event over the notify request `{wrapId, ticket}` with the wrap's ephemeral NIP-59 key, which only the wrap's creator ever holds. Only that signed event is stored; the key is discarded as it is today. After the wrap is stored, Bob's client sends the request with the stored proof (Tasks B2 and B4b).
4. **Delivery.** The relay forwards only a stored, single-recipient wrap whose proof verifies. push-service compares the ticket's encoded 16-byte SHA-256 prefix with Alice's registered set (Task B3b).

**What the proposed checks establish** (the Step 1 requirements below):

| Guarantee | Enforced by |
| --- | --- |
| Registered ticket | The server checks possession of a registered ticket for the outer recipient. |
| Blocks and mutes | A block or mute revokes only the tickets the blocking device has recorded for that peer. A ticket issued on another device that this device never recorded stays registered until a device that recorded it revokes it, or it is pruned. Whether that is acceptable is an [open decision](#part-b-decisions-owner-2026-12-06). Other devices learn the revocations through the encrypted preferences. |
| Wrap ownership and request integrity | The wrap-key proof binds the request to the key that signed the stored wrap and to the exact notify body. The service deduplicates an identical request. |
| Supported message types | The official client requests alerts only for eligible kind 14 and 15 recipient wraps. The encrypted inner kind and whether a wrap is a self-copy are invisible to the server. |

**What servers learn.** The notify request exposes the recipient's wrap id, a per-contact ticket and arrival time. The authorization carries the ephemeral wrap key. Network and authenticated connection metadata may still allow correlation with the sender. Staging must establish what each system can observe, including ingress, relay authentication, the push service and the delivery provider.

**Accepted limits.**
- A ticket holder can request an alert for any wrap they create for that recipient. A transferred ticket confers the same permission. The wrap-key proof does not establish the encrypted sender's identity or relationship to the recipient.
- Senders on other Nostr clients and DMs routed solely to third-party inbox relays produce no alerts in this rollout. Preserve the recipient's configured inbox routes.
- Tickets have no scheduled rotation. A contact who qualifies again after a revocation receives a new ticket.

#### Part B decisions (owner, 2026-12-06)

These replace the open decisions recorded on 2026-11-28. The owner set the rule for who may alert and the protected-minor rule. Engineering picked the remaining details under the owner's instruction to "pick something".

| Decision | Ruling |
| --- | --- |
| Who can alert you | **Per contact, not per conversation.** A person may alert you when you have sent them a 1:1 message, accepted their 1:1 conversation (it sits in **Messages**, not **Message requests**), or follow them (a one-way follow is enough). A group message alerts only when its sender holds your ticket. The group's other members do not matter, and no group-wide rule applies. Everyone else, including strangers and message requests, never alerts. |
| What revokes a ticket | Blocking or muting always revokes. Unfollowing a contact or removing their conversation revokes unless they still qualify another way. Devices retain the revocations they learn and subtract them from the union of local and published active hashes. The encrypted kind 3083 carries at most 2,400 active and revoked hashes combined. Revocations take priority; active hashes fill the remaining space up to 2,000. At 2,400 revocations the client sends 2,400 distinct revocations and no active hashes, reaching the server's permanent contact-alert stop. Delivery fingerprints describe the confirmed wire projection, never omitted hashes. A device can apply a revocation once it has learned it. A contact who qualifies again receives a new ticket. Turning DM alerts off and back on keeps the existing tickets. |
| Ticket delegation | Accepted. Possession of a ticket is the authorization. If a contact passes their ticket on, blocking or muting that contact revokes it. Before rollout, update the settings copy to say alerts come from "people you've messaged or follow". |
| Protected minors | Off. A protected-minor account (`isDmRestrictedProvider`) issues no tickets, attaches none to messages, registers no hashes, sends no handoffs and sends no notify requests. When an account becomes restricted, it publishes an empty `dmTicketHashes`. |
| Self-messages | Never. An account issues no ticket to itself and never requests an alert for a message to itself (self-messaging, #11769). |
| Sender correlation | Accepted, within a stated limit. The alert protocol does not tell the relay or push-service the sender's pubkey. Those services can see the recipient, a per-contact ticket hash, the time, and the network origin of both the publish and the notify request. That allows timing and network correlation by whoever runs the relay. Keycast is a custodial signer and sees its account's sender identity and message plaintext while building wraps; this privacy claim does not extend to Keycast. |

**Open decision, for the product and security owners: blocks and mutes across devices.** The ruling above says blocking or muting always revokes, but a block or mute revokes only the tickets the blocking device has recorded for that peer: the ones it minted and the ones it read from the account's own sent messages and handoffs. The published registration carries hashes only, so no device can map another device's hash to a peer. A ticket issued on another device that this device never recorded stays registered, and the blocked or muted peer can still alert with it, until a device that recorded it applies the block and revokes it, or the ticket is pruned. Whether that window is acceptable is not decided.

- [ ] **Step 1. Threat model.** Record how the approved design meets the Part B decisions, including the open one on blocks and mutes across devices, and add any finding from Step 2 before B2 is enabled.
- [ ] **Step 2. Prove the design in staging before enabling the producer.**
  - Verify observable ingress and relay authentication metadata against the approved sender privacy boundary.
  - Verify recipient-only kind-1059 reads across the relay's read paths.
  - Verify that retries reuse the signed request without persisting the ephemeral key (B4b).
  - Verify that a forged proof, a proof reused on another wrap, and a ticket registered only for a different outer recipient are rejected. Exercise ticket transfer against the approved delegation rule separately.
  - Keep production disabled until that evidence exists.
- [ ] **Step 3. Acceptance rules.**
  - A DM without a registered ticket never alerts. Verify the approved group and ticket-transfer rules separately.
  - After a reply makes a contact eligible and their ticket is delivered and registered, their next eligible DM can alert.
  - Once the revocation is applied by push-service, a blocked contact stops alerting and a stale device cannot restore access.
  - A burst on one registered ticket gives at most one alert per 30 s. Test the contact-level target when several tickets exist for one peer.
  - The DM itself is delivered whether or not push succeeds.

### Task B1: Funnelcake: a fast gift-wrap write lane that acknowledges after storage

The reviewed GitOps base sets `BATCH_INTERVAL_MS=180000`, while mobile budgets 10 s for a recipient OK (`DmSendBudget.recipientOkConfirm`). Confirm the effective configuration in staging before rollout. Strict acknowledgment on a shared writer with a 180 s flush can exceed the mobile budget, so kind 1059 gets a dedicated lane.

**Files:**
- Modify: `crates/relay/src/config.rs` (next to `ack_after_persist` and `batch_write_interval_ms`), `crates/relay/src/relay.rs` (`handle_event`, `QueuedEvent`, and `flush_batch_and_announce` with its siblings). Re-locate them at the pinned Funnelcake revision; line numbers drift.
- Test: `crates/relay/tests/gift_wrap_lane.rs` (new), plus the config tests

**Interfaces:**
- Produces the env vars `GIFT_WRAP_LANE_ENABLED` (default `false`) and `GIFT_WRAP_BATCH_INTERVAL_MS` (default `250`).
- When the lane is enabled:
  - Kind 1059 events go to a dedicated write queue and writer, which flushes on its own interval.
  - Reuse the existing strict `QueuedEvent` receipt and writer retry policy. `OK=true` follows successful storage for that id, including an already-persisted duplicate. A rejected or terminally failed write yields `OK=false`. Keep admission, read policy, fan-out, shutdown drain and shared writer behavior intact.
- Expose a post-storage completion for each successfully persisted wrap. B2 consumes that evidence with an idempotent handler. Storage completion never waits for push-service.

- [ ] **Step 1: Write failing tests.**
  - `lane disabled keeps today's queue ACK for kind 1059`.
  - `lane enabled: kind-1059 OK waits for the insert`.
  - `lane enabled: terminal kind-1059 insert failure returns OK=false`, with full queue, transient insert retry, duplicate while pending, stored duplicate and shutdown races covered.
  - `lane enabled: kind 1 still uses the main writer and queue ACK`.
  - `lane enabled with main BATCH_INTERVAL_MS=180000: kind-1059 OK p95 under 1 s over 500 events`.
  - `post-storage observers see only persisted wrap ids` even when a batch is split or partly refused.
- [ ] **Step 2. Implement and run** `cargo test -p funnelcake-relay --test gift_wrap_lane` and the existing strict-ack and shutdown unit tests. Expected PASS.
- [ ] **Step 3: Commit** `feat(relay): store gift wraps in a fast lane and acknowledge after storage`.
- [ ] **Step 4: Staging gate.** Enable in staging and measure kind-1059 OK latency from the mobile client. Enable in production only when p95 < 2 s and the 10 s budget is never exceeded across 24 h. Record the ClickHouse insert pressure, queue depth, timeout rate and rollback setting. This extends storage-backed acknowledgments to the enabled Divine relay lane.

### Task B2: Forward an authorized notify request after storage

**Files**
- Add the approved producer/handler in `crates/relay/src/dm_notify.rs` and the integration tests in `crates/relay/tests/dm_notify.rs`. Wire the B1 storage signal in `crates/relay/src/relay.rs`. Add the public route `POST /api/dm/notify` in `crates/relay/src/websocket.rs`, next to `/api/events`.

**Integration contract**
- Interface (B0):
  - Body `{"wrapId":"<64 hex>","ticket":"<64 hex>"}`, with unknown fields rejected.
  - `Authorization: Nostr <base64 kind-27235>`, signed by the stored wrap's own `pubkey`, the ephemeral NIP-59 key. It binds `u`, `method` and the exact body's `payload` hash. Use `verify_auth_with_time_window` in `crates/proto/src/nip98.rs` with a 7-day maximum age, then require the signer to equal the stored wrap's pubkey. Keep completed decisions at least until proofs for that wrap can no longer be accepted.
  - The relay never judges the ticket. It forwards `{eventId, recipientPubkey, messageType: "direct_message", ticket}`, and push-service owns the allowlist (B3b).
  - A failed proof, a malformed body, a wrap not stored here, or a wrap with more than one recipient yields the same coarse non-forwarding outcome.
- Require the writer to confirm that a valid kind-1059 wrap with exactly one recipient is persisted. Derive the recipient from the stored envelope. A write retry or a second relay replica must preserve that fact, and rejected or expired wraps produce no alert.
- If relay availability, deletion checks, or proof verification depend on shared state, verify that state store and its failure behavior in staging. A timeout in shared state or on the push request leaves DM storage and its acknowledgment independent.
- Retain only the minimal approved state for an atomic, idempotent decision. Acquire a bounded relay forwarding claim and recover abandoned claims after a process restart. Push-service checks consent and ticket eligibility before charging the recipient notification budget for the first eligible decision. Its dedup remains the backstop for ambiguous outcomes. Retain a final no-op or completed result without charging on replay.
- Use the existing internal DM hook for the service-to-service handoff. Give the relay its own scoped credential and server wiring through the service and GitOps owners. The configured activity-hook credential in the API crate is evidence of an existing pattern.
- Accept transient push failures for bounded retry under the claim. The hook may wait for FCM, so set a compatible timeout and bound queued work. A `204` means processed and may represent a policy skip or existing delivery. Report only coarse outcomes and counts. Public responses, metrics, tracing and edge logs must preserve the approved metadata boundary: no wrap id, ticket, IP or pubkey.

- [ ] **Step 1. Write failing tests.** Cover a proof signed by a key other than the wrap's, a reused proof on another wrap, proof failure and replay, request vs. storage ordering, duplicate concurrent requests across replicas, admission rejection, committed deletion, invalid recipient shape, restart after claiming, push-service retryable or ambiguous result, expiry, rate-cap accounting and identifier-free telemetry. Verify independent DM delivery when the producer is off or its shared state is unavailable.
- [ ] **Step 2. Implement and run** `cargo test -p funnelcake-relay --test dm_notify` and the B1 suite. Exercise restart, expiry and duplicate claims against the deployed class of shared-state store.
- [ ] **Step 3. Verify the disabled-by-default setup** in the GitOps rendered config, then verify privacy and recipient-only reads in staging against the B0 acceptance rules.
- [ ] **Step 4. Commit** `feat(relay): forward approved DM notifications after storage`.

### Task B3a: Require explicit consent and a capable device

**Files**
- Modify `src/crypto.rs` (`TokenPayload`), the token persistence and selection paths, `src/event_handler.rs`, `src/preferences.rs` and `docs/developer-guide.md` in divine-push-service. Extend their test modules.

**Interfaces**
- Add `TokenPayload.direct_message_routing: Option<bool>`, serialized as `directMessageRouting` and stored per token. DM delivery of every `messageType` uses only tokens with `Some(true)`.
- Check that a stored, explicit account preference includes kind 1059. The current generic preference lookup can fall back to defaults that include 1059, so it cannot establish consent. A missing, unreadable or older preference without 1059 is ineligible. Preserve generic preference behavior for other types.
- Apply both gates before taking a delivery claim or charging budgets. Keep existing quiet time, presence, invalid-token cleanup and registration freshness policies. An older client can still replace the account’s kind list with one lacking 1059. That suppresses alerts until a supported client restores explicit consent through the preference sync path. Validate this mixed-version behavior before rollout.

- [ ] **Step 1. Write failing tests.** Cover missing prefs even with a capable token, opted-out and opted-in accounts, the default and an overridden server configuration that include 1059, upgraded registration on the same token, valid preferences with simultaneous capable/legacy tokens, and the effects of an older device overwriting preferences. Test both existing internal message types.
- [ ] **Step 2. Implement and run** `cargo test`. Update the developer guide and stage an upgrade over a build with a stored token.
- [ ] **Step 3. Commit** `fix(dm): require explicit opt-in and a capable push device`.

### Task B3b: divine-push-service: ticket-checked contact DM pushes

**Files:**
- Modify: `src/server.rs` (`DirectMessageRequest` and `DirectMessageType`, L80-94), `src/event_handler.rs` (`PreferencesPayload`, around L496), `src/preferences.rs`, `src/notification_delivery.rs` (`DeliveryClass`, L116), `src/config.rs`, `docs/developer-guide.md`
- Test: the `src/server.rs`, `src/event_handler.rs` and `src/notification_delivery.rs` test modules

**Interfaces:**
- Produces `DirectMessageType::DirectMessage`, serialized as `direct_message`. Its request requires a `ticket` (64 lowercase hex). Other message types reject a ticket.
- Produces `PreferencesPayload.dm_ticket_hashes`, serialized as `dmTicketHashes`: at most 2000 unpadded base64url values of 22 characters each (the first 16 bytes of SHA-256), with overflow truncated and counted. It is stored with the explicit preference that B3a requires.
- Reads `dmTicketRevokedHashes`: the hashes of tickets the account revoked, which no device may register again. A payload's revocations are subtracted from its `dmTicketHashes`, and stored revocations veto delivery.
  - One payload carries at most 2400 hashes, active and revoked together. Revocations fill that budget first; active hashes use the remainder up to 2000. At 2400 retained revocations, the server permanently stops contact DM alerts while ordinary messages continue. 2400 hashes are about 60 KB of JSON, under NIP-44's 65,535-byte limit and the relay's 512 KB `MAX_MESSAGE_LENGTH` default.
  - Verify Keycast's RPC payload limit for NIP-44 encryption before the pilot.
- Accepts ticket-only payloads. Background ticket maintenance sends only `dmTicketHashes` and, when known, `dmTicketRevokedHashes`, without `kinds` or `campaignsEnabled` (see [Ticket-only preference maintenance](#ticket-only-preference-maintenance)). Such a payload leaves the stored preferences and consent as they were. An omitted ticket list keeps its stored set, and an empty one clears it.
- Produces `DeliveryClass::ContactMessage`, used only for `direct_message`:
  - It bypasses the nonurgent allowance and cooldown.
  - Its guardrail is 60 per hour per recipient.
  - It reserves one 30 s decision per recipient and ticket. Store the wrap id as the reservation owner. A different wrap in that window is coalesced. A retry of the owning wrap after a confirmed transient failure resumes the existing decision without recharging the recipient budget or opening another window. Handle ambiguous sends with the dedup policy. Multiple tickets for one contact can occupy separate windows.
  - If transport collapse is used, its identifier is an unpadded base64url HMAC-SHA256 of `recipient || ticketHash` under a push-service secret. The provider sees a stable pseudonym for the ticket while the secret stays unchanged. Treat collapse as best-effort. FCM keeps up to four pending collapse keys per registration token and ignores custom collapse keys for notification messages. Verify platform behavior separately from server-side coalescing. [FCM message collapse](https://firebase.google.com/docs/cloud-messaging/customize-messages/collapsible-message-types)
- `moderation_notice` and `report_outcome` keep `DeliveryClass::DirectMessage`, with its 5/hour and 20/day guardrails.
- Delivery rule: deliver only when all of these hold. Otherwise return the hook's normal processed response with a coarse outcome counter (`dm_ticket_rejected`, `dm_contact_disabled`), so a caller learns nothing.
  - the rollout switch `NOSTR_PUSH__DM__CONTACT_ENABLED` (default `false`) is on;
  - the B3a consent and capability gates pass;
  - the unpadded base64url encoding of the first 16 bytes of SHA-256(ticket) is in the recipient's `dmTicketHashes`.
- Carry the message type to delivery outcomes for bounded metric labels. Verify pilot allowlisting and the privacy of hook and FCM logs, including that no ticket or hash is logged.

- [ ] **Step 1: Write failing tests:**
  - `registered ticket delivers one push`;
  - `unknown ticket delivers nothing`;
  - `missing ticket on direct_message is rejected`;
  - `ticket on moderation_notice is rejected`;
  - `two messages within 30 s from one ticket deliver one push`;
  - `the owning wrap retries after a confirmed transient failure without consuming a second budget slot, while another wrap on the same ticket is coalesced`;
  - `two tickets within 30 s deliver two pushes`;
  - `61st contact push in an hour is capped`;
  - `switch off delivers nothing`;
  - `recipient with 1059 disabled receives nothing`;
  - `serialized FCM and APNs payloads contain only the allowed application fields and existing TTL metadata, with generic title and body`; check any approved collapse value in the transport headers or config separately;
  - `2001 hashes keep 2000 and count the overflow`;
  - `a revoked hash in the same payload is not registered, and a stored revocation vetoes delivery`;
  - `a ticket-only payload keeps the stored preferences and consent`;
  - `no ticket or hash in captured logs`.
- [ ] **Step 2: Implement and run** `cargo test`. Update the developer guide.
- [ ] **Step 3: Commit** `feat(dm): alert only for contacts holding the recipient's push ticket`.

### Task B4a: Mobile: issue, store and register push tickets

**Files**
- Add `mobile/packages/db_client/lib/src/database/daos/dm_push_tickets_dao.dart` and `mobile/packages/dm_repository/lib/src/dm_push_tickets.dart`.
- Modify in `db_client`:
  - `tables.dart`
  - `app_database.dart` (schema version, `onUpgrade` step, committed schema snapshot)
  - `connection/connection_native.dart` (salvage classification)
- Modify `dm_repository.dart` (outgoing 1:1 rumor tags in `_prepareAndEnqueueSend`; inbound and self-copy rumor ingest), `mobile/lib/services/notification_preferences_service.dart` and `mobile/lib/services/user_data_cleanup_service.dart`.
- Extend the DAO, migration, repository and preferences-service tests.

**Interfaces**
- Drift table `dm_push_tickets`:
  - Columns: `owner_pubkey`, `peer_pubkey`, `direction` (`issued` | `received`), `ticket` (64 hex), nullable `notify_url`, `locally_minted` (false unless freshly minted on this installation), `updated_at`. Primary key (`owner_pubkey`, `peer_pubkey`, `direction`, `ticket`).
  - Several issued tickets per peer are valid at once: two devices can mint before their self-copies sync. The newest received ticket bound to the exact configured notify endpoint is the one used. A different environment mints a distinct issued bearer; it never retargets a cached bearer.
  - Retention: issued rows are bounded by contacts. Received rows are not: any sender of a valid 1:1 message can give the account a ticket, so they grow with correspondents, strangers included. Each peer keeps at most 4 rows per direction, with the oldest dropped. Deleted on account removal and by `sweepRowsOfUnknownAccounts`.
  - Salvage: `tablesDroppedBySalvage`. The table rebuilds from message history, including self-copies.
- `DmPushTickets`:
  - `ticketFor(owner, peer)` returns the newest stored issued ticket for this endpoint, or mints one with `Random.secure()`. It checks issuance eligibility inside the serialized operation and after storage; the caller also checks `mayIssueTo(owner, peer)` immediately before attachment. The owner itself never gets a ticket.
  - `receivedForNotify(owner, peer, url)` authorizes only tickets whose signed rumor tag binds the exact endpoint. Legacy two-element tags and old rows with no binding cannot authorize a notify request. Opening a pre-binding development database also discards its old saved alert credentials, whose issuer endpoint cannot be established, while preserving messages and outgoing sends. New bound saved requests retain their exact-byte retry behavior. `ticketTag(ticket)` writes the bound tag for text, file and handoff rumors.
  - `ingestRumor(owner, rumor, outgoing:)` reads `dm_push_ticket`. A self-copy stores `issued` for the recipient, and an inbound rumor stores `received` from its verified seal author.
  - `watchState(owner)` emits what the account registers: the B0 hash of every issued ticket bound to this notify endpoint, minus peers the account blocks or mutes (its own lists, through `dmHiddenPubkeysForAccount`) and minus revoked hashes, together with the revoked hashes. It emits nothing while the block list is unknown.
- An eligible outgoing 1:1 kind 14 or 15 rumor carries its ticket while alerts are enabled and under the approved issuance rules. Group rumors carry none because members would see each other's tickets.
- Registration uses a consistent immutable local snapshot and a synchronous validity lease. A mutation invalidates publication from its first write until its outer commit or rollback; live hide-policy changes also invalidate the lease. Known hashes waiting for eligibility are withheld from the remote union without creating permanent revocations.
- Ordinary block and mute intent and its pending publication survive ticket-database failure. Durable ticket work preserves the original owner, peer, policy-edge time and provenance across retries and restart. A fresh local block revokes known grants. A historical signed policy edge uses its original timestamp, never the time a device later observes it; legacy undated membership adopts its then-known grants once without inventing a cutoff. Later grants are withheld while the local peer remains hidden, but historical membership cannot permanently revoke a grant unsupported by that edge. Local `dm_push_ticket_handoffs.hard_revoked_through` orders authenticated rumor timestamps against that preserved policy edge, with ambiguous cutoff ties failing closed. The separate earliest authenticated rumor timestamp is never inferred from the clock-clamped message or ticket ordering time. An older row without that evidence stays withheld under a dated cutoff until an authenticated copy establishes its time. This orders protocol timestamps, not physical chronology across clocks.
- Fresh rumor attachment uses live grant validity before its ID is committed. A committed rumor keeps its original ID and bytes through normal alert-consent or issuance-switch changes, without new issuance or proof requests while disabled. A hard restriction or revoked bearer stops or parks prohibited recipient disclosure; it never silently rewrites an ambiguously delivered rumor. Sender-history recovery for an already delivered ordinary message remains separate from hidden-handoff eligibility and still requires the originating account/session.
- Ticket values never reach a log, analytics or crash report.
- `NotificationPreferencesService` adds `dmTicketHashes` and `dmTicketRevokedHashes` to the encrypted 3083 payload. It republishes, debounced 5 s and with retry, whenever either set changes. With DM alerts off, or ticket issuance switched off, it still publishes revocations and a protected minor's clear, keeping the active hashes already registered and holding back new tickets.
  - Reconcile local and remote ticket state using the approved multi-device revocation rule. A union of hash lists is insufficient on its own.
  - The first ticket-bearing publish follows the initial DM history drain. While ticket issuance is allowed, the app starts that drain at launch rather than when Messages first opens.
  - Keep opt-out and unrelated preference updates on the existing consent path, including while ticket reconciliation is pending.
- The ticket tag persists in `direct_messages.tags_json` like any rumor tag, in the account-scoped local database. This is separate from encrypted relay transport: web storage and a deferred native cipher migration can use plaintext. Inbound ticket storage and historical backfill currently run with producer flags off, so those flags do not establish an encryption-at-rest boundary. On 2026-12-08 the owner approved retaining tickets under the app’s existing local-storage protections, including these plaintext fallbacks; no new encryption-at-rest guarantee is made. On upgrade, B4a backfills `received` and `issued` rows from stored messages that carry it.
- The inbound app-data branch handles the `divine-dm-push-ticket` d-tag (Task B4c) before the existing rule that records other accounts' kind-30078 app data as terminally processed (`dm_repository.dart`, the `EventKind.appSpecificData` branch, #10023).

- [x] **Step 1. Write failing tests.**
  - The ticket is stable per peer and distinct across peers.
  - An outgoing 1:1 rumor carries the tag. A group rumor does not.
  - An inbound rumor stores `received`, and a second device's self-copy stores the same `issued` ticket.
  - A forged author cannot plant a ticket.
  - A device can revoke a ticket issued on another device. A stale device cannot restore a revoked ticket. Cover unfollow and conversation removal under the approved eligibility rule.
  - Two devices minting for one peer both stay registered.
  - A new device with partial history preserves active registrations. Simultaneous publishes converge without reviving revoked tickets.
  - The upgrade backfill reads stored tags.
  - Account isolation, the migration test, and no ticket text in captured logs.
- [x] **Step 2. Implement.** Run Drift generation and commit the generated code and snapshot.
- [x] **Step 3. Run** the `db_client` suite, the new `dm_repository` tests, and the preferences-service test.
- [x] **Step 4. Commit** `feat(dm): exchange private push tickets with contacts`.

### Task B4b: Mobile: request an alert for each DM to a ticket holder

**Files**
- Modify the normal recipient-ACK, group-send and `recoverFullSend` paths in `mobile/packages/dm_repository/lib/src/dm_repository.dart`.
- Modify the gift-wrap build worker (`gift_wrap_build_worker.dart`, `BuildGiftWrapRequest` and `BuiltGiftWrapResult`) so it takes the notify URL and the recipient's ticket, signs the notify proof with the ephemeral key inside the worker, and returns the signed proof alongside the wrap. The key never leaves the worker.
- Add account-scoped notify retry state in `db_client`, with a migration. While a wrap can be retried, keep its signed proof and exact request body in encrypted storage alongside it. Treat the pair as a credential because the body carries the ticket and the proof can authorize a retry until expiry.
- Wire the notify client in `mobile/lib/providers/repository_providers.dart`.
- Add focused tests under `mobile/packages/dm_repository/test/src/`.

**Integration contract**
- **Scope.** Every outgoing kind 14 and 15 recipient wrap, 1:1 and group, whose recipient has issued the sender a ticket (`DmPushTickets.receivedFrom`). Reactions, deletes, ticket handoffs and self-wraps never invoke this producer.
- **Trigger.** For both the initial send and recovery, require finalized recipient delivery and a positive ACK for that wrap from the configured Divine notify relay. Observe the Divine target for a bounded interval independent of the aggregate publish result. The existing aggregate settles one second after the first relay responds, so a faster sibling can hide a valid Divine ACK. Keep ordinary send completion on its existing budget, and discard pending notify work if the required evidence never arrives.
- **Request.** `POST /api/dm/notify` to the configured, environment-specific HTTPS host, with body `{wrapId, ticket}` and a NIP-98 `Authorization` event signed by the wrap's ephemeral key, binding method, URL and payload hash.
  - Build and sign the exact request bytes with the wrap. Retrying that wrap reuses those bytes and the proof even if `receivedFrom` now returns a different ticket.
  - A replacement wrap built on recovery gets its own proof. Push-service dedup is per wrap id. A replacement after an ambiguous delivery may therefore produce a second alert outside the ticket's coalescing window.
  - Proofs, tickets and wrap ids are never logged.
- Save pending notify work in the same transaction that finalizes the recipient wrap so a crash after finalization cannot lose the only retry record. Dispatch after commit through the package's owned delivery and error-handling seam. Stop on a terminal result, account removal or expiry and clear the saved request. Keep the retry window within the proof lifetime. Notify failures leave the DM delivery outcome intact.

- [x] **Step 1. Write failing tests.** Cover:
  - an eligible 1:1 message, a group message and a recovery;
  - no ticket from the recipient;
  - a third-party-only OK while a Divine relay was in the attempted target set;
  - an earlier third-party OK finalizes the normal send, followed by a valid Divine ACK after the aggregate settles but within the notify observation interval;
  - held fallback, self-wrap, reaction and handoff;
  - a rollback or account switch before handoff;
  - one notification decision for a same-envelope retry, including after the local ticket changes, and a separate request for a replacement wrap;
  - restart after wrap finalization but before notify dispatch, cleanup on completion or expiry, and no ephemeral key in any stored row;
  - an unavailable notify service.
- [x] **Step 2. Implement and run** the new focused tests and `test/src/dm_background_delivery_test.dart` from `mobile/packages/dm_repository`, plus the `db_client` migration test. Keep the producer off by default.
- [x] **Step 3. Commit** `feat(dm): ask the relay to alert contacts after confirmed delivery`.

### Task B4c: Mobile: hand tickets to existing contacts and followed accounts

**Files**
- Modify `mobile/packages/dm_repository/lib/src/dm_push_tickets.dart`, the inbound rumor-kind dispatch in `dm_repository.dart`, and `mobile/lib/providers/repository_providers.dart`, which injects the follow list and follow-back state from `FollowRepository`.
- Add `mobile/packages/dm_repository/test/src/dm_push_ticket_handoff_test.dart`.

**Interfaces**
- The handoff is a gift-wrapped NIP-78 rumor:
  - kind `30078`, empty content, tags `[["d","divine-dm-push-ticket"],["dm_push_ticket", <ticket>, <exact notify URL>]]`;
  - recipient wrap plus self-wrap through the existing durable queue;
  - `skipNip04Fallback: true`.
- On receive it is ingested into `dm_push_tickets` and recorded in `processed_gift_wraps`. It creates no message or conversation row.
- `handOffTickets(owner)`:
  - Runs only while DM alerts are on.
  - Under the proposed one-way follow policy, order eligible targets by existing 1:1 conversation peers outside message requests, then mutual follows, then other follows. Within each set, prefer the most recent. Require current block, mute and protected-minor eligibility on the handoff path.
  - Sends at most 100 per day through the background delivery tail, and re-runs when conversations or the follow set change.
- **Resends to peers on older builds.** A current build records another account's kind-30078 as terminally processed, so a peer that has not yet upgraded loses the handoff permanently (`EventKind.appSpecificData` branch, #10023).
  - Treat a peer as capable once any message from them carries a `dm_push_ticket` tag.
  - Until then, resend after 7, 30 and 90 days, then stop.
- Other NIP-17 clients ignore an unknown inner kind. Verify this against at least two other clients before enabling.

- [x] **Step 1. Write failing tests.**
  - No conversation is created on either side.
  - The ticket is stored.
  - Conversation peers come before follow-backs, and follow-backs before other follows.
  - At most 100 a day, none when blocked, and none with alerts off.
  - A peer without capability gets a resend on schedule, and a capable peer gets no resend.
- [x] **Step 2. Implement and run** the test file.
- [x] **Step 3. Commit** `feat(dm): hand DM alert tickets to existing contacts and followed accounts`.

### Task K1: Keycast: sign the notify proof for wraps it builds

Keycast builds gift wraps for its accounts on the server, in `nip17_wrap_batch` (keycast `api/src/api/http/nostr_rpc.rs`). It generates each wrap's ephemeral key there and discards it, so the client cannot sign B4b's notify proof. Without this task, no Keycast account can alert anyone.

**Interfaces**
- Each recipient entry of `nip17_wrap_batch` accepts an optional `notify: {"url": "<https notify url>", "ticket": "<64 hex>"}`.
- For an entry that carries it, Keycast signs a kind-27235 NIP-98 event with that wrap's ephemeral key.
  - Its tags are `u` = url, `method` = `POST`, and `payload` = SHA-256 hex of the canonical body `{"wrapId":"<wrap id>","ticket":"<ticket>"}`, using the same bytes as `dmNotifyBody` in mobile.
  - Keycast returns that event as `notifyProof` beside the wrap. The ephemeral key is still discarded.
- Keycast never logs or stores the ticket or the proof. It already sees the plaintext and the sender for these accounts, so the ticket discloses nothing new.
- Accept only an `https` URL whose host is on a configured allowlist of Divine relay hosts.
- Mobile passes `notify` when B4b's preconditions hold and stores the returned proof exactly as it stores a locally signed one. A slot with no proof, or a proof of another shape, still delivers its wrap, with no alert.
- An older backend that predates `notify` answers `invalid_recipient` for an entry carrying it and builds no wrap for it. Mobile asks again for those recipients, as plain pubkeys, in one more call. Once such a retry succeeds, that signer sends plain pubkeys for the rest of the session, so its wraps go out with no alert.

- [ ] **Step 1. Write failing tests in keycast.**
  - The proof's signer equals the wrap's pubkey.
  - The `payload` tag matches the canonical body bytes.
  - An entry without `notify` returns no proof.
  - A non-allowlisted or `http` URL is rejected for that entry, and the wrap is still built.
  - No ticket appears in the captured logs.
- [ ] **Step 2. Implement, and run** `cargo test` in keycast.
- [x] **Step 3. Wire mobile.** `KeycastRpc.nip17WrapBatch` sends `notify` and parses `notifyProof`. Add a mobile test that a Keycast-built wrap stores and sends that proof.

### Task B5: Staging proof and pilot

- [ ] **Staging, four test accounts, physical iOS and Android.** The recipient is opted in. One sender has messaged with them, one is a stranger, and one is an account they follow that has never messaged them. Start with A7 and B1–B4c deployed and enabled, then vary eligibility, device capability and switches as each case requires.

| Case | Expected |
| --- | --- |
| Foreground, background, terminated, from a contact holding a ticket | One generic alert on a capable device. The tap focuses the verified message. |
| A stranger with no ticket sends a DM | No alert. The message waits in requests. |
| The recipient replies to the stranger, the ticket reaches the new contact, and registration is active | Alert for the next eligible DM |
| A second device blocks a contact whose ticket it did not issue but recorded from the account's self-copy | No alert after revocation takes effect, including after a stale device republishes. For a ticket the second device never recorded, the expected result depends on the open decision on blocks and mutes across devices. |
| A contact is unfollowed or their conversation is removed | Apply the approved revocation rule, including when another eligibility reason remains |
| An approved or restricted peer sends a group DM or a protected-minor handoff is attempted | Apply the approved group and protected-minor rules |
| A followed account sends a first message after the B4c handoff | Alert |
| An existing conversation peer writes first after launch, once the B4c handoff has reached them | Alert |
| A second device signs in with partial history and publishes preferences | No contact loses alerts |
| A contact sends 5 messages in 10 s using one ticket | At most one notification decision. Verify Android and iOS handling separately, including with more than four pending Android collapse keys if used. |
| Someone replays another person's wrap id with their own ticket | Rejected by the wrap-key proof. No alert. |
| The target message is already visible for the same account | No foreground banner |
| Missing preference, opted out, push denied, or an older-build second device | No alert on an ineligible device. A separate capable and opted-in install still follows account preferences. |
| The recipient's configured inbox contains only third-party relays | Deliver the DM through those relays. No contact alert or extra publish to the Divine relay. |
| Relay retry of the same wrap | One alert |
| Delayed decrypt, including a signer offline for 30 s | Focus if verification finishes within the 10 s lookup budget. Otherwise remain in Messages with the final notice and no late navigation. |
| Terminal ClickHouse insert failure with the staging lane as the only recipient route | `OK=false`, no **Sent**, no alert, and the row retries under the existing policy. |
| Recipient becomes blocked while the sheet is open or before an offline retry | The current send policy prevents publishing. No alert is requested. |
| Toggle or producer is turned off during retry | Normal DM delivery continues. No new user alert is sent. |
| Account switched before the tap | Switch prompt, then the exact message |
| Push disabled entirely | DMs and shares still arrive, and shares play |

- [ ] **Pilot.** Enable for a server-allowlisted, opted-in internal cohort using the approved rollout switch. Record the prior seven-day DM delivery and staged routing baseline and the owner’s promotion thresholds before enabling. For seven days, monitor aggregate tap-to-focus, fallback, duplicate alerts, cap drops and DM delivery. Disable `NOSTR_PUSH__DM__CONTACT_ENABLED` on consent, privacy or duplicate-alert regressions or if delivery crosses the agreed threshold. Verify the rollback leaves ordinary DMs and existing classified notices working.

## Release order

1. Record A1’s baseline independently of the push work. Add production events once the governed contract and generated artifacts are available.
2. Confirm B3a’s consent and device gates are deployed in staging. Verify A6–A7 with the existing moderation push hook.
3. Deploy B1 with the lane off. Enable it after the staging and capacity gates. It makes **Sent** storage-backed on the enabled route. It must be on before the B5 pilot because B2 forwards only after storage, and the shared writer can otherwise wait up to its next 180 s flush.
4. Deploy B3b and B2 disabled, then the B4a–B4c client work. The push service must run B3b, with its support for [ticket-only preference updates](#ticket-only-preference-maintenance), before any build enables ticket issuance. An older service requires `kinds` in its preferences JSON, so it fails to parse a ticket-only payload and drops it, while the client counts the relay's acceptance as a successful publish: the ticket registrations and revocations that payload carried are lost on that service. Ticket-only payloads go out even while issuance is off, for example a protected minor's clear after a failed read of the published state. Complete the B0 staging proof and B5 matrix, with B1 enabled, before enabling the internal pilot.

## Timing targets

p95, on the A1 baseline devices, on a healthy network. Confirm or replace each after the baseline is recorded.

| Path | Target | Notes |
| --- | --- | --- |
| Share tap → first sheet frame with cached recents | 200 ms | Measure to the first content frame during the sheet animation. |
| Send tap → durable confirmation | 250 ms | Protected-minor accounts are measured separately: their policy check calls the network before enqueue (`dm_repository.dart:7333`) |
| Copy tap → clipboard write | 100 ms | No network on this path after Task A5 |
| Push tap → verified message or request frame | 2 s warm / 4 s cold | Provisional. Measure successful focuses separately from fallback rates and capture remote signer availability. |

## Review traceability

| Review finding | Task |
| --- | --- |
| 1. Sender-authenticated submission links sender to recipient, and the author is unverifiable | B0 (push tickets and wrap-key proof), B2, B3b |
| 2. The relay's OK is a queue ACK | B1 (strict ACK on the gift-wrap lane), B2 (forward only after storage) |
| 3. Non-atomic fan-out | A3 |
| 4. Nothing owns **Sending…/Sent** | A4 |
| 5. Blocks not enforced at send time | A2 |
| 6. Rows move under the finger, undefined quick-send | A2 |
| 7. Lookup never resolves | A6–A7, including exact verified duplicate aliases and bounded fallback |
| 8. Older clients and second devices | A7, B3a, including missing preferences and upgrade with the same token |
| 9. Tap for another account | A7 |
| 10. Stale or private mutes | B0 revocation decision, B4a multi-device tests, A2 |
| 11. Dedup, retries and caps | B2, B3b (30 s coalescing and ContactMessage guardrail), B4b tests |
| 12. Copy link gives the long link | A5 |
| 13. Analytics correlation | A1 |
| 14. Ordering and testability | Release order, A1 step order, A7 release note |
| 15. Unmeasured timing targets | A1 Step 1, timing table |

## Source decisions

- The initial share sheet used explicit confirmation for avatar and search-result selection. The current flow also supports tapping a recent recipient to send from quick-send mode and long-pressing to open the composer. [Original share sheet](https://github.com/divinevideo/divine-mobile/pull/5758), [current interaction](https://github.com/divinevideo/divine-mobile/pull/11576)
- divine-push-service already exposes an internal DM trigger for automated moderation messages, with client schema and tap routing as prerequisites. [Push developer guide](https://github.com/divinevideo/divine-push-service/blob/e408cd2460b5ead5e498b10e4300303552535231/docs/developer-guide.md#internal-direct-message-hook)
- Relay source supports strict storage receipts and the reviewed GitOps base uses a 180 s shared flush. Staging measures the effective deployment settings before rollout. [Funnelcake relay source](https://github.com/divinevideo/divine-funnelcake/blob/a2b0afaf82300839e8af80a831f0a12e0a685929/crates/relay/src/relay.rs)
- The recipient tag and ephemeral wrapper key are visible on a NIP-59 envelope. The NIP-17 seal and message are encrypted, and the recipient may choose their inbox relays. [NIP-17](https://github.com/nostr-protocol/nips/blob/master/17.md), [NIP-59](https://github.com/nostr-protocol/nips/blob/master/59.md)

## Baseline

_To be filled in by Task A1 Step 1._

### Ticket-only preference maintenance

Background ticket registration and restricted-account clears send encrypted
kind-3083 payloads containing only `dmTicketHashes` and, when known,
`dmTicketRevokedHashes`. They omit `kinds` and `campaignsEnabled` so a stale
device cannot overwrite a newer notification opt-out. Ordinary preference
updates still send the complete preference group. Deploy push-service support
for ticket-only updates before enabling issuance: older services reject a
payload without `kinds`, leaving existing consent unchanged. Ticket-only
updates must not advance the ordinary preference version fence.
