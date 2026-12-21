import { createPrivateKey, sign } from 'node:crypto';

/** 앱에 줄 Apple Music 개발자 토큰의 유효 시간. Apple 최대는 6개월이지만 짧게 둔다. */
export const TOKEN_LIFETIME_SECONDS = 12 * 60 * 60;

/** 만료까지 이만큼 남았으면 새로 만든다. (앱이 받아서 쓰는 동안 만료되지 않게) */
const RENEW_BEFORE_SECONDS = 60 * 60;

const b64url = (value) => Buffer.from(value).toString('base64url');

/**
 * MusicKit 개인 키(.p8)로 ES256 개발자 토큰(JWT)을 만든다.
 * https://developer.apple.com/documentation/applemusicapi/generating-developer-tokens
 */
export function createDeveloperToken({ privateKey, keyId, teamId, now = Date.now() }) {
  const iat = Math.floor(now / 1000);
  const exp = iat + TOKEN_LIFETIME_SECONDS;
  const header = b64url(JSON.stringify({ alg: 'ES256', kid: keyId }));
  const payload = b64url(JSON.stringify({ iss: teamId, iat, exp }));
  const signingInput = `${header}.${payload}`;
  // JWT의 ES256 서명은 DER이 아니라 r||s 64바이트(ieee-p1363)다.
  const signature = sign('sha256', Buffer.from(signingInput), {
    key: createPrivateKey(privateKey),
    dsaEncoding: 'ieee-p1363',
  });
  return { token: `${signingInput}.${b64url(signature)}`, expiresAt: exp * 1000 };
}

/** 한 서버 인스턴스 안에서 만든 토큰을 만료 1시간 전까지 다시 쓴다. */
export function tokenCache(create) {
  let cached = null;
  return (now = Date.now()) => {
    if (!cached || cached.expiresAt - now < RENEW_BEFORE_SECONDS * 1000) {
      cached = create(now);
    }
    return cached;
  };
}
