// Firestore 보안 규칙 테스트. 앱이 실제로 하는 읽기/쓰기를 그대로 흉내 낸다.
// 실행: cd tool/rules-test && npm test   (에뮬레이터에서만 실행, 운영 데이터와 무관)
import { before, after, beforeEach, describe, test } from 'node:test';
import { readFileSync } from 'node:fs';
import {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} from '@firebase/rules-unit-testing';
import {
  doc, getDoc, getDocs, setDoc, updateDoc, deleteDoc, collection, query, where,
  arrayUnion, arrayRemove, writeBatch, serverTimestamp, runTransaction, Timestamp, increment,
} from 'firebase/firestore';

let env;
const ALICE = 'alice-uid';
const BOB = 'bob-uid';
const EVE = 'eve-uid';

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-music-is-life',
    firestore: { rules: readFileSync(new URL('../../firebase/firestore.rules', import.meta.url), 'utf8') },
  });
});
after(() => env.cleanup());

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'users', ALICE), { uid: ALICE, userName: 'alice', userProfileInfo: '', storyCount: 1, firstStoryAt: Timestamp.fromDate(new Date(2026, 0, 1)) });
    await setDoc(doc(db, 'users', BOB), { uid: BOB, userName: 'bob', userProfileInfo: '' });
    await setDoc(doc(db, 'friendLists', ALICE), { friends: [], follower: [], following: [] });
    await setDoc(doc(db, 'friendLists', BOB), { friends: [], follower: [], following: [] });
    await setDoc(doc(db, 'stories', 'post1'), { authorUid: ALICE, name: 'alice', title: '글', likedMember: [], likeCount: 0, storyNumber: 1, time: Timestamp.fromDate(new Date(2026, 0, 1)) });
    await setDoc(doc(db, 'usernames', 'alice'), { uid: ALICE });
    await setDoc(doc(db, 'chatRooms', 'chat1'), { member: [ALICE, BOB], memberNames: {}, likedMember: [], chatName: '방' });
    await setDoc(doc(db, 'chatRooms', 'chat1', 'messages', 'm1'), { sender: ALICE, senderName: 'alice', text: 'hi' });
  });
});

const as = (uid) => env.authenticatedContext(uid).firestore();
const anon = () => env.unauthenticatedContext().firestore();

describe('공통', () => {
  test('로그인하지 않으면 아무것도 읽을 수 없다', async () => {
    await assertFails(getDoc(doc(anon(), 'users', ALICE)));
    await assertFails(getDocs(collection(anon(), 'stories')));
  });
});

