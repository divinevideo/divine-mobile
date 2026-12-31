# Nostr Video Events Schema

Status: Current
Validated against: current mobile implementation on 2026-08-14; Funnelcake-specific
Kind 22236 behavior is identified separately below.

This document describes the Nostr event schemas for video-related events as implemented in Divine.

## Event Kinds

| Kind | Type | Range | Description |
|------|------|-------|-------------|
| 34236 | Addressable short video | Parameterized replaceable | Primary video content (NIP-71) |
| 34235 | Addressable normal video | Parameterized replaceable | Horizontal/longer videos (NIP-71) |
| 22236 | Video view event | Ephemeral | Analytics for video views |
| 10001 | Pinned videos | Replaceable | A creator's pinned profile videos (NIP-51 list, Divine `a`-tag convention) |

---

## Kind 34236 - Addressable Short Video

This is the primary video content kind used by Divine for short looping videos per NIP-71.

## Event Structure

```
Kind: 34236 (NIP-71 addressable short looping videos)
Content: Video description/caption (optional)
Tags: Array of [tagName, tagValue, ...additionalParams]
```

## Core NIP-71 Tags

### Video Content Tags

| Tag | Format | Description | Required |
|-----|--------|-------------|----------|
| `url` | `["url", "https://..."]` | Direct video URL | Recommended |
| `streaming` | `["streaming", "https://...m3u8", "hls"]` | HLS/DASH streaming URL | Optional |
| `imeta` | `["imeta", "url https://...", "m video/mp4", ...]` | NIP-92 inline metadata with multiple key-value pairs | Recommended |

### Media Metadata Tags

| Tag | Format | Description | Required |
|-----|--------|-------------|----------|
| `title` | `["title", "Video Title"]` | Video title. The Divine relay rejects a video event without this tag; an empty value (`["title", ""]`) is accepted for untitled videos | **Required** |
| `m` | `["m", "video/mp4"]` | MIME type (video/mp4, video/webm, etc.) | Recommended |
| `x` | `["x", "sha256hash"]` | SHA-256 hash of video file | Optional |
| `size` | `["size", "12345678"]` | File size in bytes | Optional |
| `dim` | `["dim", "1080x1920"]` | Video dimensions (width x height) | Optional |
| `duration` | `["duration", "6"]` | Duration in seconds | Recommended |
| `alt` | `["alt", "Description for accessibility"]` | Alt text for accessibility | Optional |

### Thumbnail Tags

| Tag | Format | Description | Required |
|-----|--------|-------------|----------|
| `thumb` | `["thumb", "https://...jpg"]` | Static thumbnail image URL | Recommended |
| `image` | `["image", "https://...jpg"]` | Alternative thumbnail tag | Optional |
| `preview` | `["preview", "https://...gif"]` | Animated GIF preview (not used as main thumbnail) | Optional |
| `blurhash` | `["blurhash", "LKO2?U%2Tw=w]~RBVZRi.AaxE1H"]` | Blurhash for progressive loading | Optional |

### Hashtags

| Tag | Format | Description | Required |
|-----|--------|-------------|----------|
| `t` | `["t", "funny"]` | Hashtag (without #) | Optional |

### Divine Collaborator Tags

Divine uses a project-specific collaborator marker on top of the standard `p`
tag shape for NIP-71 video events:

| Tag | Format | Description |
|-----|--------|-------------|
| `p` | `["p", "<pubkey>", "<relay>", "collaborator"]` | Marks a tagged pubkey as a collaborator rather than a generic mention. |

This role marker is a Divine convention, not a NIP-71 standardized field.
Publishing is centralized in `mobile/lib/utils/collaborator_tags.dart`, and
parsing is enforced in `mobile/packages/models/lib/src/video_event.dart` and
`mobile/packages/models/lib/src/video_stats.dart`.

### Divine Attribution Markers

Attribution reuses the same marker convention on `p` tags, and extends it to
`a` tags. All of these are Divine conventions rather than NIP-71 fields.

| Tag | Format | Description |
|-----|--------|-------------|
| `a` | `["a", "34236:<pubkey>:<d>", "<relay>", "mention"]` | The video the creator chose as their Inspired By source. Written at publish. |
| `a` | `["a", "34236:<pubkey>:<d>", "<relay>", "inspired-by"]` | The same reference, rewritten by the metadata edit flow when the edit picks another video. An edit that keeps the same video keeps `mention`, which an Add yours answer needs to stay in its chain. |
| `a` | `["a", "34236:<pubkey>:<d>", "<relay>", "clip-source"]` | A published video this one actually reuses footage from. One per distinct source. |
| `p` | `["p", "<pubkey>", "<relay>", "inspired-by"]` | Notifies the Inspired By creator (NIP-27: a mention without a `p` tag does not notify). |
| `p` | `["p", "<pubkey>", "<relay>", "clip-source"]` | Notifies the author of reused footage. |

`clip-source` is a factual claim about footage in the video; `mention` /
`inspired-by` is the creator's own attribution choice. They are emitted
independently even when they point at the same source video, so clearing manual
Inspired By attribution during metadata edit does not erase factual clip
provenance. Publishing lives in
`mobile/lib/utils/inspired_by_tags.dart` and
`mobile/lib/services/video_publish/video_event_tags.dart`; parsing in
`mobile/packages/models/lib/src/video_event.dart`.

### Sound Credit Line

When a video uses a sound under a licence that asks for attribution (any Creative Commons Attribution licence, `AudioEvent.requiresAttribution`), the app ends the video's `content` with a credit line, after the caption and a blank line. Each such sound in the video's audio gets its own line, each sound once: the editor's audio tracks in timeline order or, when the timeline has none, the selected sound, the same choice the render makes:

```
My caption #fun

♪ Monkeys Spinning Monkeys – Kevin MacLeod (incompetech.com), CC BY 4.0 https://creativecommons.org/licenses/by/4.0/ (edited)
♪ Elevator Music – YellowTree via Freesound https://freesound.org/s/123456/, CC BY 4.0 https://creativecommons.org/licenses/by/4.0/ (edited)
```

A line names the title, the creator, where the sound is published, the licence and its link, and says the sound was changed: the video uses an excerpt mixed into its own audio, which CC BY 4.0 §3(a)(1)(B) asks to indicate. The poster signs the line without seeing it, so its links come only from sources the app trusts: the source link from the app's sound manifest or the sound proxy (never from a sound's Nostr event, which the `e … audio` reference already points to), over HTTPS, and the licence link only when it points at `creativecommons.org`. Other clients rarely follow the `["e", <sound event id>, <relay>, "audio"]` reference, so the credit travels in the text every client shows; a sound the app ships, or one added only as an editor track, has no reference at all. The lines are English whatever the poster's language, and come before an Inspired By line, which readers expect last. The `summary` tag carries the same lines after the caption, because clients such as the Bluesky bridge show the summary instead of the content.

This is a Divine convention. The app hides the lines from the caption it shows (`VideoEvent.displayContent`) and shows the credits instead: the sound pill shows the referenced sound or, when that is not at hand, the first line, and the About sheet lists every line (`VideoEvent.soundCredits`). The metadata edit flow keeps them: the editor never shows them, and an edit cannot change the sounds. Writer and parser share `mobile/packages/models/lib/src/sound_credit.dart`.

