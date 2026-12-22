import assert from 'node:assert/strict';
import { test } from 'node:test';
import { alertText, sendToSlack, shouldAlert } from '../src/report_alert.js';

const open = { status: 'open' };
const done = { status: 'done' };

test('새 신고와 처리 뒤 다시 들어온 신고만 알린다', () => {
  assert.equal(shouldAlert(undefined, open), true);
  assert.equal(shouldAlert(done, open), true);
  assert.equal(shouldAlert(open, open), false);
  assert.equal(shouldAlert(open, done), false);
  assert.equal(shouldAlert(open, undefined), false);
});

test('종류·사유·확인 목표만 담고 uid와 적은 내용은 넣지 않는다', () => {
  const text = alertText({
    target: 'story', reason: 'sexual', reporterUid: 'reporter-uid',
    targetUid: 'target-uid', targetId: 'post1', detail: '적은 내용',
  }, { isProd: true });
  assert.equal(text, '🚨 새 신고: 이야기 / 성적인 내용\n확인 목표: 24시간 안');
  assert.match(alertText({ target: 'user', reason: 'spam' }, { isProd: false }), /^\[개발용\].*\n확인 목표: 3일 안$/);
});

test('잠깐의 장애는 다시 시도하게 던지고, 잘못된 주소는 false', async () => {
  const reply = (status) => async () => ({ ok: status === 200, status });
  assert.equal(await sendToSlack('https://example.com', 'x', reply(200)), true);
  assert.equal(await sendToSlack('https://example.com', 'x', reply(404)), false);
  await assert.rejects(sendToSlack('https://example.com', 'x', reply(503)));
  await assert.rejects(sendToSlack('https://example.com', 'x', reply(429)));
});
