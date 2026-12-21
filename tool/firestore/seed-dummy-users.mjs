// 더미 사용자 5명과 게시물 50개(1명당 10개)를 만들거나 지운다. (기본 dry-run, 여러 번 실행해도 안전)
//
// 사용법:
//   GOOGLE_APPLICATION_CREDENTIALS=/path/to/key.json DUMMY_PASSWORD=<비밀번호> node seed-dummy-users.mjs [--apply]
//   GOOGLE_APPLICATION_CREDENTIALS=/path/to/key.json node seed-dummy-users.mjs --remove [--apply]
//
// - 내용은 seed/dummy-data.mjs, 앨범 아트 주소는 seed/dummy-album-art.json에 있다.
// - 더미 계정 메일은 dummy-<key>@example.com, 비밀번호는 모두 DUMMY_PASSWORD (앱에서 더미로 로그인해 볼 수 있게).
//   비밀번호는 공개 저장소에 남지 않게 환경 변수로만 받고, 앱 가입 규칙(8자리 이상, 영문 소문자·숫자 포함)에
//   맞지 않으면 만들기 전에 멈춘다. Firebase 비밀번호 정책이 켜져 있어 규칙에 안 맞으면 로그인이 막힌다.
// - 더미가 만든 문서에는 isDummy: true를 붙인다. 게시물 문서 id는 앱과 같이 자동 ID다.
//   다시 실행하면 isDummy 게시물을 모두 지우고 새로 만든다. (사용자 문서는 uid라 덮어쓴다)
// - 더미끼리 서로 팔로우하고 서로의 게시물에 공감한다. 진짜 사용자 문서는 만들 때 건드리지 않는다.
// - 닉네임 선점 문서(usernames/{이름})도 함께 만들고 지운다.
// - --remove: 더미 계정·문서를 지우고, 진짜 사용자 문서에 남은 더미 uid(팔로우·공감)도 뺀다.
//
// --apply 전에 반드시 `npm run backup`을 먼저 돌린다.
import { readFileSync } from 'node:fs';
import { FieldValue, Timestamp } from 'firebase-admin/firestore';
import { db, auth } from './lib/admin.mjs';
import { DUMMY_USERS } from './seed/dummy-data.mjs';

const apply = process.argv.includes('--apply');
const remove = process.argv.includes('--remove');
const albumArt = JSON.parse(readFileSync(new URL('./seed/dummy-album-art.json', import.meta.url), 'utf8'));
const emailOf = (key) => `dummy-${key}@example.com`;
const DUMMY_PASSWORD = process.env.DUMMY_PASSWORD ?? '';
// 앱의 validateNewPassword(lib/presentation/auth/widgets/password_rule.dart)와 같은 규칙
const passwordOk = /^(?=.*[a-z])(?=.*\d).{8,}$/.test(DUMMY_PASSWORD);
if (!remove && !passwordOk) {
  console.error('DUMMY_PASSWORD 환경 변수에 8자리 이상, 영문 소문자와 숫자를 넣은 비밀번호를 주세요.');
  process.exit(1);
}

console.log(`${apply ? '[APPLY]' : '[DRY-RUN]'} ${remove ? '더미 데이터 삭제' : '더미 데이터 만들기'}\n`);

/** 같은 입력이면 같은 결과를 내는 간단한 난수 (실행할 때마다 공감·시간이 바뀌지 않게) */
function seeded(seed) {
  let s = seed;
  return () => ((s = (s * 1103515245 + 12345) % 2147483648) / 2147483648);
}

async function findUid(email) {
  try {
    return (await auth.getUserByEmail(email)).uid;
  } catch (e) {
    if (e.code === 'auth/user-not-found') return null;
    throw e;
  }
}

if (remove) {
  const uids = [];
  for (const u of DUMMY_USERS) {
    const uid = await findUid(emailOf(u.key));
    if (uid) uids.push(uid);
    console.log(`Auth ${emailOf(u.key)}: ${uid ?? '없음'}`);
  }
  const dummyContents = (await db.collection('stories').where('isDummy', '==', true).get()).docs;
  console.log(`stories: 더미 게시물 ${dummyContents.length}개 삭제`);
  console.log(`users·privateProfiles·friendLists·usernames: 더미 ${uids.length}명 문서 삭제`);

  // 진짜 사용자 문서에 남은 더미 uid
  const cleanups = [];
  if (uids.length > 0) {
    for (const doc of (await db.collection('friendLists').get()).docs) {
      if (uids.includes(doc.id)) continue;
      const d = doc.data();
      const hit = ['friends', 'following', 'follower'].filter((f) => (d[f] ?? []).some((x) => uids.includes(x)));
      if (hit.length) cleanups.push([doc.ref, Object.fromEntries(hit.map((f) => [f, FieldValue.arrayRemove(...uids)]))]);
    }
    for (const doc of (await db.collection('stories').get()).docs) {
      if (doc.data().isDummy) continue;
      if ((doc.data().likedMember ?? []).some((x) => uids.includes(x))) {
        cleanups.push([doc.ref, { likedMember: FieldValue.arrayRemove(...uids) }]);
      }
    }
  }
  console.log(`진짜 사용자 문서에서 더미 uid 빼기: ${cleanups.length}개`);
  for (const [ref] of cleanups) console.log(`  - ${ref.path}`);

  if (!apply) {
    console.log('\n[DRY-RUN] 아무것도 바꾸지 않았습니다. 실제로 지우려면 --apply를 붙이세요.');
    process.exit(0);
  }
  for (const doc of dummyContents) await doc.ref.delete();
  for (const uid of uids) {
    for (const col of ['users', 'privateProfiles', 'friendLists']) await db.recursiveDelete(db.collection(col).doc(uid));
  }
  for (const doc of (await db.collection('usernames').get()).docs) {
    if (uids.includes(doc.data().uid)) await doc.ref.delete();
  }
  for (const [ref, update] of cleanups) await ref.update(update);
  if (uids.length) await auth.deleteUsers(uids);
  console.log('\n완료');
  process.exit(0);
}

