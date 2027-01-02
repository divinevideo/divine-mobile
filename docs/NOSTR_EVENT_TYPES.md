# Divine Event Types Documentation

Status: Current
Validated against: current protocol documentation references on 2026-03-19.

This document outlines the required Nostr event types (kinds) that Divine uses for proper functionality.

## Core Event Types

### Kind 0 - User Profiles (NIP-01)
**Required for:** User profile display, authentication, social features

**Purpose:** User metadata including display names, avatars, and bio information

**Implementation:**
- `UserProfileService` subscribes to Kind 0 events
- Cached locally for UI display
- Used throughout the app for showing user information
- A save replaces the whole event, so `ProfileRepository` reads the version it
  replaces with `readCurrentVersion` first. A relay on the account's list that
  does not answer stops the save, and the user is told which one it was. A save
  that also publishes to Divine's relay (the remix setting, or one stamped more
  than 30 seconds ahead of the device's clock) waits for that relay even when it
  is not on the list. When no relay answers, nothing is published either. The
  read first waits for the account's relay list (Kind 10002): when no indexer
  answers and this device has no saved list, nothing is published

**Example Structure:**
```json
{
  "kind": 0,
  "content": "{\"name\":\"Alice\",\"about\":\"Video creator\",\"picture\":\"https://example.com/avatar.jpg\"}",
  "tags": [],
  "pubkey": "user_public_key",
  "created_at": 1672531200
}
```

**Required Fields in Content JSON:**
- `name` - Display name (shown in video feed)
- `about` - User bio/description
- `picture` - Avatar image URL

**Divine-specific Content JSON keys** (other clients ignore them; a profile
save re-seeds from the freshest relay copy so they survive edits):
- `divine_monetization_links` - Support and subscription links shown on the
  profile.
- `divine_allow_video_reuse` - Account-wide remix block. JSON `false` means
  nobody else may use this account's videos as clips ("Add to clips",
  the info sheet's "Remix", and adding a clip received in a direct message or
  one of the account's posts from the gallery all refuse, except a clip the
  account sent itself);
  absent or `true` means remixing follows each
  video's own `allow_video_reuse` tag. Only the creator's own
  "Let people remix my videos" setting writes it: turning the setting off
  writes `false`, turning it back on removes the key. That save only succeeds
  once the app's default relay has accepted it (`OK true`); a kind 0 other
  relays accepted but the default relay refused or never answered is reported
  as a failed save and the setting reverts. Readers must read the author's raw
  kind 0 straight from relays (`readRawProfileFromRelays`) — REST profile
  projections drop custom keys. A `false` from any relay blocks at once, but
  only a complete read that asked the default relay may answer "allowed":
  other relays can still hold an older kind 0 from before the block. A viewer
  not connected to the default relay therefore waits for a separate read of
  it, and gets no answer — refusing the remix with a retry message — when it
  stays silent. The app's reader is `RemixConsentRepository`
  (`mobile/lib/repositories/remix_consent_repository.dart`), which documents
  how it asks the relays and settles on an answer.

### Kind 16 - Generic Reposts (NIP-18)
**Required for:** Video repost functionality

**Purpose:** Share/repost existing video content while preserving original attribution

**Implementation:**
- `RepostsRepository` creates and queries Kind 16 events
- `VideoEventService` processes Kind 16 events and fetches original content
- `VideoFeedProvider` displays reposts with "Reposted by" indicator

**Example Structure:**
```json
{
  "kind": 16,
  "content": "",
  "tags": [
    ["e", "original_video_event_id"],
    ["p", "original_author_pubkey"]
  ],
  "pubkey": "reposter_pubkey",
  "created_at": 1672531200
}
```

**Required Tags:**
- `a` tag - References the addressable video in format "32222:pubkey:d-tag-value"
- `p` tag - References the original video author's pubkey

### Kind 32222 - Addressable Short Looping Videos (NIP-32222)
**Required for:** Primary video content

