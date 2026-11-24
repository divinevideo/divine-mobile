# Fast Video Sharing and DM Push Implementation Plan

> For implementation, use superpowers:executing-plans or superpowers:subagent-driven-development as agreed for the implementation session. Each task has a focused regression, verification, and its own commit.

**Goal** — Send a video to a frequent recipient in two deliberate taps, return to the feed immediately after local acceptance, and help the recipient find, play, and reply to the share.

**Architecture** — Flutter keeps the existing share sheet and the account-owned DM outbox. The recipient uses the existing NIP-17 inbox, canonical video resolver, and generic DM push transport. A trusted server path dispatches eligible pushes independently of message delivery.

**Tech stack** — Flutter, BLoC, Drift, GoRouter, NIP-17, Funnelcake, divine-push-service, FCM and APNs.

**Spec** — The [product behavior](#product-behavior) below captures the agreed direction and names the proposed launch defaults. The audit was based on Divine Mobile `246bc6f7cdecf1ac6a5eaf5c92e34e68e3061eef` and divine-push-service `e408cd2460b5ead5e498b10e4300303552535231`.

## Product behavior

- Tap **Share** to see up to six recently shared-with people immediately when their identities are cached. Each row has an explicit **Send** action. Tapping the person selects them for a note or for sending to multiple people. The keyboard opens when the sender taps **Add a message**. A person appears at most once, and a row stays in place while the sheet is open.
- Give Send an immediate pressed state and one light haptic on durable acceptance. Close the sheet after that acceptance, resume the same video, and show **Sending…** with **View chat** for a single recipient. Use **Sent** after the recipient's relay accepts the message. Use the existing conversation retry for queued sends, with per-recipient feedback for partial results.
- Keep **Copy link** and **Share via** visible above secondary actions. Use a cached short link when available and the canonical public link immediately otherwise. Use an existing local thumbnail for platform sharing when available. Test the public link as a signed-out recipient.
- Keep received shares in Messages. The inbox preview says **Shared a video** for a video-only share and retains an optional note. A recognizable video card with a play affordance renders while metadata loads. Play opens the clip with a way back to the conversation and its reply context.
- The first push pilot covers opt-in accounts, accepted one-to-one conversations that also qualify under the server-side mutual-follow check, and wraps already destined for a Divine-managed delivery relay. Alert text stays generic. Tapping it opens Messages and focuses the exact share after the account's normal DM verification and policy checks. A slow sync leaves the user in Messages with a loading state and a bounded fallback. A tap for another account stops before message lookup.

## Global constraints

- Keep existing NIP-17 gift wraps, the structured video citation, the canonical URL fallback, and account-owned retries. Preserve existing DM send rules, message requests, blocks, mutes, protected-minor restrictions, and media safety rules across every entry point.
- Keep notes, sender identities, video references and previews out of FCM/APNs payloads for these alerts. The alert reuses the opaque gift-wrap event ID and recipient fields of the existing DM contract. Never log push authorization headers, gift-wrap bodies or the sender/recipient pair.
- Keep the shortener and thumbnail fetch off the external handoff path. Keep push eligibility checks and dispatch off the share confirmation and message delivery critical paths. Use existing repositories, notification infrastructure, and shared UI components.
- Release the mobile usability improvement independently of push. Gate the new push producer on the updated client preference/routing schema and a service-side rollout switch. Existing moderation notification classes retain their own contract.
- Localize all new copy and semantic labels. Keep touch targets, focus order, screen-reader announcements, dark/light appearance and reduced motion covered.

## Review focus

| Case | Required behavior | Coverage |
| --- | --- | --- |
| A cached recent belongs to the previous account or becomes blocked while the sheet is open | Filter or remove it before any send | Task 2 |
| Two taps on Send, a process restart mid-send, or a partially refused fan-out | One durable intent per intended recipient, accurate status, retry the existing intent | Task 3 |
| Slow or down shortener, missing artwork, or no network | Copy and native handoff still use the canonical link immediately | Task 4 |
| A cold push arrives before its wrap is decrypted, or the user switches accounts | Show Messages promptly and focus only the exact, permitted message for the active account | Task 6 |
| An untrusted caller, a self-copy, or relay retries/replays try to trigger an alert | Suppress the alert, preserve the ordinary DM delivery path, and never show duplicates | Task 7 |

## File and ownership map

| Owner | Files and responsibility |
| --- | --- |
| Mobile share sheet | `mobile/lib/blocs/share_sheet/share_sheet_{bloc,event,state}.dart`, `mobile/lib/widgets/video_feed_item/actions/{share_action_button,share_with_section,share_sheet_message_input,share_sheet_more_actions}.dart`. Recipient state and controls, immediate handoff and share feedback. |
| Mobile sharing service | `mobile/lib/services/{video_sharing_service,short_link_client,user_data_cleanup_service}.dart`, `mobile/lib/providers/video_providers.dart`. Account-scoped recents, durable send result, cached public links and account cleanup. |
| DM persistence and receive UI | `mobile/packages/db_client/lib/src/database/daos/direct_messages_dao.dart`, `mobile/packages/dm_repository/lib/src/dm_repository.dart`, `mobile/lib/screens/inbox/widgets/conversation_tile.dart`, `mobile/lib/screens/inbox/conversation/{conversation_page,conversation_view}.dart`, `mobile/lib/screens/inbox/conversation/widgets/{message_bubble,video_link_preview_cubit}.dart`. Inbox preview, video cards, owner-scoped message lookup and focus. |
| Mobile notifications | `mobile/lib/services/{notification_helpers,notification_preferences_service}.dart`, `mobile/lib/models/notification_preferences.dart`, `mobile/lib/notifications/{notification_tap_router,routing/notification_tap_target}.dart`, `mobile/lib/startup/startup_coordinator_factory.dart`, `mobile/lib/router/routes/messaging_routes.dart`, `mobile/lib/screens/notification_settings_screen.dart`. DM opt-in, preserving the account and gift-wrap IDs across tap sources, safe routing. |
| Push producer and dispatch | Funnelcake `crates/api/src/{router,dm_share_notification}.rs` and the owning relay admission path. divine-push-service `src/{server,event_handler,notification_delivery,fcm_sender}.rs` and `docs/developer-guide.md`. Authenticated eligibility, relay admission, private dispatch, deduplication and delivery. |
| Measurement | Divine Context `analytics/event-contract.yaml` and generated artifacts. Mobile `mobile/lib/features/consumption_analytics/consumption_analytics_tracker.dart` and the owning share, inbox and playback call sites. |

## Tasks

### 1. Record the baseline and wire measurement

- [ ] **Record on-device timing.** On iOS and Android, record warm and cold runs for a recent recipient, a new contact, Copy link, Share via, and opening a shared clip from Messages. Repeat with latency and offline enqueue. Time tap → actionable recipients, tap → durable local result, tap → clipboard/platform handoff, push tap → Messages, and share open → first frame.
- [ ] **Pin the funnel.** Reuse `share_tapped`. Add contract-defined timings and bounded outcome counts for local enqueue, external handoff, received share opened, and first play from that share. Attribute play locally to an inbox/card/push open and count at most one play per open. The product metric is the share-open-to-play rate. Report send and receive counts separately. Send no recipient, thread, private message, or gift-wrap identifiers in analytics.
- [ ] **Verify and commit.** Add a tracker test in `mobile/test/features/consumption_analytics/` for duplicate player callbacks and an abandoned open. Confirm one play for the duplicate case and zero for the abandoned case, then verify canonical schema generation and consumer pins.

### 2. Make recents instant and the two-tap path deliberate

- [ ] **Add red tests.** In `mobile/test/blocs/share_sheet/share_sheet_bloc_test.dart`, hold the ranking/profile futures open and assert that cached recents already appear in the initial state, keep order after refresh, and exclude blocked, unsupported and self recipients. In `mobile/test/widgets/video_feed_item/actions/share_action_button_test.dart`, assert that Send dispatches once, selecting an avatar alone dispatches zero sends, and the keyboard opens only on tapping **Add a message**. Add a previous-account and block-arrival case.
- [ ] **Build the fast path.** Add an account-scoped local store of the last six accepted recipient pubkeys with a lightweight in-memory snapshot warmed when account identity is ready. Rehydrate visible identity from the existing profile cache and current moderation presentation. Capture a known recipient immediately on accepted enqueue, ahead of network refresh. Record no note, title, video ID or URL in the recents store. Wire the account cleanup path. Expose the snapshot as `List<ShareableUser> get recentlySharedWith` on `VideoSharingService`. Initialize `ShareSheetBloc` from that snapshot, apply current eligibility, and append asynchronously ranked contacts while preserving positions.
- [ ] **Wire the sheet.** Add `ShareSheetQuickSendRequested(ShareableUser recipient)` to the same send handler as `ShareSheetSendRequested`, with explicit busy/in-flight handling across both event types. Put Send beside eligible recent recipients, keep select and compose available, and keep the fallback search usable on cold cache.
- [ ] **Verify and commit.** Run `flutter test test/blocs/share_sheet/share_sheet_bloc_test.dart test/widgets/video_feed_item/actions/share_action_button_test.dart test/services/video_sharing_service_test.dart` from `mobile/`. Verify localization and visual coverage before publishing the UI change.

### 3. Give immediate, honest send feedback

- [ ] **Add a durable regression.** Extend `mobile/test/blocs/share_sheet/share_sheet_durable_send_test.dart` with gated fake transport and real local storage. Assert one row per eligible recipient, a local pending result while transport is held, no **Sent** until recipient acceptance, and no duplicate intent if the user taps again while submitting. Cover one accepted recipient plus one refused recipient, and restart-based retry using the original rumor ID.
- [ ] **Preserve delivery states across layers.** Extend `ShareDelivery` in `video_sharing_service.dart` with a local `queued` case and carry the stable message/conversation IDs for the queued result. The sheet applies one confirmation after durable acceptance. The existing outgoing DM state supplies progress, success and retry in the conversation. If later failure needs a notice outside the chat, observe the durable account-owned result and show a single actionable notice. A relay ACK is the boundary for **Sent** and never means the recipient has watched.
- [ ] **Verify and commit.** Run `flutter test test/blocs/share_sheet test/services/video_sharing_service_test.dart` and, from `mobile/packages/dm_repository/`, run `flutter test test/src/dm_enqueue_send_test.dart test/src/dm_background_delivery_test.dart`. On device, check that dismissing the sheet resumes the same loop and that an offline send remains visible in chat after reconnect.

### 4. Make Copy link and Share via independent of network fetches

- [ ] **Add red tests.** In `share_sheet_bloc_test.dart` and `mobile/test/services/short_link_client_test.dart`, use a never-completing HTTP future and a missing thumbnail. Assert Copy returns the canonical URL and Share via emits the platform handoff before either future completes. Add a cache-hit test for the short URL and the locally cached thumbnail.
- [ ] **Implement cache-only handoff.** Add `String? cachedShortUrl(String canonicalUrl)` to `ShortLinkClient` and expose it through `VideoSharingService`. Select `cachedShortUrl(canonical) ?? canonical` at the point of handoff. For Share via, attach the existing locally available thumbnail only when available before handoff. A short URL may be created after explicit share intent and cached for a later attempt. Never replace a copied or handed-off URL.
- [ ] **Verify and commit.** Run `flutter test test/blocs/share_sheet test/services/short_link_client_test.dart test/utils/share_sheet_test.dart test/router/short_link_routing_test.dart`. Smoke-test canonical/short links in a signed-out browser and installed iOS/Android, plus the native share sheet with and without artwork.

### 5. Make received videos recognizable and playable sooner

- [ ] **Add red tests.** Extend `mobile/test/screens/inbox/widgets/conversation_tile_test.dart` for an untitled share, an optional note, a hidden preview and an ordinary URL. Extend `mobile/test/screens/inbox/conversation/widgets/video_link_preview_cubit_test.dart` and the message bubble widget tests for first-frame card geometry, a cache hit, a slow resolver, and an unavailable clip. Assert one canonical resolution per target in flight.
- [ ] **Implement inbox/card changes.** Reuse the structured citation when already available and the recognized Divine video URL for legacy shares. Render **Shared a video** in the preview for a video-only share, with the note visible when present. Render a stable-size play card from the validated target while the canonical video read is in flight, with cached artwork where available. Share that resolution with playback and prioritize the tapped clip over cosmetic metadata refresh. Route removed, blocked or unavailable content through existing safety and unavailable UI. Maintain reply/back behavior.
- [ ] **Verify and commit.** Run `flutter test test/screens/inbox/widgets/conversation_tile_test.dart test/screens/inbox/conversation/widgets`. Verify that unread styling and message request treatment are preserved and run `bash mobile/scripts/golden.sh verify` from the repository root.

### 6. Route generic DM pushes to the exact authorized message

- [ ] **Add red tests.** Extend `mobile/test/models/notification_preferences_test.dart`, `mobile/test/services/notification_preferences_service_test.dart`, and `mobile/test/notifications/notification_tap_routing_test.dart`. Assert that the new opted-in setting includes kind 1059 and triggers a republish for migrated clients. Cover a warm hit, cold sync, two taps for the same wrap, malformed input, mismatched account, a blocked/request thread, and a tap whose message has been removed. Verify FCM and local tap payloads both carry the recipient scope.
- [ ] **Implement routing and lookup.** Add `OpenDirectMessageTarget` and parse `directMessage` before the generic video-target walk. Carry recipient and gift-wrap IDs through background, terminated, and local-notification entry points. Add `Stream<DirectMessageRow?> watchMessageByGiftWrapId({required String ownerPubkey, required String giftWrapId})` to the existing DAO and expose the authorized lookup from `DmRepository`. Enter the Direct Messages view immediately, using normal account sync. While the target is resolving, show a loading state for at most ten seconds, then leave the user in Messages. Cancel on account/route change. Focus the exact saved message in its conversation via an optional typed `messageId` route query parameter, even if it needs a different page of the conversation. Respect request routing, visibility rules and normal read-state behavior.
- [ ] **Implement rollout preferences.** Add an opt-in **Direct messages** setting, republish the kind list with a schema bump and all required generated output, and ensure the service can identify clients ready for this path before enabling it. Keep the copy generic because this preference uses the existing kind-1059 transport. Suppress a duplicate foreground banner if the conversation already shows the message.
- [ ] **Verify and commit.** Run `flutter test test/models/notification_preferences_test.dart test/services/notification_preferences_service_test.dart test/notifications test/screens/inbox/conversation` and the DAO test from `mobile/packages/db_client/`. Run build_runner after typed route or Drift generator changes and run the localization consistency suite.

### 7. Enable private push for eligible user shares

- [ ] **Prove the trusted trigger using the real publish path.** Use the existing NIP-98 verifier in Funnelcake for a dedicated submission of the signed recipient envelope when the selected delivery path includes a Divine relay. Prove that the producer can bind the authenticated sender, recipient and envelope to a newly accepted relay write, and distinguish durable admission from an early queue ACK. Bind method, URL and body in auth, and reuse the same signed envelope if normal DM publishing has to recover. For eligibility, check both public follow edges and the recipient's current block/mute state using the existing Nostr policy sources. Suppress push when the relevant account eligibility is unknown or the recipient has private rules the service cannot evaluate. The alert stays generic because the producer sees notification intent and an encrypted envelope. Review this data boundary before enabling the pilot.
- [ ] **Pin the backend contract with red tests.** Add cases in Funnelcake's notification module and in divine-push-service `src/server.rs` for eligible admission, deduplication of the same recipient wrap, replay, forged auth, a mismatched envelope recipient, self-copy, failed persistence, missing opt-in, a recipient block/mute or an unavailable eligibility read, and service timeout. Prove that the FCM/APNs payload has the generic display text and recipient/wrap routing fields only, and that backend failure cannot mark the DM failed.
- [ ] **Implement producer and dispatch.** For an eligible, committed recipient envelope, submit once to the existing authenticated internal push hook with a new explicit user-share class. Keep the hook credential server-side. Persist only the minimal recipient/wrap dedup state for the existing retry window. Reuse recipient preference, presence, quiet hours and frequency checks. Keep retries on the existing wrap ID. The mobile sender requests this path only for shares in already-accepted eligible threads. All other shares, including custom-relay-only accounts, use ordinary NIP-17 delivery.
- [ ] **Verify and commit by repo.** Run the focused Funnelcake relay/API tests and divine-push-service `cargo test` suites for the internal hook, DM delivery and APNs/FCM payload. In staging, send between two test accounts on physical iOS and Android in foreground, background and terminated states. Repeat with changing account, opt-out, push denied, a conversation already open, relay retry, and delayed decrypt. Verify a sent share is still usable with push disabled.

### 8. Release and inspect the complete loop

- [ ] Ship Tasks 2–5 independently once the affected tests, `flutter analyze`, the visual checks and required PR checks pass. Verify hardware feedback, screen readers, multi-select, weak connections, and the return to the same clip.
- [ ] Ship the compatible preference/parser and exact-message route before enabling the backend producer. Launch to a small opted-in cohort, with the producer independently switchable. Verify successful notification taps, fallback frequency, duplicate alerts, and the effect of push on ordinary DM delivery. Turn the producer off if delivery correctness regresses.
- [ ] Compare with the Task 1 baseline. Proposed p95 targets on representative devices are **200 ms** from Share tap to actionable cached recents, **250 ms** from Send tap to durable confirmation, **250 ms** from Copy tap to clipboard write, and **2 s warm / 4 s cold** from notification tap to first frame on a healthy network. Record slow-network and offline behavior separately. Use the open-to-first-play rate to see whether the work gets more shared videos watched.

## Source decisions

- Divine intentionally unified avatar selection and search results under explicit confirmation. The plan keeps the existing selection semantics and adds a named Send action. [Original share-sheet change](https://github.com/divinevideo/divine-mobile/pull/5758)
- The push service already exposes an internal DM trigger for automated moderation messages, with client schema and tap routing as prerequisites. [Push developer guide](https://github.com/divinevideo/divine-push-service/blob/e408cd2460b5ead5e498b10e4300303552535231/docs/developer-guide.md#internal-direct-message-hook)
