# effect_catalog_repository

New color looks for the video editor, without an app release. The plan is in
`docs/plans/2026-12-26-remote-video-effects.md`.

The catalog is one file, `catalog.json`: a signed Nostr event (kind 30078) whose
content lists the looks. Each look names its color table, a PNG, by its SHA-256
hash, so the signature covers the tables as well.

- `EffectCatalogClient` downloads the catalog and the tables.
- `EffectCatalogRepository` accepts a catalog only from a key it trusts, with a
  valid signature and no older than the one it has. It asks for a new one at
  most every six hours and keeps every table it loaded for good, as drafts need
  them without a network.

A build without a trusted key asks for nothing.
