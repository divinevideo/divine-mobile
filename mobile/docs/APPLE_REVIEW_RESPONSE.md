# Apple Review Response Reference

Status: Launch-critical
Validated against: current settings/support flows, `mobile/ios/Runner/Info.plist`, and launch docs on 2026-03-19.

This document captures the current reviewer-response posture for Divine. It is not a transcript to paste blindly into App Store Connect; it is the maintained source used to prepare reviewer notes and follow-up responses.

## Replying to a rejection

1. In App Store Connect, open **App Review → Resolve** for the rejected
   submission and read every finding. Note the guideline, the behavior Apple
   observed, and any information the reviewer requested.
2. Verify each fix against the exact build or metadata the reviewer will see.
   Capture the shortest steps to confirm it, including any demo account
   prerequisites. Attach a screenshot or short recording when it helps the
   reviewer find or verify the change. Keep review correspondence and
   attachments in App Store Connect.
3. Use **Reply to App Review** to prepare the message below. Repeat the
   guideline paragraph for each finding. Ask a specific question if a
   finding still needs clarification.
4. Send the reviewed reply in App Store Connect. If the fixes require
   resubmission, reply before acknowledging the release-train hold. An
   acknowledgement can let the controller resubmit on the same run.
   Changing the listing in App Store Connect also counts as an answer, so
   reply first. If the newest build is attached, the release train can submit
   it on its next hourly run. Otherwise it sends the newest build 24 hours
   after the version or build last changed. Editing only the text does not
   restart the 24 hours.

[Apple’s guide to replying to App Review](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/reply-to-app-review-messages/)

### Reply template

> Hello App Review team,
>
> Thank you for flagging [specific behavior or missing information]. We
> reviewed your feedback for Divine [version] and addressed it in
> [build number or updated App Store information].
>
> **Guideline [number]**. You reported [what the reviewer saw]. We changed
> [specific behavior, screen, metadata, or configuration]. You can verify
> it by [short steps]. You should now see [expected result]. [Mention a
> supporting attachment or provide the information Apple requested, if relevant.]
>
> Thank you for taking another look.
>
> The Divine team

## App Identity

- App name: `Divine`
- Bundle identifier: `co.openvine.app`
- Current legal/support links:
  - `https://divine.video/terms`
  - `https://divine.video/privacy`
  - `https://divine.video/safety`
  - `https://divine.video/faq`
  - `https://divine.video/proofmode`

## Current Reviewer Talking Points

### 1. User-Generated Content & NSFW Safeguards

Divine includes visible, in-app safeguards for user-generated content:

- users agree to the Terms of Service (EULA), Privacy Policy, and Safety Standards before creating an account or signing in, including an explicit zero-tolerance policy for objectionable content and abusive users
- NSFW content is available only to logged-in users who enabled it on the website (`https://divine.video/settings/moderation`); Apple App Store builds (iOS/macOS) contain no in-app mechanism to enable or disable NSFW access
- NSFW videos are visibly tagged as `NSFW` on both warning overlays and active playback chrome
- users can report content (NIP-56 kind 1984) and reports are reviewed and acted on within 24 hours by removing offending content and ejecting offending users
- users can block and mute abusive accounts
- users can manage non-NSFW content filters and moderation providers under `Safety & Privacy`
- policy and safety links are reachable from the welcome flow and Support Center

Primary in-app surfaces:

- `Settings -> Support Center`
- `Settings -> Moderation Controls`

### 2. Support And Escalation

The Support Center gives reviewers a visible route to:

- contact support or report a bug
- export logs
- view support messages when Zendesk is configured
- open FAQ, ProofMode, Privacy Policy, and Safety Standards

### 3. Permissions Clarification

Current iOS permission strings cover:

- camera
- microphone
- photo library access
- Bluetooth usage descriptions
- Bonjour service discovery
- location usage descriptions

These must stay aligned with the actual app behavior and the submission answers in App Store Connect.

