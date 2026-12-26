# 30 Days of Divine quest API

The contract between the app and the 30 Days of Divine quest service (epic #11624, contract #11625).

- **Host:** the `divinevideo/divine-badges` Worker at `https://badges.divine.video`. It is Divine's existing NIP-58 issuer, so quest awards come from the same issuer key as the Diviner awards.
- **Base path:** `/v1/quests/thirty-days`.
- **Wire models:** the Dart models in `mobile/packages/quest_api_client`.
- **App side:** `quest_api_client` also holds the NIP-98 HTTP client; `mobile/packages/quest_repository` caches progress per account and decides which app-confirmed quests to report. The app reaches the service only while the internal `thirtyDaysOfDivine` feature flag is on.
- **Canonical examples:** the fixtures listed [below](#fixtures). The service's tests should check that its responses match them.

## Authentication

Every request carries a signed kind 27235 NIP-98 event in the `Authorization: Nostr <base64>` header. The server verifies the signature and event ID, checks timestamp freshness, and requires the `u` and `method` tags to match the full public request URL including the query string and the HTTP method. For a request with a body, the client includes a `payload` tag with the SHA-256 hex digest of the exact bytes it sends. The server requires that digest to match the received body. Invalid auth returns `401` with code `unauthorized`.

The pubkey that signed the auth event identifies the account whose progress is read or changed. The referral body identifies the inviter only.

## Endpoints

### `GET /v1/quests/thirty-days/progress?tz=<IANA zone>`

Returns the account's progress (`QuestProgress`).

- **`tz`.** An IANA zone such as `Europe/London`. The service stores the zone from the first call and uses it to unlock each day at local midnight. A later call with a different zone changes future unlocks. Days that already unlocked keep their unlock time and on-time cutoff, and the enrollment deadline keeps its original time.
- **`200`.** Returns the progress body. See [Progress body](#progress-body).
- **`401`.** Returns `unauthorized`.

### `POST /v1/quests/thirty-days/reports`

Reports an app-confirmed quest as done. Body (`QuestReport`):

```json
{ "questId": "send_message", "day": 11 }
```

The body carries only these two fields. The app never sends message content, recipients or group members, and the service stores only the quest id, the day and the time it was reported.

App reports are self-attestations. Quest badges confer no privileges and do not establish that a reported action took place.

| Status | Code | When |
|---|---|---|
| `200` | — | Recorded. Returns the updated progress body. Re-reporting a done quest also returns `200`, unchanged. |
| `409` | `quest_locked` | That day has not unlocked yet. |
| `410` | `deadline_passed` | The 45-day window has closed. |
| `400` | `invalid_request` | The body is malformed, or `questId` is not the quest for that `day`. |
| `422` | `not_app_reportable` | The quest is confirmed by the server or by a referral, not by an app report. |

### `POST /v1/quests/thirty-days/referral`

Records who invited this account. The app sends it once, after sign-up, when the account was opened from an invite link. Body (`QuestReferral`):

```json
{ "inviterPubkey": "<64 lowercase hex characters>" }
```

| Status | Code | When |
|---|---|---|
| `204` | — | Recorded. |
| `400` | `invalid_request` | `inviterPubkey` is not 64 lowercase hex characters. |
| `409` | `already_recorded` | This account already has an inviter. |
| `410` | `referral_window_closed` | More than 24 hours have passed since the account was created. |
| `422` | `self_referral` | The inviter is the account itself. |

A referral is accepted only within 24 hours of account creation. It credits the inviter after the invited account finishes its own day 1. Each invited account can count toward at most one invite quest for that inviter.

Recording a referral never gates sign-up. Anyone can join without an invite link.

### `PUT /v1/quests/thirty-days/featuring`

Opts a finisher in to, or out of, the New Diviners spot in Explore. Body (`QuestFeaturingChoice`):

```json
{ "optIn": true }
```

| Status | Code | When |
|---|---|---|
| `204` | — | Saved. |
| `400` | `invalid_request` | The body is malformed, or `optIn` is not a boolean. |
| `403` | `not_finished` | The account has not finished all 30 quests. |

Opting in does not feature anyone by itself. A person approves each finisher first.

## Progress body

The example shows one day. A real body has all 30.

```json
{
  "version": 1,
  "status": "active",
  "joinedAt": "2026-11-20T13:00:00Z",
  "today": 3,
  "deadline": "2027-01-04T05:00:00Z",
  "days": [
    {
      "day": 3,
      "questId": "follow_creators",
      "confirmation": "public",
      "state": "open",
      "onTime": false,
      "completedAt": null,
      "current": 2,
      "target": 5,
      "params": {}
    }
  ],
  "awards": [],
  "featuringOptIn": false
}
```

- **`status`.** One of `active`, `completed`, `expired`, `holdout` or `not_eligible`. The app shows the quest only for `active` and `completed`. An account in `holdout` is part of the measurement group that gets no quest (#11633).
- **`version`.** Required, an integer.
- **`today`.** The current day number, from 1 to 45. It is required while `status` is `active` and absent otherwise. If a time-zone change puts the local calendar past day 45 before the deadline, return 45 until the deadline. If it puts the local date before the join date, return 1.
- **`deadline`.** The start of local calendar day 46 in the time zone saved on the first call. The join date in that zone counts as day 1. The deadline is exclusive and stays fixed when the zone changes.
- **`days`.** Exactly 30 entries, one per day from 1 to 30. They may arrive in any order. Every entry needs an integer `day` and a non-empty `questId`. For `holdout` and `not_eligible`, `days` may be left out or sent as `[]`.
- **`questId`.** An id only. The app maps it to localized copy, so the server never sends display text.
- **`confirmation`.** One of `public`, `app` or `referral`:
  - `public`: the service checks public Nostr events.
  - `app`: the app reports the quest through `/reports`.
  - `referral`: an invited friend joins and finishes their own day 1.

  `confirmation` tells the app how to help complete the day. Unsubstituted invite quests on days 7, 15 and 22 use `app` so reporting a share can complete them. On day 7, the service can also mark the quest `done` when an invited friend finishes their own day 1.
- **`state`.** One of `locked`, `open` or `done`.
- **`completedAt` / `onTime`.** A done quest carries its completion timestamp and whether it was completed on its own day. Incomplete quests have no completion timestamp and their on-time flag is false.
- **`current` / `target`.** Present for counted quests, in every state.
- **`params`.** Quest-specific values, such as a prompt or challenge id.
- **`awards`.** Badge awards already published for the account. Each award has:
  - `kind`: one of `week_1`, `week_2`, `week_3`, `ultimate` or `ultimate_on_time`.
  - `awardEventId`: the kind 8 event id.
  - `badgeCoordinate`: `30009:<issuer hex>:<d>`.
  - `awardedAt`: when the award was published.
- **Timestamps.** ISO-8601 with `Z` or a `±hh:mm` offset, such as `2026-11-20T13:00:00Z`. The app ignores timestamps with invalid dates, invalid times, or missing offsets. An award with an unreadable timestamp is dropped.

## Rules

- **Unlocks.** Day 1 is the day the account joins. A new day unlocks at each local midnight after that.
- **Protected accounts.** The service assigns alternative quest ids on days that would otherwise require an invite, a message, a group chat or a Rooms post. The substitutes count toward the same milestones and awards with no extra steps.
- **Catch-up.** Any unlocked quest can be completed late. All 30 must be done before `deadline` to earn Ultimate Diviner.
- **On time.** A quest is on time when it is completed before the local midnight after it unlocked, in the zone that unlocked it. That cutoff is fixed when the day unlocks and does not move if the zone changes later. A 30/30 on-time run earns `ultimate_on_time` as well as `ultimate`.
- **Milestones.** Week badges are awarded at 7, 14 and 21 completed quests, in any order of days.
- **Awards.** Awards are NIP-58 kind 8 events from the Divine issuer key. They appear in `awards` once they are published.
- **Spam.** Public quests count only activity on other people's content where that applies, with rate limits and minimum-effort checks, so a quest never rewards spam.

## Compatibility

Within `/v1`, changes are additive only, and a breaking change moves to `/v2`. The app treats unknown values like this:

| Unknown value | App behavior |
|---|---|
| A top-level or day field | Ignored. |
| `status` | Read as `not_eligible`, which hides the quest. |
| `state` | Read as `locked`, so the app never shows a day as done or open when it cannot interpret it. |
| `confirmation` | Read as `unknown`. The day is still shown. The service decides whether it accepts an app report. |
| `questId` | Kept as is. The app shows a generic card and uses the server-assigned id and day when reporting an app-confirmed quest. |
| An award `kind` | That award is dropped. The rest of the progress is kept. |
| An error `code` | Read as `unknown`. A `401` without a recognized code reads as `unauthorized`. |

The app rejects a progress body as invalid, and treats it as a failed request, when any of these holds:

- it is not a JSON object
- `version` is missing or not an integer
- `status` is missing or not a string
- `status` is `active` and `today` is missing or outside the integer range 1 to 45
- `days` is missing when the status needs it, or does not hold days 1 to 30 exactly once each
- any day has a missing or non-integer `day`, or a missing or empty `questId`

An unknown field is ignored only where the table above says so. A missing required field is not an unknown one.

## Errors

Every error response has this body:

```json
{ "error": { "code": "quest_locked", "message": "Day 12 unlocks tomorrow" } }
```

`message` is for developers and is never shown to users. The app maps `code` to its own localized copy.

| Code | Status |
|---|---|
| `invalid_request` | `400` |
| `unauthorized` | `401` |
| `not_finished` | `403` |
| `quest_locked` | `409` |
| `already_recorded` | `409` |
| `deadline_passed` | `410` |
| `referral_window_closed` | `410` |
| `not_app_reportable` | `422` |
| `self_referral` | `422` |

## Fixtures

They live in `mobile/packages/quest_api_client/test/fixtures/`.

| Fixture | Represents |
|---|---|
| `progress_active.json` | `GET /progress`, day 3 of an active run |
| `progress_completed.json` | `GET /progress`, finished with week 1–3 and Ultimate Diviner awards |
| `progress_expired.json` | `GET /progress`, deadline passed with 22 done and week 1–3 awards |
| `progress_holdout.json` | `GET /progress`, an account in the holdout group |
| `progress_unknown_quest.json` | `GET /progress` from a newer server, with an unknown quest, state and field |
| `report_request.json` | `POST /reports` body |
| `referral_request.json` | `POST /referral` body |
| `featuring_request.json` | `PUT /featuring` body |
| `error_quest_locked.json` | A `409` error body |
