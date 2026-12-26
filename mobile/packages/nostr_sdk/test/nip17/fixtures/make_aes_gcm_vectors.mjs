// Writes aes_gcm.vectors.json: AES-256-GCM files encrypted by OpenSSL, which
// Node's crypto module uses. Run from this directory:
//
//   node make_aes_gcm_vectors.mjs > aes_gcm.vectors.json
//
// Every input is derived from a label, so the output is the same on each run.
//
// GCM turns a nonce that is not 12 bytes into its first counter block by
// hashing it, so where the 32-bit block counter starts looks random. Two
// vectors need it to start just below 2^32, so that it wraps inside the file.
// Their nonces are solved for: nonceFor() inverts that hash.
import crypto from 'node:crypto';

const BLOCK_BITS = 128n;
const REDUCTION = 0xe1n << 120n;
const ONE = 1n << 127n;

const toBigInt = (bytes) => BigInt(`0x${bytes.toString('hex')}`);
const toBlock = (value) =>
  Buffer.from(value.toString(16).padStart(32, '0'), 'hex');

// Multiplication in GF(2^128) as NIST SP 800-38D writes it (algorithm 1),
// where bit 0 is the leftmost bit of a block.
function multiply(x, y) {
  let product = 0n;
  let multiple = y;
  for (let bit = 0n; bit < BLOCK_BITS; bit++) {
    if ((x >> (BLOCK_BITS - 1n - bit)) & 1n) product ^= multiple;
    multiple = multiple & 1n ? (multiple >> 1n) ^ REDUCTION : multiple >> 1n;
  }
  return product;
}

function invert(x) {
  let result = ONE;
  let square = x;
  for (let exponent = (1n << BLOCK_BITS) - 2n; exponent > 0n; exponent >>= 1n) {
    if (exponent & 1n) result = multiply(result, square);
    square = multiply(square, square);
  }
  return result;
}

function encryptBlock(key, block) {
  const cipher = crypto.createCipheriv('aes-256-ecb', key, null);
  cipher.setAutoPadding(false);
  return Buffer.concat([cipher.update(block), cipher.final()]);
}

const hashKey = (key) => toBigInt(encryptBlock(key, Buffer.alloc(16)));

// The first counter block GCM derives from [nonce] under [key].
function preCounterBlock(key, nonce) {
  if (nonce.length === 12) {
    return Buffer.concat([nonce, Buffer.from([0, 0, 0, 1])]);
  }
  if (nonce.length !== 16) throw new Error('only 12- and 16-byte nonces');
  const h = hashKey(key);
  return toBlock(multiply(multiply(toBigInt(nonce), h) ^ 128n, h));
}

// The 16-byte nonce whose first counter block under [key] is [block].
function nonceFor(key, block) {
  const inverse = invert(hashKey(key));
  return toBlock(multiply(multiply(toBigInt(block), inverse) ^ 128n, inverse));
}

function encrypt(key, nonce, plaintext) {
  const cipher = crypto.createCipheriv('aes-256-gcm', key, nonce);
  const body = Buffer.concat([cipher.update(plaintext), cipher.final()]);
  return Buffer.concat([body, cipher.getAuthTag()]);
}

// Fails unless OpenSSL's keystream is AES of a counter whose low 32 bits step
// and wrap on their own, which is what the standard says.
function checkCounterIsStandard(key, nonce, plaintext, ciphertext) {
  const first = preCounterBlock(key, nonce);
  const low = first.readUInt32BE(12);
  for (let block = 0; block * 16 < plaintext.length; block++) {
    const counter = Buffer.from(first);
    counter.writeUInt32BE((low + 1 + block) % 2 ** 32, 12);
    const keystream = encryptBlock(key, counter);
    const end = Math.min(16, plaintext.length - block * 16);
    for (let i = 0; i < end; i++) {
      const at = block * 16 + i;
      if ((plaintext[at] ^ keystream[i]) !== ciphertext[at]) {
        throw new Error(`keystream differs in block ${block}`);
      }
    }
  }
}

// [length] bytes that depend only on [label].
function bytesFor(label, length) {
  const chunks = [];
  for (let i = 0; i * 32 < length; i++) {
    chunks.push(crypto.createHash('sha256').update(`${label}:${i}`).digest());
  }
  return Buffer.concat(chunks).subarray(0, length);
}

function vector({ name, description, nonce, plaintextLength }) {
  const key = bytesFor(`nip17 file test key ${name}`, 32);
  const plaintext = bytesFor(`nip17 file test plaintext ${name}`, plaintextLength);
  const nonceBytes = nonce(key);
  const ciphertext = encrypt(key, nonceBytes, plaintext);
  checkCounterIsStandard(key, nonceBytes, plaintext, ciphertext);
  return {
    name,
    description,
    key: key.toString('hex'),
    nonce: nonceBytes.toString('hex'),
    preCounterBlock: preCounterBlock(key, nonceBytes).toString('hex'),
    plaintext: plaintext.toString('hex'),
    ciphertext: ciphertext.toString('hex'),
  };
}

const randomNonce = (name, length) => () =>
  bytesFor(`nip17 file test nonce ${name}`, length);

// A nonce whose first counter block ends in [low], so the counter of the
// file's first block is [low] + 1.
const nonceStartingCounterAt = (name, low) => (key) => {
  const block = Buffer.concat([
    bytesFor(`nip17 file test counter ${name}`, 12),
    Buffer.alloc(4),
  ]);
  block.writeUInt32BE(low, 12);
  const nonce = nonceFor(key, block);
  if (!preCounterBlock(key, nonce).equals(block)) {
    throw new Error('the solved nonce does not give the counter block');
  }
  return nonce;
};

const vectors = [
  {
    name: 'nonce12',
    description: 'a 12-byte nonce',
    nonce: randomNonce('nonce12', 12),
    plaintextLength: 70,
  },
  {
    name: 'nonce16',
    description: 'a 16-byte nonce',
    nonce: randomNonce('nonce16', 16),
    plaintextLength: 70,
  },
  {
    name: 'counterWrapsInsideFile',
    description:
      "a 16-byte nonce whose block counter passes 2^32 at the file's third block",
    nonce: nonceStartingCounterAt('counterWrapsInsideFile', 0xfffffffd),
    plaintextLength: 70,
  },
  {
    name: 'counterWrapsBeforeFirstBlock',
    description:
      "a 16-byte nonce whose block counter passes 2^32 before the file's first block",
    nonce: nonceStartingCounterAt('counterWrapsBeforeFirstBlock', 0xffffffff),
    plaintextLength: 70,
  },
  {
    name: 'emptyFile',
    description: 'an empty file',
    nonce: randomNonce('emptyFile', 16),
    plaintextLength: 0,
  },
  {
    name: 'wholeBlocks',
    description: 'a file that ends on a block boundary',
    nonce: randomNonce('wholeBlocks', 12),
    plaintextLength: 32,
  },
].map(vector);

console.log(JSON.stringify({ vectors }, null, 2));
