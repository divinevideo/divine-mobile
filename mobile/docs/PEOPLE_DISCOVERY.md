# Find people

Find people recommends both active Divine accounts and classic Viners. The
full-screen page is available from Explore and empty Following feeds. Profile
setup can offer it as an optional step; Skip and Continue require no follows.
Existing search and profile pages remain the way to look up a particular person.
The permanent page uses a responsive one-to-four column creator grid (bounded
to a 1040 px content width), collapsing to one column on narrow screens or with
larger text. Cards retain image-only video previews when complete warnings and current viewer
policy allow them, alongside creator identity, Follow and Dismiss. Tapping the
identity or avatar opens the profile; tapping a visible preview opens its video.

## Release switches

Both internal switches are off by default:

- `FF_FIND_PEOPLE` enables the page, entry points and optional onboarding.
- `FF_FEED_PEOPLE_SUGGESTIONS` additionally enables a people card in Home feeds.

Enable the backend endpoint and its analytics migration before enabling either
client switch. The canonical analytics adoption is tracked in
https://github.com/divinevideo/divine-context/pull/203. No switch changes the
existing analytics consent or held consumption-event release gates. Suggestion
`followed` measurements share the default-off `CONSUMPTION_ANALYTICS_ENABLED`
gate with engagement measurements and require the recorded
`engagement_linkability` and release approvals. Exposure and dismissal
measurements remain subject to ordinary product-analytics consent.

`divine-context#203` was squash-merged onto `divine-context` `main` as
`299e203c`. The vendored `product_analytics.dart` is byte-identical to
`divine-context` `main` (whose generated manifest still records `d58dedc8`).
Before enabling either switch, confirm with the analytics owner whether to keep
the matching vendored artifact as-is or regenerate and re-vendor against the
squash commit, and verify that the server accepts the event. These are rollout
prerequisites, not permission to deploy or enable this client change.

### Safety contract and deployment

The client requests `policy_version=2` and accepts only a response with `policy_version: 2`. Missing or unknown
versions, and a successful response whose body is not a JSON object, are a
policy refusal, equivalent to HTTP 503: every subscribed surface clears its
suggestions until a fresh supported response succeeds.
This prevents a flag-enabled client from rendering an older server's results.
Each preview also requires complete, strictly parsed safety metadata. Invalid
optional previews preserve the eligible creator as an avatar card. Account
exclusions and archive provenance remain backend obligations; verify deployed
output before enabling.
Both feature defaults remain off. Deploy and verify the policy-capable backend
before enabling both switches; the Home card also requires `FF_FIND_PEOPLE`.

Policy version 2 requires:

1. **Account eligibility.** Funnelcake checks the internal Relay Manager
   discovery-exclusions endpoint on every page, including continuations. The
   bounded check covers current registry bindings and Keycast classifications.
   Historical approval/onboarding cases and ambiguous historical cleared
   13–15 reviews conservatively exclude accounts without retained registry history;
   those ambiguous accounts are not newly classified as minors. Recorded
   registry lifecycles take precedence over historical cases. A missing policy,
   unavailable lookup or malformed service response returns 503.