describe('users', () => {
  test('로그인하면 모든 프로필을 읽을 수 있다 (검색·홈)', async () => {
    await assertSucceeds(getDocs(collection(as(BOB), 'users')));
  });

  test('회원가입: 내 uid 문서를 만들 수 있다 (users + friendLists 배치)', async () => {
    const db = as(EVE);
    const batch = writeBatch(db);
    batch.set(doc(db, 'users', EVE), { uid: EVE, userName: 'eve' });
    batch.set(doc(db, 'friendLists', EVE), { friends: [], follower: [], following: [] });
    batch.set(doc(db, 'privateProfiles', EVE), { email: 'eve@example.com', phoneNumber: '010-0000-0000' });
    await assertSucceeds(batch.commit());
  });

  test('공개 프로필에 메일·전화번호를 넣을 수 없다', async () => {
    await assertFails(setDoc(doc(as(EVE), 'users', EVE), { uid: EVE, userName: 'eve', userMail: 'eve@example.com' }));
    await assertFails(updateDoc(doc(as(ALICE), 'users', ALICE), { userPhoneNumber: '010-1111-2222' }));
  });

  test('회원가입: 다른 uid로는 만들 수 없다', async () => {
    await assertFails(setDoc(doc(as(EVE), 'users', 'someone-else'), { uid: 'someone-else', userName: 'x' }));
  });

  test('회원가입 전 이름 중복 확인 쿼리를 할 수 있다', async () => {
    await assertSucceeds(getDocs(query(collection(as(EVE), 'users'), where('userName', '==', 'alice'))));
  });

  test('내 프로필 소개를 수정할 수 있다', async () => {
    await assertSucceeds(updateDoc(doc(as(ALICE), 'users', ALICE), { userProfileInfo: '안녕' }));
  });

  test('다른 사람 프로필은 수정할 수 없다', async () => {
    await assertFails(updateDoc(doc(as(BOB), 'users', ALICE), { userProfileInfo: '해킹' }));
  });

  test('내 문서의 uid 필드를 바꿀 수 없다', async () => {
    await assertFails(updateDoc(doc(as(ALICE), 'users', ALICE), { uid: BOB }));
  });

  test('회원 탈퇴: 내 프로필은 지울 수 있고, 남의 프로필은 지울 수 없다', async () => {
    await assertFails(deleteDoc(doc(as(BOB), 'users', ALICE)));
    await assertSucceeds(deleteDoc(doc(as(ALICE), 'users', ALICE)));
  });

  test('내 플레이리스트에 곡을 추가·삭제할 수 있고, 남의 것은 안 된다', async () => {
    await assertSucceeds(setDoc(doc(as(ALICE), 'users', ALICE, 'playlist', 'song'), { trackName: 'song' }));
    await assertSucceeds(deleteDoc(doc(as(ALICE), 'users', ALICE, 'playlist', 'song')));
    await assertFails(setDoc(doc(as(BOB), 'users', ALICE, 'playlist', 'song'), { trackName: 'song' }));
  });
});

describe('privateProfiles', () => {
  test('내 비공개 정보는 읽고 쓸 수 있다', async () => {
    await assertSucceeds(setDoc(doc(as(ALICE), 'privateProfiles', ALICE), { email: 'a@example.com' }));
    await assertSucceeds(getDoc(doc(as(ALICE), 'privateProfiles', ALICE)));
  });

  test('남의 비공개 정보는 읽을 수도 쓸 수도 없다', async () => {
    await env.withSecurityRulesDisabled((ctx) =>
      setDoc(doc(ctx.firestore(), 'privateProfiles', ALICE), { email: 'a@example.com' }));
    await assertFails(getDoc(doc(as(BOB), 'privateProfiles', ALICE)));
    await assertFails(getDocs(collection(as(BOB), 'privateProfiles')));
    await assertFails(setDoc(doc(as(BOB), 'privateProfiles', ALICE), { email: 'hack@example.com' }));
  });
});

describe('회원 탈퇴', () => {
  test('내 비공개 정보·친구 문서는 지울 수 있고, 남의 것은 지울 수 없다', async () => {
    await env.withSecurityRulesDisabled((ctx) => setDoc(doc(ctx.firestore(), 'privateProfiles', ALICE), { email: 'a@example.com' }));
    await assertFails(deleteDoc(doc(as(BOB), 'privateProfiles', ALICE)));
    await assertFails(deleteDoc(doc(as(BOB), 'friendLists', ALICE)));
    await assertSucceeds(deleteDoc(doc(as(ALICE), 'privateProfiles', ALICE)));
    await assertSucceeds(deleteDoc(doc(as(ALICE), 'friendLists', ALICE)));
  });

  test('앱이 하는 순서대로 탈퇴 데이터를 지울 수 있다 (울림 취소 → 팔로우 정리 → 이야기·닉네임·문서 삭제)', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'stories', 'bobpost'), { authorUid: BOB, name: 'bob', title: '글', likedMember: [ALICE], likeCount: 1, storyNumber: 1, time: Timestamp.fromDate(new Date(2026, 0, 1)) });
      await setDoc(doc(db, 'friendLists', ALICE), { friends: [], follower: [], following: [BOB] });
      await setDoc(doc(db, 'friendLists', BOB), { friends: [], follower: [ALICE], following: [] });
      await setDoc(doc(db, 'users', ALICE, 'playlist', 't1'), { name: '곡' });
      await setDoc(doc(db, 'privateProfiles', ALICE), { email: 'a@example.com' });
    });
    const db = as(ALICE);
    await assertSucceeds(updateDoc(doc(db, 'stories', 'bobpost'), { likedMember: arrayRemove(ALICE), likeCount: increment(-1) }));
    await assertSucceeds(updateDoc(doc(db, 'friendLists', BOB), { follower: arrayRemove(ALICE) }));
    const batch = writeBatch(db);
    batch.delete(doc(db, 'stories', 'post1'));
    batch.delete(doc(db, 'users', ALICE, 'playlist', 't1'));
    await assertSucceeds(batch.commit());
    await assertSucceeds(deleteDoc(doc(db, 'usernames', 'alice')));
    await assertSucceeds(deleteDoc(doc(db, 'privateProfiles', ALICE)));
    await assertSucceeds(deleteDoc(doc(db, 'friendLists', ALICE)));
    await assertSucceeds(deleteDoc(doc(db, 'users', ALICE)));
  });

  test('탈퇴할 때도 남의 이야기·채팅방·메시지는 지울 수 없다', async () => {
    await assertFails(deleteDoc(doc(as(BOB), 'stories', 'post1')));
    await assertFails(deleteDoc(doc(as(ALICE), 'chatRooms', 'chat1')));
    await assertFails(deleteDoc(doc(as(ALICE), 'chatRooms', 'chat1', 'messages', 'm1')));
  });
});

