// ABOUTME: Prepares and delivers a generated recap as a private NIP-17 file.

import { createCipheriv, createHash, randomBytes, randomInt } from 'node:crypto';
import { access, mkdtemp, readFile, rename, rm, stat, writeFile } from 'node:fs/promises';
import { join } from 'node:path';
import { getEventHash, verifyEvent } from 'nostr-tools';
import { createWrap } from 'nostr-tools/nip59';
import { Relay } from 'nostr-tools/relay';

const mediaOrigin = 'https://media.divine.video';
export const recapDigest = (bytes) => createHash('sha256').update(bytes).digest('hex');
const now = () => Math.floor(Date.now() / 1000);
const manifestName = 'delivery.json';
const blobName = 'recap.blob';

async function readDelivery(job) {
  try {
    return JSON.parse(await readFile(join(job, manifestName), 'utf8'));
  } catch (error) {
    if (error.code === 'ENOENT') return null;
    throw error;
  }
}

export async function prepareDelivery({
  job, mp4, signer, recipient, inbox, senderInbox,
}) {
  const sender = await signer.getPublicKey();
  const identity = { sender, recipient, sourceHash: recapDigest(mp4) };
  const verifyIdentity = (existing) => {
    for (const [key, value] of Object.entries(identity)) {
      if (JSON.stringify(existing[key]) !== JSON.stringify(value)) {
        throw Error('The delivery directory belongs to a different recap or recipient.');
      }
    }
    return { ...existing, inbox, senderInbox };
  };
  const existing = await readDelivery(job);
  if (existing) return verifyIdentity(existing);

  const key = randomBytes(32);
  const nonce = randomBytes(12);
  const cipher = createCipheriv('aes-256-gcm', key, nonce);
  const ciphertext = Buffer.concat([cipher.update(mp4), cipher.final(), cipher.getAuthTag()]);
  const hash = recapDigest(ciphertext);
  const rumor = {
    kind: 15,
    pubkey: sender,
    content: mediaOrigin + '/' + hash,
    created_at: now(),
    tags: [
      ['p', recipient],
      ['file-type', 'video/mp4'],
      ['encryption-algorithm', 'aes-gcm'],
      ['decryption-key', key.toString('hex')],
      ['decryption-nonce', nonce.toString('hex')],
      ['x', hash],
      ['ox', identity.sourceHash],
      ['size', String(ciphertext.length)],
      ['t', 'yearinreview'],
    ],
  };
  rumor.id = getEventHash(rumor);
  const wrapFor = async (receiver) => {
    const seal = await signer.signEvent({
      kind: 13,
      created_at: now() - randomInt(2 * 24 * 60 * 60),
      tags: [],
      content: await signer.nip44Encrypt(receiver, JSON.stringify(rumor)),
    });
    if (seal.pubkey !== sender || !verifyEvent(seal)) throw Error('Invalid recap seal signature.');
    return createWrap(seal, receiver);
  };
  const manifest = {
    ...identity,
    hash,
    recipientWrap: await wrapFor(recipient),
    senderWrap: await wrapFor(sender),
  };

  // Install ciphertext and its signed wraps together before doing any I/O
  // against the live services. Concurrent preparations reuse the winner.
  const staged = await mkdtemp(job + '.preparing-');
  try {
    await writeFile(join(staged, blobName), ciphertext, { mode: 0o600, flush: true });
    await writeFile(join(staged, manifestName), JSON.stringify(manifest), {
      mode: 0o600,
      flush: true,
    });
    try {
      await rename(staged, job);
      return { ...manifest, inbox, senderInbox };
    } catch (error) {
      if (!['ENOTEMPTY', 'EEXIST'].includes(error.code)) throw error;
      const winner = await readDelivery(job);
      if (!winner) throw error;
      return verifyIdentity(winner);
    }
  } finally {
    await rm(staged, { recursive: true, force: true });
  }
}

async function finishStage(job, name, action) {
  const marker = join(job, name);
  try {
    await access(marker);
    return;
  } catch (error) {
    if (error.code !== 'ENOENT') throw error;
  }
  await action();
  await writeFile(marker, '', { mode: 0o600, flush: true });
}