// ---- 만들기 ----
// 이름이 진짜 사용자와 겹치면 멈춘다. (회원가입은 이름이 겹치면 막는다)
const dummyNames = DUMMY_USERS.map((u) => u.userName);
for (const doc of (await db.collection('users').get()).docs) {
  const d = doc.data();
  if (!d.isDummy && dummyNames.includes(d.userName)) {
    console.error(`진짜 사용자(${doc.id})와 이름이 겹칩니다: ${d.userName}`);
    process.exit(1);
  }
}

const users = [];
for (const u of DUMMY_USERS) {
  const uid = await findUid(emailOf(u.key));
  users.push({ ...u, uid });
  console.log(`${u.userName} (${emailOf(u.key)}): ${uid ? `이미 있음 ${uid}` : '새로 만듦'}`);
}

const oldDummyContents = (await db.collection('stories').where('isDummy', '==', true).get()).docs;

if (!apply) {
  console.log(`\n기존 더미 게시물 ${oldDummyContents.length}개를 지우고 새로 만듭니다.`);
  console.log(`users·privateProfiles·friendLists·usernames 각 ${users.length}개, stories ${users.length * 10}개를 쓸 예정입니다.`);
  for (const [i, u] of users.entries()) {
    console.log(`\n[${u.userName}] 대표곡: ${u.posts[0][4]} - ${u.posts[0][3]}`);
    for (const [j, p] of u.posts.entries()) {
      const art = albumArt[i * 10 + j];
      console.log(`  ${j + 1}. ${p[0]}  ♪ ${p[4]} - ${p[3]}  (앨범 아트: ${art.itunes})`);
    }
  }
  console.log('\n[DRY-RUN] 아무것도 바꾸지 않았습니다. 실제로 만들려면 --apply를 붙이세요.');
  process.exit(0);
}

for (const u of users) {
  if (u.uid) continue;
  const created = await auth.createUser({
    email: emailOf(u.key),
    password: DUMMY_PASSWORD,
    displayName: u.userName,
  });
  u.uid = created.uid;
}

const now = Date.now();
const DAY = 24 * 60 * 60 * 1000;
const batch = db.batch();
for (const doc of oldDummyContents) batch.delete(doc.ref);
for (const [i, u] of users.entries()) {
  batch.set(db.collection('usernames').doc(u.userName), { uid: u.uid });
  batch.set(db.collection('privateProfiles').doc(u.uid), {
    email: emailOf(u.key),
    phoneNumber: '000-0000-0000',
    isDummy: true,
  });
  // 다음 두 명을 팔로우한다 (원형). 팔로워는 앞의 두 명.
  const following = [1, 2].map((k) => users[(i + k) % users.length].uid);
  const follower = [1, 2].map((k) => users[(i - k + users.length) % users.length].uid);
  batch.set(db.collection('friendLists').doc(u.uid), { following, follower, isDummy: true });

  const rand = seeded(i + 1);
  const others = users.filter((o) => o.uid !== u.uid).map((o) => o.uid);
  let firstTime = null;
  for (const [j, [title, body, hashTags, name, artistsName]] of u.posts.entries()) {
    // 45일 전부터 오늘까지 사용자마다 조금씩 다른 시간에 고르게 흩어 놓는다. (j가 클수록 최근)
    const daysAgo = 45 - j * 4.5 - rand() * 3;
    const time = new Date(now - daysAgo * DAY - i * 2.5 * 60 * 60 * 1000);
    firstTime ??= time;
    const likedMember = others.filter(() => rand() < 0.5);
    batch.set(db.collection('stories').doc(), {
      authorUid: u.uid,
      name: u.userName,
      title,
      contents: body,
      contentsImage: '',
      time: Timestamp.fromDate(time),
      hashTags,
      likedMember,
      likeCount: likedMember.length,
      storyNumber: j + 1,
      trackName: name,
      artistsName,
      trackImage: albumArt[i * 10 + j].image,
      isDummy: true,
    });
  }

  // 작성자 기록(이야기 수·첫 이야기 날짜)도 앱이 쓰는 것과 같이 저장한다.
  const [, , , songName, artist] = u.posts[0];
  batch.set(db.collection('users').doc(u.uid), {
    uid: u.uid,
    userName: u.userName,
    userProfileInfo: u.intro,
    userProfileTrackId: `dummy-${u.key}`,
    userProfileTrackName: songName,
    userProfileTrackArtistsName: artist,
    userProfileTrackImage: albumArt[i * 10].image,
    storyCount: u.posts.length,
    firstStoryAt: Timestamp.fromDate(firstTime),
    isDummy: true,
  });
}
await batch.commit();
console.log(`\n완료: 사용자 ${users.length}명, 게시물 ${users.length * 10}개`);
