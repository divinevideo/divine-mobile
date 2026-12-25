# People discovery previews with content warnings

The release must retain video previews while respecting every effective Show/Warn/Hide category preference, including age restrictions. The user explicitly selected extending label support instead of an avatar-only release. Account exclusions and archive provenance policy remain in place; both release switches stay off.

## Approach

Extend the existing API response and existing client policy machinery. A client-only cache cannot establish creator warnings omitted by the API. A new moderation storage system would duplicate the existing resolved-label and trusted-labeler paths. The chosen approach carries creator warnings and resolved server labels with the qualifying preview, then combines them with the client's existing personal trusted-labeler mirror.

## Contract

- `GET /api/users/{pubkey}/follow-suggestions?policy_version=2` returns `policy_version: 2`. Missing version requests retain avatar-only v1; unsupported versions are rejected. Continuation fingerprints include the negotiated version.
- Metadata bounds: at most 128 labels in total, 256 UTF-8 bytes per label, 8,192 aggregate label bytes, 256 d-tag bytes, 2,048 thumbnail URL characters and 256 blurhash characters. Over-budget metadata omits the entire preview; never truncate and attest completeness.
- A v2 preview includes its full event ID, thumbnail URL, optional blurhash, content hash, event kind/d-tag, `content_warning_labels`, `moderation_labels`, and `labels_complete: true`.
- Creator warnings come from the exact qualifying current video's raw safety tags, including NIP-36, NIP-32 content-warning labels, and adult hashtags. Unknown or bare warnings remain warnings. Topic labels are not warning evidence.
- Resolved server moderation labels use the existing successful default-profile lookup. No failed/partial read can attest completeness. Missing/invalid identity, media or safety metadata omits the preview while preserving the creator.
- The narrow hydration query projects safety tags and addressable identity from the matching current video, under its existing six-ID batch and explicit resource limits. This changes production SQL and needs canonical measurement plus independent verification.
- The new client explicitly requests v2 and rejects older/unknown attestations through the existing shared policy-refusal path. Existing v1 clients continue receiving avatar cards.

## Client behavior

- Preserve existing image-only cards and explicit video navigation. Rendering creates no decoder or fabricated video event.
- Parse preview safety metadata strictly. Missing/false completeness, malformed labels, or malformed identity produces the existing avatar fallback.
- Merge creator warnings, resolved server labels, and personal trusted-labeler warnings keyed by full event ID, addressable ID, hash and author.
- Apply current category preferences: Hide paints neither thumbnail nor blurhash; Warn starts with an opaque localized warning and an explicit reveal control; Show renders normally. Unknown categories and the bare `content-warning` marker remain at least Warn, including when Other is set to Show. Always-hidden/age-gated categories cannot be revealed through this control.
- Readiness uses the entire intended subscribed/followed labeler set, not the incrementally registered subset. Followed-labeler mode additionally requires a relay-confirmed follow snapshot matching the reconciled set. Histories and the live tail must belong to the same reconciliation/account generation. A reconnect becomes ready only after matching stored-events completion from every required relay, with its delivered-event count fully applied and no cap evidence. Initial EOSE alone is insufficient; a fixed replay floor retains older warnings delivered after newer replay events.
- Filters must report a successful saved-policy load; fallback initialization after a decode failure is insufficient. Trusted-labeler state must load before media is painted. A completed history load is required for personal labelers; missing/partial history, disconnection or suspended account state falls back safely.
- The Page boundary also watches adult-verification and protected-minor revisions, retiring policy/reveal state on age changes even if stored filter preferences did not change.
- A preview-specific evaluator reuses ContentLabel normalization and ContentFilterService preference rules. It handles unknown labels and server Warn explicitly without changing the existing feed resolver.
- A preview policy cubit owns readiness and revision changes, using injected services. An explicit reveal belongs to one preview and its normalized raw warning set: a changed preference, a different warning set, or an account, session or age change covers the card again, while unrelated label traffic keeps it revealed. Async completions after disposal cannot emit.
- Reuse existing localized warning text and Divine controls; support dark/light themes, reduced motion and large text.

## Boundaries and dependencies

Client reads remain on api.divine.video. Personal labeler history is currently supplied only by the existing relay-backed ModerationLabelService; this extension reuses it, adds no per-card relay query, and refuses to treat incomplete history as an empty label set. Keep that limitation explicit. Release requires deployed-contract verification and the existing analytics prerequisites.

## Acceptance

Regressions cover creator/trusted/server warnings; all preference categories; bare/unknown warnings; missing metadata; warn-before-load; hide preventing image requests/placeholders; live preference/label changes and account retirement; malformed/old policy responses; bounded database reads and failure propagation. Preserve account exclusion continuation behavior and unverified archive suppression.