describe('friendLists', () => {
  test('팔로우: 상대 follower에 내 uid 추가 + 내 following에 상대 추가', async () => {
    const db = as(BOB);
    await assertSucceeds(updateDoc(doc(db, 'friendLists', ALICE), { follower: arrayUnion(BOB) }));
    await assertSucceeds(updateDoc(doc(db, 'friendLists', BOB), { following: arrayUnion(ALICE) }));
  });

  test('팔로우를 batch로 한 번에 처리할 수 있다 (앱의 실제 방식)', async () => {
    const db = as(BOB);
    const batch = writeBatch(db);
    batch.update(doc(db, 'friendLists', ALICE), { follower: arrayUnion(BOB) });
    batch.update(doc(db, 'friendLists', BOB), { following: arrayUnion(ALICE) });
    await assertSucceeds(batch.commit());
  });

  test('언팔로우: 상대 follower에서 내 uid 제거', async () => {
    await env.withSecurityRulesDisabled((ctx) =>
      updateDoc(doc(ctx.firestore(), 'friendLists', ALICE), { follower: [BOB] }));
    await assertSucceeds(updateDoc(doc(as(BOB), 'friendLists', ALICE), { follower: arrayRemove(BOB) }));
  });

  test('남의 follower에 다른 사람 uid를 넣을 수 없다', async () => {
    await assertFails(updateDoc(doc(as(BOB), 'friendLists', ALICE), { follower: arrayUnion(EVE) }));
  });

  test('남의 follower를 통째로 지울 수 없다', async () => {
    await env.withSecurityRulesDisabled((ctx) =>
      updateDoc(doc(ctx.firestore(), 'friendLists', ALICE), { follower: [BOB, EVE] }));
    await assertFails(updateDoc(doc(as(BOB), 'friendLists', ALICE), { follower: [] }));
  });

  test('남의 friends/following은 바꿀 수 없다', async () => {
    await assertFails(updateDoc(doc(as(BOB), 'friendLists', ALICE), { friends: arrayUnion(BOB) }));
    await assertFails(updateDoc(doc(as(BOB), 'friendLists', ALICE), { following: arrayUnion(BOB) }));
  });

  test('친구 추가: 내 friends에 상대 uid 추가', async () => {
    await assertSucceeds(updateDoc(doc(as(ALICE), 'friendLists', ALICE), { friends: arrayUnion(BOB) }));
  });
});

