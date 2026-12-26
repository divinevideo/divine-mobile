# Search & result-surface filtering: the blocked-author contract

This document is the canonical reference for **how blocked-author
filtering is applied across search and result surfaces** in the mobile
app. It is the implementation answer to the parent search epic's
acceptance criterion *"Search result filtering rules are documented and
validated on all relevant result surfaces"* (#3801, #3805) and pins the
contract that the search BLoCs, repositories, and result widgets rely on.

It complements [`PEOPLE_SEARCH.md`](PEOPLE_SEARCH.md) (which covers the
people-search data-source / degradation strategy) and the moderation
docs ([`MODERATION_SYSTEM_ARCHITECTURE.md`](MODERATION_SYSTEM_ARCHITECTURE.md),
[`CONTENT_MODERATION_POLICY.md`](CONTENT_MODERATION_POLICY.md)). This
file does not re-explain the moderation engine; it documents *where* its
decision is enforced on search/result paths.

If you add a new search surface or a new way to render
author-attributed content, apply the predicate below and add it to the
table — then update this file.

## The single block predicate

There is one decision function for "should this author's content be
hidden from this viewer":

- **`ContentBlocklistRepository.shouldFilterFromFeeds(pubkey)`**
  (`mobile/packages/content_blocklist_repository/`) — true when the
  viewer blocked the author (kind-30000 `d=block`), the author blocked
  the viewer, or either muted the other (kind-10000). It composes with
  the content-policy engine (`ContentPolicyEngine.evaluate → Block`).
- The repository-layer injection wrapper is
  **`createBlockedAuthorFilter(ref)`**
  (`mobile/lib/providers/moderation_providers.dart`), which returns a
  `bool Function(String pubkey)` predicate backed by the same engine +
  blocklist state. It is injected into each search repository as a
  nullable `blockFilter` constructor parameter. Videos are the
  exception: their policy, below, asks `shouldFilterFromFeeds` itself.

Both read the same live blocklist state, so filtering is consistent
across every surface that consults either one. There is exactly **one**
`ProfileRepository` construction in the app (in `repository_providers`),
always wired with the filter — so no search surface can bypass it by
holding an unfiltered instance.

## One policy for videos

