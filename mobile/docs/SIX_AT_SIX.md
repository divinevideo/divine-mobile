# Staff rehearsal for a dated collection

Use a dedicated featured tab with the same approved originals in the same order
as the web edition. Configure an immutable tab ID per edition. Check the public,
audience and disclosure rules and the start and end of its server window.
Never reuse a slot that could switch to another collection. The mobile client
uses the server's list rather than downloading a local web preview file.

Pass both build values on a test build. For a synthetic routing check from
`mobile/` use the command below.

```sh
mise exec -- flutter test --dart-define=DIVINE_SIX_DATE=2027-01-01 \
  --dart-define=DIVINE_SIX_TAB_ID=ft_test1234 test/features/six_at_six
```

Without those settings the existing featured tabs and link behavior are
unchanged. In a configured build, the HTTPS link
`https://divine.video/six/2027-01-01` resolves to the matching featured slot
from 6pm on that date until the next local 6pm. Normal availability, login
and audience checks still apply. A link cannot select another feed. The local
window also applies when navigating to the dedicated tab through Explore.
It limits entry to the grid. A player already open keeps its existing snapshot.

Verify the first six available entries or a shorter server page, in order,
including sponsor attribution. Tap a tile and confirm the full-screen list
stops at the last item. Test a missing or withdrawn tab and a restricted
audience. Check links from an in-app conversation and the operating system
separately. Recognizing URLs delivered to the router does not change domain
association files or enable a public web edition. Confirm the device actually
hands off the link before distributing it. No daily pushes are scheduled.