describe('stories', () => {
  // 앱처럼 게시물과 작성자 기록(storyCount·firstStoryAt)을 한 번에 쓴다.
  const post = (uid, data, { storyNumber = 1, storyCount = storyNumber, first = true, record = {} } = {}) => {
    const db = as(uid);
    const batch = writeBatch(db);
    batch.set(doc(db, 'stories', 'new'), { likedMember: [], likeCount: 0, storyNumber, time: serverTimestamp(), ...data });
    batch.update(doc(db, 'users', uid), { storyCount, ...(first ? { firstStoryAt: serverTimestamp() } : {}), ...record });
    return batch.commit();
  };

  test('내 이름(authorUid)으로 게시물을 쓸 수 있다', async () => {
    await assertSucceeds(post(BOB, { authorUid: BOB, name: 'bob' }));
  });

  test('다른 사람 이름으로 게시물을 쓸 수 없다', async () => {
    await assertFails(post(BOB, { authorUid: ALICE, name: 'alice' }));
  });

  test('작성 시간은 서버 시간만 받는다 (기기 시계·빈 값 거부)', async () => {
    await assertFails(post(BOB, { authorUid: BOB, name: 'bob', time: Timestamp.fromDate(new Date(2020, 0, 1)) }));
    await assertFails(post(BOB, { authorUid: BOB, name: 'bob', time: null }));
  });

  test('몇 번째 이야기는 작성자 기록의 다음 번호여야 하고, 기록도 같이 늘려야 한다', async () => {
    // alice는 이미 이야기 1개 → 다음은 2번째
    await assertSucceeds(post(ALICE, { authorUid: ALICE, name: 'alice' }, { storyNumber: 2, first: false }));
  });

  test('순번을 건너뛰거나, 기록을 늘리지 않거나, 공감을 미리 채워 쓸 수 없다', async () => {
    await assertFails(post(BOB, { authorUid: BOB, name: 'bob' }, { storyNumber: 5 }));
    await assertFails(post(BOB, { authorUid: BOB, name: 'bob' }, { storyNumber: 1, storyCount: 0 }));
    await assertFails(post(BOB, { authorUid: BOB, name: 'bob', likedMember: [EVE], likeCount: 1 }));
  });

  test('작성자 기록: 이야기 수를 한 번에 여러 개 늘리거나, 첫 이야기 날짜를 바꿀 수 없다', async () => {
    await assertFails(updateDoc(doc(as(ALICE), 'users', ALICE), { storyCount: 10 }));
    await assertFails(updateDoc(doc(as(ALICE), 'users', ALICE), { firstStoryAt: serverTimestamp() }));
    await assertSucceeds(updateDoc(doc(as(ALICE), 'users', ALICE), { userProfileInfo: '안녕' }));
  });

  test('레코드 칭호: 이야기를 쓸 때 기록한 날을 하루 늘리거나 새 Vol이면 1부터 센다', async () => {
    // alice는 칭호 기록이 아직 없음(Vol 0) → 이번 Vol 첫 기록
    await assertSucceeds(post(ALICE, { authorUid: ALICE, name: 'alice' }, {
      storyNumber: 2, first: false,
      record: { recordVolume: 1, recordDays: 1, lastRecordAt: serverTimestamp() },
    }));
  });

  test('레코드 칭호: 기록한 날을 한 번에 여러 날 늘리거나, 마지막 기록 시간을 기기 시계로 쓸 수 없다', async () => {
    await assertFails(post(ALICE, { authorUid: ALICE, name: 'alice' }, {
      storyNumber: 2, first: false,
      record: { recordVolume: 1, recordDays: 5, lastRecordAt: serverTimestamp() },
    }));
    await assertFails(post(ALICE, { authorUid: ALICE, name: 'alice' }, {
      storyNumber: 2, first: false,
      record: { recordVolume: 1, recordDays: 1, lastRecordAt: Timestamp.fromDate(new Date(2026, 0, 1)) },
    }));
  });

  test('레코드 칭호: 이야기를 쓰지 않고 기록한 날만 바꿀 수 없다', async () => {
    await assertFails(updateDoc(doc(as(ALICE), 'users', ALICE), { recordVolume: 1, recordDays: 365, lastRecordAt: serverTimestamp() }));
  });

  test('작성자도 작성 시간은 바꿀 수 없다', async () => {
    await assertSucceeds(updateDoc(doc(as(ALICE), 'stories', 'post1'), { title: '고친 글' }));
    await assertFails(updateDoc(doc(as(ALICE), 'stories', 'post1'), { time: serverTimestamp() }));
  });

  test('좋아요: 남의 게시물에 내 uid를 추가·제거하고, 공감 수도 그만큼만 바꾼다', async () => {
    const ref = doc(as(BOB), 'stories', 'post1');
    await assertSucceeds(updateDoc(ref, { likedMember: arrayUnion(BOB), likeCount: increment(1) }));
    await assertSucceeds(updateDoc(ref, { likedMember: arrayRemove(BOB), likeCount: increment(-1) }));
  });

  test('이미 누른 울림에 또 +1을 보내면(상태가 어긋난 쓰기) 거절한다', async () => {
    const ref = doc(as(BOB), 'stories', 'post1');
    await assertSucceeds(updateDoc(ref, { likedMember: arrayUnion(BOB), likeCount: increment(1) }));
    await assertFails(updateDoc(ref, { likedMember: arrayUnion(BOB), likeCount: increment(1) }));
  });

  test('공감 수를 함께 바꾸지 않거나, 더 크게 바꿀 수 없다', async () => {
    const ref = doc(as(BOB), 'stories', 'post1');
    await assertFails(updateDoc(ref, { likedMember: arrayUnion(BOB) }));
    await assertFails(updateDoc(ref, { likedMember: arrayUnion(BOB), likeCount: increment(100) }));
    await assertFails(updateDoc(ref, { likeCount: increment(1) }));
  });

  test('작성자도 자기 글에 좋아요를 누를 수 있다', async () => {
    await assertSucceeds(updateDoc(doc(as(ALICE), 'stories', 'post1'), { likedMember: arrayUnion(ALICE), likeCount: increment(1) }));
  });

  test('작성자도 순번과 공감 수는 직접 바꿀 수 없다', async () => {
    await assertFails(updateDoc(doc(as(ALICE), 'stories', 'post1'), { storyNumber: 99 }));
    await assertFails(updateDoc(doc(as(ALICE), 'stories', 'post1'), { likeCount: 1000 }));
  });

  test('남의 게시물 내용·작성자는 바꿀 수 없고, 남의 uid로 좋아요도 안 된다', async () => {
    const ref = doc(as(BOB), 'stories', 'post1');
    await assertFails(updateDoc(ref, { title: '해킹' }));
    await assertFails(updateDoc(ref, { authorUid: BOB }));
    await assertFails(updateDoc(ref, { likedMember: arrayUnion(EVE), likeCount: increment(1) }));
  });

  test('작성자는 작성자를 바꿀 수 없다', async () => {
    await assertFails(updateDoc(doc(as(ALICE), 'stories', 'post1'), { authorUid: BOB }));
  });

  test('게시물 삭제는 작성자만 가능하다', async () => {
    await assertFails(deleteDoc(doc(as(BOB), 'stories', 'post1')));
    await assertSucceeds(deleteDoc(doc(as(ALICE), 'stories', 'post1')));
  });
});

