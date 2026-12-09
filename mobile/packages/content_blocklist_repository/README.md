# Content blocklist synchronization

The repository reads the current own kind 10000 list from every configured relay
before pruning or publishing. A missing or failed relay response leaves local
protection and explicit edits pending. Signed events preserve other public tags
and encrypted content. Only an accepted publication or an exhaustive current
version read can confirm a captured edit revision.

Old device-cached blocks that have no established relay provenance remain hidden
locally until explicitly unblocked on this device. They never become pending
publications simply because a refresh omits them. Publishing an unrelated block
uses the current relay list and explicit pending edits, excluding these local-only
holds. Runtime cleanup keeps these durable holds; only an explicit unblock
retires them. Entries established on a relay continue to follow cross-device
unblocks.

Signed own-list additions hide immediately, except pending local unblocks. A
durable provisional overlay keeps them separate from the confirmed publish base.
An absent relay list retains confirmed cached blocks and imported mutes; a signed
empty replacement can remove them.

All owned hides advance the DM policy revision. New hides capture their signed
cutoff or local grant snapshot, and DM eligibility remains unavailable until the
revocation commits. Recovery and legacy migration preserve this ownership; stale
DM block journals cannot override already accounted block or unblock revisions.
New DM journal writes atomically mirror each edit's timestamp alongside their
peer list, so a refused typed-journal write cannot turn a fresh reblock into stale
residue. Recovery compares both copies with the exact acknowledgment floors and
newer unblock intents.

An account-scoped `blocklist_sync_state` record stores the last confirmed public
membership, relay provenance, local-only decisions (including explicit-unblock
tombstones), provisional additions, and the remaining legacy kind 30000 migration
cohort. Each confirmation durably accounts for its exact intent
timestamps before retiring separate journals. This allows partial migrations,
refused completion-marker writes, and interrupted journal cleanup to recover
without re-importing already accounted entries. New edits advance beyond persisted
acknowledgment timestamps even when the device clock has not advanced.

Recovery mutations copy the last committed record inside the local persistence
queue and replace it only after a successful write. A refused local unblock
cannot enter a later operation's metadata snapshot. A remote mute of a local-only
hold remains on kind 10000, but never authorizes follow or comment-list changes.

Unknown or malformed recovery records withhold destructive reconciliation and
publication. Refused recovery writes retain pending intents. Normal sign-out and
account switching preserve each account's local holds; explicit deletion of an
account's local data removes only that account's blocklist key family.
