# 30 Days of Divine Quest API Contract Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Pin the contract between the app and the 30 Days of Divine quest service. The contract is an executable Dart model package plus canonical JSON fixtures and a written spec, so backend (#11627, #11628) and mobile (#11629, #11630) can build against it in parallel. Issue: #11625.

**Architecture:** A new pure-Dart package, `mobile/packages/quest_api_client`.
- **This plan ships:** wire models, null-on-malformed parsing and request bodies only.
- **Not in this plan:** HTTP calls, NIP-98 signing, caching and the repository come in #11629, inside the same package.
- **Fixtures:** the JSON fixtures under `test/fixtures/` are the canonical examples. The backend's tests should assert its responses match them.
- **Spec doc:** `mobile/docs/THIRTY_DAYS_OF_DIVINE_API.md` describes endpoints, status codes and the compatibility rules, and links the fixtures.

**Tech Stack:** Dart 3.11, `equatable`, `meta`, `test`, `very_good_analysis`.

**Spec:** GitHub epic #11624 (approved design) and task #11625.

The [API contract](../../../mobile/docs/THIRTY_DAYS_OF_DIVINE_API.md) and its fixtures reflect subsequent product decisions, including app reporting for days 7, 15 and 22 (#11626). The task steps below record the original implementation plan.

## Global Constraints

- The package depends on neither Flutter nor app code (`check_package_flutter_boundary.sh`).
- It has its own `analysis_options.yaml` and `.github/workflows/quest_api_client.yaml`. The workflow omits `min_coverage`, so the floor is 100%. Lock it in with `UPDATE_BASELINE=1 bash mobile/scripts/check_package_coverage_floor.sh`.
- It is added to the `workspace:` list in `mobile/pubspec.yaml`.
- The server sends quest ids and parameters, never display copy. The app maps quest ids to ARB keys in #11630.
- Host: the `divinevideo/divine-badges` Worker at `https://badges.divine.video` (decided on #11625). Base path: `/v1/quests/thirty-days`. Breaking changes go to `/v2`. Within v1, changes are additive only.
- Timestamps are ISO-8601. They are parsed with `DateTime.tryParse` and stored as UTC.
- Pubkeys go over the wire as full 64-character lowercase hex. Never truncate them in logs or tests.
- A report body carries only `questId` and `day`: no message content, recipients or group members.
- Every test is inside a `group()`, uses matchers, and has no placeholder assertions.

## Review Focus

1. **A newer server sends a quest id this app doesn't know.** The day still parses, keeps its raw `questId`, and stays reportable. (Task 2)
2. **A malformed or partial payload** (wrong types, missing `days`, a non-object root). `fromJson` returns `null` and never throws. (Tasks 1, 2)
3. **`days` arrive out of order, duplicated, or not exactly 1–30.** Out of order is sorted. Duplicates or a missing day make the payload invalid and return `null`. (Task 1)
4. **Timestamps with non-UTC offsets** are normalized to UTC, so day maths doesn't drift across time zones. (Task 1)
5. **The privacy of report bodies.** `QuestReport.toJson()` emits exactly `{questId, day}`, and nothing can be added to it. (Task 4)

---

### Task 1: Package scaffold and progress parsing

**Files:**
- Create: `mobile/packages/quest_api_client/pubspec.yaml`. Copy the shape of `divine_status_client/pubspec.yaml`, with name `quest_api_client` and the description "Wire models for the 30 Days of Divine quest service".
- Create: `mobile/packages/quest_api_client/analysis_options.yaml` (`include: package:very_good_analysis/analysis_options.yaml`)
- Create: `mobile/packages/quest_api_client/lib/quest_api_client.dart` (barrel)
- Create: `mobile/packages/quest_api_client/lib/src/models/models.dart` (barrel)
- Create: `mobile/packages/quest_api_client/lib/src/models/quest_progress.dart`
- Create: `mobile/packages/quest_api_client/lib/src/models/quest_day.dart`
- Create: `mobile/packages/quest_api_client/test/fixtures/progress_active.json`
- Create: `mobile/packages/quest_api_client/test/helpers/fixtures.dart` (`Object? loadFixture(String name)` reads `test/fixtures/<name>` and decodes it)
- Create: `mobile/packages/quest_api_client/test/src/models/quest_progress_test.dart`
- Create: `.github/workflows/quest_api_client.yaml`. Copy `divine_status_client.yaml`, changing the paths and name.
- Modify: `mobile/pubspec.yaml` (add `- packages/quest_api_client` to `workspace:` in alphabetical order)
- Modify: `mobile/scripts/baseline/package_coverage_floors.txt` (regenerate)

**Interfaces:**
- Produces:
  - `enum QuestStatus { active, completed, expired, holdout, notEligible }`. Wire values: `active`, `completed`, `expired`, `holdout`, `not_eligible`.
  - `enum QuestDayState { locked, open, done }`
  - `enum QuestConfirmation { public, app, referral, unknown }`
  - `class QuestDay extends Equatable`, with fields:
    - `int day`
    - `String questId`
    - `QuestConfirmation confirmation`
    - `QuestDayState state`
    - `bool onTime`
    - `DateTime? completedAt`
    - `int? current`
    - `int? target`
    - `Map<String, Object?> params`
  - `static QuestDay? fromJson(Object? json)`
  - `class QuestProgress extends Equatable`, with fields:
    - `int version`
    - `QuestStatus status`
    - `DateTime? joinedAt`
    - `int? today` (1–45, `null` unless `active`)
    - `DateTime? deadline`
    - `List<QuestDay> days` (sorted by `day`)
    - `List<QuestAward> awards` (an empty list until Task 3)
    - `bool featuringOptIn`
  - `static QuestProgress? fromJson(Object? json)`
  - `int get completedCount` (days with `state == done`)
  - `bool get isVisible` (true for `active` or `completed`)

**`progress_active.json`.** Use `version: 1`, `status: "active"`, `joinedAt: "2026-11-20T08:00:00-05:00"`, `today: 3` and `deadline: "2027-01-04T05:00:00Z"`. The 30 days are:
- **Day 1:** `profile_basics`, `public`, `done`, `onTime: true`, `completedAt: "2026-11-20T13:05:00Z"`
- **Day 2:** `like_videos`, `public`, `done`, `onTime: false`, `current: 3`, `target: 3`
- **Day 3:** `follow_creators`, `public`, `open`, `current: 2`, `target: 5`
- **Days 4–30:** `locked`, with ids taken from the draft list in #11624:
  - `first_comment`, `first_video`, `follow_hashtag`, `invite_friend`
  - `reply_comment`, `repost_video`, `post_with_sound`, `send_message`, `challenge_or_prompt`, `make_list`, `welcome_newcomer`
  - `invite_friend`, `start_group_chat`, `invite_collaborator`, `reply_own_comment`, `daily_prompt`, `share_outside`, `share_to_group`
  - `invite_friend`, `post_with_friend`, `comment_new_creators`, `post_in_room`, `share_list`, `daily_prompt`, `repost_newcomer`, `thank_people`, `recap_video`

  Each day's confirmation matches the draft's [public], [app] or [referral] tag.

Also: `awards: []` and `featuringOptIn: false`.

- [ ] **Step 1: Write the failing tests** in `group(QuestProgress, () { group('fromJson', ...) })`:
  - `parses the active fixture`:
    - `status` is `QuestStatus.active` and `today` equals `3`.
    - `days` has length `30`, and `days.first.questId` equals `'profile_basics'`.
    - `completedCount` equals `2` and `isVisible` is true.
  - `normalizes offsets to UTC`. `joinedAt` equals `DateTime.utc(2026, 11, 20, 13)`.
  - `sorts days by day number`. Reverse the fixture's `days`, then expect `days.map((d) => d.day)` to equal `List.generate(30, (i) => i + 1)`.
  - `returns null when a day is duplicated`. Replace day 30 with a copy of day 29 and expect `isNull`.
  - `returns null when days are missing`. Remove day 12 and expect `isNull`.
  - `returns null for non-object input`. `fromJson('x')`, `fromJson(null)` and `fromJson(<Object?>[])` are each `isNull`.
  - `returns null when status is active and today is missing`.
  - Under `group(QuestDay, ...)`, `returns null when day is not an int` (`'day': '3'`).
- [ ] **Step 2: Run** `cd mobile/packages/quest_api_client && dart test`. Expected: FAIL to compile (`QuestProgress` is undefined).
- [ ] **Step 3: Implement the models and parsing.**
  - Implement `QuestDay.fromJson` and `QuestProgress.fromJson`, using pattern-matching on `Map<String, Object?>`.
  - Days must be exactly `1..30`, once each. Otherwise return `null`.
- [ ] **Step 4: Run** `dart test && dart analyze --fatal-infos`. Expected: all pass, no issues.
- [ ] **Step 5: Add the workspace entry and the workflow.**
  - Run `cd mobile && flutter pub get && UPDATE_BASELINE=1 bash scripts/check_package_coverage_floor.sh && bash scripts/check_package_ci_floor.sh`.
  - Expected: the baseline gains `quest_api_client 100`, and the CI-floor check passes.
- [ ] **Step 6: Commit** `feat(onboarding): add quest_api_client with 30 Days progress models`

### Task 2: Forward compatibility and non-active states

**Files:**
- Create: `test/fixtures/progress_unknown_quest.json` (the active fixture, with day 4's `questId: "future_quest"`, a `confirmation` of `"carrier_pigeon"`, `state: "paused"`, and an extra top-level `"newField": {}`)
- Create: `test/fixtures/progress_holdout.json` (`{"version":1,"status":"holdout"}`)
- Create: `test/fixtures/progress_expired.json` (expired, 30 days, 22 done)
- Modify: `lib/src/models/quest_progress.dart`, `lib/src/models/quest_day.dart`
- Test: `test/src/models/quest_progress_test.dart`

**Interfaces:**
- Consumes: Task 1 types.
- Produces: the unknown-value rules that every later consumer relies on:
  - an unknown `status` becomes `notEligible`
  - an unknown `state` becomes `locked`
  - an unknown `confirmation` becomes `QuestConfirmation.unknown`
  - an unknown `questId` is kept verbatim
  - unknown keys are ignored
- For `holdout` and `notEligible`, `days` and `awards` may be absent and parse to empty lists.

- [ ] **Step 1: Write the failing tests** in `group('forward compatibility', ...)`:
  - `keeps an unknown quest id`:
    - `days[3].questId` equals `'future_quest'`.
    - `days[3].confirmation` equals `QuestConfirmation.unknown`.
    - `days[3].state` equals `QuestDayState.locked`.
  - `ignores unknown top-level fields`. The result `isNotNull`.
  - `parses holdout without days`:
    - `status` equals `holdout`.
    - `days` is empty and `isVisible` is false.
  - `parses expired`:
    - `isVisible` is false and `completedCount` equals `22`.
  - `maps an unknown status to notEligible`.
  - `parses a higher additive version`. Set `version: 2`, and the result is non-null with `version` equal to `2`.
- [ ] **Step 2: Run** `dart test`. Expected: FAIL. The unknown state and confirmation currently make `fromJson` return `null`.
- [ ] **Step 3: Implement** the unknown-value fallbacks. Allow an absent `days` only when `status` is `holdout` or `notEligible`.
- [ ] **Step 4: Run** `dart test && dart analyze --fatal-infos`. Expected: PASS.
- [ ] **Step 5: Commit** `feat(onboarding): make quest progress parsing forward compatible`

### Task 3: Awards

**Files:**
- Create: `lib/src/models/quest_award.dart`
- Create: `test/fixtures/progress_completed.json`. This is `completed` with all 30 days done, 29 of them on time, and four awards: `week_1`, `week_2`, `week_3` and `ultimate`. The awards use these values, written in full:
  - each `awardEventId` is a different 64-character hex string
  - `badgeCoordinate` is `"30009:<64-char issuer hex>:thirty-days-week-1"`, and so on for each award
  - `awardedAt` is an ISO-8601 timestamp
- Modify: `lib/src/models/quest_progress.dart`, `lib/src/models/models.dart`
- Test: `test/src/models/quest_award_test.dart`

**Interfaces:**
- Produces:
  - `enum QuestAwardKind { week1, week2, week3, ultimate, ultimateOnTime }`. Wire values: `week_1`, `week_2`, `week_3`, `ultimate`, `ultimate_on_time`.
  - `class QuestAward extends Equatable` with `QuestAwardKind kind`, `String awardEventId`, `String badgeCoordinate` and `DateTime awardedAt`.
  - `static QuestAward? fromJson(Object? json)`.
  - `QuestProgress.awards` drops entries that fail to parse. It never fails the whole payload.

- [ ] **Step 1: Write the failing tests** in `group(QuestAward, ...)`:
  - `parses the completed fixture`:
    - `awards` has length 4.
    - `awards.last.kind` equals `QuestAwardKind.ultimate`.
    - `badgeCoordinate` starts with `'30009:'`.
  - `returns null for an unknown kind`
  - `returns null when awardEventId is not 64 hex characters`. Use a 63-character id.
  - `returns null when badgeCoordinate is not kind 30009`. Use `'30008:...'`.
  - Under the `QuestProgress` group, `drops an invalid award and keeps the rest`. The result has 3 awards.
- [ ] **Step 2: Run** `dart test`. Expected: FAIL (`QuestAward` is undefined).
- [ ] **Step 3: Implement** `QuestAward` and wire it into `QuestProgress.fromJson`.
- [ ] **Step 4: Run** `dart test && dart analyze --fatal-infos`. Expected: PASS.
- [ ] **Step 5: Commit** `feat(onboarding): parse 30 Days milestone and Ultimate Diviner awards`

### Task 4: Request bodies and error model

**Files:**
- Create:
  - `lib/src/models/quest_report.dart`
  - `lib/src/models/quest_referral.dart`
  - `lib/src/models/quest_featuring_choice.dart`
  - `lib/src/models/quest_api_error.dart`
- Create:
  - `test/fixtures/report_request.json` (`{"questId":"send_message","day":11}`)
  - `test/fixtures/referral_request.json`
  - `test/fixtures/featuring_request.json`
  - `test/fixtures/error_quest_locked.json` (`{"error":{"code":"quest_locked","message":"Day 12 unlocks tomorrow"}}`)
- Test: `test/src/models/quest_requests_test.dart`, `test/src/models/quest_api_error_test.dart`

**Interfaces:**
- Produces:
  - `class QuestReport`: `const QuestReport({required String questId, required int day})` and `Map<String, Object> toJson()`.
  - `class QuestReferral`: `QuestReferral({required String inviterPubkeyHex})`, which throws `ArgumentError` unless the value is 64 lowercase hex characters, and `Map<String, Object> toJson()` producing `{"inviterPubkey": ...}`.
  - `class QuestFeaturingChoice`: `const QuestFeaturingChoice({required bool optIn})` and `toJson()` producing `{"optIn": bool}`.
  - `enum QuestApiErrorCode`, with these values:
    - `questLocked`, wire value `quest_locked`
    - `notAppReportable`, wire value `not_app_reportable`
    - `deadlinePassed`, wire value `deadline_passed`
    - `alreadyRecorded`, wire value `already_recorded`
    - `selfReferral`, wire value `self_referral`
    - `notFinished`, wire value `not_finished`
    - `unauthorized`, wire value `unauthorized`
    - `unknown`
  - `class QuestApiError implements Exception` with fields `int statusCode`, `QuestApiErrorCode code` and `String? message`.
  - `static QuestApiError fromResponse(int statusCode, String body)` never throws. For a body that isn't JSON, it returns code `unknown`. For a 401 without a body code, it returns `unauthorized`.

- [ ] **Step 1: Write the failing tests:**
  - `QuestReport emits exactly questId and day`. Expect `toJson().keys` to equal `unorderedEquals(['questId', 'day'])`, and `toJson()` to equal `loadFixture('report_request.json')`.
  - `QuestReferral rejects an npub` (`throwsArgumentError`).
  - `QuestReferral rejects uppercase hex`.
  - `QuestReferral encodes the fixture`.
  - `QuestFeaturingChoice encodes the fixture`.
  - `QuestApiError parses quest_locked`:
    - `code` equals `questLocked`.
    - `message` equals `'Day 12 unlocks tomorrow'`.
  - `QuestApiError maps an unknown code to unknown`.
  - `QuestApiError tolerates a non-JSON body` (`fromResponse(502, '<html>')` gives code `unknown`).
  - `QuestApiError treats a bare 401 as unauthorized`.
- [ ] **Step 2: Run** `dart test`. Expected: FAIL (the types are undefined).
- [ ] **Step 3: Implement** the four files and export them from `models.dart`.
- [ ] **Step 4: Run** `dart test --coverage=coverage && dart analyze --fatal-infos`. Expected: PASS, and 100% coverage of `lib/`.
- [ ] **Step 5: Commit** `feat(onboarding): add 30 Days quest request bodies and error model`

### Task 5: Written spec and review sign-off

**Files:**
- Create: `mobile/docs/THIRTY_DAYS_OF_DIVINE_API.md`

**Content:**
- **Auth.** Every request needs NIP-98 (kind 27235), and the `u` tag is the full request URL including the query.
- **Endpoints:**
  - `GET /v1/quests/thirty-days/progress?tz=<IANA zone>`
    - Returns 200 with the progress body.
    - The server stores `tz` on the first call and uses it for local-midnight unlocks.
    - Returns 401 if unauthenticated.
  - `POST /v1/quests/thirty-days/reports` (body: `QuestReport`)
    - Returns 200 with the updated progress.
    - Returns 409 `quest_locked`, 422 `not_app_reportable`, or 410 `deadline_passed`.
    - Re-reporting a done quest is idempotent and returns 200.
  - `POST /v1/quests/thirty-days/referral` (body: `QuestReferral`)
    - Returns 204.
    - Returns 409 `already_recorded` or 422 `self_referral`.
    - Accepted only within 24 hours of account creation.
  - `PUT /v1/quests/thirty-days/featuring` (body: `QuestFeaturingChoice`)
    - Returns 204, or 403 `not_finished`.
- **Rules:**
  - Catch-up is allowed. The 45-day deadline applies. A quest counts as on time when it's completed before the next local midnight after it unlocked.
  - Awards are NIP-58 kind 8 events from the Divine issuer key. They are listed in the progress response after they're published.
- **Compatibility.** The unknown-value rules from Task 2, and the v1 additive-only rule.
- **Privacy.** The report body is limited to `{questId, day}`, and the server stores only the quest id and time.
- **Fixtures.** A table listing each fixture in `mobile/packages/quest_api_client/test/fixtures/` and the endpoint it represents.
- **Host.** `divinevideo/divine-badges` at `https://badges.divine.video`. It is the existing Divine NIP-58 issuer, so quest awards come from the same issuer key as the Diviner awards.

- [ ] **Step 1: Write the doc.** Every endpoint and code in it must match the Dart models. Cross-check every error code against `QuestApiErrorCode`.
- [ ] **Step 2: Run the guards.** Run `cd mobile && bash scripts/check_package_flutter_boundary.sh && bash scripts/check_package_ci_floor.sh && bash scripts/check_placeholder_tests.sh && bash scripts/check_ungrouped_tests.sh`. Expected: all pass.
- [ ] **Step 3: Commit** `docs(onboarding): specify the 30 Days of Divine quest service API`
- [ ] **Step 4: Open the PR.** It targets `main` and is titled `feat(onboarding): define the 30 Days of Divine quest API contract`. The body links #11624 and #11625. Request review from a backend owner and a mobile owner, then watch the checks to green.