describe('chatRooms', () => {
  test('메신저 목록: member에 내 uid가 있는 방만 쿼리할 수 있다', async () => {
    await assertSucceeds(getDocs(query(collection(as(BOB), 'chatRooms'), where('member', 'array-contains', BOB))));
  });

  test('멤버가 아니면 채팅방을 읽을 수 없다', async () => {
    await assertFails(getDoc(doc(as(EVE), 'chatRooms', 'chat1')));
    await assertFails(getDocs(collection(as(EVE), 'chatRooms')));
  });

  test('채팅방 생성: 내가 멤버에 포함돼야 한다', async () => {
    await assertSucceeds(setDoc(doc(as(EVE), 'chatRooms', 'new'), { member: [EVE, ALICE], likedMember: [], managerUid: EVE, createdAt: serverTimestamp() }));
    await assertFails(setDoc(doc(as(EVE), 'chatRooms', 'new2'), { member: [ALICE, BOB], likedMember: [], managerUid: EVE, createdAt: serverTimestamp() }));
  });

  test('채팅방 생성: 방장은 나여야 하고, 만든 시간은 서버 시간이어야 한다', async () => {
    await assertFails(setDoc(doc(as(EVE), 'chatRooms', 'new'), { member: [EVE, ALICE], likedMember: [], managerUid: ALICE, createdAt: serverTimestamp() }));
    await assertFails(setDoc(doc(as(EVE), 'chatRooms', 'new'), { member: [EVE, ALICE], likedMember: [], managerUid: EVE, createdAt: Timestamp.fromDate(new Date(2020, 0, 1)) }));
  });

  test('멤버는 채팅방 좋아요를 누를 수 있고, 멤버가 아니면 못 한다', async () => {
    await assertSucceeds(updateDoc(doc(as(BOB), 'chatRooms', 'chat1'), { likedMember: arrayUnion(BOB) }));
    await assertFails(updateDoc(doc(as(EVE), 'chatRooms', 'chat1'), { likedMember: arrayUnion(EVE) }));
  });

  test('멤버는 자기 자신을 멤버에서 빼서 방을 못 쓰게 만들 수 없다 (수정 후에도 멤버여야 함)', async () => {
    await assertFails(updateDoc(doc(as(BOB), 'chatRooms', 'chat1'), { member: [ALICE] }));
  });

  test('메시지: 멤버만 읽고, 내 uid로만 보낼 수 있다', async () => {
    await assertSucceeds(getDocs(collection(as(BOB), 'chatRooms', 'chat1', 'messages')));
    await assertSucceeds(setDoc(doc(as(BOB), 'chatRooms', 'chat1', 'messages', 'm2'), { sender: BOB, senderName: 'bob', text: 'yo', timestamp: serverTimestamp() }));
    await assertFails(setDoc(doc(as(BOB), 'chatRooms', 'chat1', 'messages', 'm3'), { sender: ALICE, text: '사칭', timestamp: serverTimestamp() }));
    // 기기 시계로 보낸 시간은 거부한다.
    await assertFails(setDoc(doc(as(BOB), 'chatRooms', 'chat1', 'messages', 'm5'), { sender: BOB, text: 'yo', timestamp: Timestamp.fromDate(new Date(2020, 0, 1)) }));
    await assertFails(getDocs(collection(as(EVE), 'chatRooms', 'chat1', 'messages')));
    await assertFails(setDoc(doc(as(EVE), 'chatRooms', 'chat1', 'messages', 'm4'), { sender: EVE, text: '침입' }));
  });

  test('메시지는 수정·삭제할 수 없다', async () => {
    await assertFails(updateDoc(doc(as(ALICE), 'chatRooms', 'chat1', 'messages', 'm1'), { text: '수정' }));
    await assertFails(deleteDoc(doc(as(ALICE), 'chatRooms', 'chat1', 'messages', 'm1')));
  });
});