**Purpose:** Addressable short-form looping video content with editable metadata

**Implementation:**
- `VideoEventService` subscribes to Kind 32222 events
- `VideoEvent.fromNostrEvent()` parses video metadata including 'd' tag
- Core content type for the feed
- Supports metadata updates without republishing

**Example Structure:**
```json
{
  "kind": 32222,
  "content": "Check out this perfect loop! 🔄",
  "tags": [
    ["d", "unique-video-id"],
    ["title", "Perfect soup stirring loop"],
    ["imeta",
      "url https://videos.host/video.mp4",
      "m video/mp4",
      "dim 480x480",
      "blurhash eNH_0EI:${M{%LRjWBaeoLofR*",
      "image https://videos.host/thumb.jpg"
    ],
    ["published_at", "1698789234"],
    ["duration", "6"],
    ["alt", "A pot of soup being stirred in a perfect seamless loop"],
    ["t", "perfectloops"],
    ["t", "satisfying"]
  ],
  "pubkey": "creator_pubkey",
  "created_at": 1698789234
}
```

**Required Tags:**
- `d` tag - Unique identifier for the addressable event
- `title` tag - Title of the video
- `imeta` tag - Video metadata following NIP-92 format

## Secondary Event Types

### Kind 1 - Text Notes (NIP-01)
**Used for:** Comments on videos

**Implementation:**
- `CommentsRepository` creates Kind 1 events with video references
- Comments reference parent video with `e` tags

### Kind 3 - Contact Lists (NIP-02)  
**Used for:** Follow/following relationships

**Implementation:**
- `FollowRepository` manages Kind 3 events
- Used for social graph and feed filtering

### Kind 5 - Deletion Events (NIP-09)
**Used for:** Unlike functionality, content removal

**Implementation:**
- `LikesRepository` creates Kind 5 events to delete reactions;
  `RepostsRepository` does the same to undo a repost

### Kind 7 - Reactions (NIP-25)
**Used for:** Like/heart reactions on videos

**Implementation:**
- `LikesRepository` creates Kind 7 events with "+" content (and "-" for downvotes)
- Used for engagement metrics

### Kind 1068 - Polls (NIP-88)
**Used for:** The poll, quiz or emoji slider a creator places on a video

**Implementation:**
- Signed and published in the video's publish step, just ahead of the video;
  the video's `sticker` tag of kind `poll`, `quiz` or `slider` names its id
  (see `mobile/docs/NOSTR_VIDEO_EVENTS.md`)
- Content is the question, `option` tags the answers, `polltype` is
  `singlechoice`. A quiz adds Divine's `["answer", "<option id>"]`, a slider
  is eleven options `0` to `100` plus Divine's `["slider", "<emoji>"]`
- Built and read by `mobile/packages/poll_repository`

### Kind 1018 - Poll Votes (NIP-88)
**Used for:** A viewer's vote on a video's poll, quiz or slider

**Implementation:**
- `PollRepository` publishes `["e", "<poll id>", "<relay>"]` and one
  `["response", "<option id>"]`; votes are public
