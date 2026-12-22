// 신고 확인·조치. (reports.mjs가 쓰고, 테스트는 에뮬레이터로 한다)
//
// 신고 문서의 targetUid는 신고한 사람의 앱이 적은 값이라 그대로 믿지 않는다.
// 조치할 사람은 항상 실제 이야기의 작성자, 사용자 신고의 대상 ID, 채팅방 멤버에서 정한다.
import { FieldValue } from 'firebase-admin/firestore';

export const ACTIONS = ['dismiss', 'delete-story', 'warn', 'suspend', 'delete-account'];
const USER_ACTIONS = ['warn', 'suspend', 'delete-account'];
const BATCH = 400;

export async function openReports(db) {
  const snap = await db.collection('reports').where('status', '==', 'open').get();
  return snap.docs.sort((a, b) => a.data().createdAt.toMillis() - b.data().createdAt.toMillis());
}

/** 신고 한 건과 대상의 실제 내용을 읽는다. */
export async function loadCase(db, reportId, { uid, messages = 30 } = {}) {
  const report = await db.collection('reports').doc(reportId).get();
  if (!report.exists) throw new Error('그 신고가 없습니다.');
  const { target, targetId } = report.data();
  const result = { report, target, targetId, ownerUid: null, content: null, messages: [] };

  if (target === 'user') {
    result.ownerUid = targetId;
  } else if (target === 'story') {
    const story = await db.collection('stories').doc(targetId).get();
    if (story.exists) {
      result.content = story;
      result.ownerUid = story.data().authorUid;
    }
  } else {
    const room = await db.collection('chatRooms').doc(targetId).get();
    // 멤버가 아닌 사람이 방 ID만 적어 신고한 것이면 대화를 열어 보지 않는다.
    if (room.exists && room.data().member.includes(report.data().reporterUid)) {
      result.content = room;
      const recent = await room.ref.collection('messages')
        .orderBy('timestamp', 'desc').limit(messages).get();
      result.messages = recent.docs.reverse();
      if (uid) {
        if (!room.data().member.includes(uid)) throw new Error('--uid가 그 채팅방 멤버가 아닙니다.');
        result.ownerUid = uid;
      }
    }
  }
  if (uid && uid !== result.ownerUid) throw new Error('--uid는 대화 신고에서만, 그 방 멤버로 씁니다.');

  if (result.ownerUid) {
    result.owner = await db.collection('users').doc(result.ownerUid).get();
    result.history = (await db.collection('moderationLog')
      .where('targetUid', '==', result.ownerUid).get()).docs;
  }
  return result;
}

/** 조치가 이 신고에 맞는지 본다. 틀리면 던진다. */
export function checkActions(found, actions) {
  if (actions.length === 0) throw new Error('--action이 필요합니다.');
  const unknown = actions.filter((a) => !ACTIONS.includes(a));
  if (unknown.length > 0) throw new Error(`모르는 조치: ${unknown.join(', ')}`);
  if (found.report.data().status !== 'open') throw new Error('이미 처리한 신고입니다.');
  if (actions.includes('dismiss') && actions.length > 1) {
    throw new Error('dismiss(문제 없음)는 다른 조치와 같이 쓸 수 없습니다.');
  }
  if (actions.includes('delete-story') && !(found.target === 'story' && found.content)) {
    throw new Error('지울 이야기가 없습니다.');
  }
  if (actions.some((a) => USER_ACTIONS.includes(a)) && !found.ownerUid) {
    throw new Error('조치할 사람을 정할 수 없습니다. 대화 신고면 --uid로 멤버를 지정하세요.');
  }
}

/** 지우기 전에 남겨 둘 문서들. */
export async function docsToKeep(db, found, actions) {
  const docs = [];
  if (found.content) docs.push(found.content, ...found.messages);
  if (actions.includes('delete-account')) {
    const uid = found.ownerUid;
    const refs = ['users', 'privateProfiles', 'friendLists'].map((c) => db.collection(c).doc(uid));
    docs.push(...(await db.getAll(...refs)).filter((d) => d.exists));
    docs.push(...(await db.collection('stories').where('authorUid', '==', uid).get()).docs);
    docs.push(...(await refs[0].collection('playlist').get()).docs);
  }
  return [...new Map(docs.map((d) => [d.ref.path, d])).values()];
}

/** 조치를 실행하고 기록을 남긴 뒤, 같은 대상의 열린 신고를 모두 닫는다. 닫은 수를 돌려준다. */
export async function applyActions(db, auth, found, actions, note = '') {
  checkActions(found, actions);
  if (actions.includes('delete-story')) await found.content.ref.delete();
  if (actions.includes('suspend')) await setSuspended(auth, found.ownerUid, true);
  if (actions.includes('delete-account')) await deleteAccount(db, auth, found.ownerUid);

  const same = await db.collection('reports')
    .where('target', '==', found.target)
    .where('targetId', '==', found.targetId)
    .where('status', '==', 'open').get();
  // 신고자는 남기지 않는다. (탈퇴하면 신고 기록이 지워져야 해서)
  await db.collection('moderationLog').add({
    target: found.target,
    targetId: found.targetId,
    targetUid: found.ownerUid,
    reason: found.report.data().reason,
    actions,
    note,
    at: FieldValue.serverTimestamp(),
  });
  await inBatches(db, same.docs, (batch, doc) => batch.update(doc.ref, { status: 'done' }));
  return same.size;
}

export async function setSuspended(auth, uid, disabled) {
  await auth.updateUser(uid, { disabled });
  if (disabled) await auth.revokeRefreshTokens(uid);
}

/** 계정 삭제. 지우는 범위는 앱의 회원 탈퇴(firebase_auth_repository.dart _deleteUserData)와 같다. */
async function deleteAccount(db, auth, uid) {
  // 지우는 동안 새 글을 쓰지 못하게 먼저 막는다.
  const user = await auth.getUser(uid).catch((e) => {
    if (e.code === 'auth/user-not-found') return null;
    throw e;
  });
  if (user) await setSuspended(auth, uid, true);

  const userRef = db.collection('users').doc(uid);
  const stories = db.collection('stories');
  const liked = await stories.where('likedMember', 'array-contains', uid).get();
  await inBatches(db, liked.docs.filter((d) => d.data().authorUid !== uid), (batch, doc) =>
    batch.update(doc.ref, { likedMember: FieldValue.arrayRemove(uid), likeCount: FieldValue.increment(-1) }));
  const followed = await db.collection('friendLists').where('follower', 'array-contains', uid).get();
  await inBatches(db, followed.docs, (batch, doc) =>
    batch.update(doc.ref, { follower: FieldValue.arrayRemove(uid) }));

  const mine = await stories.where('authorUid', '==', uid).get();
  const playlist = await userRef.collection('playlist').get();
  const filed = await db.collection('reports').where('reporterUid', '==', uid).get();
  const names = await db.collection('usernames').where('uid', '==', uid).get();
  await inBatches(db, [...mine.docs, ...playlist.docs, ...filed.docs, ...names.docs],
    (batch, doc) => batch.delete(doc.ref));
  await inBatches(db, ['privateProfiles', 'friendLists', 'users'].map((c) => db.collection(c).doc(uid)),
    (batch, ref) => batch.delete(ref));
  if (user) await auth.deleteUser(uid);
}

async function inBatches(db, items, write) {
  for (let i = 0; i < items.length; i += BATCH) {
    const batch = db.batch();
    for (const item of items.slice(i, i + BATCH)) write(batch, item);
    await batch.commit();
  }
}