describe('usernames', () => {
  const signUp = (uid, name, profileName = name) => {
    const db = as(uid);
    return runTransaction(db, async (tx) => {
      tx.set(doc(db, 'usernames', name), { uid });
      tx.set(doc(db, 'users', uid), { uid, userName: profileName, userProfileInfo: '' });
    });
  };

  test('회원가입: 내 users와 같은 이름으로 닉네임을 선점할 수 있다', async () => {
    await assertSucceeds(signUp(EVE, 'eve'));
  });

  test('이미 선점된 닉네임은 덮어쓸 수 없다', async () => {
    await assertFails(signUp(EVE, 'alice'));
  });

  test('내 프로필 이름이 아닌 닉네임은 선점할 수 없다', async () => {
    await assertFails(signUp(EVE, 'eve', '다른이름'));
  });

  test('남의 uid로 선점할 수 없고, 남의 닉네임은 지울 수 없다', async () => {
    await assertFails(setDoc(doc(as(EVE), 'usernames', 'eve'), { uid: BOB }));
    await assertFails(deleteDoc(doc(as(EVE), 'usernames', 'alice')));
    await assertSucceeds(deleteDoc(doc(as(ALICE), 'usernames', 'alice')));
  });

  test('닉네임은 한글·영문·숫자 2~15자만 쓸 수 있다', async () => {
    await assertSucceeds(signUp(EVE, '이브Eve2'));
  });

  for (const bad of ['이 브', 'eve😎', 'e', 'e'.repeat(16), 'ㅇㅂ']) {
    test(`규칙에 맞지 않는 닉네임은 가입할 수 없다: "${bad}"`, async () => {
      await assertFails(signUp(EVE, bad));
    });
  }

  test('규칙 이전의 이름(이모지)도 이름을 바꾸지 않으면 프로필을 고칠 수 있다', async () => {
    await env.withSecurityRulesDisabled((ctx) =>
      setDoc(doc(ctx.firestore(), 'users', EVE), { uid: EVE, userName: 'EVE😎', userProfileInfo: '' }));
    await assertSucceeds(updateDoc(doc(as(EVE), 'users', EVE), { userProfileInfo: '안녕' }));
    await assertFails(updateDoc(doc(as(EVE), 'users', EVE), { userName: '새 이름😎' }));
  });

  test('로그인하지 않아도 이름 하나가 쓰이는지는 확인할 수 있다 (가입 화면). 목록은 안 된다', async () => {
    await assertSucceeds(getDoc(doc(anon(), 'usernames', 'alice')));
    await assertSucceeds(getDoc(doc(anon(), 'usernames', 'nobody')));
    await assertFails(getDocs(collection(anon(), 'usernames')));
  });
});

