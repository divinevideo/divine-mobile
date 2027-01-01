# Deep Link URL Reference

Complete reference of all supported deep link URLs for divine.video. Use this to ensure web app routing matches mobile app deep link handling.

## URL Format

All deep links use the format:
```
https://divine.video/{type}/{identifier}[/{index}]
```

Where:
- `{type}` = video, profile, hashtag, search, or list
- `{identifier}` = ID, npub, tag, search term, or list ID
- `{index}` = Optional 0-based video index for feed view

## Supported URLs

### 1. Video Links

Opens a specific video in full-screen player.

**Pattern**: `https://divine.video/video/{videoId}[?author={pubkey}]`

**Parameters**:
- `videoId` (required): a 64-character hex event id, a NIP-19 `note1`, `nevent1` or `naddr1`, a raw NIP-33 `kind:pubkey:d-tag` coordinate of a video kind, or a first-party stable id (the video's `d` tag)
- `author` (optional): the video author's public key, as 64-character hex. Any account can publish under a given `d` tag (a Divine upload's `d` tag is the file's sha256), so a bare `d` tag can resolve to another account's video. With `author`, the lookup is held to that account. A value that is not a hex key is ignored. The app's share sheet, its copied DM links, collaborator invites and sound-request messages all name the author (#10929). The app shortens a destination carrying exactly `?author=<64 lowercase hex>` on a video link; the short-link gateway must accept the same shape, and until it does such a share falls back to the full link.

**Examples**:
```
https://divine.video/video/059fb12899fbab94d2087351d6f03ec15fb0d4266bcb049a0529f86464b84631
https://divine.video/video/my-reel-123?author=e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3
```

**Mobile Behavior**:
- Fetches video by event ID from Nostr, held to `author` when the link names one
- Opens VideoDetailScreen
- Displays in full-screen video player
- Shows video metadata, author, reactions

**Web App Should**:
- Route to `/video/:id`
- Fetch event from Nostr relay, held to `author` when the link names one
- Display video player with same metadata

---

### 2. Profile Links (Grid View)

Opens user profile in grid view showing all videos.

**Pattern**: `https://divine.video/profile/{npub}`

**Parameters**:
- `npub` (required): a public key as an `npub1`, an `nprofile1` or 64-character hex in either case. An identifier that does not decode to a 32-byte key shows "Invalid profile ID".

**Examples**:
```
https://divine.video/profile/npub1abc123...xyz
https://divine.video/profile/a1b2c3d4e5f6... (hex pubkey also works)
```

**Mobile Behavior**:
- Navigates to `/profile/{npub}`
- Opens ProfileScreen
- Shows grid of user's videos
- Displays profile info (avatar, name, bio)

**Web App Should**:
- Route to `/profile/:npub` or `/profile/:npub/0`
- Fetch user profile (kind 0)
- Display video grid
- Support clicking videos to enter feed view

---

### 3. Profile Links (Feed View)

Opens user profile in feed view starting at a specific video.

**Pattern**: `https://divine.video/profile/{npub}/{index}`

**Parameters**:
- `npub` (required): any identifier form the grid link accepts
- `index` (required): 0-based video index to start playing

**Examples**:
```
https://divine.video/profile/npub1abc.../0   → First video
https://divine.video/profile/npub1abc.../5   → Sixth video
https://divine.video/profile/npub1abc.../12  → Thirteenth video
```

**Mobile Behavior**:
- Navigates to `/profile/{npub}/{index}`
- Opens ProfileScreen in feed mode
- Starts playing video at specified index
- Enables swipe up/down to navigate videos

**Web App Should**:
- Route to `/profile/:npub/:index`
- Load user's videos
- Start video player at specified index
- Support arrow keys or swipe for navigation

---

### 4. Hashtag Links (Grid View)

Opens hashtag page in grid view showing all videos with that tag.

**Pattern**: `https://divine.video/hashtag/{tag}`

**Parameters**:
- `tag` (required): Hashtag without the # symbol

**Examples**:
```
https://divine.video/hashtag/nostr
https://divine.video/hashtag/bitcoin
https://divine.video/hashtag/memes
```

**Mobile Behavior**:
- Navigates to `/hashtag/{tag}`
- Opens HashtagScreen in grid mode
- Shows grid of all videos tagged with #{tag}
- Displays hashtag title and video count

**Web App Should**:
- Route to `/hashtag/:tag`
- Query Nostr for videos with #tag
- Display video grid
- Show hashtag metadata

---

### 5. Hashtag Links (Feed View)

Opens hashtag page in feed view starting at a specific video.

**Pattern**: `https://divine.video/hashtag/{tag}/{index}`

**Parameters**:
- `tag` (required): Hashtag without the # symbol
- `index` (required): 0-based video index to start playing

**Examples**:
```
https://divine.video/hashtag/nostr/0    → First #nostr video
https://divine.video/hashtag/bitcoin/3  → Fourth #bitcoin video
https://divine.video/hashtag/memes/10   → Eleventh #memes video
```

**Mobile Behavior**:
- Navigates to `/hashtag/{tag}/{index}`
- Opens HashtagScreen in feed mode
- Starts playing video at specified index
- Filters videos by hashtag

**Web App Should**:
- Route to `/hashtag/:tag/:index`
- Load videos with #tag
- Start player at specified index
- Enable video navigation

---

### 6. Search Links (Grid View)

Opens search results in grid view for a search term.

**Pattern**: `https://divine.video/search/{term}`

**Parameters**:
- `term` (required): URL-encoded search term

**Examples**:
```
https://divine.video/search/bitcoin
https://divine.video/search/nostr%20tutorial   → "nostr tutorial"
https://divine.video/search/web3
```

**Mobile Behavior**:
- Navigates to `/search/{term}`
- Opens SearchScreen in grid mode
- Shows grid of search results
- Searches video titles, descriptions, tags

**Web App Should**:
- Route to `/search/:term`
- Decode URL-encoded term
- Search Nostr events
- Display results grid

---

### 7. Search Links (Feed View)

Opens search results in feed view starting at a specific video.

**Pattern**: `https://divine.video/search/{term}/{index}`

**Parameters**:
- `term` (required): URL-encoded search term
- `index` (required): 0-based video index in results

**Examples**:
```
https://divine.video/search/bitcoin/0   → First result for "bitcoin"
https://divine.video/search/nostr/5     → Sixth result for "nostr"
```

**Mobile Behavior**:
- Navigates to `/search/{term}/{index}`
- Opens SearchScreen in feed mode
- Starts playing result at specified index

**Web App Should**:
- Route to `/search/:term/:index`
- Load search results
- Start player at index
- Navigate through results

---

### 8. List Links

Opens a curated video list.

**Patterns**:
- `https://divine.video/list/{listId}`
- `https://divine.video/list/{pubkey}/{listId}`

**Parameters**:
- `listId` (required): Curated list d-tag or local list ID
- `pubkey` (optional): List author public key for authored web-canonical URLs, as 64-character hex in either case, an `npub1` or an `nprofile1`. The app resolves it to lowercase hex before querying relays; an author that is not a key shows "Invalid list ID" without a query.

**Examples**:
```
https://divine.video/list/my-vines
https://divine.video/list/a1b2c3d4e5f6.../my-vines
```

**Mobile Behavior**:
- Navigates to `/list/{listId}` for local list links
- Navigates to `/list/{pubkey}/{listId}` for authored list links

---

### 9. People List Links

Opens someone else's people list, read-only. The Share action on the
people-list screen sends the first shape, which is also the address
`divine.video` routes beside `/list/{pubkey}/{listId}`; the second is the
in-app route's own shape and is accepted as well.

**Patterns**:
- `https://divine.video/people-lists/{pubkey}/{listId}`
- `https://divine.video/people-lists/{listId}?owner={pubkey}`
- `divine:///people-lists/{pubkey}/{listId}` and
  `divine:///people-lists/{listId}?owner={pubkey}`, like the https forms

**Parameters**:
- `pubkey` / `owner` (required): List author public key (hex, npub, or
  nprofile; the web page accepts hex only, which is what Share sends). External
  people-list links without an author are ignored. The internal
  `/people-lists/:listId` route still opens the current viewer's own list.
- `listId` (required): People list d-tag

**Examples**:
```
https://divine.video/people-lists/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa/crew
https://divine.video/people-lists/crew?owner=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
```

**Mobile Behavior**:
- Both shapes navigate to `/people-lists/{listId}?owner={pubkey}`, resolved
  from relays by author + d-tag
- A `divine://` people-list path the https forms do not accept, such as one
  without an author or the `/edit` metadata editor, does not open the
  viewer's own list
- The owner-qualified `members` and `add-people` views open over `divine://`
  exactly as their https forms do

---

**Release coordination:** iOS opening additionally requires the deployed web
AASA association to claim `/people-lists/*`. Coordinate the app release with
[divine-web #730](https://github.com/divinevideo/divine-web/pull/730); mobile
parsing alone does not install that server association.

---

### 10. Series Links

Opens every series a creator made, in a grid, the screen "See all" opens
from the series shelf on their profile.

**Patterns**:
- `https://divine.video/series/{pubkey}`
- `divine:///series/{pubkey}`

**Parameters**:
- `pubkey` (required): The creator's public key (hex, npub, or nprofile).
  Anything else is ignored.

**Example**:
```
https://divine.video/series/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
```

**Mobile Behavior**:
- Navigates to `/series/{pubkey}` with the creator as lowercase hex
- While the `seriesPlayer` flag is off, lands on the creator's profile
  instead

**Release coordination:** the `divine://` form works on its own. On Android
the https link opens the app through the manifest's App Links claim on
`/series/*`. On iOS it opens the app only once the deployed web AASA
association claims `/series/*`. On both it needs a web page for the same
address as its browser fallback.

---

### 11. Post Live Activity Link (`divine://` only)

The iOS Live Activity for a post that is publishing opens that post's stats.
There is no https form: custom schemes are deny-by-default (#11017), so this
route has its own exact-shape branch and is deliberately not in
`customSchemeRoutablePrefixes`.

**Pattern**: `divine:///post-analytics/{eventId}?coordinate={coordinate}`

**Parameters**:
- `eventId` (required): the post's first event id, 64 lowercase hex characters.
  The authority form (`divine://post-analytics/...`), any other id shape and
  extra path segments are rejected.
- `coordinate` (optional): the post's `kind:pubkey:d-tag` address, percent
  encoded. An edit retires `eventId`, and the address still resolves. A value
  not shaped like an address is dropped.

**Mobile Behavior**:
- Opens `/creator-analytics/{eventId}?coordinate={coordinate}` with `go`, so
  account stats sits beneath the post: back lands on account stats, back again
  on the home feed.
- Gated like any other location: signed out goes to welcome. The screen only
  ever shows the signed-in account's own numbers; another account's post fails
  to load.

---

## URL Patterns Summary

| URL Pattern | View | Mobile Route | Purpose |
|-------------|------|--------------|---------|
| `/video/{id}` | Player | `/video/{id}` | Play specific video; `?author=` holds the lookup to that account |
| `/profile/{npub}` | Grid | `/profile/{npub}` | User's videos (grid) |
| `/profile/{npub}/{i}` | Feed | `/profile/{npub}/{i}` | User's videos (feed) |
| `/hashtag/{tag}` | Grid | `/hashtag/{tag}` | Tagged videos (grid) |
| `/hashtag/{tag}/{i}` | Feed | `/hashtag/{tag}/{i}` | Tagged videos (feed) |
| `/search/{term}` | Grid | `/search/{term}` | Search results (grid) |
| `/search/{term}/{i}` | Feed | `/search/{term}/{i}` | Search results (feed) |
| `/list/{listId}` | Grid | `/list/{listId}` | Curated video list |
| `/list/{pubkey}/{listId}` | Grid | `/list/{pubkey}/{listId}` | Authored curated video list |
| `/people-lists/{pubkey}/{listId}` | Grid | `/people-lists/{listId}?owner={pubkey}` | Shared people list (web address) |
| `/people-lists/{listId}?owner={pubkey}` | Grid | `/people-lists/{listId}?owner={pubkey}` | Shared people list (in-app shape) |
| `/series/{pubkey}` | Grid | `/series/{pubkey}` | Every series by a creator |

## Special Characters in URLs

### Hashtags
- Always **without** the `#` symbol
- Example: `#nostr` → `/hashtag/nostr`
- Lowercase recommended but not required

### Search Terms
- **URL-encode** spaces and special characters
- Space → `%20`
- Example: "nostr tutorial" → `/search/nostr%20tutorial`

### Profile IDs
- Accept **npub**, **nprofile** and **hex** formats
- npub: `npub1abc...xyz` (Bech32 encoded)
- nprofile: `nprofile1abc...xyz` (Bech32 encoded, with relay hints)
- hex: `a1b2c3d4e5f6...` (64-char hex string, either case)
- An identifier that does not decode to a 32-byte key is rejected

### Video IDs
- A 64-character hex event id, e.g. `059fb12899fbab94d2087351d6f03ec15fb0d4266bcb049a0529f86464b84631`
- A NIP-19 `note1`, `nevent1` or `naddr1`
- A raw NIP-33 `kind:pubkey:d-tag` coordinate of a video kind
- A first-party stable id (the video's `d` tag)

## Navigation Behavior

### Grid to Feed Transition
When user clicks a video in grid view:
- Grid: `/hashtag/nostr`
- Clicks 5th video (index 4)
- Navigates to: `/hashtag/nostr/4`

### Feed Navigation
User swipes/scrolls through feed:
- Starts at: `/hashtag/nostr/4`
- Swipes to next video
- URL updates to: `/hashtag/nostr/5`

### URL Sharing
Any feed URL can be shared:
- Current URL: `/search/bitcoin/12`
- User shares link
- Recipient opens at same video (index 12)

## Route State And `extra`

Every route must be reachable from its URL alone. `GoRouterState.extra` is
process-local: it survives an in-app `push`, and the router re-reading its own
route state in the same session — a refresh, or the `Router` mounting again —
because `RouteExtraCodec` (`lib/router/route_extra_codec.dart`) hands the same
object back (#9292). A universal link, a `divine://` link, a browser refresh on
the web build, a restored session and an account switch that re-seeds the
router all arrive with `extra == null`. Saved route state can also hand an
`extra` back as decoded JSON — a plain `Map<String, dynamic>` rather than the
type that was passed — which is why route builders read it through
`extraAs<T>` / `extraValue<T>` (`lib/router/routes/route_extras.dart`) instead
of casting.

**The contract (#3335).** A route resolves its screen from path parameters,
query parameters and repositories. `extra` is only a **warm-start cache** that
skips a fetch the route could do anyway. A route builder must never dead-end —
no blank screen, no unusable screen — because `extra` was absent.

Three shapes satisfy the contract, all of them already in the codebase:

| Shape | Example |
|---|---|
| Resolve by id, `extra` skips the fetch | `/apps/:appId/sandbox` → `SandboxRouteCubit`; `/inbox/conversation/:id` → `ConversationParticipantsCubit` |
| Scalar in a query parameter | `/video-recorder?entry_point=`, `/video-recorder?auto_record=true`, `/video-metadata?mode=`, `/video-editor?from=library` |
| `extra` is a display hint the screen already defaults | `/profile-view/:npub` display-name and avatar hints |

### What each `extra`-bearing route loses without it

All of these render and function without it. Most hints only save a fetch or
improve the first frame; the rest carry state the route cannot recover from its
URL.

| Route | Hint | Without it |
|---|---|---|
| `/apps/:appId/sandbox`, `/apps/:appId/web-sandbox` | `NostrAppDirectoryEntry` | Resolved from the approved-integrations directory by id or slug; a spinner first |
| `/apps/:slug` | `NostrAppDirectoryEntry` | Resolved by slug |
| `/inbox/conversation/:id` | counterparty pubkeys, room subject | Pubkeys are read from the conversation row; a DM-restricted account (#176) is bounced to the inbox instead, by design. The subject is not re-read: a titled group shows its "name and N others" title instead, while a 1:1 thread is unaffected |
| `/inbox/message-requests/:id` | counterparty pubkeys, room subject | Same, via `RequestPreviewCubit` |
| `/list/:listId` | list name, video ids, author, the discovered `CuratedList` | Videos resolve from the list id; the title falls back until the local list loads. Subscribing before the list is stored locally saves a stand-in record with no description or image |
| `/list/:pubkey/:listId` | the discovered `CuratedList`, used only when its author and d-tag match the path | Resolved from relays by author + d-tag |
| `/categories/:categoryName` | `VideoCategory` | Rebuilt from the path segment with a zero video count |
| `/private-video/:dTag` | the hidden video with its kept counts | Read from the account's own hidden videos. A `dTag` that is not among them shows a not-found message. While the `privateVideos` flag is off, every link shows the error screen for an invalid video ID. With nothing to go back to, leaving the page opens the home feed |
| `/video/:id` | prefetched video, comments sheet auto-open and the comment it scrolls to, fallback event ids, DM reply context | Loaded by id. A URL-only entry opens the comments, if at all, from the top. A notification also passes the plain event id to try when the addressable id does not resolve; without it that video shows as not found. Opened from a DM, the screen shows a private reply bar in place of the public comment bar; without the hint it shows the comment bar |
| `/sound/:id` | `AudioEvent` (+ source video) | `SoundDetailLoader` fetches by id |
| `/original-sound/:pubkey` | source video | Creator resolves from the pubkey; the source-video card is omitted |
| `/video-edit/:videoId`, `/subtitle-edit/:videoId` | prefetched video | Loaded by id |
| `/creator-analytics/:videoId` | `VideoPerformance` | A URL-only entry, such as the post Live Activity link, has no `VideoPerformance` hint, so the screen resolves the post itself. It carries an optional `?coordinate=` (`kind:pubkey:d-tag`), the post's address for when an edit has retired the event id |
| `/profile-view/:npub` | display name, avatar url; or the profile card it grows from (`ProfileCardExpansion`) | Read from the profile; the hint only covers accounts with no kind-0. Without the card it opens with the usual page transition rather than growing from it |
| `/followers/:pubkey`, `/following/:pubkey` | display name | Title falls back until the profile loads |
| `/pooled-video-feed` | in-memory feed args | Redirects to `/video/:id` from the `?video=` parameter, else to the home feed |
| `/video-recorder` | preselected sound (`RecorderSoundSelection`) | Opens with no sound selected; the entry point, auto-record, challenge and Together room still come from the query string ([all parameters](CAMERA_ARCHITECTURE.md#opening-the-recorder)) |
| `/video-editor` | the recorder's clip picture it grows from (`RecorderEditorOpening`), or the analytics session of a library reaction (`CreationAnalyticsSession`) | Opens with the usual page transition; creation analytics start a new session instead of continuing the reaction's |
| `/video-metadata` | the picture of the editor's video that shrinks to its cover (`EditorMetadataFlight`) | Opens with the usual page transition |
| `/settings/account-status` | a publish was just refused (`bool`) | Shows the fetched status, with a spinner first. The hint is for the moment after a refused publish: it shows generic restriction copy while loading, while the status has not caught up, and when the status read fails |
| `/support-center/report-bug` | hide the Profile-tab shortcut tip (`bool`) | The form teaches the shortcut on native mobile |

### Screens reachable only by URL must also be exitable

`go_router` nests by route *tree*, not by path string, so a flat top-level
route with a multi-segment path (`/apps/:appId/sandbox`) matches as a **single**
stack entry on a cold entry. `context.pop` throws `GoError: There is nothing to
pop` there — a dead back button, and previously a FATAL (#6112). Back
affordances on these screens use `context.safePop(fallback: …)`; the
`check_unsafe_back_pop_ceiling.sh` ratchet freezes the remaining raw pops.

## Testing URLs

### Real Working Examples

**Video**:
```
https://divine.video/video/059fb12899fbab94d2087351d6f03ec15fb0d4266bcb049a0529f86464b84631
```

**Profile** (replace with real npub):
```
https://divine.video/profile/npub1...
https://divine.video/profile/npub1.../0
```

**Hashtag**:
```
https://divine.video/hashtag/nostr
https://divine.video/hashtag/nostr/0
```

**Search**:
```
https://divine.video/search/bitcoin
https://divine.video/search/bitcoin/0
```

**List**:
```
https://divine.video/list/my-vines
```

## Server Configuration Required

For deep links to work, these files must be accessible:

### iOS Universal Links
**File**: `/.well-known/apple-app-site-association`
**Content-Type**: `application/json`
**Paths**: The apex/www AASA claim set is owned by `divine-web`; the
`login.divine.video` AASA claim set is owned by `keycast`. Mobile mirrors both
payloads in `test/fixtures/deep_links/` for offline routing coverage tests.

### Android App Links
**File**: `/.well-known/assetlinks.json`
**Content-Type**: `application/json`
**Package**: `co.openvine.app`

## Web App Implementation Checklist

- [ ] Route handlers for all URL patterns claimed by the current AASA payload
- [ ] Video player component
- [ ] Grid view component
- [ ] Feed view component with navigation
- [ ] Profile page with both views
- [ ] Hashtag page with both views
- [ ] Search page with both views
- [ ] URL encoding/decoding for search terms
- [ ] npub/hex conversion for profiles
- [ ] Index parameter handling
- [ ] Video navigation (next/previous)
- [ ] URL updates on navigation
- [ ] Share button generates correct URLs
- [ ] SEO meta tags for each URL type
- [ ] Open Graph tags for social sharing

## Notes for Web Developers

1. **URL Format Must Match Exactly**: Mobile app expects exact format. Don't add extra parameters or change structure.

2. **Index is 0-Based**: First video = index 0, not index 1.

3. **Grid vs Feed**:
   - Grid = thumbnail grid, 2-segment URL
   - Feed = full-screen player, 3-segment URL

4. **URL Encoding**: Always URL-encode search terms but NOT hashtags or npubs.

5. **Case Sensitivity**: Hashtags and search terms are case-insensitive. Hex profile and video ids are accepted in either case; emit bech32 ids (`npub1`, `nevent1`, …) in lowercase.

6. **Invalid Index**: If index > video count, show last video or return to grid.

7. **Missing Video**: If video ID doesn't exist, show error page with link to home.

8. **SEO**: Each URL should have unique title, description, and OG image for sharing.

## Find people

The internal discovery experiment adds `/find-people`, with an optional
`source=onboarding` query parameter for the skippable account-setup step.
The typed route honors `FeatureFlag.findPeople` (off by default); a link with
the flag disabled returns to the home feed. Suggestions use the active account,
local dismissal history and current follow/block policy, and never depend on
route extras. Profile previews use the existing profile route; search opens the
existing unified search screen. Restored Vine archive rows are labeled as
archives and do not imply that the creator is currently active.
