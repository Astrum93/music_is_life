// 신고 조치 테스트. 실행: cd tool/firestore && npm test (에뮬레이터 전용, 운영 데이터와 무관)
import assert from 'node:assert/strict';
import { beforeEach, test } from 'node:test';
import { initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore, Timestamp } from 'firebase-admin/firestore';
import {
  applyActions, checkActions, docsToKeep, loadCase, openReports,
} from '../lib/moderation.mjs';

// 에뮬레이터가 아니면 절대 돌리지 않는다. (beforeEach가 데이터를 지운다)
assert.ok(process.env.FIRESTORE_EMULATOR_HOST && process.env.FIREBASE_AUTH_EMULATOR_HOST);
const projectId = 'demo-music-is-life';
initializeApp({ projectId });
const db = getFirestore();
const auth = getAuth();

const report = (reporterUid, target, targetId, extra = {}) =>
  db.doc(`reports/${reporterUid}_${target}_${targetId}`).set({
    reporterUid, target, targetId, targetUid: null, reason: 'spam', detail: '',
    status: 'open', createdAt: Timestamp.now(), ...extra,
  });
const exists = async (path) => (await db.doc(path).get()).exists;

beforeEach(async () => {
  for (const c of await db.listCollections()) await db.recursiveDelete(c);
  await auth.deleteUsers((await auth.listUsers()).users.map((u) => u.uid));
  for (const uid of ['alice', 'bob', 'eve']) {
    await auth.createUser({ uid, email: `${uid}@example.com` });
    await db.doc(`users/${uid}`).set({ uid, userName: uid });
    await db.doc(`usernames/${uid}`).set({ uid });
    await db.doc(`privateProfiles/${uid}`).set({ email: `${uid}@example.com` });
    await db.doc(`friendLists/${uid}`).set({ follower: [], following: [] });
  }
  await db.doc('stories/bobs').set({ authorUid: 'bob', title: '글', likedMember: ['alice'], likeCount: 1 });
  await db.doc('stories/alices').set({ authorUid: 'alice', title: '글', likedMember: ['bob', 'eve'], likeCount: 2 });
  await db.doc('friendLists/alice').set({ follower: ['bob'], following: [] });
  await db.doc('users/bob/playlist/t1').set({ title: '곡' });
  await db.doc('chatRooms/room').set({ member: ['alice', 'bob'], chatName: '방' });
  await db.doc('chatRooms/room/messages/m1').set({ sender: 'bob', text: '안녕', timestamp: Timestamp.now() });
});

test('이야기를 지우고 같은 이야기의 신고를 모두 닫는다', async () => {
  await report('alice', 'story', 'bobs');
  await report('eve', 'story', 'bobs');
  await report('eve', 'story', 'alices');
  const found = await loadCase(db, 'alice_story_bobs');
  assert.deepEqual((await docsToKeep(db, found, ['delete-story'])).map((d) => d.ref.path), ['stories/bobs']);
  assert.equal(await applyActions(db, auth, found, ['delete-story', 'warn'], '메모'), 2);
  assert.equal(await exists('stories/bobs'), false);
  assert.deepEqual((await openReports(db)).map((d) => d.id), ['eve_story_alices']);
  const log = (await db.collection('moderationLog').get()).docs[0].data();
  assert.equal(log.targetUid, 'bob');
  assert.deepEqual(log.actions, ['delete-story', 'warn']);
  assert.ok(!JSON.stringify(log).includes('alice'), '신고자를 기록에 남기지 않는다');
});

test('신고에 적힌 targetUid를 믿지 않고 실제 작성자를 정지한다', async () => {
  await report('alice', 'story', 'bobs', { targetUid: 'eve' });
  await applyActions(db, auth, await loadCase(db, 'alice_story_bobs'), ['suspend']);
  assert.equal((await auth.getUser('bob')).disabled, true);
  assert.equal((await auth.getUser('eve')).disabled, false);
});

test('대화 신고는 멤버가 신고한 방만 열고, 조치할 멤버를 지정해야 한다', async () => {
  await report('alice', 'chat', 'room');
  await report('eve', 'chat', 'room');
  assert.equal((await loadCase(db, 'eve_chat_room')).messages.length, 0);
  const found = await loadCase(db, 'alice_chat_room');
  assert.equal(found.messages.length, 1);
  assert.throws(() => checkActions(found, ['suspend']), /--uid/);
  await assert.rejects(loadCase(db, 'alice_chat_room', { uid: 'eve' }), /멤버/);
  checkActions(await loadCase(db, 'alice_chat_room', { uid: 'bob' }), ['suspend']);
});

test('계정 삭제는 그 사람 데이터만 지우고 공감 수·팔로워를 맞춘다', async () => {
  await report('alice', 'user', 'bob');
  await report('bob', 'user', 'alice');
  await applyActions(db, auth, await loadCase(db, 'alice_user_bob'), ['delete-account']);
  for (const p of ['users/bob', 'users/bob/playlist/t1', 'usernames/bob', 'privateProfiles/bob',
    'friendLists/bob', 'stories/bobs', 'reports/bob_user_alice']) {
    assert.equal(await exists(p), false, p);
  }
  await assert.rejects(auth.getUser('bob'));
  assert.deepEqual((await db.doc('stories/alices').get()).data(),
    { authorUid: 'alice', title: '글', likedMember: ['eve'], likeCount: 1 });
  assert.deepEqual((await db.doc('friendLists/alice').get()).data().follower, []);
  assert.equal(await exists('users/alice'), true);
  assert.equal(await exists('chatRooms/room/messages/m1'), true);
});

test('맞지 않는 조치와 이미 처리한 신고는 거절한다', async () => {
  await report('alice', 'user', 'bob');
  const found = await loadCase(db, 'alice_user_bob');
  assert.throws(() => checkActions(found, []));
  assert.throws(() => checkActions(found, ['ban']));
  assert.throws(() => checkActions(found, ['dismiss', 'warn']));
  assert.throws(() => checkActions(found, ['delete-story']));
  await applyActions(db, auth, found, ['dismiss']);
  assert.throws(() => checkActions({ ...found, report: { data: () => ({ status: 'done' }) } }, ['warn']));
  const again = await loadCase(db, 'alice_user_bob');
  assert.throws(() => checkActions(again, ['warn']), /이미/);
});