describe('레코드 공개 범위', () => {
  test('내 레코드 공개 범위를 정해진 값으로만 바꿀 수 있다', async () => {
    for (const v of ['followers', 'onlyMe', 'everyone']) {
      await assertSucceeds(updateDoc(doc(as(ALICE), 'users', ALICE), { recordVisibility: v }));
    }
    await assertFails(updateDoc(doc(as(ALICE), 'users', ALICE), { recordVisibility: 'friends' }));
    await assertFails(updateDoc(doc(as(BOB), 'users', ALICE), { recordVisibility: 'onlyMe' }));
  });
});

describe('닉네임 변경', () => {
  // 앱(FirebaseNameRepository.changeName)과 같은 순서: 새 이름 선점 + 프로필 + 예전 이름 비우기
  const rename = (uid, oldName, newName, { releaseOld = true, claim = true, stamp = true } = {}) => {
    const db = as(uid);
    return runTransaction(db, async (tx) => {
      if (claim) tx.set(doc(db, 'usernames', newName), { uid });
      tx.update(doc(db, 'users', uid), {
        userName: newName,
        ...(stamp ? { nameChangedAt: serverTimestamp() } : {}),
      });
      if (releaseOld && oldName) tx.delete(doc(db, 'usernames', oldName));
    });
  };

  test('새 이름을 선점하고 예전 이름을 비우며 바꿀 수 있다', async () => {
    await assertSucceeds(rename(ALICE, 'alice', '앨리스'));
  });

  test('선점 없이 이름만 바꾸거나, 바꾼 때를 남기지 않거나, 예전 이름을 붙잡고 있으면 안 된다', async () => {
    await assertFails(updateDoc(doc(as(BOB), 'users', BOB), { userName: '밥이' }));
    await assertFails(rename(ALICE, 'alice', '앨리스', { claim: false }));
    await assertFails(rename(ALICE, 'alice', '앨리스', { stamp: false }));
    await assertFails(rename(ALICE, 'alice', '앨리스', { releaseOld: false }));
  });

  test('선점 문서가 없던 예전 이름(규칙 이전 가입)도 바꿀 수 있다', async () => {
    await assertSucceeds(rename(BOB, null, '밥이'));
  });

  test('남이 쓰는 이름으로는 바꿀 수 없다', async () => {
    await assertFails(rename(BOB, null, 'alice'));
  });

  test('30일이 지나지 않으면 다시 바꿀 수 없고, 지나면 바꿀 수 있다', async () => {
    const setChangedAt = (daysAgo) => env.withSecurityRulesDisabled((ctx) =>
      updateDoc(doc(ctx.firestore(), 'users', ALICE),
        { nameChangedAt: Timestamp.fromMillis(Date.now() - daysAgo * 86400000) }));
    await setChangedAt(10);
    await assertFails(rename(ALICE, 'alice', '앨리스'));
    await setChangedAt(31);
    await assertSucceeds(rename(ALICE, 'alice', '앨리스'));
  });

  test('이름을 그대로 두고 바꾼 때만 고칠 수 없다', async () => {
    await assertFails(updateDoc(doc(as(ALICE), 'users', ALICE), { nameChangedAt: serverTimestamp() }));
  });

  test('내 이야기의 작성자 이름과 채팅방의 내 이름을 고칠 수 있다', async () => {
    await assertSucceeds(updateDoc(doc(as(ALICE), 'stories', 'post1'), { name: '앨리스' }));
    await assertSucceeds(updateDoc(doc(as(ALICE), 'chatRooms', 'chat1'), { [`memberNames.${ALICE}`]: '앨리스' }));
  });
});

