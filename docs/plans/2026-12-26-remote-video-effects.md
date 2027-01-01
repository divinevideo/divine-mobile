# Loading video effects from the backend

**Status:** The app side of stage 1 is built ([#12572](https://github.com/divinevideo/divine-mobile/issues/12572)): the renderers, the catalog, the storage and the picker tiles. It stays inactive until `AppConfig.effectCatalogKeys` holds a key. The same goes for effect mixes ([#12855](https://github.com/divinevideo/divine-mobile/issues/12855)). The app side of stage 2 is built as well ([#12856](https://github.com/divinevideo/divine-mobile/issues/12856)) and waits for the same key. The [publish script](../../mobile/docs/EFFECT_CATALOG.md) takes looks, mixes and shader effects; the keys and the first effect are still open. Drafts keep effects the app does not know ([#12580](https://github.com/divinevideo/divine-mobile/pull/12580)), and saved styles never lose them. The code references describe `main` on 2026-12-26, apart from the ones about reading drafts and about blocked looks, which were updated on 2026-12-31.

## Goal

Ship new color looks in the video editor without an app release, and without a new backend service. A signed catalog and the color tables sit as static files on `static.divine.video`, where the app already gets the animated stickers (#12145).

- **Stage 1:** color looks. They are pure data, about 18 KB per look.
- **Effect mixes:** several effects the app already has, on a video in one tap. They are pure data as well, a few lines in the catalog and no file.
- **Stage 2:** simple shader effects, one shader over the current frame. They use the same catalog; see [Shader effects](#shader-effects).
- **Stays in the app:** everything that needs earlier frames, several passes or its own logic.

```mermaid
flowchart LR
  subgraph Publishing
    A[New look: .cube file, names] --> B[Check: pull request, CI] --> C[Sign: account in Keycast] --> D[Upload: static.divine.video]
  end
  subgraph In the app
    E[Open the effects picker] --> F[Load the catalog in the background] --> G{Valid?}
    G -- yes --> H[Look can be picked, file stays on the device]
    G -- no --> I[Previous catalog stays]
  end
  D --> F
```

## Scope

Every effect the app has today stays in the app, including the 12 built-in looks.

| Type | Examples | Loaded | Why |
| --- | --- | --- | --- |
| Color looks | Teal & Orange, Warm Film | Stage 1 | Pure data: one PNG color table |
| Effect mixes | Neon Rain, Club Night | After stage 1 | Pure data: names of effects and how strong each is |
| Simple shaders | Fisheye, Ripple | Stage 2 | Android and iOS already compile the shader text on the device |
| Effects that read earlier frames | Echo, Datamosh | No | Need extra video tracks and memory |
| Effects with their own logic | Lightning, Countdown | No | Dart or native code works out the timing |

User-made effects and the web editor are out of scope. Shorebird does not cover this either: patches carry Dart code only, no assets and no native code.

## Format

The catalog is one JSON file, and every color table is named after its SHA-256 hash. So a file never changes; a changed look gets a new file.

```text
static.divine.video/effects/v1/catalog.json
static.divine.video/effects/v1/files/<sha256>.png
```

Catalog content, here with one look:

```json
{
  "revision": 12,
  "effects": [
    {
      "id": "divine.remoteLook.sunset",
      "version": 1,
      "kind": "lut33",
      "state": "listed",
      "name": { "en": "Sunset", "de": "Sonnenuntergang" },
      "file": { "sha256": "<64 characters>", "bytes": 21302 }
    }
  ]
}
```

| Field | Rule |
| --- | --- |
| `revision` | Goes up every time the catalog is published |
| `effects` | List order is the order in the picker |
| `id` | Never changes and is never reused. The prefix `divine.remoteLook.` tells the app that this is a look, even without the catalog |
| `version` | Goes up when the look changes visually |
| `kind` | Selects the renderer. The app skips a value it does not know, so no minimum app version is needed |
| `state` | `listed`: in the picker. `retired`: only in existing drafts. `blocked`: no longer drawn, in any version of the look (see [Blocking a look](#blocking-a-look)) |
| `name` | English is required and fills in for a missing language |
| `file` | If hash or size do not match, the app discards the file |

### Effect mixes

A mix is an entry of the same list with its own `kind`:

```json
{
  "id": "divine.mix.newYear",
  "kind": "mix1",
  "state": "listed",
  "name": { "en": "New Year", "de": "Neujahr" },
  "effects": [
    { "effect": "divine.fireworks", "strength": 0.8 },
    { "effect": "glow", "strength": 0.6 },
    { "effect": "divine.remoteLook.sunset", "strength": 0.7 }
  ]
}
```

| Field | Rule |
| --- | --- |
| `id` | Starts with `divine.mix.`, never changes and is never reused |
| `state` | Only `listed` is offered. A draft stores the effects, not the mix, so a mix that is withdrawn changes no draft. It also needs no `version` |
| `effect` | The name of an effect of the app, or the `id` of a look in the same catalog. Not a shader effect of it |
| `strength` | From 0 to 1. For an intro or outro it changes its look, as the slider in the app does |

- **Names:** `mobile/tools/catalog_effects.json` lists the names of all effects a mix can have. That is every effect in the app but the emoji rain, which needs a picture of the emoji. They never change, even when the code calls an effect something else (`catalogEffectName`). A test keeps the list and the code equal.
- **Timing:** An intro plays at the start and an outro at the end, each for its usual length. Everything else plays over the whole video.
- **Not offered:** The app hides a mix when it does not have one of its effects or cannot use it in a mix, and when one of its looks is missing from the catalog, `retired` or `blocked`.
- **Looks in a mix:** The app loads the color tables of all mixes it offers when the effect styles open. From then on the look behaves like one that was picked on its own.
- **More than a strength:** A mix that also sets a color or a direction needs a new kind, `mix2`. This app would ignore the setting and draw the mix wrong.

`dart run tools/check_effect_catalog.dart <file>` (from `mobile/`) checks the catalog content before it is signed, and the publish script makes the same checks. They refuse entries the app cannot read, an id that is there twice, a name that is empty or in a language with a region such as `pt-BR`, a `state` or a platform in `shadersOffOn` the app does not know, and mixes with an unknown effect, a flashing one, one named twice, a `retired` look, or two effects that read earlier frames. A mix with a `blocked` look only gets a warning: the app hides it, and an urgent block must not wait for an edit of the mixes. There is also a warning about a block of an id that no look, mix or shader effect can have, about an effect at strength 0, and about a shader effect with the text of a blocked one.

### Color tables

The color table stays today's PNG of 1089 × 33 pixels. `mobile/tools/generate_looks.dart` already creates it from 33-point `.cube` files, as Resolve, Lightroom and Photoshop export them.

Shader effects have a `kind` of their own, `shader1`; see [Shader effects](#shader-effects).

## Loading and caching

The app asks for the catalog only when someone is about to use it, and keeps every color table it has loaded. App start is not affected.

| What | When it loads | Where it is stored | How long |
| --- | --- | --- | --- |
| Catalog | When the picker opens, when a draft with a loaded effect opens, and before an export that draws one; at most every 6 hours | `cache_sync`, shared by all accounts | Until a new valid catalog arrives |
| Color table | When its tile becomes visible | Own folder in the app support directory, file name = hash | Permanently |
| Shader text | When the picker opens, for every listed shader effect; when a draft with one opens; before an export | Same folder | Permanently |

Keeping the tables works because they are small: today's 12 looks take 221 KB together, and 200 looks would be about 3.7 MB. So no draft has to own its files, as the 83 MB of animated stickers require.

- **Display:** The picker shows the stored catalog at once and refreshes it in the background.
- **Download:** The app loads into a temporary file, checks size and hash, and only then renames it.
- **Clear cache:** The storage settings keep the color tables and a copy of the last accepted catalog, and do not count them as cache. Without the copy, a blocked look would be drawn again and an older `revision` accepted.
- **Sound:** A loaded look cannot follow the sound, because no flash check in the app has seen its colors.
- **Offline without a catalog:** Only the built-in looks appear, with no error message.
- **Slow network:** An export waits at most 3 seconds for a new catalog and then goes on with the stored one. A download that takes longer than 20 seconds in all is given up, and its connection closed.
- **Stored catalog cannot be read:** The app goes on without it, so an export never fails because of it. A catalog it has read since it started still counts, and its blocks hold. Without one, no look is blocked until the next catalog arrives.
- **Color table fails to load:** The tile shows the unchanged picture, and a tap tries again.
- **Memory:** One decoded table takes 575 KB on iOS and 144 KB on Android. The app keeps only the most recently used ones in memory, for example eight.

## Drafts

A draft stores the look's ID, version and hash, but no file path. The path changes with app updates on iOS, the hash never does.

**Needed in stage 1:** The app skips an unknown effect without saying so (`videoEffectEntriesFromMeta`), but since #12580 it keeps the entry when someone changes the other effects in that draft. Before, the list was written back without it, and it was gone for good. A saved style does not lose one either: `EffectStyle.fromJson` skips it, but what is stored is never rewritten, so a version that knows it finds it again. Applying a style replaces every effect of the video, the unknown ones included.

| Case | Behavior |
| --- | --- |
| Look is no longer in the picker (`retired`) | The draft stays as it is |
| Look has a new version | The draft keeps the old one until someone picks the look again |
| File is missing on the device | The app downloads it again by its hash |
| File is missing and there is no network | The preview plays without the look and says so. Export asks: try again, or export without the look |
| App does not know the effect | The entry stays saved, and the app points it out |
| Look is blocked (`blocked`) | It is not drawn, and the app points it out |
| Shader effect is blocked, or shader effects are off on this platform | Same as a blocked look |
| This device cannot draw the shader effect | Same, with a message of its own |

Animated stickers already ask this question at export (`MissingFilesRenderPrompt`). The same rules apply to saved effect styles and clips in the library.

Published videos are not affected: the look is rendered into the video, and viewers need no file.

### Blocking a look

A block reaches a device with the next catalog, and holds for every render from then on. All of this goes for a withdrawn shader effect too. It does not reach back:

- **A draft with a finished video** is posted as it is. The creator has seen that video, and rendering it again would change it without a word.
- **Opening that draft in the editor** discards the finished video if it was made with the look, and saves the draft without it. The editor shows the video without the look and says so, and what is posted then matches. A finished video names the looks and shader effects it was made with (`bakedRemoteEffects`), so one that was already made without the look stays.
- **A block that arrives with an export** reaches the open editor too. The export leaves the look out, and the editor says so.
- **A draft without a finished video** is rendered when it is posted from the library, without the look, and the app says so.
- **An entry needs only `id` and `state`** to block. An app that cannot read the rest, such as a newer `kind`, blocks it too.

Device sync already has a place for drafts (`SyncItemKind.draft`), but only syncs sounds today. Once it covers drafts, different app versions will meet the same draft more often.

## Shader effects

An entry of kind `shader1` in the same catalog, with a GLSL text for Android and a Metal text for iOS and macOS:

```json
{
  "revision": 13,
  "shadersOffOn": ["ios"],
  "effects": [
    {
      "id": "divine.remoteShader.honeycomb",
      "version": 1,
      "kind": "shader1",
      "state": "listed",
      "name": { "en": "Honeycomb", "de": "Bienenwabe" },
      "category": "art",
      "flashes": false,
      "glsl": { "sha256": "<64 characters>" },
      "metal": { "sha256": "<64 characters>" },
      "settings": [
        { "type": "slider", "key": "size", "label": "size", "group": "look", "unit": "share", "default": 1, "min": 0.5, "max": 2 }
      ]
    }
  ]
}
```

| Field | Rule |
| --- | --- |
| `id` | Starts with `divine.remoteShader.`, never changes and is never reused |
| `category` | A category of the effects picker, by its name in `EditorEffectCategory`; not `time`, `intro` or `outro`, whose effects need code of their own |
| `flashes` | `true` puts the flashing lights warning on a post with the effect |
| `glsl`, `metal` | Files `files/<sha256>.glsl` and `.metal`, 64 KB at most |
| `settings` | Up to 16, each as below |

| Field of a setting | Rule |
| --- | --- |
| `type` | `slider`, `color`, `toggle` or `shuffle` |
| `key` | A lower-case letter, then up to 30 letters or digits, and used once. Not one of `ShaderSetting.reservedKeys`, such as `intensity`, under which an effect stores something else. `centerX` and `centerY` have to be sliders |
| `label`, `group` | Both needed: names the app has in `effect_setting.dart` |
| `unit` | Sliders only, `share` if left out. Another name from `effect_setting.dart`, but not `seconds` |
| `default` | A number, an ARGB integer or `true`/`false`, by `type`; none for `shuffle`. A slider's lies between `min` and `max` |
| `min`, `max` | Sliders only, 0 and 1 if left out; `min` is the smaller one |

The app skips the whole effect when one of its settings breaks a rule, and when it names a category it does not know, just like an unknown `kind`.

**Its tile.** The picker shows the effect on the user's own clip, as on every other tile. Flutter only loads shaders from the app's assets, so the renderer of the preview and the export draws the tile off screen (`drawTile` in `ShaderEffectCheckChannel`), once this device was found able to draw the effect.

**What a text looks like.** It defines `vec3 effect(vec2 p)`, the color of the pixel at `p`, in pixels with y running up. It can read `tap(q)` (the frame), `uSize`, `uCenter`, `uIntensity`, `uTime` and every setting under `p` and its key, so `size` as `pSize`. `centerX` and `centerY` are the exception: the text reads them as `uCenter`, and the effect can then follow an object. The names GLSL has for vectors work in Metal too, so one text usually does for both. `mobile/tools/shader_effect_check/example` is one to start from.

This contract must not change, because installed apps and drafts hold texts written for it. If the app has to put other code around a text, the next kind is `shader2`.

**What a draft stores.** The `id`, `version`, `category`, `flashes`, the two files and the settings, so it opens and exports without the catalog. The name, `kind` and `state` only the catalog has.

### Switching them off

- **One effect:** `"state": "blocked"`, on every platform. Keep the rest of the entry: the app then also blocks its two texts, whatever effect uses them.
- **All of them on one platform:** its name in `shadersOffOn` (`ios`, `android`, `macos`). The picker no longer offers any, and drafts with one behave as with a [blocked look](#blocking-a-look). A list the app cannot read makes it reject the catalog, rather than leave shader effects on.

Both reach a device with the next catalog, without an app release. Looks are not affected.

### Test on the device

Before the picker offers a shader effect, the app draws it once off screen, away from the preview and any export (`ShaderEffectCheck`). It is offered only when the driver compiles it and one frame of 1080 × 1920 pixels takes the GPU 20 ms at most. At 30 frames a second the preview has 33 ms for a frame, and also decodes the video and draws the other effects in it.

- The answer is kept until the next system update, which can bring another GPU driver.
- One that was too slow gets three tries, one per app start, because the GPU may have been busy. The test stops at the first full frame that takes more than 100 ms.
- One that could not be tried out, such as while iOS keeps the app from the GPU, is no try and no answer. The app tries again the next time it needs the effect, and an export asks what to do, as for a file that did not download.
- The app writes down that it starts a test. If the test takes the app down, that counts as a try too, so a faulty shader cannot crash it forever.
- A preview and an export leave out an effect that did not pass. Should one fail anyway, the renderers draw the plain frame instead of stopping.

### Checking an effect before it is published

`dart run tools/check_shader_effect.dart <folder>`, from `mobile/` on a Mac, draws both texts with the same code around them as the app and refuses the effect when

- the app could not offer it, or a text does not compile
- the two texts look different, for the defaults and for each setting at both ends
- it jumps into the picture instead of fading in
- it flashes and `flashes` is not `true`

It signs and uploads nothing. The publish script makes the same check of every shader effect that is new or changed, and builds no catalog when one does not pass. A blocked one is not drawn, as a block must not wait.

## Signature and checks

The catalog is a signed Nostr event, and the hashes inside it cover every file as well. The app checks event ID and signature with code it already has in `nostr_sdk` (`Event.isValid` and `Event.isSigned`; both are needed).

`catalog.json` holds an event of kind 30078 (NIP-78) with the `d` tag `divine:effects:v1`. The JSON from [Format](#format) is its `content`. It is a file on the server and does not need to be on any relay.

The app accepts a catalog only if all three points hold. Otherwise it keeps the previous one and logs the reason.

1. The public key is on the fixed list in the app.
2. Event ID and signature are valid.
3. The `revision` is not lower than the last accepted one.

- **Key:** a separate account for this purpose only, managed in Keycast. No new signing service is needed.
- **Backup key:** The app knows two public keys, one active and one in reserve. If we lose the active key, we go on publishing with the second. If it is stolen, only the next app release locks it out.
- **Rolling back:** The old content is published again with a higher `revision`.
- **Staging:** its own folder and its own key. Production builds reject the staging key.
- **Old catalogs:** We accept that a device without a catalog, such as a fresh install, takes any revision we ever signed, and that a catalog never expires. Using that takes write access to the bucket, and all it brings back is an old list of our own looks. An expiry date would mean signing on a schedule, and looks that stop working when nobody does. Stage 2 has to look at this again, because there an old list can bring back a blocked shader.

For color tables alone, HTTPS and the hash would be enough. We sign from the start anyway, because stage 2 loads shader text that runs on the device. That way, stolen write access to the bucket is not enough to replace it.

## Backend needs

We need a folder, a key and a script. There is no new service, no database and no API endpoint.

| Part | What exists | What is missing |
| --- | --- | --- |
| Hosting | `static.divine.video`, used for the animated stickers today | Folders `effects/v1` and `effects/staging` |
| Cache headers | Sticker files: one year, `immutable` | Same for color tables and shader texts, only 5 minutes for `catalog.json` |
| Write access | To be clarified | A token for the script, for this one bucket |
| Signing | Keycast | An account for the effect catalog |
| Script | `mobile/tools/publish_effect_catalog.dart` checks, builds, signs and uploads looks, mixes and shader effects ([guide](../../mobile/docs/EFFECT_CATALOG.md)) | Sample images for the review |

How a new look goes live:

1. A pull request adds the `.cube` file, the ID and the names.
2. CI checks size, ID and names, and attaches sample images.
3. After the merge, the script uploads the files first and then the signed catalog for staging. So the catalog never points to a file that is not there yet.
4. Someone checks the look on Android and iOS and releases it to production by hand.

Files are never deleted, because drafts refer to them. A new look costs each person one download of about 18 KB.

## Building stage 1

### Order

1. Keep unknown effects in drafts and saved styles instead of dropping them. Done with #12580.
2. Teach the app the prefix `divine.remoteLook.` and add one renderer per platform that draws any color table from a file.
3. Add the catalog: download, checks, storage, and the tiles in the picker.
4. Set up the staging folder and the staging key, and test one look end to end with the publish script.
5. Set up the production key and publish the first look.

### Where to start in the code

All paths are under `mobile/`.

| Topic | Place | Note |
| --- | --- | --- |
| Effect types | `EditorEffectType` in `lib/models/video_editor/editor_video_effect.dart` | `byName` only knows the fixed `values` list. It has to accept the prefix without the catalog |
| Render order | `customVideoEffectsInRenderOrder`, same file | Looks go last. This relies on the category, so the prefix must map to `EditorEffectCategory.looks` |
| Export | `customVideoEffectsOnOutput`, called from `lib/services/video_editor/video_editor_render_service.dart` | Here the hash becomes a file path |
| Preview | `customVideoEffectRenderParams`, called from `lib/widgets/video_editor/main_editor/video_editor_canvas.dart` | A second path to the renderer that needs the same step |
| Renderer on iOS and macOS | `ios/Runner/LookVideoEffect.swift`, shared by both | Registered in each `AppDelegate.swift`. Reads its table from the Flutter assets today |
| Renderer on Android | `LookVideoEffect.kt` in `android/app/src/main/kotlin/co/openvine/app/videoeffects/` | Registered in `MainActivity.kt`. Reads its table from the Flutter assets today |
| Picker tile | `lib/widgets/video_editor/effects_editor/video_editor_effects_bottom_bar.dart` | `shaders/look.frag` already draws any table, so stage 1 needs no preview images |
| Reading drafts | `videoEffectEntriesFromMeta` in `lib/extensions/video_editor_history_extensions.dart` | Skips unknown effects; `videoEffectEntriesToMeta` beside it puts them back unchanged when the list is written. `EffectStyle.fromJson` skips them too, but nothing writes a saved style back |
| Model for downloads | `lib/utils/animated_sticker.dart` | Shows the retry, stall and app-resume handling |

Draw every loaded look through one native ID and pass the file path as a parameter at render time. A render that names an ID nobody registered fails, so registering each look on its own would tie rendering to the catalog.

## Risks

The biggest risk only concerns stage 2: Apple could treat loaded shader text as downloaded code.

- **Apple:** [Guideline 2.5.2](https://developer.apple.com/app-store/review/guidelines/#software-requirements) forbids downloading code that introduces or changes features. Color tables are data, shader text is a gray area. We decided not to wait for an answer from Apple. Instead, `shadersOffOn` turns shader effects off on iOS without a release, and whoever submits the app has to know about them before the first version with them goes to review.
- **Google:** [The Play policy](https://support.google.com/googleplay/android-developer/answer/9888379?hl=en) names DEX, JAR and native libraries as examples. The page does not mention shaders.
- **Faulty shader:** It can abort the export or block the GPU. So every effect is [tested on the device](#test-on-the-device) before it can be picked, and `blocked` is the emergency stop.

## Open questions

Before stage 1:

- Who approves new looks and mixes?
- Who manages write access to the bucket?
- Is an English name enough, or do we need every app language? Proposal: English is enough to start, the rest follows in the catalog.
- Who sets up the repo for the `.cube` files? The script lives in `mobile/tools`, because it shares the app's code for the catalog. The files get a small repo of their own, because a new look has nothing to do with an app release.

Before the first shader effect:

- Who approves new shader effects?
- Is 20 ms per frame the right limit for older phones? It is `ShaderEffectCheck.maxFrameTime`.