A video reaches the app from a relay, through `VideoEventService`, or
from the REST API, through `VideosRepository`. Both ask the same
**`VideoVisibilityPolicy`**
(`mobile/packages/videos_repository/lib/src/video_visibility_policy.dart`),
so the same rules decide whichever way a video arrives (#9132).

- `VideoVisibilityRule` names every rule, in the order they are checked.
  The author block comes first.
- `createVideoVisibilityPolicy`
  (`mobile/lib/services/app_video_visibility_policy.dart`) supplies the
  rules that depend on the viewer. It reads the viewer's settings each
  time the policy judges a video.

Screens, blocs and providers ask `VideosRepository`, not the policy:

| Method | Rules it applies | Use it for |
|---|---|---|
| `applyContentPreferences` | all of them, and it drops videos known to be deleted and old versions of a video whose newest known version is hidden; each flag leaves out one rule that does not suit a surface | a list of videos the app already holds |
| `isBlockedOrSourceHidden` | blocks, mutes and the viewer's source settings | one video on its own, such as a chat card or the one playing |
| `isBlocked` | blocks and mutes | one video the viewer chose to see past their settings |

Four things depend on where a video is read:

- `VideoEventService` keeps thread-only replies, and videos whose shape
  the viewer turned off, because some pages show them. The other pages
  leave them out through `applyContentPreferences`.
- A `VideosRepository` read keeps a video this device found gone, because
  the media can come back. `applyContentPreferences` leaves it out.
- Only relays deliver the event of a repost, so only `VideoEventService`
  judges the labels on a repost itself. The video it names is judged on
  its own labels either way.
- Some API lists leave out a video's tags, among them the ones behind
  Popular and hashtag pages. A rule that reads tags, such as the one for
  thread-only replies, cannot apply to those rows. `HashtagFeedScreen`
  therefore also drops an API video when the relay copy the page holds is
  a thread-only reply. Popular fetches the full tags in the background,
  after it filtered the list.

## Two enforcement layers

| Layer | Mechanism | Applies to |
|---|---|---|
| **Repository (data)** | `blockFilter` for people and lists, the visibility policy for videos, applied before a read returns | all *search* methods (people, videos, lists) and the hashtag REST feed |
| **Loaded videos** | the three `VideosRepository` methods above | videos a page already holds or gets some other way: relay lists, cached pages, video detail, sound detail, curated lists, chat cards, the player |

The second layer exists because a block or a setting can change after a
video was read, and because a page can get a video without a search: from
a relay list, a cache or a link.

A page that shows relay lists asks again each time it builds, e.g.
`HashtagFeedScreen._applyFeedFilters`, which also re-runs when
`blocklistVersionProvider` changes so a newly blocked author disappears
immediately (see #4782).

## Per-surface coverage

| Surface | Where filtered | Test |
|---|---|---|
| **People search** | `ProfileRepository.searchUsersLocally` / `searchUsersFromApi` / `searchUsers` / `searchUsersProgressive` each apply `blockFilter` | `packages/profile_repository/test/src/profile_repository_test.dart` (block-filter group) |
| **Mention autocomplete, new-message (DM) search** | inherit filtering — both call the filtered `ProfileRepository` (`searchUsersFromApi` / `searchUsers`) | covered transitively by the people-search block tests |
| **People picker, mutual follows** (`UserPickerSheet`) | `LocalUserPickerCubit` lists and looks up only follows that pass `shouldFilterFromFeeds` | `test/widgets/user_picker_sheet_test.dart` (`filters blocked users from the follow list`), `test/blocs/local_user_picker/local_user_picker_cubit_test.dart` |
| **Video search** | `VideosRepository.searchVideosLocally` / `searchVideosOnRelays` / `searchVideosViaApi` each apply the visibility policy to what they return; composed `searchVideos` reads only through those three (the API one through the `_searchApi` it wraps) | `packages/videos_repository/test/src/videos_repository_test.dart` |
| **Hashtag search → hashtag feed** | hashtag *search* returns hashtag strings (no author content). The hashtag *feed* (`VideosRepository.getHashtagFeedVideos → FunnelcakeApiClient.getVideosByHashtagPage`) filters at the repository layer; `HashtagFeedScreen._applyFeedFilters` re-filters WebSocket updates and the pages the screen holds and reacts to `blocklistVersionProvider` | `test/screens/hashtag_feed_blocklist_filter_test.dart` |
| **List search (curated lists)** | `CuratedListRepository.searchAllLists` filters blocked owners on every path: FunnelCake's list index (`GET /api/v2/search/lists`) when it answers, else local + relay. Index results get their previews only after each list's own event is read by coordinate, so the viewer's video filters apply to them | `packages/curated_list_repository/test/src/curated_list_repository_test.dart` |
| **List search (people lists)** | `PeopleListsRepository.searchPublicLists` filters blocked owners and excludes the app block list (`d=block`) itself, whether the results come from FunnelCake's list index or, when it does not answer, the relays | `packages/people_lists_repository/test/people_lists_repository_impl_test.dart` |
| **Relay and REST videos** | `VideoVisibilityPolicy` on both paths | `test/providers/video_visibility_policy_relay_rest_test.dart` runs the same videos through both; the rules themselves: `packages/videos_repository/test/src/video_visibility_policy_test.dart` and `test/services/app_video_visibility_policy_test.dart` |
| **Videos shown on their own** | `isBlockedOrSourceHidden` / `isBlocked` — video detail, chat cards, the player; notifications through `VideoEventService.getVideoById` | `test/screens/video_detail_screen_test.dart`, `test/screens/feed/pooled_fullscreen_video_feed_screen_test.dart`, `test/services/video_event_service_blocklist_sweep_test.dart` (`getVideoById` group) |
| **Curated lists, liked videos** | `list_providers.dart` asks `applyContentPreferences` and re-runs when `blocklistVersionProvider` changes; `ProfileLikedVideosBloc` re-filters on every blocklist change (#5104) | `test/providers/list_providers_test.dart`, `test/blocs/profile_liked_videos/profile_liked_videos_bloc_test.dart` |

## Known exceptions (out of this contract's search/result scope)

These are **not** part of the search/result filtering surface this
contract covers — listed here so the contract is honest about its
boundary:

- **Category pages** — `CategoriesRepository` hides blocked authors,
  applies the viewer's content labels and leaves out expired videos, but
  does not ask the video policy. The other rules, such as "Only show
  Divine-hosted videos", do not apply there.

## When you change filtering

If you change `shouldFilterFromFeeds`, `createBlockedAuthorFilter`,
`VideoVisibilityPolicy`, or any repository `searchXxx` method's
filtering, update this file and the corresponding test in the same
change.