### Divine Reuse Markers

| Tag | Format | Description |
|-----|--------|-------------|
| `allow_audio_reuse` | `["allow_audio_reuse", "true"]` | The creator lets others reuse the video's audio. |
| `allow_video_reuse` | `["allow_video_reuse", "false"]` | The creator does not let others remix the video (add it to their clips and post it). |

Both are Divine conventions. The app writes each one as `true` or `false` on
every publish and metadata edit, so an edit keeps an explicit decline. Readers
follow Postel's law and read both tags the same way
(`ReuseConsent.fromMarker`): whitespace and letter case are ignored, so
`FALSE` declines and `TRUE` grants, and a value that is neither `true` nor
`false` counts as no consent. Video reuse is allowed by default: a missing tag
or `true` leaves the video remixable, while `false` in any case or an
unreadable value does not. Audio reuse needs an explicit `true`. Archived Vines (`platform` = `vine`)
and the viewer's own videos can be remixed whatever the tag says, unless the
author's kind 0 sets `divine_allow_video_reuse` to `false` (see
[`NOSTR_EVENT_TYPES.md`](../../docs/NOSTR_EVENT_TYPES.md#kind-0---user-profiles-nip-01)),
which overrides the tag for everyone but the author.

A missing tag only means "allowed" on a full event. Compact REST lists, such as
Popular, Trending and hashtags, return videos without any tags, so a decline is
invisible there. The app therefore asks the server for the video's current
answer when someone taps **Add to clips** or **Remix this video**, and before it
imports a published post from a message or the gallery:
`POST /api/videos/audio-reuse/bulk` returns `allow_video_reuse` beside the
sound's decision. If the server cannot answer, the tags at hand decide, and a
video without any is refused with a retry message
(`RemixConsentRepository.consentForVideo`).

A post that uses such a clip credits its source with the `clip-source` markers
above. That credit is the attribution: the editor burns no watermark into reused
footage, and the watermark on downloads is separate.
Publishing lives in `mobile/lib/services/video_event_publisher.dart` and
`mobile/lib/services/video_metadata_update_service.dart`; parsing in
`mobile/packages/models/lib/src/video_event.dart`.

### Divine Sticker Tags

Social, location and interactive stickers placed in the video editor add what
they point to, plus where a viewer can tap them. All of these are Divine
conventions.

| Tag | Format | Description |
|-----|--------|-------------|
| `t` | `["t", "summer"]` | A hashtag sticker's hashtag, written with the post's own hashtags. |
| `p` | `["p", "<pubkey>", "<relay>", "mention"]` | A mention sticker's profile, and each person on a crew sticker, written like a caption mention. |
| `r` | `["r", "https://example.com/page", "link"]` | The web page of a link sticker. The `link` marker is required: an unmarked `r` tag on a video event is read as one of the video's own media URLs. |
| `sticker` | `["sticker", "<kind>", "<target>", "<cx> <cy> <w> <h>", "<degrees>", "<start ms>", "<end ms>", "<style>", "<label>", "<audience>"]` | Where a tappable sticker stands on the video and how it looks, so a viewer can tap it and, for most kinds, draw it again. |

The `sticker` tag's fields:

- `kind` is `link`, `mention`, `crew`, `hashtag`, `playlist`, `challenge`,
  `sound`, `place`, `countdown`, `reply`, `poll`, `quiz`, `slider`,
  `question`, `prompt`, `replies` or `rsvp`.
- `target` is the full `http`/`https` address of a named host, the full hex
  pubkey, or the hashtag. A reader strips one leading `#` from a hashtag and
  lowercases it, as it does a pubkey. For `playlist` it is the address of a
  NIP-51 video list, `30005:<pubkey>:<d>`, whose pubkey a reader lowercases.
  For `challenge` it is the address of a Divine challenge's definition,
  `31923:<pubkey>:<d>`, whose pubkey a reader lowercases.
  For `sound` it is the id the credited sound's page opens it by:
  `bundled_<id>` for a sound from Divine's library, or the event id of a
  sound published on Nostr. It is empty for a sound only
  the video carries (an imported file, a provider sound, a video's original
  sound), and the sticker then opens the video's own sound, the one its audio
  reference names; such a sticker is only published when it credits that
  sound. A reader takes any other sound target as empty. For `place` it is the
  place's full name with its region and country, such as
  `Zermatt, Wallis, Schweiz`, which a tap searches the viewer's map app for;
  the location sticker keeps no coordinates. For `countdown` it is the Unix
  time in seconds the countdown ends at. For `reply` it is the hex id of the
  comment or video the video replies to. For `poll`, `quiz` and `slider` it
  is the hex id of the NIP-88 `kind:1068` poll event; a reader takes any
  other target as empty, and a sticker without its poll takes no vote. For
  `prompt` (an Add yours) it is the address of the chain's first video,
  `34236:<pubkey>:<d>`, or empty on that first video itself. For `question`
  and `replies` it is always empty: they act on the video they are on. For
  `rsvp` it is the address of its NIP-52 calendar event,
  `31923:<pubkey>:<d>`; a reader takes any other target as empty, and a
  sticker without its event takes no answer. For `crew` it is the full hex
  pubkeys of its two to ten people, separated by a single space, in the order
  the sticker shows them; a reader lowercases them and accepts any whitespace
  between them.
- The area gives the sticker's centre and its size before it is turned, as
  fractions of the video frame's width (`cx`, `w`) and height (`cy`, `h`).
- `degrees` is how far it is turned clockwise around its centre.
- `start ms` and `end ms` are when it shows on the published video. Both are
  optional: a missing start means from the beginning, a missing end means until
  the video ends. Either may be an empty string when a later field follows.
- `style` names the sticker's look (`light`, `dark`, `glass`, `brand`,
  `highlight`, `neon`, `plain` or `outline`).
- `label` is the text the sticker shows, without `@` or `#`: a link's title or
  domain, a name, or a hashtag as typed; for a sound, its title, artist and line
  of lyrics, one per line; a place's name as the sticker shows it; a
  countdown's title; for a reply, the name of whom it replies to and the
  comment, one per line; for a poll or a quiz, its question and then its
  answers, and for a slider its question and then its emoji, one per line; a
  question's question; for a `prompt`, its prompt and then the hashtag its
  answers share, without `#`, one per line; a replies sticker's, a
  playlist's or a challenge's title; for an `rsvp`, its event's title and then
  the Unix time in seconds it starts at, one per line; for a `crew`, the name
  it shows for each person, one per line, in the order of its target. A
  `question`, `prompt`, `replies`, `playlist`, `challenge`, `rsvp` or `crew`
  tag without that text is dropped, and so is a `replies`, `playlist` or
  `challenge` tag whose text runs over more than one line.
