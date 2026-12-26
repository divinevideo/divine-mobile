// ABOUTME: Tests the recap delivery wire format and retry sequencing.

import assert from 'node:assert/strict';
import { createDecipheriv, createHash } from 'node:crypto';
import { mkdtemp, readFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import test from 'node:test';
import { finalizeEvent, generateSecretKey, getPublicKey, nip44, verifyEvent } from 'nostr-tools';
import { unwrapEvent } from 'nostr-tools/nip59';
import { deliver, deliveryAdapters, prepareDelivery } from './delivery.mjs';

const senderKey = generateSecretKey();
const signer = {
  getPublicKey: async () => getPublicKey(senderKey),
  signEvent: async (event) => finalizeEvent(event, senderKey),
  nip44Encrypt: async (recipient, plaintext) =>
    nip44.v2.encrypt(plaintext, nip44.v2.utils.getConversationKey(senderKey, recipient)),
};
const recipientKey = generateSecretKey();
const recipient = getPublicKey(recipientKey);
const inbox = ['wss://inbox.example/'];
const senderInbox = ['wss://sender.example/'];
const mp4 = Buffer.from('synthetic recap bytes');
const hash = (bytes) => createHash('sha256').update(bytes).digest('hex');

async function fixture(t) {
  const directory = await mkdtemp(join(tmpdir(), 'recap-delivery-'));
  t.after(() => rm(directory, { recursive: true, force: true }));
  const job = join(directory, 'job');
  const input = { job, mp4, signer, recipient, inbox, senderInbox };
  return { job, input, prepared: await prepareDelivery(input) };
}

test('seals the private media key into a standard file message for each participant', async (t) => {
  const { job, prepared } = await fixture(t);
  const ciphertext = await readFile(join(job, 'recap.blob'));
  assert.notDeepEqual(ciphertext.subarray(0, mp4.length), mp4);
  assert.equal(prepared.hash, hash(ciphertext));
  assert.ok(verifyEvent(prepared.recipientWrap));
  assert.ok(verifyEvent(prepared.senderWrap));
  assert.deepEqual(prepared.recipientWrap.tags, [['p', recipient]]);
  const message = unwrapEvent(prepared.recipientWrap, recipientKey);
  assert.deepEqual(message, unwrapEvent(prepared.senderWrap, senderKey));
  assert.equal(message.kind, 15);
  assert.equal(message.pubkey, getPublicKey(senderKey));
  assert.equal(message.content, `https://media.divine.video/${hash(ciphertext)}`);
  const tags = Object.fromEntries(message.tags);
  assert.equal(tags.p, recipient);
  assert.equal(tags.t, 'yearinreview');
  assert.equal(tags['file-type'], 'video/mp4');
  assert.equal(tags['encryption-algorithm'], 'aes-gcm');
  assert.equal(tags.ox, hash(mp4));
  assert.equal(tags.size, String(ciphertext.length));
  const decrypt = createDecipheriv(
    'aes-256-gcm',
    Buffer.from(tags['decryption-key'], 'hex'),
    Buffer.from(tags['decryption-nonce'], 'hex'),
  );
  decrypt.setAuthTag(ciphertext.subarray(-16));
  assert.deepEqual(
    Buffer.concat([decrypt.update(ciphertext.subarray(0, -16)), decrypt.final()]),
    mp4,
  );

  const saved = await readFile(join(job, 'delivery.json'), 'utf8');
  assert.ok(!saved.includes(tags['decryption-key']));
  assert.ok(!saved.includes(tags['decryption-nonce']));
});

test('reuses one prepared gift wrap and retries only the incomplete stages', async (t) => {
  const { job, input, prepared } = await fixture(t);
  const calls = [];
  let relayUnavailable = true;
  let pushUnavailable = true;
  let senderUnavailable = true;
  const adapters = {
    upload: async () => calls.push('upload'),
    checkMediaAvailable: async () => {},
    publish: async (relays, event) => {
      calls.push(event.id);
      if (event.id === prepared.recipientWrap.id && relayUnavailable) throw Error('relay down');
      if (relays[0] === senderInbox[0] && senderUnavailable) throw Error('sender relay down');
    },
    notify: async (body) => {
      calls.push(body);
      if (pushUnavailable) throw Error('push down');
    },
  };
  const push = {
    eventId: prepared.recipientWrap.id,
    recipientPubkey: recipient,
    messageType: 'creator_recap',
  };
  await assert.rejects(deliver(job, prepared, adapters), /relay down/);
  assert.deepEqual(calls, ['upload', prepared.recipientWrap.id]);
  relayUnavailable = false;
  const retry = await prepareDelivery({
    ...input,
    inbox: ['wss://new-inbox.example/'],
    signer: {
      getPublicKey: signer.getPublicKey,
      signEvent: async () => assert.fail('retry must use the saved gift wraps'),
    },
  });
  assert.deepEqual(retry.inbox, ['wss://new-inbox.example/']);
  assert.equal(retry.recipientWrap.id, prepared.recipientWrap.id);
  assert.equal(retry.senderWrap.id, prepared.senderWrap.id);
  await assert.rejects(deliver(job, retry, adapters), /push down/);
  pushUnavailable = false;
  await assert.rejects(deliver(job, retry, adapters), /sender relay down/);
  senderUnavailable = false;
  await deliver(job, retry, adapters);
  await deliver(job, retry, adapters);
  assert.equal(calls.filter((call) => call === 'upload').length, 1);
  assert.equal(calls.filter((call) => call === prepared.recipientWrap.id).length, 2);
  assert.equal(calls.filter((call) => call === prepared.senderWrap.id).length, 3);
  assert.deepEqual(calls.filter((call) => typeof call === 'object'), [push, push]);

});

test('refuses to reuse a delivery job with a different input or recipient', async (t) => {
  const { input } = await fixture(t);
  await assert.rejects(prepareDelivery({ ...input, mp4: Buffer.from('changed') }), /different recap/);
  await assert.rejects(prepareDelivery({ ...input, recipient: getPublicKey(generateSecretKey()) }), /different recap/);
});

test('uploads ciphertext to Divine and asks the internal push hook about the recipient wrap only', async (t) => {
  const { job, prepared } = await fixture(t);
  const calls = [];
  const adapters = deliveryAdapters({
    signer,
    pushOrigin: 'https://push.example/',
    pushToken: 'test-token',
    request: async (url, options) => {
      calls.push([String(url), options]);
      if (options.method === 'PUT') {
        return Response.json({ sha256: prepared.hash });
      }
      if (options.method === 'POST') return new Response(null, { status: 204 });
      const size = mp4.length + 16;
      return new Response('x', { status: 206, headers: { 'Content-Range': 'bytes 0-0/' + size } });
    },
  });
  await deliver(job, prepared, { ...adapters, publish: async () => {} });

  const [[uploadUrl, upload], [mediaUrl], [pushUrl, push]] = calls;
  assert.equal(uploadUrl, 'https://media.divine.video/upload');
  assert.equal(upload.headers['Content-Type'], 'application/octet-stream');
  assert.equal(hash(upload.body), prepared.hash);
  const [, token] = upload.headers.Authorization.split(' ');
  const authorization = JSON.parse(Buffer.from(token, 'base64').toString('utf8'));
  assert.ok(verifyEvent(authorization));
  assert.equal(authorization.kind, 24242);
  assert.equal(Object.fromEntries(authorization.tags).x, prepared.hash);
  assert.equal(mediaUrl, 'https://media.divine.video/' + prepared.hash);
  assert.equal(pushUrl, 'https://push.example/internal/v1/direct-message');
  assert.deepEqual(JSON.parse(push.body), {
    eventId: prepared.recipientWrap.id,
    recipientPubkey: recipient,
    messageType: 'creator_recap',
  });
});

test('checks media again before retrying a pending recipient publish', async (t) => {
  const { job, prepared } = await fixture(t);
  const calls = [];
  let relayAvailable = false;
  let mediaAvailable = true;
  const adapters = deliveryAdapters({
    signer,
    pushOrigin: 'https://push.example/',
    pushToken: 'test-token',
    request: async (_, options) => {
      if (options.method === 'PUT') {
        calls.push('upload');
        return Response.json({ sha256: prepared.hash });
      }
      if (options.method === 'POST') {
        calls.push('notify');
        return new Response(null, { status: 204 });
      }
      calls.push('check media');
      if (!mediaAvailable) return new Response(null, { status: 404 });
      return new Response('x', {
        status: 206,
        headers: { 'Content-Range': 'bytes 0-0/' + (mp4.length + 16) },
      });
    },
  });
  const publish = async (relays) => {
    calls.push(relays[0] === inbox[0] ? 'recipient' : 'sender');
    if (!relayAvailable) throw Error('relay unavailable');
  };

  await assert.rejects(deliver(job, prepared, { ...adapters, publish }), /relay unavailable/);
  assert.deepEqual(calls, ['upload', 'check media', 'recipient']);

  calls.length = 0;
  relayAvailable = true;
  mediaAvailable = false;
  await assert.rejects(deliver(job, prepared, { ...adapters, publish }), /ciphertext is not ready/);
  assert.deepEqual(calls, ['check media']);

  calls.length = 0;
  mediaAvailable = true;
  await deliver(job, prepared, { ...adapters, publish });
  assert.deepEqual(calls.slice(0, 2), ['check media', 'recipient']);
  assert.deepEqual(calls.slice(2).sort(), ['notify', 'sender']);
});
