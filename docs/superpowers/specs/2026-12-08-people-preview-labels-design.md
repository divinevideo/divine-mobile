# People discovery previews with content warnings

The release must retain video previews while respecting every effective Show/Warn/Hide category preference, including age restrictions. The user explicitly selected extending label support instead of an avatar-only release. Account exclusions and archive provenance policy remain in place; both release switches stay off.

## Approach

Extend the existing API response and existing client policy machinery. A client-only cache cannot establish creator warnings omitted by the API. A new moderation storage system would duplicate the existing resolved-label and trusted-labeler paths. The chosen approach carries creator warnings and resolved server labels with the qualifying preview, then combines them with the client's existing personal trusted-labeler mirror.

## Contract

- `GET /api/users/{pubkey}/follow-suggestions?policy_version=2` returns `policy_version: 2`. Missing version requests retain avatar-only v1; unsupported versions are rejected. Continuation fingerprints include the negotiated version.
- A v2 preview includes its full event ID, thumbnail URL, optional blurhash, content hash, event kind/d-tag, `content_warning_labels`, `moderation_labels`, and `labels_complete: true`.
- Creator warnings come from the exact qualifying current video's raw safety tags, including NIP-36, NIP-32 content-warning labels, and adult hashtags. Unknown or bare warnings remain warnings. Topic labels are not warning evidence.
- Resolved server moderation labels use the existing successful default-profile lookup. No failed/partial read can attest completeness. Missing/invalid identity, media or safety metadata omits the preview while preserving the creator.
- The narrow hydration query projects safety tags and addressable identity from the matching current video, under its existing six-ID batch and explicit resource limits. This changes production SQL and needs canonical measurement plus independent verification.
- The new client explicitly requests v2 and rejects older/unknown attestations through the existing shared policy-refusal path. Existing v1 clients continue receiving avatar cards.

## Client behavior

- Preserve existing image-only cards and explicit video navigation. Rendering creates no decoder or fabricated video event.
- Parse preview safety metadata strictly. Missing/false completeness, malformed labels, or malformed identity produces the existing avatar fallback.
- Merge creator warnings, resolved server labels, and personal trusted-labeler warnings keyed by full event ID, addressable ID, hash and author.
- Apply current category preferences: Hide paints neither thumbnail nor blurhash; Warn starts with an opaque localized warning and an explicit reveal control; Show renders normally. Unknown warning categories remain at least Warn. Always-hidden/age-gated categories cannot be revealed through this control.
- Filters and trusted-labeler state must load before media is painted. A completed history load is required for personal labelers; missing/partial history, disconnection or suspended account state falls back safely.
- A preview policy cubit owns readiness and revision changes, using injected services. Filter, label and account changes reset explicit reveal state before the next frame. Async completions after disposal cannot emit.
- Reuse existing localized warning text and Divine controls; support dark/light themes, reduced motion and large text.

## Boundaries and dependencies

Client reads remain on api.divine.video. Personal labeler history is currently supplied only by the existing relay-backed ModerationLabelService; this extension reuses it, adds no per-card relay query, and refuses to treat incomplete history as an empty label set. Keep that limitation explicit. Release requires deployed-contract verification and the existing analytics prerequisites.

## Acceptance

Regressions cover creator/trusted/server warnings; all preference categories; bare/unknown warnings; missing metadata; warn-before-load; hide preventing image requests/placeholders; live preference/label changes and account retirement; malformed/old policy responses; bounded database reads and failure propagation. Preserve account exclusion continuation behavior and unverified archive suppression.