describe('차단 · 신고', () => {
  const report = (reporter, extra = {}) => ({
    reporterUid: reporter,
    target: 'story',
    targetId: 'post1',
    targetUid: ALICE,
    reason: 'spam',
    detail: '',
    createdAt: serverTimestamp(),
    status: 'open',
    ...extra,
  });
  const reportDoc = (db, reporter, target = 'story', id = 'post1') =>
    doc(db, 'reports', `${reporter}_${target}_${id}`);

  test('차단 목록은 내 privateProfiles에 쓰고, 나만 읽는다', async () => {
    await assertSucceeds(setDoc(doc(as(BOB), 'privateProfiles', BOB),
      { blockedUsers: { [ALICE]: serverTimestamp() } }, { merge: true }));
    await assertFails(getDoc(doc(as(ALICE), 'privateProfiles', BOB)));
  });

  test('신고: 내 이름으로 정해진 ID에만 남기고, 다시 신고하면 덮어쓴다', async () => {
    const db = as(BOB);
    await assertSucceeds(setDoc(reportDoc(db, BOB), report(BOB)));
    await assertSucceeds(setDoc(reportDoc(db, BOB), report(BOB, { reason: 'abuse' })));
  });

  test('신고: 다른 사람 이름이나 다른 ID로는 남길 수 없다', async () => {
    const db = as(BOB);
    await assertFails(setDoc(reportDoc(db, EVE), report(EVE)));
    await assertFails(setDoc(doc(db, 'reports', 'any-id'), report(BOB)));
    await assertFails(setDoc(reportDoc(db, BOB, 'story', 'other'), report(BOB)));
  });

  test('신고: 정해진 사유·상태만, 다른 필드는 넣을 수 없다', async () => {
    const db = as(BOB);
    await assertFails(setDoc(reportDoc(db, BOB), report(BOB, { reason: 'boring' })));
    await assertFails(setDoc(reportDoc(db, BOB), report(BOB, { status: 'done' })));
    await assertFails(setDoc(reportDoc(db, BOB), report(BOB, { extra: 1 })));
    await assertFails(setDoc(reportDoc(db, BOB), report(BOB, { detail: 'x'.repeat(301) })));
  });

  test('신고는 신고한 사람만 읽고 지운다 (신고당한 사람은 못 읽는다)', async () => {
    await assertSucceeds(setDoc(reportDoc(as(BOB), BOB), report(BOB)));
    await assertFails(getDoc(reportDoc(as(ALICE), BOB)));
    await assertFails(getDocs(collection(as(ALICE), 'reports')));
    await assertSucceeds(getDocs(query(collection(as(BOB), 'reports'), where('reporterUid', '==', BOB))));
    await assertFails(deleteDoc(reportDoc(as(ALICE), BOB)));
    await assertSucceeds(deleteDoc(reportDoc(as(BOB), BOB)));
  });
});
