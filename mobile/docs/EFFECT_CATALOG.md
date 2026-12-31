# Publishing looks and mixes without an app release

The video editor can offer color looks and effect mixes that are not part of the app. They come from a signed catalog on `static.divine.video`. `tools/publish_effect_catalog.dart` turns a list of them and their `.cube` files into that catalog and uploads it. The [plan](../../docs/plans/2026-12-26-remote-video-effects.md) explains why it works this way.

The app offers none of them until `AppConfig.effectCatalogKeys` holds the public key of the account that signs the catalog.

## The source folder

One folder holds `effects.json` and the `.cube` files it names. The list is complete: it names every look and mix that was ever published, in the order the app shows them.

```json
{
  "effects": [
    {
      "id": "divine.remoteLook.sunset",
      "kind": "lut33",
      "version": 1,
      "state": "listed",
      "name": { "en": "Sunset", "de": "Sonnenuntergang" },
      "cube": "sunset.cube"
    },
    {
      "id": "divine.mix.newYear",
      "kind": "mix1",
      "state": "listed",
      "name": { "en": "New Year", "de": "Neujahr" },
      "effects": [
        { "effect": "divine.fireworks", "strength": 0.8 },
        { "effect": "divine.remoteLook.sunset", "strength": 0.7 }
      ]
    }
  ]
}
```

| Field | Rule |
| --- | --- |
| `id` | `divine.remoteLook.` for a look or `divine.mix.` for a mix, and a name in camel case. Never changes and is never used again |
| `kind` | `lut33` for a look, `mix1` for a mix |
| `state` | `listed`: the app offers it. `retired`: only in drafts that use it. `blocked`: no longer drawn anywhere |
| `name` | By language. English is required and stands in for a missing language |

Only a look has these:

| Field | Rule |
| --- | --- |
| `version` | Starts at 1 and goes up when the colors change |
| `cube` | A 33-point 3D LUT for ordinary sRGB pictures, not for log footage |

Only a mix has this:

| Field | Rule |
| --- | --- |
| `effects` | Each `effect` is a name from [`tools/catalog_effects.json`](../tools/catalog_effects.json) or the `id` of a look in the same list, with a `strength` from 0 to 1. The plan says [what a mix can hold](../../docs/plans/2026-12-26-remote-video-effects.md#effect-mixes) |

## Publishing

Run everything from `mobile/`. Start with staging, look at the result in the app, then do the same with `--target production`.

1. Check the source folder. This needs no network and no key. A warning names something to look at, but does not stop you.

   ```bash
   dart run tools/publish_effect_catalog.dart check --source ../../looks
   ```

2. Build the next catalog. The tool reads what is published now, says what changes for each entry, and refuses a change that would break drafts. The very first time also needs `--first`.

   ```bash
   dart run tools/publish_effect_catalog.dart build --source ../../looks --work-dir ../../looks-build --target staging --pubkey <npub>
   ```

3. Sign it. The key comes from `EFFECT_CATALOG_NSEC`. `read -rs EFFECT_CATALOG_NSEC && export EFFECT_CATALOG_NSEC` keeps it out of the shell history. Another signer works as well: sign the event in `<work-dir>/<target>/unsigned.json` and save the result beside it as `catalog.json`.

   ```bash
   dart run tools/publish_effect_catalog.dart sign --work-dir ../../looks-build --target staging
   ```

4. Upload it. The color tables go first, and the catalog follows only when the app's address serves every one of them. `--dry-run` shows what would go up and needs no access to the bucket. Production also needs `--confirm-production`.

   ```bash
   dart run tools/publish_effect_catalog.dart upload --work-dir ../../looks-build --target staging
   ```

If an upload stops halfway, run it again. Files that are there already are skipped.

An app asks for a new catalog at most every 6 hours, so a change does not reach everyone at once.

## Changing a look or a mix

| To | Do |
| --- | --- |
| Change the colors of a look | Replace the `.cube` file and raise `version`. Drafts keep the old colors until someone picks the look again |
| Take a look out of the picker | Set `state` to `retired`. Its entry and its file stay |
| Withdraw a look | Set `state` to `blocked`. Its entry and its file stay |
| Change a mix | Edit it. Drafts keep the effects they have, so it needs no version |
| Stop offering a mix | Set its `state` to `retired`. Its entry stays, and drafts that used it do not change |
| Undo a change | Restore the old source, with a higher `version` where the colors go back |

Blocking a look also hides the mixes that have it. The tool warns about them, and about a block of a look that was never published, which is often a mistyped `id`.

Files on the server are never deleted, because drafts refer to them.

## Keys and access

- **Accounts:** one for staging and one for production, each used for nothing else. Store builds trust only the production one, so a catalog signed for staging does nothing there.
- **Changing the account:** the tool stops when another account signed the published catalog. Pass `--new-key` only when released apps already know the new one. All others ignore the catalog.
- **Bucket:** `EFFECT_CATALOG_S3_ENDPOINT`, `EFFECT_CATALOG_S3_BUCKET`, `EFFECT_CATALOG_S3_ACCESS_KEY_ID` and `EFFECT_CATALOG_S3_SECRET_ACCESS_KEY`. An R2 token with **Object Read & Write** for this one bucket is enough. It works only with the S3 API, which is why the tool does not use the `cf` command. A temporary key can be limited to `effects/`; it also needs `EFFECT_CATALOG_S3_SESSION_TOKEN`.

## Looking at it in the app

A build of your own reads another catalog with these two defines. The key is the public key in hex, as `sign` prints it.

```bash
flutter run --dart-define=EFFECT_CATALOG_URL=https://static.divine.video/effects/staging --dart-define=EFFECT_CATALOG_KEY=<hex>
```

To see a look before anything is uploaded, serve `<work-dir>/<target>` after `sign`, for example with `python3 -m http.server 8000`, and use `http://localhost:8000` as the URL (`http://10.0.2.2:8000` on the Android emulator). The folder is laid out like the one on the server.
