# Following and conversations staff preview

Use only consenting test accounts in a non-release build with
`--dart-define=DIVINE_SOCIAL_TEST=true`. Omit the flag to disable the preview.
No server jobs, new alerts or automatic messages are created. The English
preview strings fall back in other locales until copy is approved.

## Following

Visit Following in the compact Home feed, leave for another tab, then return
after new eligible posts arrive. Open the clock beside the feed picker. It
offers at most six distinct clips in feed order, including only items in the
currently loaded, visible feed. The numbers refer to this selection. There is
no claim that these videos have never been watched. Remove a clip or block its
author before tapping an entry to test the second visibility check.

The first visit records only the account's local visit time. Reset last visit
removes that time. Changing accounts clears the old marker. If no clips are
eligible, the sheet says the viewer is caught up.

## Conversations

In an existing writable one-to-one thread, focus an empty composer and choose
Watch or create together. Invitations need two explicit sends. The invitee
chooses the acceptance message under the same button. Either person can
decline, cancel or leave as appropriate. Editing a proposed message makes it
ordinary text. Only unchanged invitation actions carry the private
`divine:clip-week` tag in the existing encrypted chat. The invitation expires
seven days after it was sent. There is no streak, penalty or public status.

For the edition option, also supply `DIVINE_SIX_DATE` (YYYY-MM-DD) and
`DIVINE_SIX_TAB_ID` (a configured staff featured tab). A link can be staged
from local 6 pm until the next local 6 pm. Only the date appears in the
public URL. Test the destination with the matching featured-tab handoff
installed. Do not distribute preview links outside the test. A stale option,
new block or account change must not silently send the staged message.

## Alerts

Only a verified gap of at least 30 days for the exact creator and post and
a positive bell opt-in can change the single existing new-post row.
This preview tests that input with synthetic history. The live source
does not yet supply it, so ordinary bell copy remains. An addressed bell or
comment for another account goes to the inbox. A tap without a recipient uses
the existing public destination policy. Device notification display and
cold-start transport need a separate authorized device test.
