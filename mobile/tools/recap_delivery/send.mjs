// ABOUTME: Sends one already-rendered recap to an approved creator and inbox.

import { execFileSync } from 'node:child_process';
import { mkdir, readFile, stat } from 'node:fs/promises';
import { dirname, resolve } from 'node:path';
import { parseArgs } from 'node:util';
import { nip19, SimplePool } from 'nostr-tools';
import { BunkerSigner, parseBunkerInput } from 'nostr-tools/nip46';
import { Relay } from 'nostr-tools/relay';
import { normalizeURL } from 'nostr-tools/utils';
import { deliver, deliveryAdapters, prepareDelivery, recapDigest } from './delivery.mjs';

const maxBytes = 100 * 1024 * 1024;
const maxDuration = 89;
const hqPubkey = 'c4a39f1291291d452405cd8ddd798c4a29a3858c52cd0d843f1f6852cf17682e';
const hexKey = /^[a-f0-9]{64}$/;

const usage = [
  'Usage: node tools/recap_delivery/send.mjs --file <recap.mp4>',
  '  --manifest <approved-delivery.json> --job <private-delivery-dir> [--deliver]',
  'Without --deliver the script validates the MP4 and recipients locally.',
  'Delivery credentials come from the configured secret environment.',
].join('\n');

// SimplePool builds relays that print NOTICE text with the URL. Install a
// quiet relay for each signer relay before the pool would create one.
class QuietPool extends SimplePool {
  async ensureRelay(url, params) {
    const key = normalizeURL(url);
    if (!this.relays.has(key)) {
      const relay = new Relay(key);
      relay.onnotice = () => {};
      if (params?.connectionTimeout) relay.connectionTimeout = params.connectionTimeout;
      this.relays.set(key, relay);
    }
    return super.ensureRelay(url, params);
  }
}

function publicKey(value) {
  if (hexKey.test(value)) return value;
  try {
    const { type, data } = nip19.decode(value);
    if (type === 'npub') return data;
  } catch {
    // The error below describes the expected input without quoting it.
  }
  throw Error('Provide a full hex public key or npub for the approved recipient.');
}

function relayUrls(values) {
  const urls = values?.map((value) => new URL(value));
  if (!urls?.length || urls.some((url) =>
    url.protocol !== 'wss:' || url.username || url.password || url.search || url.hash)) {
    throw Error('Provide approved wss inbox URLs with no query or embedded credentials.');
  }
  return [...new Set(urls.map((url) => url.href))].sort();
}

function pushServiceOrigin(value) {
  const url = new URL(value);
  const privateHttp = url.protocol === 'http:' &&
    (url.hostname === '127.0.0.1' || url.hostname.endsWith('.svc.cluster.local'));
  if ((!privateHttp && url.protocol !== 'https:') ||
      url.pathname !== '/' || url.username || url.password || url.search || url.hash) {
    throw Error('Provide the internal push service origin without a path or credentials.');
  }
  return url;
}

async function readRecap(file) {
  const info = await stat(file);
  if (!info.isFile() || info.size <= 0 || info.size > maxBytes) {
    throw Error('Use an MP4 at or below the 100 MiB encrypted video limit.');
  }
  let media;
  try {
    media = JSON.parse(execFileSync('ffprobe', [
      '-v', 'error', '-protocol_whitelist', 'file',
      '-show_entries', 'format=format_name,duration:stream=codec_type,codec_name',
      '-of', 'json', file,
    ], { encoding: 'utf8', timeout: 15_000, stdio: ['ignore', 'pipe', 'pipe'] }));
  } catch {
    throw Error('ffprobe could not inspect the MP4.');
  }
  const duration = Number(media.format?.duration);
  if (!media.format?.format_name.split(',').includes('mp4') ||
      !(duration > 0 && duration <= maxDuration) ||
      !media.streams?.some((stream) => stream.codec_type === 'video' && stream.codec_name === 'h264') ||
      !media.streams?.some((stream) => stream.codec_type === 'audio' && stream.codec_name === 'aac')) {
    throw Error('Use a recap MP4 up to 89 seconds with H.264 video and AAC audio.');
  }
  const mp4 = await readFile(file);
  if (mp4.length !== info.size) throw Error('The recap changed during validation.');
  return { mp4, duration };
}

