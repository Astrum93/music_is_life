import { setGlobalOptions } from 'firebase-functions/v2';
import { defineSecret, defineString } from 'firebase-functions/params';
import { HttpsError, onCall } from 'firebase-functions/v2/https';
import { createDeveloperToken, tokenCache } from './src/apple_music_token.js';

setGlobalOptions({ region: 'asia-northeast3', maxInstances: 5 });

// MusicKit 개인 키(.p8 내용)는 Secret Manager에만 둔다. Key ID·Team ID는 비밀이 아니다.
const appleMusicPrivateKey = defineSecret('APPLE_MUSIC_PRIVATE_KEY');
const appleMusicKeyId = defineString('APPLE_MUSIC_KEY_ID');
const appleMusicTeamId = defineString('APPLE_MUSIC_TEAM_ID');

let current;

/**
 * 로그인한 사용자에게 Apple Music API 개발자 토큰을 준다.
 * 앱은 이 토큰으로 Apple Music 카탈로그(한국 스토어)를 직접 검색한다.
 */
export const appleMusicToken = onCall({ secrets: [appleMusicPrivateKey] }, (request) => {
  if (!request.auth) {
    throw new HttpsError('unauthenticated', '로그인이 필요합니다.');
  }
  current ??= tokenCache((now) =>
    createDeveloperToken({
      privateKey: appleMusicPrivateKey.value(),
      keyId: appleMusicKeyId.value(),
      teamId: appleMusicTeamId.value(),
      now,
    }),
  );
  return current();
});
