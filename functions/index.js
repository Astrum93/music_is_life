import { setGlobalOptions } from 'firebase-functions/v2';
import { defineSecret, defineString } from 'firebase-functions/params';
import { onDocumentWritten } from 'firebase-functions/v2/firestore';
import { HttpsError, onCall } from 'firebase-functions/v2/https';
import { error } from 'firebase-functions/logger';
import { createDeveloperToken, tokenCache } from './src/apple_music_token.js';
import { alertText, sendToSlack, shouldAlert } from './src/report_alert.js';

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

// Slack Incoming Webhook 주소. 주소만 알면 누구나 글을 올릴 수 있어서 Secret Manager에 둔다.
const slackReportWebhookUrl = defineSecret('SLACK_REPORT_WEBHOOK_URL');

const isProd = process.env.GCLOUD_PROJECT === 'musicislife-naspace';

// 앱이 쓰는 데이터베이스 (앱의 FirebaseConfig.firestoreDatabaseId와 같다). 이름을 빼면 예전 (default)를 보게 된다.
const firestoreDatabase = isProd ? 'main' : 'seoul';

/** 신고가 새로 들어오면 운영자에게 Slack으로 알린다. (종류·사유만) */
export const reportAlert = onDocumentWritten(
  {
    database: firestoreDatabase,
    document: 'reports/{reportId}',
    secrets: [slackReportWebhookUrl],
    retry: true,
  },
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (!shouldAlert(before, after)) return;
    const sent = await sendToSlack(slackReportWebhookUrl.value(), alertText(after, { isProd }));
    if (!sent) error('신고 알림을 보내지 못함: Slack 웹훅 주소를 확인하세요.');
  },
);