export async function deliver(job, record, { upload, checkMediaAvailable, publish, notify }) {
  for (const [wrap, recipient] of [
    [record.recipientWrap, record.recipient],
    [record.senderWrap, record.sender],
  ]) {
    if (wrap.kind !== 1059 || !verifyEvent(wrap) || wrap.tags.length !== 1 ||
        wrap.tags[0].length !== 2 || wrap.tags[0][0] !== 'p' || wrap.tags[0][1] !== recipient) {
      throw Error('The delivery directory contains an invalid gift wrap.');
    }
  }
  await finishStage(job, 'uploaded', async () => {
    const ciphertext = await readFile(join(job, blobName));
    if (recapDigest(ciphertext) !== record.hash) throw Error('The prepared media is damaged.');
    await upload(ciphertext, record.hash);
  });
  await finishStage(job, 'recipient-accepted', async () => {
    const { size } = await stat(join(job, blobName));
    await checkMediaAvailable(record.hash, size);
    await publish(record.inbox, record.recipientWrap);
  });
  // The sender copy and recipient alert can each succeed when the other
  // service is unavailable. A retry only repeats the unfinished stages.
  const results = await Promise.allSettled([
    finishStage(job, 'push-processed', () => notify({
      eventId: record.recipientWrap.id,
      recipientPubkey: record.recipient,
      messageType: 'creator_recap',
    })),
    finishStage(job, 'sender-accepted', () => publish(record.senderInbox, record.senderWrap)),
  ]);
  const failure = results.find((result) => result.status === 'rejected');
  if (failure) throw failure.reason;
}

export function deliveryAdapters({ signer, pushOrigin, pushToken, request = fetch }) {
  return {
    async upload(ciphertext, hash) {
      const authorization = await signer.signEvent({
        kind: 24242,
        created_at: now(),
        content: 'Upload encrypted recap',
        tags: [
          ['t', 'upload'],
          ['expiration', String(now() + 600)],
          ['size', String(ciphertext.length)],
          ['x', hash],
          ['server', 'media.divine.video'],
        ],
      });
      const response = await request(mediaOrigin + '/upload', {
        method: 'PUT',
        headers: {
          Authorization: 'Nostr ' + Buffer.from(JSON.stringify(authorization)).toString('base64'),
          'Content-Type': 'application/octet-stream',
        },
        body: ciphertext,
        signal: AbortSignal.timeout(120_000),
        redirect: 'error',
      });
      if (!response.ok) throw Error('Blossom rejected the upload (HTTP ' + response.status + ').');
      const descriptor = await response.json();
      if (descriptor.sha256 !== hash) throw Error('Blossom returned an unexpected media hash.');
    },
    async checkMediaAvailable(hash, size) {
      const served = await request(mediaOrigin + '/' + hash, {
        headers: { Range: 'bytes=0-0' },
        signal: AbortSignal.timeout(15_000),
        redirect: 'error',
      });
      try {
        const partial = served.status === 206 &&
          served.headers.get('content-range') === 'bytes 0-0/' + size;
        const full = served.status === 200 &&
          served.headers.get('content-length') === String(size);
        if (!partial && !full) {
          throw Error('The ciphertext is not ready at its Divine media URL.');
        }
      } finally {
        await served.body?.cancel();
      }
    },
    async publish(relays, event) {
      try {
        await Promise.any(relays.map(async (url) => {
          const relay = new Relay(url);
          // The library prints relay NOTICE text with the URL by default.
          relay.onnotice = () => {};
          // Publish waits for the NIP-01 OK for this exact event.
          try {
            await relay.connect();
            await relay.publish(event);
          } finally {
            relay.close();
          }
        }));
      } catch {
        throw Error('No approved inbox relay acknowledged the encrypted message.');
      }
    },
    async notify(payload) {
      const response = await request(new URL('/internal/v1/direct-message', pushOrigin), {
        method: 'POST',
        headers: {
          Authorization: 'Bearer ' + pushToken,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify(payload),
        signal: AbortSignal.timeout(30_000),
        redirect: 'error',
      });
      await response.body?.cancel();
      if (response.status !== 204) throw Error('Push processing failed (HTTP ' + response.status + ').');
    },
  };
}