2. **Preview safety.** The same qualifying current row supplies complete creator
   warnings and full event/hash/address coordinates, together with strict
   Default-profile resolved moderation labels. A preview needs
   `labels_complete: true`, both label arrays, a canonical full SHA256, a video
   kind and complete d-tag. More than 128 combined labels, labels over 256 UTF-8
   bytes, total label bytes over 8192, or malformed/oversized metadata omit only
   that preview. Warning sets are never truncated and attested as complete.
   The client merges creator, server and personal trusted-labeler e/a/x/p
   warnings before creating thumbnail or blurhash widgets. Hide uses an avatar;
   Warn uses an opaque localized warning and explicit reveal; Show renders the
   image. Unknown categories and bare warnings require at least Warn, even when
   Other is set to Show. Reveals are bound to the preview, effective preference
   and normalized raw warning values; unrelated label traffic preserves them.
   A different unknown warning requires a new reveal. Account, client/session
   and age-policy changes retire the owning preview state.
   Persisted settings, all intended labeler histories and matching per-relay
   live-tail coverage must be ready. Bound-account readiness uses the same
   journal as effective preferences, not its device projection. Known empty
   accounts have loaded defaults; unreadable journals and their quarantines
   retain unknown choices and cannot authorize previews, even after unrelated
   writes or restart. Pending durable restoration and detached stores also
   remain unready. Accounts eligible for legacy preference import remain unready
   until that seed has durably completed; failed imports cannot authorize previews.
   Subsequent device projection failures do not invalidate committed account state.
   Every meaningful owned legacy seed retains its private local source before
   seeding, including readable content choices and ordinary settings. Failed
   seeds retain that source through identity cleanup, account changes and restart;
   only durable recovery retires it. Unreadable category choices also remain
   unknown. While content import is pending, independent committed settings still
   project; missing journal defaults cannot erase unimported device choices.
   Content projection and migration markers cannot clear the retained source.
   Valid committed replacements recover only the unknown categories;
   an unreadable document requires explicit choices or resets for every category.
   The older adult-preference migration also preserves unreadable category
   policy before account binding, rather than replacing it with migrated defaults.
   All three readers share alias normalization and last-valid duplicate precedence;
   an unreadable recognized representation keeps that category unknown. Valid old
   adult choices fill known-missing categories in either hydration order. Durable
   explicit recovery retires the older producer before projecting reset defaults.
   Preview certification belongs to actual `previewChanges` listeners. The first
   listener acquires coverage and the last releases it. Rows without a parsed
   video preview create no preview consumer. With no preview demand, ordinary moderation retains its
   receipt-bounded recent replay filter and no client aggregate result limit, matching
   the regular feed's initial history-to-tail and reconnect catch-up behavior.
   Preview demand switches to a fresh request epoch. That active-preview request
   uses no creation-time floor and `limit: 0`:
   [NIP-01](https://github.com/nostr-protocol/nips/blob/master/01.md#communication-between-clients-and-relays)
   requires relays to skip stored rows and keep newly received matching events
   flowing regardless of their creation time. Every required relay therefore
   needs complete gap-free history walks for every intended labeler begun after
   that same live request's EOSE. Even an empty/finish live-only EOSE cannot
   certify missing history. Any `auth`-restricted history page ends incomplete,
   even with events: it can withhold newer rows that an older cursor cannot recover.
   While previews are active, settled requests start one immediate bounded
   history cohort; real failures
   retain the existing bounded retry schedule. The latter keeps the
   request active, covering new arrivals while history fills a capped stored
   replay; it does not rebuild and repeat the same capped window. History starts
   without a time bound, including future-dated labels. All delivered callbacks
   must be applied first. Failed or incomplete history cannot certify the gap.
   Socket/request revisions, required relay changes, CLOSED, rejected authentication,
   socket replacement and unanswered requests invalidate coverage; an old EOSE
   cannot certify a resent request. Within the selected request profile, the
   shared mirror has no aggregate 500-event cap on matching newly received labels.
   An auth-restricted history stays incomplete for preview certification while
   separate live admission still retains new ordinary feed warnings, including
   through a healthy second relay. Restricted refreshes augment known warnings.
   History paging keeps every returned warning and uses per-relay network cursors;
   crossing a nonempty same-second boundary requires a valid per-relay NIP-67
   `finish`. Requested limits and NIP-11 `max_limit` are upper bounds: a short
   plain EOSE cannot prove that bucket complete, even for a singleton;
   earlier page sizes do not prove a later effective cap is unchanged. Such
   ambiguous history retains known warnings and keeps previews closed. While
   preview demand is active, reconnects retain the live-only shape and start a
   new bounded history cohort; receipt watermarks then only prune deduplication
   state and cannot exclude newly received backdated warnings. Without preview
   demand, the ordinary recent-replay filter uses its receipt watermark and may
   exclude older backdated events, as on the regular feed before this feature.
   Older duplicate warnings are coalesced by value in either mode.
   Timestamp-bucket gaps, ignored cursors and failed saved-filter reads keep media
   hidden. A new serving relay requires a complete history walk for its cohort.
   While previews are active, replay expires after two minutes even during
   silence and starts coalesced history recovery with cancellable retries bounded
   from two seconds to one minute. Closing the final listener retires that
   proof and its retry cohort. An already-issued query may settle under its
   existing bounds; no subsequent author or page is requested for the released
   cohort. Reacquiring demand requires a new request/proof epoch. Healthy ordinary
   EOSE or admitted live traffic resets reconnect backoff independently of preview
   completeness only after all known refusing relays show accepted current coverage
   or leave the configured cohort. Healthy traffic from other relays does not reset
   persistent-refusal backoff. A preview deadline requests recovery once per
   unchanged epoch; healthy in-flight reads and completed author proofs remain
   valid while the cohort finishes. Each history walk retains its own page/time
   limits, and failed reads use the retry queue. Every rebuilt tail uses a fresh
   subscription identity.
   Followed labelers additionally need an observable, account-bound confirmed
   membership snapshot; optimistic changes cannot remove warning trust. A dropped
   or reconciling tail hides media immediately, including after a late stale EOSE.
   Personal history still comes from the existing relay-backed label mirror;
   there is no new REST endpoint proving that history and no per-card relay read.
   Requests without a policy selector retain avatar-only version 1, and cursors
   bind the selected version.

3. **Archive presentation.** Ranking-pool membership and publisher platform
   tags are not archive proof. Version 2 returns `is_classic: false`, preserving
   classic ranking reasons without showing an unverified archive distinction.

The internal service returns only submitted exclusion keys, without case
metadata or subject references. It admits at most 24 keys, bounds Keycast
concurrency to four, and has a seven-second deadline; Funnelcake's client has
an eight-second deadline inside the existing twelve-second handler budget.
There is no cached negative eligibility across pages. Verify the deployed
service route and its existing service credentials before enabling discovery.
The analytics rollout prerequisites above still apply.

## Shared recommendations

`GET /api/users/{pubkey}/follow-suggestions` provides a cursor-paginated blend of
follow-graph, personalized, classic and cold-start candidates. Gorse contributes
creators from its video candidates; this is independent of video-feed watched
filtering and pagination. Classic-pool membership affects ranking only. It does not prove restored
archive provenance; no archive distinction is rendered under policy version 2.
Generic explanations are used when a specific recommendation reason cannot be
shown with evidence.

The account-scoped repository filters the viewer, follows, blocked accounts and
local dismissals on every read. Dismissals stay on the device, are keyed to the
signed-in account, and are capped at the 200 most recent entries per account
(evicting oldest entries first; also erased on account removal). Server policy
exclusions still apply. Account changes retire in-flight requests and replace
the visible discovery state.

The optional `video_preview` includes `id`, `sha256`, `kind`, `d_tag`,
`thumbnail_url`, optional `blurhash`, both warning arrays and a completeness
attestation. Creator warnings include bare NIP-36, NIP-32 content-warning values
and adult/NSFW markers. Rendering starts no per-creator video lookup, decoder or
autoplay. Missing metadata and unavailable personal policy use the avatar.

## Feed card

When recommendations are ready before the viewer reaches the eleventh video,
one non-video page is inserted after the first ten videos. Late results never
insert a page behind the viewer (even if repository dependencies rebuild mid-
feed, because the live video index is read). If suggestions become unavailable
before the viewer reaches the card, the slot disarms; a server policy refusal
(503) immediately clears all surfaces, including an armed or visible Home card.
A full feed refresh or source change starts a new insertion opportunity;
pagination preserves the current one. Returning to the same position may show
the same card again.

The native player keeps logical video indices unchanged, pauses playback on the
card and emits no video activation for it. Leaving the card back to the
previous video resumes playback without re-running page activation or first-
frame timing. Auto-advance stops cleanly on the card and resumes when the
viewer continues. A horizontal carousel uses the same creator cards, follow and
dismiss operations as the permanent page, sized to the card viewport so no
nested vertical scroll view traps vertical feed swipes. Keep watching advances
to the next video as a user action (preserving feed-depth analytics); scrolling
in either direction remains available. The slot stays stable during normal
exhaustion while the viewer is on the card, so it cannot shift the visible feed
under their finger.

## Measurements and next steps

`people_suggestion_recorded` measures actual visible suggestion rows, confirmed
follows (only after the held identity/release gate is approved) and successful
dismissals with source and position only. Suggested
pubkeys and imported identities are not sent. A creator card is exposed only
when at least half of it is visible on an active, foreground surface; carousel
peeks and thumbnail prefetch do not count. Image rendering emits no video views.
Onboarding skips use the existing onboarding event; Following-feed entries are a navigation proxy for subsequent
use, not proof of playback.

The sourced comparison of contact and external-follow imports is maintained at
https://github.com/divinevideo/divine-context/blob/main/docs/research/people-discovery-imports.md.
It recommends opt-in Nostr/Bluesky following imports next. Contacts require
separate verified identifier enrollment, discoverability consent and reviewed
private matching; login recovery addresses are not discovery consent.
