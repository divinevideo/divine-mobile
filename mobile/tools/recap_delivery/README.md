# Deliver a creator recap

The delivery tool takes a finished **2026 in Loops** MP4. It encrypts a copy
for the recipient, uploads the ciphertext to `media.divine.video`, and sends
a NIP-17 video attachment from Divine HQ. Once an inbox relay acknowledges
the message, the tool requests the standard private DM push. Tapping that
push takes the creator to the message in Divine. The native DM player plays
the full file and lets the creator share the decrypted MP4 on platforms with
file sharing. On Android, starting another share can invalidate the previous
share's file URI before the receiving app finishes opening it. On Linux, use
Save Video to export the MP4 to Downloads.

The approved generation job supplies a delivery manifest. Bind the MP4's hash
to its creator at render time. Fill the relay lists from verified NIP-17 inbox
resolution for the creator and Divine HQ. Each list needs at least one relay
that accepts gift-wrap writes without NIP-42 authentication. Set
`dmEligible` to true only after
the creator passes Divine's DM eligibility rules, including protected-minor
restrictions. The tool requires all of these fields and checks the hash before
it can send. Delivery waits for relay acceptance; creator readability depends
on the upstream verified inbox resolution.

## Approval lifetime

For this Divine HQ recap workflow, the approved render manifest authorizes
the initial delivery and later unfinished sends or retries for the same
creator and exact MP4. Approval has no automatic expiry: the tool does not
recheck current DM eligibility or invalidate the approval when eligibility
changes after rendering, including a protected-minor status change. This
render-time authorization is specific to recap delivery; the app's interactive
DM send policy continues to apply to messages sent through the app.

Each invocation still requires explicit `dmEligible: true`, the approved
recipient and matching MP4 hash. A different recipient or MP4 requires a new
approved manifest and a separate delivery job. Keep using the existing job
directory for retries so stages recorded as finished are not sent again. If a
process exits after a service accepts an action but before its progress marker
is saved, the action can run again. Verified inbox relay destinations may be
refreshed without changing the approved creator or media.

```json
{
  "edition": 2026,
  "recipient": "<creator npub or full hex public key>",
  "videoSha256": "<SHA-256 of the finished MP4>",
  "dmEligible": true,
  "recipientInbox": ["wss://creator-inbox.example/"],
  "senderInbox": ["wss://sender-inbox.example/"]
}
```

From `mobile/`, using Node 22 or later and `ffprobe`:

```sh
npm ci --ignore-scripts
node --test tools/recap_delivery/delivery.test.mjs
node tools/recap_delivery/send.mjs \
  --file "$RECAP_OUTPUT_MP4" \
  --manifest "$RECAP_DELIVERY_MANIFEST" \
  --job "$RECAP_PRIVATE_JOB_DIR"
```

This validates the MP4 locally. Use an H.264 MP4 with AAC audio, up to 89
seconds and 100 MiB. The live send adds `--deliver` and needs the approved
Divine HQ signer and the private push hook in the job's secret environment.

- `RECAP_SIGNER_BUNKER` authorizes Divine HQ NIP-46 signing of seals and
  Blossom authorization events, and NIP-44 encryption.
- `RECAP_SIGNER_CLIENT_KEY_HEX` is that connection’s authorized client key.
- `RECAP_PUSH_ORIGIN` is the approved internal push service origin.
- `RECAP_PUSH_TOKEN` is the bearer token for the internal DM hook.

The push service must support the `creator_recap` message class and the
recipient needs a compatible app with DM alerts enabled. A successful push
request means the service processed it. Device delivery depends on the
account's settings and the normal push limits. The DM is available in the
inbox independently of the push.

Give each recipient and recap edition one job directory in private persistent
storage. Retry with the same recipient, MP4, and directory. Refresh verified
inbox destinations for unfinished relay publishes if the recipient changes
relays. Before an unfinished recipient publish, the tool checks that the
ciphertext is available at its media URL. If the blob has become unavailable,
the retry stops before sending a message or push. The directory keeps the
ciphertext, signed gift wraps, and progress markers so retries use the same
blob and message IDs. The push service deduplicates by recipient wrap ID.
Keep job directories and rendered MP4s outside the source tree.