### 4. Export Compliance

Divine sets `ITSAppUsesNonExemptEncryption` to `false`.

Reference:

- [mobile/docs/ENCRYPTION_EXPORT_COMPLIANCE.md](ENCRYPTION_EXPORT_COMPLIANCE.md)

## Reviewer Notes Template Inputs

Use these facts when writing reviewer notes:

- where moderation/reporting/blocking live in the UI
- where legal/policy pages are linked in the app
- any staged or disabled features that could confuse review
- support contacts and escalation routes

## Do Not Use

Do not reuse older wording that references removed screens, old domains, or unsupported background modes without rechecking current code first.

---

## Appendix A: Historical Review Resolutions

These are past Apple review rejections and how they were resolved. Keep this record so future submissions do not regress.

### Issue 1: iPad Screenshots (Guideline 2.3.3)

**Problem:** Submitted iPad screenshots were scaled-up iPhone captures, which Apple flagged as misleading.

**Resolution:** Replaced with authentic iPad captures taken on actual iPad hardware/simulator at native resolution.

### Issue 2: Background Audio (Guideline 2.5.4)

**Problem:** The app declared the `audio` background mode in `Info.plist` but did not use background audio playback.

**Resolution:** Removed the `audio` background mode declaration from `UIBackgroundModes`. The app does not play audio in the background.

### Issue 3: Bluetooth Background Modes (Guideline 2.5.4)

**Problem:** Reviewer asked about Bluetooth background mode declarations.

**Resolution:** Clarified that the app does not declare Bluetooth background modes (`bluetooth-central`, `bluetooth-peripheral`). Bluetooth usage description keys are present for BLE-related libraries but no background execution is requested.

### Issue 4: UGC Moderation (Guideline 1.2)

**Problem:** Apple required evidence of a complete content moderation system for user-generated content.

**Resolution:** Full moderation system implemented. See Appendix B for implementation details.

---

## Appendix B: Moderation Implementation Details

### Reporting Protocol

Divine uses NIP-56 (kind 1984) report events on the Nostr protocol for content reporting. Reports are signed by the reporting user and relayed to moderation infrastructure. A report made from a direct message is sent privately instead, as an encrypted message to Divine's moderation account, so it is never published.

### Report Categories

The reporting system supports 9 categories:

1. Spam
2. Harassment
3. Hate speech
4. Violence
5. Nudity / sexual content
6. Misinformation
7. Impersonation
8. Illegal content
9. Other

### Response SLA

- **Critical** (illegal content, imminent harm): response within 1 hour
- **High** (harassment, hate speech, violence): response within 4 hours
- **Standard** (spam, misinformation, other): response within 24 hours

All reports are acknowledged and resolved within 24 hours maximum.

### Code References

| File | Purpose |
|------|---------|
| `lib/services/content_reporting_service.dart` | NIP-56 report event creation and submission |
| `lib/services/content_moderation_service.dart` | Moderation policy enforcement and queue processing |
| `lib/services/content_blocklist_service.dart` | Local and global blocklist management |

### Contact Emails

| Purpose | Address |
|---------|---------|
| General support | support@divine.video |
| Security reports | security@divine.video |
| Legal inquiries | legal@divine.video |

---

## Appendix C: New User Onboarding and TOS (EULA) Acceptance Flow

The welcome and sign-in flows require users to agree to the Terms of Service (EULA), Privacy Policy, and Safety Standards before participating:

1. **Age check** — user confirms they are at least 16 years old.
2. **TOS (EULA) / Privacy Policy / Safety Standards agreement** — all three documents are linked directly (`divine.video/terms`, `divine.video/privacy`, `divine.video/safety`), and both the in-app notice and the Terms explicitly state that Divine has no tolerance for objectionable content or abusive users.
3. **No bypass** — selecting any sign-in or account creation option records acceptance before entering the authenticated experience.

This ensures Apple reviewers can verify that users agree to zero-tolerance content policies before participating in the platform.