async function main() {
  const { values } = parseArgs({
    options: {
      file: { type: 'string' },
      manifest: { type: 'string' },
      job: { type: 'string' },
      deliver: { type: 'boolean' },
      help: { type: 'boolean' },
    },
  });
  if (values.help) {
    console.log(usage);
    return;
  }
  if (!values.file || !values.manifest || !values.job) throw Error(usage);

  // Render-time approval authorizes this recap's send and retries; see README.md.
  const approval = JSON.parse(await readFile(values.manifest, 'utf8'));
  if (approval.edition !== 2026 || approval.dmEligible !== true) {
    throw Error('Use a 2026 delivery manifest with explicit DM eligibility.');
  }
  const recipient = publicKey(approval.recipient);
  if (recipient === hqPubkey) throw Error('Choose a creator account other than the sending account.');
  const inbox = relayUrls(approval.recipientInbox);
  const senderInbox = relayUrls(approval.senderInbox);
  const { mp4, duration } = await readRecap(resolve(values.file));
  if (approval.videoSha256 !== recapDigest(mp4)) {
    throw Error('The rendered MP4 does not match the approved delivery manifest.');
  }
  if (!values.deliver) {
    console.log('Validated ' + Math.ceil(duration) + '-second recap and inbox destinations.');
    return;
  }

  const pushToken = process.env.RECAP_PUSH_TOKEN?.trim();
  if (!pushToken) throw Error('The internal push token is required for delivery.');
  const pushOrigin = pushServiceOrigin(process.env.RECAP_PUSH_ORIGIN);

  let signerConnection;
  let pool;
  let pointer;
  let remote;
  const signerCall = async (operation) => {
    let timer;
    try {
      return await Promise.race([
        operation(),
        new Promise((_, reject) => {
          timer = setTimeout(() => reject(Error('Signer timed out.')), 30_000);
        }),
      ]);
    } catch {
      throw Error('The remote signer did not complete the request.');
    } finally {
      clearTimeout(timer);
    }
  };
  const connectSigner = async () => {
    const clientKey = process.env.RECAP_SIGNER_CLIENT_KEY_HEX?.trim();
    const bunker = process.env.RECAP_SIGNER_BUNKER?.trim();
    if (!clientKey || !hexKey.test(clientKey) || !bunker?.startsWith('bunker://')) {
      throw Error('A pre-authorized Divine HQ remote signer is required.');
    }
    pointer = await parseBunkerInput(bunker);
    if (!pointer) throw Error('The Divine HQ remote signer configuration is invalid.');
    pool = new QuietPool();
    remote = new BunkerSigner(Buffer.from(clientKey, 'hex'), pointer, {
      pool,
      // The signer must be pre-authorized. Without this callback the library
      // prints the signer's auth URL, which can carry a login token.
      onauth: () => {},
    });
    await signerCall(() => remote.connect());
    const sender = await signerCall(() => remote.getPublicKey());
    if (sender !== hqPubkey) throw Error('Use the approved Divine HQ signer.');
    return remote;
  };
  const getSigner = () => signerConnection ??= connectSigner();
  const signer = {
    getPublicKey: async () => hqPubkey,
    signEvent: async (event) => {
      const connection = await getSigner();
      return signerCall(() => connection.signEvent(event));
    },
    nip44Encrypt: async (receiver, plaintext) => {
      const connection = await getSigner();
      return signerCall(() => connection.nip44Encrypt(receiver, plaintext));
    },
  };

  try {
    const job = resolve(values.job);
    await mkdir(dirname(job), { recursive: true, mode: 0o700 });
    const record = await prepareDelivery({ job, mp4, signer, recipient, inbox, senderInbox });
    await deliver(job, record, deliveryAdapters({ signer, pushOrigin, pushToken }));
    console.log('Recap message acknowledged and push request processed.');
  } finally {
    try {
      await remote?.close();
    } catch {
      console.warn('The signer subscription had already closed.');
    } finally {
      pool?.close(pointer.relays);
    }
  }
}

main().catch((error) => {
  // Invalid URL and filesystem errors may contain credentials or local paths.
  console.error(error.constructor === Error && !error.code
    ? error.message
    : 'Cannot deliver the recap. Check the command arguments, files, and service connectivity.');
  process.exitCode = 1;
});
