# Tutorials in the starter feed

New accounts should learn Divine while watching Classics. Rabble approved one tutorial after every five classics during the existing 100-video warmup, excluding tutorials already watched.

Keep the current adaptive and archive readers, pagination, account enrollment and completion rules. Compose tutorial videos from the configured official tutorial account into Home pages only. Apply the current content, block, deletion and seen policies, plus warmup history. A tutorial request failure leaves the classics available. Existing accounts and Explore Classics retain their current feeds.

## Approaches

A Home-only page mixer reuses the existing repository author reader and works with both Classics paths; this is the implementation choice. Changing the global Classics source would also affect existing viewers and Explore. Backend ranking changes would couple this device-local enrollment state to a server rollout.

## Verification

Cover spacing, logical deduplication, watched exclusion, enrollment completion during a request, pagination metadata, tutorial failures, and the Home archive and adaptive paths. Use synthetic accounts in tests. The configured account is maintained operational configuration, not a test fixture.
