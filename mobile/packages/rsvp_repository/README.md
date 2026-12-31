# rsvp_repository

Status: Current
Validated against: `pubspec.yaml` on 2026-12-01.

Purpose: NIP-52 calendar events on Divine videos. Builds the `kind:31923`
time-based calendar event a creator publishes with a video that carries an
RSVP sticker, reads who said they come from the `kind:31925` RSVPs on it, one
per pubkey, and publishes a viewer's own RSVP.

Used by: the video publish flow, which publishes the calendar event before the
video that points to it, and the RSVP sticker in the player.

Both kinds are addressable, so each is stamped after the version it replaces,
read with `NostrClient.readCurrentVersion`. A read that does not hear every
relay stops an RSVP, but not a calendar event: the sticker holds the whole
event, so nothing is lost, and stopping it would keep back the video. The event
is then stamped now. A viewer's RSVP takes the event's address as its `d` tag,
so a new answer replaces their last one.

The RSVPs are counted on the device from one capped relay read; there is no
Funnelcake count yet, so a very large event can count low.

Test locally (`nostr_sdk` pulls in `dart:ui`, so `dart test` cannot run it):

```bash
cd mobile/packages/rsvp_repository
flutter test
```