- One vote per pubkey counts, the latest, or for a quiz the first, so its
  answer cannot be changed. Funnelcake counts them at
  `GET /api/polls/{id}/results` (divine-funnelcake#1414, not deployed yet);
  until then, and whenever it does not answer in time, the app counts on the
  device

### Kind 31923 - Calendar Events (NIP-52)
**Used for:** The event an RSVP sticker on a video invites viewers to

**Implementation:**
- A time-based calendar event, published in the video's publish step just
  ahead of the video; the video's `sticker` tag of kind `rsvp` names its
  address (see `mobile/docs/NOSTR_VIDEO_EVENTS.md`)
- Tags `d`, `title`, `start` and `D`; the content is empty
- Built by `mobile/packages/rsvp_repository`, which reads the version it
  replaces with `readCurrentVersion` before publishing

### Kind 31925 - Calendar Event RSVPs (NIP-52)
**Used for:** A viewer saying they come to the event on an RSVP sticker, or
no longer do

**Implementation:**
- `RsvpRepository` publishes `["a", "<event address>"]`,
  `["d", "<event address>"]`, `["status", "accepted" | "declined"]` and
  `["p", "<creator pubkey>"]`; RSVPs are public
- One RSVP per pubkey counts, the latest, counted on the device

### Kind 30078 - Video Reply Curation (NIP-78)
**Used for:** The video reply a creator pinned to the front of the replies to
one of their videos, and the ones they hid

**Implementation:**
- An addressable event of the creator's: `["d", "divine:replies:<video address>"]`,
  `["a", "<video address>"]`, and per reply a tag marked `pinned` or `hidden`:
  `["a", "<reply address>", "", "pinned"]` for an addressable reply, so the
  mark outlives an edit of it, or `["e", "<reply id>", "", "hidden"]` for one
  that is not; empty content when the app finds none to replace, and a
  replacement keeps the content and the other tags of the one it replaces,
  except a NIP-89 `client` tag, which the app sets from the user's current
  attribution setting
- Read and published by `mobile/packages/video_responses_repository`
  (`RepliesCuration`); viewers see the pinned reply first and none of the
  hidden ones on the video's replies sticker and in its replies feed
- The same event holds the creator's decisions about comments (kind 1111) on
  the video (#5044): `["e", "<comment id>", "", "hidden"]`, and `restored` in
  place of `hidden` for a comment kept although its author is auto-hidden
  (below). A restore always names the event id, also for a video reply, so
  a reply its author replaces under the same address is hidden again. The comments sheet leaves hidden comments and video replies out
  until the viewer chooses to see them; their authors always see their own.
  Read and published by `CommentModerationRepository` in
  `mobile/packages/comments_repository`. Both writers keep the tags the other
  wrote, except the NIP-89 `client` tag, which each sets from the user's
  current attribution setting, and only an event signed by the owner named in
  the video address counts
- Commenters hidden on all of a creator's videos: an addressable event of the
  creator's with `["d", "divine:hidden-commenters"]` and a `p` tag per
  commenter. Divine adds the accounts the creator blocks and removes them on
  unblock, keeping an unblock it could not publish until it can
  (`blockedCommenterReconcilerProvider`). Their video replies are
  hidden on the replies sticker and in its feed as well, except one marked
  `restored`
- Kind 30078 is also used for the app's own encrypted sync and DM read-state
  markers, which are self-addressed; those readers ignore other `d` tags

### Private Answers to Question Stickers (NIP-17)
**Used for:** A viewer's answer to the question sticker on a video

**Implementation:**
- A kind 14 NIP-17 message to the video's creator, citing the video with a
  NIP-18 `q` tag like a shared video, plus
  `["divine:question", "<question>", "<video event id>"]`
- Sent by `QuestionAnswerCubit` through `DmRepository.sendSharedVideo`; never
  sent as a plaintext kind 4 copy

### Collaborative Recording Rooms (NIP-17)
**Used for:** The camera's Together mode, where up to four people each film
their own part of one split-screen video

**Implementation:**
- No new event kind. A room lives in one-to-one NIP-17 messages between its
  author and each invitee, so members never message each other and nothing
  about the room is public until the video is posted
- Every room message carries `["divine", "collab-room", "1"]` and
  `["collab-room", "<room id>", "<type>", "<recipient pubkey>"]`. The room id
  is 16 random bytes in hex. The recipient must be the other side of the
  message's conversation, or the message is ignored
- Kind 14 types: `invite`, `state` (author to member), `join`, `decline`,
  `leave` (member to author). `invite` and `state` also carry
  `["collab-room-state", "<snapshot JSON>"]`: revision, phase
  (`lobby`/`recording`/`posted`/`cancelled`), members with status and layout
  cell, layout name, `vertical` or `square`, whose sound the video keeps, the
  finished parts, and the posted video's address. The highest revision wins
- The snapshot can also carry the host's lobby settings: `gap`, the space
  between cells as a fraction of the frame's shorter side; `border`, the gaps'
  colour as six lowercase hex digits (`rrggbb`); `arrange`, which is `series`
  when the parts play one after another, full frame, in seat order; and
  `partMs`, how long each part plays in series, in milliseconds. A snapshot
  without them is side by side with the app's default gap and colour. A series
  snapshot still names a layout so an older app can seat its people and film.
  Older apps still use the split-screen crop guide and ignore the series part
  length. When the host composes the video, parts with a different aspect
  ratio are center-cropped to fill the frame. The composer joins the parts in
  seat order, trimming longer parts to `partMs` and keeping each part's own
  sound. The host fixes `partMs` when filming starts. Later invitations
  reserve room for another part at that length; someone leaving does not
  change the length for the people still filming.
- Kind 15 type `part`: a member's finished part, an AES-GCM encrypted video on
  Blossom sent to the author as a NIP-17 file message. The author forwards each
  part's URL and key to joined members while the room is open
- The author is whoever sent the account its invite. Room ids are random, so
  an honest room has one inviter; a room the account was invited to by two
  people is dropped, since rumor timestamps are the senders' own to choose.
  On a member's device the member counts as joined only once its own `join`
  for the current invite revision is in its history, whatever the author's
  snapshot says
- Every device folds its own DM history into its rooms
  (`foldCollabRooms` in `dm_repository`); the author's device publishes a new
  snapshot whenever it knows more than its last one shows. With nobody left in
  the room, a snapshot goes to everyone it ever had, since the author's device
  only learns its own snapshots from the messages it sent
- The author can invite someone who left, declined or was removed again: a new
  `invite` to them, with a snapshot listing them as invited and the member's
  new `invite` revision. Replies and parts for a repeat invitation carry
  that revision as a fifth field in their `collab-room` tag, so delayed
  answers or takes from the previous invitation are ignored
- The posted video tags everyone who handed in a part with the usual
  collaborator `p` tag, so the collaborator invite and kind 34238 acceptance
  run as for any other collaboration
- The snapshot also carries the room's call key, a private key the author
  generates. Joined members are in a peer-to-peer WebRTC call while the room
  is open on their screen; it joins on its own with the microphone on. Each
  signal is NIP-44 encrypted between the sender and recipient's accounts
  and bound to the room key's public key. A short-lived kind 1059 event wraps
  the encrypted signal and routing information using the room key, with
  `["p", "<call pubkey>"]` and a NIP-40 `["expiration", ...]` ten minutes out.
  relay.divine.video accepts only an allowlist of kinds, and none of its
  ephemeral kinds fits. The JSON inside says `hello`, `offer`, `answer`,
  `state`, `bye` or `lobby`. The routing is sealed only to the room key, which
  never changes, so everyone who ever held it, a member taken out included,
  can see who signals whom and when, though not what
- `lobby` is the author's lobby as it stands — the layout and who sits where —
  so the others see a change within a few hundred milliseconds instead of
  waiting for the next snapshot, which is held back half a second to batch
  taps and then signed through the account's signer. It is only a preview:
  members apply it only from the author's pubkey and only in the lobby, and the
  first snapshot with a revision past the one it names replaces it. The
  signed room snapshot stays the record

### Typing Signals (NIP-17)
**Used for:** Showing someone that you are typing to them in a direct message
(#11817, part of #11820)

**Implementation:**
- Two parts: a marker on messages the account sends, and a short-lived signal
  sent while someone types. Both are off unless the user turns on Settings →
  Privacy & safety → Messages → Typing indicators, which is off by default.
  Divine receives typing signals. It also sends them behind the `dmTypingSend`
  flag, which is off by default in every build until Divine's relay asks clients to sign
  in in production (#11819, divinevideo/divine-funnelcake#1810)
- The marker is the rumor tag `["signals", "typing"]`: tag name `signals`, one
  string per signal. It sits inside the encrypted rumor of a kind 14 or kind 15
  NIP-17 message, so relays never see it. It says that this account handles
  typing signals and has them switched on. Divine writes only `typing`. Divine
  does not advertise `read`: read receipts wait for #7989
- A message carries the marker only while the user shares typing. It never
  does when the account is a protected minor or signs through Amber, a NIP-46
  bunker or NIP-07, when any recipient is a moderation or official account,
  when the message is only to the account itself, or when the send is
  idempotent (`idempotencyKey` set, as for moderation reports and sound
  requests). The NIP-04 fallback copy never carries it
- The marker is decided once per rumor, before the size check, so every copy of
  one send is identical: a group send's one shared rumor carries it for every
  recipient or for none. The rumor id covers its tags, so a retry or replay
  reuses the stored rumor unchanged. A retry keeps the retained rumor even if
  the preference changed since, and a rumor built without the marker never
  gains it later
- Divine reads the marker to decide whom it sends typing to (#11819). The
  newest stored message the person wrote in the 1:1 chat decides: a NIP-04
  copy counts and means no, because it is stored without tags (when a NIP-04
  copy arrives before its NIP-17 twin, the twin and its tags are dropped), and
  a message the person later deleted counts too. A message counts as sharing
  typing only with exactly one `signals` tag of at most 8 values, each at most
  32 characters, one of them `typing`. Unknown values are ignored; a missing,
  malformed or oversized tag means no
- Who gets a typing signal: only a 1:1 chat that passes the same eligibility
  rule as the indicator, only while the user shares typing (so never for
  Amber, a NIP-46 bunker or NIP-07, and never for a protected minor), only
  when the account can sign right now, and only when the person's latest
  message shares typing. In the composer, text counts as typing when it grows
  and does not start with `/`
- A signal goes only to the person's inbox relays (kind 10050) that are the
  environment's Divine relay, the same address the app advertises as its own
  inbox. Discovery also asks only that relay so unrelated relays cannot see
  which conversation prompted it. A local-network relay is admitted for
  typing only when it is that same configured relay, which the local stack
  needs; message sends keep the stricter rule
- Timing: at most one signal per person every 30 seconds, sent on the leading
  edge. A message to the person stops a signal still in flight as soon as it
  starts going out. A slot already taken stays held until the recipient
  publish settles with a relay acceptance. The next keystroke may signal
  while the sender's own copy is still publishing. A signal is dated now, or
  one second after the last signal or the newest message this device had the
  person's relay accept this session, if later. Nothing
  goes while that date would be more than 60 seconds ahead, so a newest message
  or last signal more than 59 seconds ahead stops it, and a signal not written
  within 30 seconds is dropped
- A refusal that takes no slot (the chat's own rule says no, the person does
  not share typing, or none of their relays qualifies) is repeated for 30
  seconds, or until the person's relay accepts a message to them. The sender
  checks the switch, the account's sharing choice and its restriction before
  reusing a refusal. A fresh eligibility check also requires the app to be in
  the foreground. Refusals based on these conditions are never remembered.
  The person's inbox lookup stays cached across message acceptance for 10
  minutes (30 seconds when it could not be read), so "none of their relays
  qualifies" can come back until that lookup expires
- A typing signal is Armada's format: a rumor of kind `23311` with empty
  content and only `p` tags, sealed in a kind `13` seal, wrapped in a kind
  `21059` ephemeral gift wrap. A relay is not expected to store an ephemeral
  kind, but some keep one for a few minutes (strfry's default is five) and
  replay it to every new subscription, so a signal can also reach a client
  that subscribes shortly after it was sent. A relay has to accept kind 21059
  at all; what Divine's own relay must change first is tracked in
  divinevideo/divine-funnelcake#1810
- Divine subscribes to kind 21059 wraps tagged to the account (a `p` filter
  and no `since`) on the default relay pool plus the account's own inbox
  relays when it advertises them, and only while an accepted one-to-one
  chat is open: exactly one peer, not a note to self, the account has sent in
  the chat or follows the peer, the peer is not blocked or muted (an unknown
  block list counts as blocked), the peer is not a moderation or official
  account, the account is not a protected minor and does not sign through
  Amber, a NIP-46 bunker or NIP-07, and typing is on. The subscription closes
  and any visible indicator clears immediately when any of these stops holding
  or the chat closes. It also closes while an opaque page covers the chat and
  reopens when that page is popped; it stays open under sheets and dialogs
  opened from the chat (including while `inactive`, as under the notification
  shade). It closes synchronously when the app becomes `hidden`, `paused`, or
  `detached` (without waiting for a widget frame) and reopens on `resumed`
- The subscription's id and filter name only the account, never the peer. Open
  chats share one subscription that closes with the last of them
- The filter has no `since` because relays apply it to the wrap's
  `created_at`, which NIP-59 lets a sender backdate (Divine's own wraps are
  dated up to two days back), so a `since` would drop such a sender's signals.
  Freshness is checked on the rumor's `created_at` instead
- Each open chat limits how many wraps it opens and skips a wrap it opened in
  the last five minutes, also after the chat is reopened. That outlasts the
  one-minute age limit below because a relay can replay a wrap for longer
- A signal is accepted only if all of these hold:
  - the wrap is kind 21059 and its signature verifies
  - the seal is kind 13 and its signature verifies, and the seal's pubkey
    equals the rumor's `pubkey`; a mismatch is rejected, not repaired with the
    seal's key
  - the rumor is kind 23311 and its author is the open chat's peer
  - the rumor's `p` tags are exactly one, naming the account
  - the rumor's `created_at` is at most 60 seconds old and at most 60 seconds
    ahead of now
  - it is newer than the last signal accepted from that peer, and newer than
    the peer's newest message in the chat
- The indicator shows "Typing…" for 35 seconds after an accepted signal; a
  newer one restarts the 35 seconds, and a message the peer sent at or after
  the active signal (or loss of eligibility or backgrounding) clears it.
  Both times are capped at the receiving device's clock before comparison.
  This can suppress a signal that follows a message in the same local second.
  The receiver still uses the original signal time for replay checks
- Signals are never stored: not in the message tables, the processed gift wrap
  ledger, the pending wrap queue or the Nostr event cache, and they never raise
  a notification. A sent signal is never copied to the account itself, queued,
  retried or cached, and no log line names the person, the one-time key or the
  wrap id (the relay pool names an event id and the relay's reply in an `OK`
  line only for an ordinary event it sent or an AUTH answer it awaits, and
  logs any other well-formed id, a wrap's included, as `<unknown event id>`
  and an id that is not 64 hex characters as `<malformed event id>`).
  The typing read's own rejections do not log the wrap ID or sender; the relay
  pool's shared checks, which run for every kind, still log
  the public ID of an event whose id or signature is invalid, that falls
  outside the subscription's filter, or whose read closes while its signature
  is checked. A kind 21059 wrap is never written to the
  local event cache, whether it arrives on a subscription, comes back from a
  query or is published, and is not copied to the relay pool's cache relay
- Accounts signed in with Amber, a NIP-46 bunker or NIP-07 get no typing
  indicators at all, as protected minors get none: those signers can ask the
  person to approve each request. The setting, its search result and the
  indicator are hidden, no signal is read or sent and no message carries the
  marker
- The preference is the pubkey-scoped boolean
  `dm_share_typing_<lowercase owner pubkey hex>` in `SharedPreferences`,
  removed when the account's data is deleted
- The choice is stored on each device, while the marker goes out with the
  account's messages to every peer: turning typing off on one device changes
  what peers see only once that device sends its next message
- divine-web support is tracked in divinevideo/divine-web#854

## Event Subscription Requirements

### VideoEventService Subscriptions
```dart
// Required filter for complete video feed functionality
final filter = Filter(
  kinds: [32222, 16], // Addressable videos AND reposts
  // ... other filter parameters
);
```

### UserProfileService Subscriptions
```dart
// Required for user profile display
final filter = Filter(
  kinds: [0], // User profiles
  authors: [pubkey],
);
```

### Social Subscriptions
```dart
// Multiple subscriptions needed for full social functionality:

// 1. User reactions - LikesRepository
Filter(kinds: [7], authors: [currentUserPubkey])

// 2. User follow list - FollowRepository
Filter(kinds: [3], authors: [currentUserPubkey])

// 3. Comments on videos - CommentsRepository
Filter(kinds: [1], e: [videoEventId])

// 4. Follower counts - FollowRepository
Filter(kinds: [3], p: [targetPubkey])
```

## Critical Implementation Notes

### Repost System Requirements
1. **Kind 16 Event Processing:** VideoEventService MUST subscribe to Kind 16 events
2. **Original Event Fetching:** When receiving Kind 16, fetch the referenced Kind 32222 event using the 'a' tag
3. **Metadata Preservation:** Repost VideoEvents preserve original content but add repost metadata
4. **UI Indication:** Display "Reposted by [user]" with green vine theme

### Profile System Requirements  
1. **Kind 0 Caching:** UserProfileService MUST cache Kind 0 events locally
2. **Display Names:** Extract `name` field from Kind 0 content JSON
3. **Fallback Handling:** Show "Anonymous" when profile not available
4. **Profile Updates:** Re-fetch profiles when displaying new users

### Feed Integration
The video feed requires both event types working together:

```dart
// VideoFeedProvider workflow:
1. VideoEventService receives Kind 32222 (videos) and Kind 16 (reposts)
2. For Kind 16: fetch original Kind 32222 using the 'a' tag reference and create repost VideoEvent
3. UserProfileService provides Kind 0 data for user display
4. UI shows: "Reposted by [Kind 0 name]" above "[Kind 0 name]" for original creator
```

## Error Handling

### Missing Profile Data (Kind 0)
- Default to "Anonymous" display name
- Use placeholder avatar
- Retry profile fetch in background

### Failed Repost Processing (Kind 16)
- Log error but don't crash feed
- Skip displaying repost if original can't be fetched
- Provide user feedback for failed repost actions

### Network Failures
- Cache last known profiles and repost data
- Graceful degradation when events unavailable
- Retry mechanisms for critical event types

## Testing Requirements

### Event Processing Tests
- Verify Kind 16 processing creates correct repost VideoEvents
- Test Kind 0 parsing extracts correct profile fields
- Validate fallback behavior for missing events

### Integration Tests
- Test complete repost workflow (create → process → display)
- Verify profile updates reflect in UI
- Test feed with mixed Kind 22 and Kind 16 events

## Migration Notes

If updating existing Divine installations:
1. Ensure VideoEventService filter includes Kind 16 events
2. Update UI components to handle repost indicators
3. Verify UserProfileService properly caches Kind 0 events
4. Test repost button functionality with authentication

## Related NIPs

- **NIP-01:** Basic protocol flow (Kind 0, 1)
- **NIP-02:** Contact Lists and petnames (Kind 3)
- **NIP-09:** Event Deletion (Kind 5)
- **NIP-18:** Reposts (Kind 16)
- **NIP-25:** Reactions (Kind 7)
- **NIP-71:** Video Events (Kind 22)
- **NIP-52:** Calendar Events (Kind 31923, 31925)
- **NIP-88:** Polls (Kind 1068, 1018)
- **NIP-78:** Application-specific data (Kind 30078, video reply curation)

## Performance Considerations

### Event Fetching Strategy
- Batch profile requests where possible
- Cache frequently accessed profiles longer
- Prioritize visible content profiles
- Background fetch for off-screen content

### Repost Processing
- Avoid duplicate processing of same repost events
- Cache original events after first fetch
- Limit concurrent original event fetches
- Timeout stale repost processing requests
