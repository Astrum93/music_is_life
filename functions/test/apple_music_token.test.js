import assert from 'node:assert/strict';
import { generateKeyPairSync, verify } from 'node:crypto';
import { test } from 'node:test';
import {
  TOKEN_LIFETIME_SECONDS,
  createDeveloperToken,
  tokenCache,
} from '../src/apple_music_token.js';

// 테스트용으로 그 자리에서 만든 키 (실제 MusicKit 키가 아님)
const { privateKey, publicKey } = generateKeyPairSync('ec', { namedCurve: 'P-256' });
const pem = privateKey.export({ type: 'pkcs8', format: 'pem' });
const now = Date.UTC(2026, 11, 14, 0, 0, 0);

const decode = (part) => JSON.parse(Buffer.from(part, 'base64url').toString());

test('헤더·내용이 Apple 형식이고 서명이 맞다', () => {
  const { token, expiresAt } = createDeveloperToken({
    privateKey: pem, keyId: 'KEY1234567', teamId: 'TEAM123456', now,
  });
  const [h, p, s] = token.split('.');
  assert.deepEqual(decode(h), { alg: 'ES256', kid: 'KEY1234567' });
  assert.deepEqual(decode(p), {
    iss: 'TEAM123456', iat: now / 1000, exp: now / 1000 + TOKEN_LIFETIME_SECONDS,
  });
  assert.equal(expiresAt, now + TOKEN_LIFETIME_SECONDS * 1000);
  const ok = verify('sha256', Buffer.from(`${h}.${p}`),
    { key: publicKey, dsaEncoding: 'ieee-p1363' }, Buffer.from(s, 'base64url'));
  assert.ok(ok);
});

test('만료 1시간 전까지는 같은 토큰을 다시 쓰고, 그 뒤에는 새로 만든다', () => {
  let made = 0;
  const get = tokenCache((t) => { made++; return { token: `t${made}`, expiresAt: t + TOKEN_LIFETIME_SECONDS * 1000 }; });
  assert.equal(get(now).token, 't1');
  assert.equal(get(now + 10 * 60 * 60 * 1000).token, 't1');
  assert.equal(get(now + 11.5 * 60 * 60 * 1000).token, 't2');
});
