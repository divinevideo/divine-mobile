# effect_catalog_repository

New color looks, effect mixes and shader effects for the video editor, without
an app release.
The plan is in `docs/plans/2026-12-26-remote-video-effects.md`.

The catalog is one file, `catalog.json`: a signed Nostr event (kind 30078) whose
content lists the looks, mixes and shader effects. Each look names its color
table, a PNG, by its SHA-256 hash, and each shader effect its GLSL and its Metal
text, so the signature covers the files as well. A mix only names effects the app
has, or looks of the same catalog, and how strong each is.

- `EffectCatalogClient` downloads the catalog and the files.
- `EffectCatalogRepository` accepts a catalog only from a key it trusts, with a
  valid signature and no older than the one it has. It asks for a new one at
  most every six hours and keeps every file it loaded for good, as drafts need
  them without a network.

A build without a trusted key asks for nothing.

`effect_catalog_check.dart` is a library of its own: `effectCatalogProblems` says
what keeps a catalog from being published. It needs no Flutter, so
`mobile/tools/check_effect_catalog.dart` runs it with `dart run`.