- `audience`, on a `prompt` or `replies` sticker only, says who may answer it
  with a video: `following` (the creator and the people they follow) or
  `creator` (the creator alone). It is left out when anyone may, and a reader
  ignores it on any other kind. See
  [Who may answer](#who-may-answer).

A reader drops the whole tag when:

- it has no `degrees` (fewer than five elements, counting the tag name), or
  names another `kind`;
- a link has another scheme or no host;
- a pubkey is not 64 hex characters;
- a hashtag is empty, longer than 100 characters, or contains whitespace, `#`,
  `/` or `?`;
- a playlist target is not `30005:`, a 64-character hex pubkey and a d-tag
  without control characters, or is longer than 300 characters;
- a challenge target is not `31923:`, a 64-character hex pubkey and a d-tag
  without control characters, or is longer than 300 characters;
- a place is empty, longer than 200 characters, or contains a control
  character such as a line break;
- a countdown is not a whole number of seconds after 1970 and before the year
  10000;
- a reply target is not 64 hex characters;
- a crew names fewer than two or more than ten people, the same pubkey twice,
  or anyone by anything but 64 hex characters, or its label does not give
  each of them a name on a line of its own within 300 characters;
- a poll or a quiz has no question and two to four answers in its label, or
  a slider no question and emoji, each on a line of its own;
- the area is not four finite numbers, a size is not above 0 and at most 4, or
  no part of the turned sticker can reach the frame;
- the angle is not a finite number;
- a time is not a whole number of milliseconds of zero or more, or the end is
  not after the start;
- a `prompt` or `replies` sticker names an `audience` other than `everyone`,
  `following` or `creator`, since it may be meant for fewer people than a
  reader would show it to.

A label longer than 300 characters is dropped and the button kept; a poll,
quiz or slider whose label is that long is dropped as a whole, as its label
is what the player draws its answers from.

The sticker is also part of the video's frames, so other clients still show
it. Divine draws it again from `style` and `label` over the one in the frames,
in the same area, sharp at the screen's resolution, and makes it the button;
without both fields it only places the button, and a poll, quiz or slider
shows only as it is in the frames, taking no votes. The copy draws only what
covers: the text, and the pill's fill and border where they are solid. A
see-through fill, a glow or a shadow is in the frames already and would come
out twice as strong.

Over a see-through look (`dark`, `glass`, `neon`, `plain`, `outline`) the
frames show through the copy, so its text has to come out the same on the
creator's and the viewer's phone. Divine draws sticker text in its bundled
font, Bricolage Grotesque, and emoji in Noto Color Emoji, which it downloads
from Google Fonts (`fonts.gstatic.com`, about 24 MB, kept on the device) the
first time a sticker needs it. The link, list and note marks are drawn from
vector paths, not emoji. A viewer's copy of a see-through look waits until Noto
Color Emoji has loaded when its text has an emoji, and is never drawn for
text in a script the bundled font lacks; until then the sticker shows as it
is in the frames, with its button.

A solid look (`light`, `brand`, `highlight`) hides the sticker in the frames,
so its copy is drawn whatever script its text is in, and before Noto Color
Emoji has loaded. The copy's pill fills the area, and the rest is scaled to
fit inside it in proportion: a viewer's phone may draw a script the bundled
font lacks, or emoji before Noto Color Emoji has loaded, wider or narrower
than the creator's did, and stretched to the area its text would come out
distorted.

Emoji coverage is taken from the exact pinned font's cmap, not a Unicode
emoji property. Over a see-through look, newer emoji absent from that file
keep their appearance in the frames and their button instead of being
redrawn in a phone's fallback font.

Some stickers are published without `style`, since a copy would not match the
frames:

- a sound sticker whose design moves with the video (record, cassette, player,
  equalizer), as a copy could not keep time with the frames beneath;
- a sticker drawn see-through, with a blend mode or through a mask, as a copy
  would come back solid;
- a see-through look whose text has a character the bundled font lacks,
  unless every such character is an emoji and the creator's app drew it in
  Noto Color Emoji, as a viewer's phone could draw it differently;
- a sticker with another layer over it at the same time, as a copy would hide
  that layer;
- a `prompt` or `replies` sticker only some may answer, which is in no frame:
  a client that does not know `audience` would otherwise show it to everyone,
  and without a style it draws nothing. Divine draws it in its kind's only
  look, the white card.

A sticker drawn fully transparent gets no tag. A sticker that moves across the
video (keyframes, tracking or an animation) is never published with an area,
which is why the editor offers none of those for any tappable sticker.

The newer kinds:

- `place` comes from a location sticker. It is never published with `style`:
  its flag or globe is not in the tag, so the viewer gets only the button. A
  location sticker placed before the full name was kept publishes its name
  alone as the target.
- `playlist` shows the title of one of the creator's video lists, beside a
  list mark, as a pill like a link's. The editor offers only the creator's
  public lists, whose videos a viewer can see, and starts the title as the
  list's name; the creator can change it. A tap opens the list by its author
  and d-tag, so a renamed or edited list still opens. Divine's player opens
  only a list whose pubkey is the video's author: the title is free text, so
  a list of anyone else's could pass for the creator's own. A playlist that
  names someone else's list still shows in the frames, without a button. It
  adds no other tag to the post.
- `challenge` shows the title of the Divine challenge the video is recorded
  for, beside a trophy mark, as a pill like a link's. The editor offers it
  only on a video recorded for a challenge, from the challenge's page, and
  only in a build that offers challenges and for a challenge whose d-tag
  survives this tag and fits an `naddr`, 255 bytes; the title is the
  challenge's, on one line and cut to 40 characters, or fewer when they would
  not fit the label, as its signed definition had it when the video was
  recorded. A tap opens the challenge by its organizer and d-tag,
  as an `naddr` without relay hints, where its current definition is read and
  checked before anything shows; the pill's title is not trusted. Divine's
  player gives it a button only in a build that offers challenges and when an
  `naddr` can hold its d-tag; elsewhere, and in older versions, it shows only
  as it is in the frames. It adds no
  other tag to the post: the video joins the challenge through its entry.
- `countdown` shows its title over the date and time it ends, which stay
  true in every client. Divine's player draws it again with the time left in
  place of the date, ticking each second, and its date again once it is over;
  a tap sets a local reminder for the end, or removes it, and asks for
  notification permission only then. On the web, which has no reminders, it
  is no button. The editor offers a countdown in only the
  solid `light`, `brand` and `highlight` looks, so the copy hides the date in
  the frames.
- `crew` names several people at once on one pill: the avatars of the first
  three, one over the next, beside the first two names ("Anna & Tom") and,
  on a quieter line beneath, how many more it names ("+2 more"). Each of
  them is also mentioned in the post with a `p` tag, like a mention
  sticker's profile. It is never published with `style`, as its avatars are
  not in the tag. A tap lists everyone on it, each with a follow button, and
  a tap on one opens their profile; the list leaves out anyone the viewer
  blocked or muted, or who blocked or muted the viewer, as comments do. A
  video can carry several.
- `reply` shows the avatar, name and comment the video replies to, as they
  were when the reply camera was opened, or the thumbnail and creator of the
  video. It is never published with `style`, as its picture is not in the tag.
  A tap opens the video the reply's own NIP-22 root tags name; for a reply to
  a comment, with its comments open on that comment. It is published only on a
  video that replies to its target.

- `poll`, `quiz` and `slider` are a question viewers vote on, published as
  a NIP-88 poll (see [Polls](#polls)). A video carries one. The editor offers
  them in only the solid `light` look, a white card, so the copy the Divine
  player draws can show the votes over the answers in the frames.
  The player reads the poll and its votes as soon as the feed builds the
  video, and shows the votes on the current video after the viewer voted; the
  creator sees them straight away and does not vote.

- `question`, `prompt`, `replies` and `rsvp` are cards viewers act on, drawn
  like a poll on one white card, and like a poll a video carries one of all
  these: a poll, quiz, slider, question, Add yours, replies or RSVP sticker. The editor
  keeps it inside the part of the video the feed leaves clear and above every
  other layer. The player reads who joined or replied as soon as the feed
  builds the video, and draws the count, avatars and thumbnails over the card,
  since a number drawn into the frames freezes at posting. See
  [Question, Add yours and replies](#question-add-yours-and-replies).

Older Divine versions drop a sticker tag whose `kind` they do not know, and
then show the sticker only as it is in the frames.

#### Question, Add yours and replies

- **Question.** A tap on the answer field opens a page where the viewer
  writes an answer, sent as a NIP-17 private message to the video's creator
  through `DmRepository.sendSharedVideo`: it cites the video with a NIP-18
  `q` tag, as a shared video does, and adds
  `["divine:question", "<question>", "<video event id>"]`. Nobody else sees
  it, and it is never sent as a plaintext kind 4 copy. The creator's
  conversation shows the question above the answer and offers to answer it
  with a video: a video reply to their own video, whose `reply` sticker shows
  the question and the answer as its name and text, without who wrote it.
  The video is read first and must be the creator's and the one cited; the
  answer video is rooted at it, and its sticker shows the question on that
  video's own question sticker, not the one in the message, which the sender
  wrote. The creator does not answer their own question; a signed-out viewer
  is asked to sign in. An account that may message only Divine, a protected
  minor, is not offered the question sticker, a draft carrying one is refused
  when it posts, and a tap on one tells it answering isn't available.
- **Add yours (`prompt`).** A tap on its button opens the camera. The editor
  places the same sticker on the answer, pointing at the same chain, and names
  the chain's first video as what inspired the answer
  (`["a", "<first video's address>", "<relay>", "mention"]`). The prompt's
  hashtag is added to the answer like a hashtag sticker's. A video joined the
  chain when it names the first video that way and carries the hashtag, which
  also tells it from a video inspired by the first one for its sound. A
  sticker's first video is honored only when that video carries an Add yours
  of its own with the same hashtag; otherwise the chain starts at the
  sticker's own video. While it was not read carrying one and a relay that
  did not answer in full may hold it, the player counts the named chain but
  offers no Join, since an answer would cite the wrong first video for good.
  The player shows how many people joined, each counted
  once by their newest answer the viewer's filters let through, and their
  avatars; a tap on them opens the answers in the full-screen feed.
- **Replies.** The player shows how many video replies the video has (kind
  34236 videos whose NIP-22 `E` or `A` root tag names it), the avatars of the
  latest, and their thumbnails in turn, held still under reduced motion. A tap
  opens the replies in the full-screen feed, which applies the viewer's blocks
  and content filters; a reply with a content warning shows only blurred on
  the sticker. On the creator's own video a tap opens the list of replies,
  where they pin one to the front and hide single ones. That curation is a
  NIP-78 `kind:30078` event of the creator's with
  `["d", "divine:replies:<video address>"]`, `["a", "<video address>"]` and,
  per reply, a tag marked `pinned` or `hidden`: `["a", "<reply address>", "",
  "hidden"]` for an addressable reply, so the mark outlives an edit of the
  reply, or `["e", "<reply id>", "", "hidden"]` for one that is not. A newer
  one replaces the one before. The replies of the accounts the creator
  blocked are hidden too: they are named in the creator's
  `["d", "divine:hidden-commenters"]` event (see `docs/NOSTR_EVENT_TYPES.md`),
  and one the creator shows or pins in the list is marked `restored` by its
  event id, so a version its author replaces is hidden again. Viewers see
  the pinned reply first and none of the hidden ones, on the sticker and in
  the feed.

Funnelcake counts both and returns the latest
(`GET /api/videos/{id}/responses?type=replies|joined&tag=<hashtag>`). For
replies the app sends the video's event id, never its d-tag: a d-tag is unique
only per author, and the server derives the address from the event, so replies
to any version of the video still count. A chain is asked for by its first
video's d-tag, and each answer it returns is checked as the relays' are.
While it does not answer, the app reads them from the relay, at most 500 in one
request, and shows the count with a plus, as a floor, when a relay may have
stopped at its result-size limit.
Reading lives in `mobile/packages/video_responses_repository`; the player's
copy is `mobile/lib/widgets/video_feed_item/interactive_sticker_overlay.dart`.

#### Who may answer

The creator of an Add yours or replies sticker picks who may answer it with a
video: everyone (the default), the people they follow, or only themselves. A
sticker only some may answer is left out of the video's frames and published
with its `audience` and no `style` (see above). Nostr cannot stop anyone from
publishing an answer, so the Divine player holds to it:

- It shows the sticker to whoever may answer straight away, and to everyone
  else only once someone who may has answered. Until that is read, it shows
  nothing.
- It counts and shows only the answers of whoever may answer, and from those
  read only: the count is then a floor.
- Only whoever may answer gets the Add yours button. Anyone else sees the
  latest answers' thumbnails and "Watch the series" in place of who joined and
  the button, and a tap opens the answers. On a video with a replies sticker,
  only whoever may answer is offered a video reply in the comments. A video
  reply posted from an older version or another client still shows in the
  comments, so the editor says which replies the sticker shows, not who can
  reply.
- In the series a tap on an Add yours opens, the answers' copies of a sticker
  only some may answer are left out: each answer carries the same sticker,
  and the viewer is watching the series already. It shows in every other
  feed.
- Who the creator follows is read from their kind 3 contact list. For an Add
  yours, the creator is whoever started the chain the sticker counts, and an
  answer carries the chain's `audience` on to its own sticker. The player
  reads the chain's first video too and goes by the stricter of the two, so
  an answer published without that `audience` does not open the chain to
  anyone the first video does not let answer. When the first video cannot be
  read, the answer's own `audience` holds.

#### Polls

A poll, quiz or slider sticker publishes a NIP-88 `kind:1068` poll event,
signed in the video's publish step and sent just before the video, so the
video never points to a poll the relays do not have yet. A retry that sends
a video signed before sends no second poll: the one the video names went out
ahead of it. A retry that has to sign the video again signs the same poll
again, stamped with when the upload began, so the relays keep one; only an
upload that starts over, or a change to client attribution in between, leaves
a second poll behind. A scheduled post's poll goes out at once. When no relay
takes the poll, the
video is not published either.

| Tag | Format | Description |
|-----|--------|-------------|
| content | `"Which outfit?"` | The question. |
| `option` | `["option", "0", "Red"]` | An answer, numbered from `0`. A slider has eleven, `0` to `100` in steps of ten, each its own value. |
| `relay` | `["relay", "wss://relay.divine.video"]` | Where votes are expected. |
| `polltype` | `["polltype", "singlechoice"]` | Every Divine poll is single choice. |
| `answer` | `["answer", "1"]` | A quiz's right answer; a Divine convention other clients ignore. Anyone can read it in the raw event. |
| `slider` | `["slider", "😋"]` | A slider's emoji; a Divine convention. Other clients show a slider as a poll of its eleven steps. |

A vote is a `kind:1018` event with `["e", "<poll id>", "<relay>"]` and one
`["response", "<option id>"]`. Votes are public: anyone can read who voted
for what, and the app says so once, after a viewer's first vote. Divine
counts one vote per pubkey: a pubkey's latest vote, as NIP-88 says, but for a
quiz its first, so an answer cannot be changed. A vote that changes an
earlier one is stamped at least a second after it, so the change wins even
within the same second. Funnelcake counts them
(`GET /api/polls/{id}/results`, divine-funnelcake#1414, not deployed yet) and
the app then reads only the viewer's own vote from the relay. Until that
ships, and whenever Funnelcake does not answer within three seconds of the
relay, the app counts the votes a relay holds itself, read in one request of
at most 5000 within the read's five-second limit, along with the viewer's own.
That count can run low on a large poll and has no filter for deleted votes or
moderated accounts. A poll by anyone but the video's creator, of another kind,
or asking or offering anything else than the sticker shows, is not the one it
points to and takes no vote.

Building and reading the events lives in `mobile/packages/poll_repository`;
the player's copy is `mobile/lib/widgets/video_feed_item/poll_sticker_overlay.dart`.

#### RSVPs

An RSVP sticker publishes a NIP-52 time-based calendar event
(`kind:31923`), sent in the video's publish step just before the video, like
a poll: when it cannot be published, the video is not published either. Its
`d` tag is chosen when the sticker is made and kept in the draft, so
publishing the video again, as an edit does, replaces the event and keeps the
RSVPs on it. Both the event and each RSVP are addressable, so each is stamped
after the version it replaces, read with `NostrClient.readCurrentVersion`. A
read that does not hear every relay stops an RSVP, but not the event: the
sticker holds the whole event, so nothing is lost, and stopping it would keep
the video from being posted. The event is then stamped now.

| Tag | Format | Description |
|-----|--------|-------------|
| `d` | `["d", "<uuid>"]` | Chosen once by the creator's device. |
| `title` | `["title", "Skate session"]` | What the event is called. |
| `start` | `["start", "1796479200"]` | When it starts, in Unix seconds. |
| `D` | `["D", "20792"]` | The day it starts on, in days since 1970, as NIP-52 requires. |

The content is empty. A viewer answers with a `kind:31925` RSVP:
`["a", "<event address>"]`, `["d", "<event address>"]`,
`["status", "accepted" | "declined"]` and `["p", "<creator pubkey>"]`. Its
`d` tag is the event's address, so each viewer has one RSVP per event and a
new answer replaces the last. RSVPs are public. Divine counts one per pubkey,
the latest, read in one relay request of at most 5000; there is no Funnelcake
count yet. An answer sent from this device counts as the viewer's for ten
minutes while the relays do not return it. Saying "I'm in" also sets a local
reminder for when the event starts, and taking it back removes it. The player
shows an RSVP only when the event's address names the video's creator, and
leaves out of who is coming, and the count, the accounts the viewer blocked or
muted and those that blocked them. A block or mute made while the card is on
screen applies at once, from what the card already read, so an answer on its
way is not dropped.
Deleting the video deletes its calendar
event in the same `kind:5`, with an `a` tag for the event's address and a
`["k", "31923"]`; the RSVPs are other accounts' events and stay. The `a` tag
deletes the versions stamped up to the deletion's own `created_at`
(NIP-09), so a revision of the event stamped later, as a re-edit within the
same second can be, survives it. Naming the event's id too would need a read
before deleting; this is a known limit.

Protected minors are kept out of events, as they are out of messages: the
editor does not offer them the RSVP sticker, a draft carrying one is refused
when it posts, and a tap on "I'm in" tells them joining isn't available. They
can still take back an answer given before the restriction. `RsvpRepository`
asks again right before it signs a calendar event, or an RSVP saying the
account comes, and once more right before it sends it, so a verdict that
arrives during an upload, an answer or an external signer's approval still
stops it.

Building and reading the events lives in `mobile/packages/rsvp_repository`;
the player's copy is `mobile/lib/widgets/video_feed_item/rsvp_sticker_overlay.dart`.

Before a link to a host outside `divine.video` and its subdomains opens, the
app shows its whole domain and its address, cut after three lines, in a sheet.

Publishing lives in `mobile/lib/services/video_publish/video_event_tags.dart`.
The area is taken from the final render in
`mobile/lib/services/video_editor/sticker_regions.dart`. Parsing is in
`mobile/packages/models/lib/src/video_sticker_region.dart`, and the stickers
drawn over the feed are in
`mobile/lib/widgets/video_feed_item/video_sticker_tap_areas.dart`.

### Event Metadata

| Tag | Format | Description | Required |
|-----|--------|-------------|----------|
| `d` | `["d", "unique-identifier"]` | Replaceable event identifier (required for kind 34236) | **Required** |
| `published_at` | `["published_at", "1234567890"]` | Publication timestamp | Optional |
| `h` | `["h", "group-id"]` | Group/community identifier | Optional |
| `version` | `["version", "1.0.45"]` | Version of the Divine app that first signed the post (`PackageInfo.version`), with or without the `client` tag. A later edit keeps the tag as it is and never adds one. Posts from apps before this tag have none. The author writes it, so it says which app a post claims to come from and proves nothing | Optional |

## Divine-Specific Tags

### Original Vine Metrics (for imported vintage vines)

| Tag | Format | Description |
|-----|--------|-------------|
| `vine_id` | `["vine_id", "original-vine-id"]` | Original Vine platform ID |
| `loops` | `["loops", "1000000"]` | Original loop count from Vine |
| `likes` | `["likes", "50000"]` | Original like count from Vine |
| `comments` | `["comments", "1000"]` | Original comment count from Vine |
| `reposts` | `["reposts", "25000"]` | Original repost count from Vine |

## ProofMode Tags (Verification System)

### Verification Level

| Tag | Format | Description |
|-----|--------|-------------|
| `verification` | `["verification", "verified_mobile"]` | Verification tier: `verified_mobile`, `verified_web`, `basic_proof`, or `unverified` |

### ProofMode Metadata

| Tag | Format | Description |
|-----|--------|-------------|
| `proofmode` | `["proofmode", "{\"videoHash\":\"...\"}"]` | JSON-serialized `NativeProofData`, including optional creator-binding and verifier identity payloads, without its PGP proof (see below) |
| `device_attestation` | `["device_attestation", "ATTESTATION_TOKEN"]` | Device attestation from secure hardware; the payload differs between iOS and Android, see below |
| `c2pa_manifest_id` | `["c2pa_manifest_id", "<manifest-id>"]` | Active C2PA manifest identifier when available |

#### The PGP proof stays on the device

libProofMode also signs each video with a PGP key. The app uses that signature to work out the `verification` level, but publishes neither the signature nor the public key: without a published key, nobody else could check the signature anyway.

Videos published by earlier app versions carry the signature as `pgpSignature` in the `proofmode` JSON. `SignerFactory.createAndSignEvent` removes it, along with any `publicKey` field or `pgp_fingerprint` tag, whenever the app signs such a video again, for example after an edit. The `verification` tag stays as it was. The upload headers leave the PGP proof out too.

#### Why a video has no C2PA manifest

When a video is published without a manifest, the `proofmode` JSON names the reason in `missingC2paReason`: words from a fixed set, joined by dots from general to specific. It never holds an error message or a path.

| Value starts with | Meaning |
|---|---|
| `network`, `tls`, `signingCredential`, `other` | Signing the finished video failed. `network.timeout` means it hit the 20-second limit; otherwise the plugin's error code can follow |
| `sourceUnverifiable` | The footage's signer could not be checked, for example because the trust anchors did not load (`sourceUnverifiable.unavailable`) |
| `sourceUnattested` | Some footage carries no valid ProofSign manifest. The next word is about the first such file, see below |
| `missingToken`, `disabled` | The build cannot sign |
| `inputMissing`, `outputMissing` | The file to sign was gone, or signing wrote no usable file |
| `notRecorded` | The video was rendered by an app version that did not record a reason, or its render left no proof. Nobody knows then what it was made from, so it is `basic_proof` at most |

The words after `sourceUnattested`:

| Word | The footage |
|---|---|
| `recordingUnsigned.<reason>` | is our own recording and could not be signed later either, for example `recordingUnsigned.network.timeout` |
| `recordingChanged` | is our own recording, but the file is no longer the one the camera wrote |
| `notARecording` | was not recorded in this app, such as an import |
| `fileMissing` | no longer exists on the device |
| `unnamedMedia` | belongs to a clip that has no file to name |
| `noManifest` | has no manifest, for a reason the app does not know |
| `noSourceVideo` | is no video, so there is nothing to derive the edit from |
| `untrustedSigner` | carries a manifest that no ProofSign signer made |
| `brokenManifest`, `invalid`, `noCredentials` | carries a manifest that cannot be used, does not validate, or was not found by the second check |

A video published by an older app has no `missingC2paReason`, and its `unattestedSources: true` cannot be relied on: when those versions refreshed the proof with the creator's identity at publish, they set it on every unsigned video.

#### `device_attestation` payload (iOS)

On iOS the tag value is the App Attest payload verbatim:

```json
{
  "keyID": "<key identifier>",
  "attestationString": "<base64 attestation object>",
  "assertionString": "<base64 assertion>"
}
```

The payload is minted when the event is signed, not when the video is recorded.
The account a clip goes out under is not fixed until then — a clip can be
recorded, sit in the library, and be published from an account the user switched
to afterwards — so only the publish step knows which identity the attestation
should speak for.

**What the client signs.** The challenge is the proof hash and the event pubkey
joined by a colon, and Apple's client data hash is `SHA-256` over its UTF-8
bytes:

```
clientDataHash = SHA-256(UTF-8("<proofHash>:<pubkeyHex>"))
```

`proofHash` is the same string the `proofmode` tag carries as `videoHash`, and
`pubkeyHex` is the event's own `pubkey` — so a verifier reconstructs the
challenge from the event alone. Because the pubkey is inside it, the payload
cannot be lifted from one event and republished under a different pubkey
carrying the same media: the challenge no longer matches.

Legacy iOS payloads published before PR #6490 used
`SHA-256(UTF-8("<proofHash>"))` and minted a fresh key during proof generation.
Those payloads have no `assertionString` and are not bound to the event pubkey.
Verifiers that need to evaluate historical events must branch on publication
date or another release cutover signal instead of applying the publish-time
challenge above to every existing iOS event.

**Two branches.** Apple rate limits `generateKey` and `attestKey`, so the Secure
Enclave key is provisioned on an account's first publish and `keyID` plus
`attestationString` are replayed from cache afterwards:

- **`assertionString` present** — verify the assertion against *this* event's
  client data hash. The attestation still proves the key came from a genuine
  Apple device, but its embedded nonce binds the event that provisioned the key,
  not this one.
- **`assertionString` absent** — this is the provisioning event, so the
  attestation nonce binds the current client data hash and the plain nonce check
  applies.

**Assertion counter.** Apple's assertion verification requires checking the
counter in the assertion's `authenticatorData`: it increments per assertion of
that key and must be strictly greater than the highest value already seen for
that `keyID`. A verifier that skips this accepts replayed assertions.

**Linkability.** The key is scoped to the Nostr account, not the install: every
video published from one account carries the same `keyID` and
`attestationString`, and the counter above is a monotonic sequence over that
account's publishes. That correlates only videos the account already signed with
its own pubkey, so it exposes nothing the event does not already carry. It also
follows Apple's guidance against sharing one App Attest key among several users
of a device — switching accounts provisions a separate key rather than reusing
one across identities. The cached key is dropped on uninstall, and replaced as
soon as it fails to sign, whatever the error: a key does not survive a move to
another device, for example. An account's `keyID` can therefore change at any
time.

#### `device_attestation` payload (Android)

On Android the tag value is the certificate chain of an
[Android key attestation](https://developer.android.com/privacy-and-security/security-key-attestation),
as PEM text:

```
-----BEGIN CERTIFICATE-----
<base64 of the DER certificate, 64 characters per line>
-----END CERTIFICATE-----
-----BEGIN CERTIFICATE-----
...
-----END CERTIFICATE-----
```

- **Encoding.** Each certificate is the unmodified DER the keystore returned,
  wrapped as PEM (RFC 7468) with `\n` line endings. The blocks follow each
  other directly, and nothing else is in the value.
- **Order.** The attested key's certificate comes first and the root last, so
  each certificate is signed by the next one. A value holds exactly one chain,
  usually of four or five certificates and 4.5 to 6 KB.
- **Copies.** `deviceAttestation` in the `proofmode` JSON carries the same text.

The payload is made when the app finishes a file, not when it publishes it: the
app creates a one-time P-256 key in the Android Keystore, reads its
certificates, and deletes the key. The key signs nothing. The value is absent
when the keystore could not attest. The app tries again when it publishes the
file, so the key can be newer than the file. Versions before that also left the
value out whenever the device was offline.

**What the challenge binds.** `attestationChallenge` is the UTF-8 text of the
file's SHA-256, 64 lowercase hex characters, not the 32 raw bytes:

```
attestationChallenge = UTF-8("<videoHash>")
```

`videoHash` is the string in the `proofmode` JSON. It names the finished file,
C2PA manifest included, so it equals the `x` value of the `imeta` tag. The
challenge binds that file and nothing else. In particular it does not name the
account: unlike the iOS payload, it holds no pubkey, so it says nothing about
who published the event.

**What to verify.**

1. Every certificate is signed by the next, and the last one is one of the
   [roots Google publishes](https://android.googleapis.com/attestation/root).
2. No certificate is on Google's
   [revocation list](https://android.googleapis.com/attestation/status).
3. Read the attestation extension (OID `1.3.6.1.4.1.11129.2.1.17`) from the
   certificate nearest the root that has one, and ignore any other.
4. `attestationChallenge` equals the `videoHash` text, and `videoHash` equals
   the SHA-256 of the published file.
5. `attestationSecurityLevel` is `TrustedEnvironment` or `StrongBox`. A chain
   with level `Software`, as emulators produce, proves nothing.
6. `rootOfTrust` reports a locked device with a verified system. The system
   fills in the next field, so that field is only as good as the system. A
   locked device with another operating system reports `SelfSigned`; whether to
   accept it is the verifier's choice.
7. `attestationApplicationId` names a Divine package and the digest of a
   certificate Divine signs releases with.

Google's guide linked above has the rules for expired certificates: chains of
older devices stay valid past their expiry, remotely provisioned ones do not.
Those expire long before the video does, so check them against the time the key
was made, not the time of the check.

**What it proves.** A genuine Divine install on a genuine Android device handled
this exact file. It does not prove that the footage was shot with a camera, nor
who made it. The C2PA manifest is what describes the capture and its edits.

**Older events.** Videos recorded by earlier app versions carry a text rendering
of the certificates that starts with `Certificate:` and lost part of their
bytes. It cannot be checked. Treat a value that does not start with
`-----BEGIN CERTIFICATE-----` as not checkable rather than invalid. Such values
still appear in new events, because clips and drafts keep the attestation they
were recorded with.

### Creator Identity Hints

These tags are discovery hints only. They do not replace the event pubkey as the
source of truth for authorship.

| Tag | Format | Description |
|-----|--------|-------------|
| `identity_binding` | `["identity_binding", "nostr_creator"]` | Signals that the media carries a user-signed Nostr creator-binding payload |
| `identity_verifier` | `["identity_verifier", "verifier.divine.video"]` | Signals which verifier issued the optional portable identity overlay |
| `identity_portable` | `["identity_portable", "cawg"]` | Signals that a CAWG-compatible identity overlay is present |

### Nostr-First Identity Layer

- Authorship remains anchored to the event pubkey and the user-signed creator
  binding embedded in the media proof payload.
- `verifier.divine.video` may attest only to external claims such as `nip05`,
  domain control, and later social-handle proofs.
- Portable CAWG identity is optional and additive. Publish remains valid when
  only the creator binding is present.

### Verification Levels Explained

- **verified_mobile**: Highest level - includes device attestation + manifest + PGP signature (kept on the device)
- **verified_web**: Medium level - includes manifest + PGP signature (kept on the device), no hardware attestation
- **basic_proof**: Low level - has some proof data but doesn't meet higher criteria
- **unverified**: No ProofMode data present

An edit whose proof reports `unattestedSources` and has no C2PA manifest never gets a verified level: it is `basic_proof` at most. The signature and the device attestation only show that the app rendered the video, not that anyone recorded the footage in it. Older app versions still published such edits as `verified_mobile`.

## NIP-92 imeta Tag Structure

The `imeta` tag provides inline metadata as key-value pairs:

```
["imeta",
  "url https://cdn.example.com/video.mp4",
  "m video/mp4",
  "x sha256hash",
  "size 12345678",
  "dim 1080x1920",
  "duration 6.5",
  "blurhash LKO2...",
  "thumb https://cdn.example.com/thumb.jpg"
]
```

## Tag Processing Order

Divine processes tags with the following priorities:

1. **Video URL**: Searches in order: `imeta` → `url` → `streaming` → `r` → content fallback
2. **Thumbnail**: Searches in order: `imeta.thumb` → `imeta.image` → `thumb` → `image` → generated fallback
3. **Metadata**: Direct tags override `imeta` values (first wins)

## URL Validation

Video URLs must match one of these patterns:
- `http://` or `https://`
- File extensions: `.mp4`, `.webm`, `.mov`, `.m4v`, `.avi`, `.mkv`, `.flv`, `.wmv`, `.m3u8`

## Fallback Behavior

### Missing Tags
- **No `d` tag**: Falls back to event ID
- **No `title`**: Uses empty string
- **No thumbnail**: Generates thumbnail URL via API service
- **No duration**: Displays as unknown

### Invalid URLs
- Automatically fixes `apt.openvine.co` → `api.openvine.co` typos
- Accepts URLs in any tag via Postel's Law (be liberal in what you accept)

## Storage

All tags are stored in `VideoEvent.rawTags` as a `Map<String, String>` for:
- ProofMode verification lookups
- Future extensibility
- Debug/analysis purposes

## Example Event

```json
{
  "kind": 34236,
  "content": "Check out this amazing sunset! 🌅 #nature #beautiful",
  "tags": [
    ["d", "sunset-video-2024"],
    ["title", "Beautiful Sunset Timelapse"],
    ["url", "https://cdn.divine.video/videos/sunset.mp4"],
    ["imeta",
      "url https://cdn.divine.video/videos/sunset.mp4",
      "m video/mp4",
      "dim 1080x1920",
      "duration 6",
      "thumb https://cdn.divine.video/thumbs/sunset.jpg",
      "blurhash LKO2?U%2Tw=w]~RBVZRi.AaxE1H"
    ],
    ["t", "nature"],
    ["t", "beautiful"],
    ["verification", "verified_mobile"],
    ["proofmode", "{\"videoHash\":\"abc123\",\"creatorBindingAssertionLabel\":\"video.divine.nostr.creator_binding\"}"],
    ["device_attestation", "ATTESTATION_TOKEN_HERE"],
    ["identity_binding", "nostr_creator"],
    ["identity_verifier", "verifier.divine.video"],
    ["identity_portable", "cawg"]
  ]
}
```

---

## Kind 22236 - Ephemeral Video View Event

Kind 22236 is an **ephemeral event** for tracking video views for analytics purposes.

The schema below is the contract emitted by current Divine mobile. Two-phase
counting landed relay-side in
[divine-funnelcake#922](https://github.com/divinevideo/divine-funnelcake/pull/922),
which derived loops from the `viewed` seconds. Funnelcake reads the client's
`loops` tag on `end` events as of
[divine-funnelcake#1641](https://github.com/divinevideo/divine-funnelcake/pull/1641),
bounded to one loop per watched second plus one, and treats an explicit `0` as
no loops as of
[divine-funnelcake#1674](https://github.com/divinevideo/divine-funnelcake/pull/1674).

### Purpose

These events are published when a user views a video and are consumed by analytics services. As ephemeral events (20000-29999 range per NIP-01), relays keep them in memory only and do not persist them to disk.

The `.content` field is optional and could contain a free-form note.

### Event Range

- **Kind 22236** is in the ephemeral range (20000-29999)
- Relays will NOT store these events permanently
- Multiple events per user+video are expected (one per view session)
- Designed for analytics consumption, not user-facing history

### Tags

| Tag | Format | Description | Required |
|-----|--------|-------------|----------|
| `a` | `["a", "<kind>:<pubkey>:<d-tag>", "<relay-url>"]` | Addressable reference to kind 34235 or 34236 video event | **Required** |
| `e` | `["e", "<event-id>", "<relay-url>"]` | Event ID reference (specific version viewed) | **Required** |
| `phase` | `["phase", "start"\|"end"]` | Two-phase session marker: `start` counts the view, `end` carries watch time and loops. Absent = legacy single-shot event | Optional |
| `viewed` | `["viewed", "0", "<whole-seconds-watched>"]` | Elapsed whole playback seconds for this segment | **Required on `end` and legacy events; omitted on `start`** |
| `loops` | `["loops", "<loop-credit>"]` | Loop credit for this segment, a finite non-negative fraction. Mobile credits at most three loops per viewing session. An `end` segment carries `0` when it adds no credit: the budget is spent, the session's credit is already ahead of its watch time, or the player never reported the clip length. Its watch time then adds no loops. Never sent on `start`; on a legacy event without a phase, only a positive value is sent. Without the tag, Funnelcake derives loops from `viewed` | Optional |
| `source` | `["source", "<source-type>"]` | Traffic source: `home`, `discovery`, `profile`, `share`, `search` | Optional |
| `client` | `["client", "<name>", "31990:<app-pubkey>:<d-identifier>", "<relay-url>"]` | NIP-89 client attribution for Divine | Optional |
| `version` | `["version", "<app-version>"]` | Version of the build that recorded the view (`PackageInfo.version`, e.g. `1.0.23`), so a view-reporting regression attributes to a release. A queued row replayed after an app update keeps the version stored when it was recorded; a row queued before that column existed replays without the tag. Kept separate from `client`, whose exact value keys Funnelcake's view-volume detector | Optional |

### Two-phase sessions

One viewing session publishes one `start` event at playback start and one or
more `end` events (every 15 seconds of active playback and on feed interruption,
video change, or dispose), each carrying only the watch/loop delta since the
previous `end`. An end event
with no new playback emits nothing. An app kill mid-session still leaves the
`start` — and therefore the view — counted.

### Traffic Sources

| Source | Description |
|--------|-------------|
| `home` | Video viewed from home/following feed |
| `discovery` | Video viewed from explore/discovery feed |
| `profile` | Video viewed from a user's profile page |
| `share` | Video viewed via shared link |
| `search` | Video viewed from search results |

### Example Event

```json
{
  "id": "<32-bytes lowercase hex-encoded SHA-256 of the serialized event data>",
  "pubkey": "<32-bytes lowercase hex-encoded public key of the viewer>",
  "created_at": <Unix timestamp in seconds>,
  "kind": 22236,
  "content": "",
  "tags": [
    ["a", "34236:<video event author pubkey>:<d-identifier of video event>", "<relay url>"],
    ["e", "<event-id>", "<relay-url>"],
    ["viewed", "0", "5"],
    ["loops", "0.75"],
    ["source", "discovery"],
    ["version", "1.0.23"],
    ["client", "Divine", "31990:d95aa8fc0eff8e488952495b8064991d27fb96ed8652f12cdedc5a4e8b5ae540:divine-mobile", "wss://relay.divine.video"]
  ]
}
```

### Notes

- **No `d` tag** - ephemeral events are not addressable/replaceable
- **Both `a` and `e` tags are required** - `a` provides stable addressable reference, `e` tracks specific version viewed
- The `a` coordinate names the video's own kind: `34236:` for Divine's short videos, `34235:` for an addressable normal video from another client. Before #10776 mobile wrote `34236:` for both, and its likes and reposts still read that old key for a Kind 34235 video
- The `viewed` tag carries elapsed playback seconds for the session, not positions within the video. Mobile always emits `["viewed", "0", "<whole seconds watched>"]`, so a 6s video looped twice reports `["viewed", "0", "12"]`, and a sub-second view truncates to `["viewed", "0", "0"]`
- Analytics services should consume these events in real-time before relays discard them
- No minimum watch threshold: a playback start counts as a view even when the session ends before the first loop completes (a fractional loop is valid)
- Mobile emits one `start` per viewing session, an `end` segment every 15
  seconds while playing visibly, and an `end` segment per interruption.
  A cover (comment sheet, route push, tab switch, backgrounding)
  flushes an `end` segment but keeps the session, so watch time after the cover
  lifts still belongs to it. Scrolling away ends the session, and scrolling back
  starts a new one that reports its own `start`.
- Funnelcake counts these phases as of divine-funnelcake#922: a `start` counts
  the view and contributes zero loops, each `end` contributes its `loops`
  credit (bounded as above, divine-funnelcake#1641 and #1674) or, without the
  tag, `viewed` seconds ÷ video duration, and an event with no `phase` keeps
  the legacy single-shot behaviour (`viewed` floored at one second)

---

## Kind 10001 - Pinned Profile Videos

A creator's pinned videos live on their NIP-51 kind-10001 list as kind-34236
`a` coordinates, in stored order:

```json
{
  "kind": 10001,
  "pubkey": "<creator pubkey hex>",
  "tags": [
    ["a", "34236:<creator pubkey hex>:<d tag>"],
    ["a", "34236:<creator pubkey hex>:<d tag>"]
  ],
  "content": ""
}
```

NIP-51 names kind 10001 "Pinned notes" and expects kind-1 `e` references;
the video coordinates are a Divine convention shared with Divine Web, so other
clients ignore them. Mobile (`ProfilePinsRepository`) therefore:

- manages only `a` tags that name a kind-34236 video authored by the list
  owner with a non-empty `d`; every other tag, and `content` (reserved by
  NIP-51 for the encrypted private-item array), is carried through a rewrite
  byte-for-byte
- inserts a new pin at the **front** so the most recently pinned video shows
  first (Web appends; NIP-51 recommends appending, so this is a documented
  deviation), and removes every copy of a coordinate on unpin
- caps the list at 6 owner-authored coordinates, counting stored references
  whether or not their video still resolves; an imported longer list is never
  truncated. A successful delete of a pinned video from the profile grid is
  followed by a best-effort, unannounced unpin so the deleted coordinate does
  not keep occupying a slot with no tile left to free it from
- releases a slot only on an explicit deletion signal, never on a read: when
  the owner opens their profile and a pinned coordinate shows no video
  (unresolved, or resolved to a version the device knows is deleted), the
  repository asks the relays for a NIP-09 kind-5 by the owner whose `a` tag
  names it and for any kind-34236 version under the same `d`; the coordinate
  is unpinned, quietly and in one rewrite with the others, only when such a
  request exists and no version is stamped after it. A video deleted on Web
  or another device, or one whose quiet unpin after an in-app delete never
  landed, frees its slot this way; a coordinate that merely failed to resolve
  once stays put
- reads the list with full relay settlement before every write and refuses to
  publish over an inconclusive read, because a replaceable event republished
  from a partial read silently drops items
- picks the canonical revision by `created_at` descending, event id ascending
  on a tie, and stamps a replacement past the base it supersedes

The profile grid (`ProfileFeedCubit`) leads with the pinned videos in stored
order — resolving a pin outside the loaded feed window by coordinate — and
follows with the rest of the feed in its usual order. The fullscreen feed
launched from the grid derives the same sequence. Funnelcake's
`GET /api/users/{pubkey}/pinned-videos` can show the pinned videos while the
relay read is in flight. Its pin list stands in only until the cache or the
relays provide one (#11941).

### Recovering unavailable pins (#9443)

The signed-in creator's Videos tab shows **Review unavailable pins** when the
device knows a pinned video was deleted, or when a complete relay lookup for
a pin from the cache or relay list finds no video. A pin missing only from a
partial lookup leaves the check incomplete. A relay connecting, the network
or the app coming back, pull-to-refresh or the page's **Retry** checks it
again (#11941). The owner-only, URL-addressable **Unavailable pinned videos**
page lists each coordinate as **Unavailable** and offers **Remove pin**. It
removes only the selected coordinate through the same authoritative
read-modify-write path as normal unpinning, including every duplicate while
preserving imported entries and unrelated list content. The six-pin limit is
unchanged, and imported lists are never truncated.

The screen-reader announcements are **Unavailable pin removed.** after a
successful accepted write, **Couldn't reach the network. Check your connection
and try again.** when relays cannot be reached or time out, and **Couldn't
remove that pin. Try again.** for other failures. Success copy reports the
reconciled list outcome and does not promise durable storage after partial
relay acknowledgement.
