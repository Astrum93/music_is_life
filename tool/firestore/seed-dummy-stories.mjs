// 한 계정의 레코드(스펙트럼·디스코그래피·타임라인)가 오래 쌓인 것처럼 보이게 더미 이야기를 만들거나 지운다. (기본 dry-run)
//
// 사용법:
//   GOOGLE_APPLICATION_CREDENTIALS=/path/to/key.json node seed-dummy-stories.mjs --email <메일> [--count 300] [--apply]
//   GOOGLE_APPLICATION_CREDENTIALS=/path/to/key.json node seed-dummy-stories.mjs --email <메일> --remove [--apply]
//
// - 곡·글은 seed/dummy-data.mjs와 seed/dummy-album-art.json의 50곡을 돌려 쓴다. (색은 곡 앨범 주소로 정해진다)
// - 약 14개월에 걸쳐 흩어 놓는다. 하루에 여러 곡인 날도, 건너뛴 날도 있다. (기록한 날 수가 이야기 수보다 적게)
// - 만든 문서에는 isDummy: true와 dummySet: 'stories'를 붙인다. 다시 실행하면 이 계정의 더미 이야기를 지우고 새로 만든다.
// - 그 계정의 UserInfo.storyCount·firstStoryAt도 앱이 쓰는 것처럼 맞추고, --remove 하면 남은 진짜 이야기 기준으로 되돌린다.
// - 주의: seed-dummy-users.mjs는 isDummy 게시물을 모두 지우므로, 그걸 다시 돌리면 이 이야기도 지워진다.
//   그때는 이 스크립트를 --remove로 한 번 돌려 storyCount를 되돌린다.
//
// --apply 전에 반드시 `npm run backup`을 먼저 돌린다.
import { readFileSync } from 'node:fs';
import { FieldValue, Timestamp } from 'firebase-admin/firestore';
import { db, auth } from './lib/admin.mjs';
import { DUMMY_USERS } from './seed/dummy-data.mjs';

const apply = process.argv.includes('--apply');
const remove = process.argv.includes('--remove');
const arg = (name) => {
  const i = process.argv.indexOf(name);
  return i >= 0 ? process.argv[i + 1] : undefined;
};
const email = arg('--email');
const count = Number(arg('--count') ?? 300);
if (!email || email.startsWith('--') || !(count > 0)) {
  console.error('--email <메일> (그리고 필요하면 --count <수>)을 지정하세요.');
  process.exit(1);
}

console.log(`${apply ? '[APPLY]' : '[DRY-RUN]'} ${remove ? '더미 이야기 삭제' : `더미 이야기 ${count}개 만들기`}\n`);

const albumArt = JSON.parse(readFileSync(new URL('./seed/dummy-album-art.json', import.meta.url), 'utf8'));
const user = await auth.getUserByEmail(email);
const uid = user.uid;
const infoRef = db.collection('UserInfo').doc(uid);
const info = (await infoRef.get()).data() ?? {};
const userName = info.userName ?? email;
const contents = db.collection('UserContents');
console.log(`대상: ${userName} (${uid}) · 지금 storyCount ${info.storyCount ?? 0}`);

const mine = (await contents.where('authorUid', '==', uid).get()).docs;
const oldDummies = mine.filter((d) => d.data().dummySet === 'stories');
const real = mine.filter((d) => d.data().dummySet !== 'stories');
console.log(`이 계정의 이야기: 진짜 ${real.length}개, 더미 ${oldDummies.length}개`);

async function deleteDocs(docs) {
  for (let i = 0; i < docs.length; i += 400) {
    const batch = db.batch();
    docs.slice(i, i + 400).forEach((d) => batch.delete(d.ref));
    await batch.commit();
  }
}

/** 진짜 이야기만 남았을 때의 작성자 기록 */
function realRecord() {
  const times = real.map((d) => d.data().time).filter((t) => t instanceof Timestamp).sort((a, b) => a.toMillis() - b.toMillis());
  return { storyCount: real.length, firstStoryAt: times[0] ?? FieldValue.delete() };
}

if (remove) {
  console.log(`더미 이야기 ${oldDummies.length}개 삭제, storyCount → ${real.length}${apply ? '' : ' 예정'}`);
  if (apply) {
    await deleteDocs(oldDummies);
    await infoRef.update(realRecord());
    console.log('완료');
  }
  process.exit(0);
}

// 곡·글 50개 (더미 사용자 5명 × 10개)
const pool = [];
DUMMY_USERS.forEach((u, i) =>
  u.posts.forEach(([title, body, hashTags, name, artistsName], j) =>
    pool.push({ title, body, hashTags, name, artistsName, image: albumArt[i * 10 + j].image })));

/** 같은 입력이면 같은 결과 (다시 돌려도 모양이 같게) */
let seed = 7;
const rand = () => ((seed = (seed * 1103515245 + 12345) % 2147483648) / 2147483648);

// 오늘부터 거꾸로 하루씩: 45%는 건너뛰고, 15%는 두세 곡. count개가 찰 때까지
const DAY = 24 * 60 * 60 * 1000;
const now = Date.now();
const times = [];
for (let day = 0; times.length < count; day++) {
  const r = rand();
  if (day > 0 && r < 0.45) continue;
  const n = r > 0.85 ? 2 + Math.floor(rand() * 2) : 1;
  for (let k = 0; k < n && times.length < count; k++) {
    // 저녁 7시~새벽 1시 사이
    const minutes = 19 * 60 + Math.floor(rand() * 6 * 60);
    const base = new Date(now - day * DAY);
    const t = new Date(base.getFullYear(), base.getMonth(), base.getDate(), 0, minutes);
    times.push(t.getTime() > now ? new Date(now - (k + 1) * 60 * 1000) : t);
  }
}
times.sort((a, b) => a - b); // 오래된 것부터 = storyNumber 1부터

const realCount = real.length;
const dummyUids = [];
for (const u of DUMMY_USERS) {
  try { dummyUids.push((await auth.getUserByEmail(`dummy-${u.key}@example.com`)).uid); } catch {}
}
const docs = times.map((t, i) => {
  const p = pool[Math.floor(rand() * pool.length)];
  const likedMember = dummyUids.filter(() => rand() < 0.35);
  return {
    authorUid: uid,
    name: userName,
    title: p.title,
    contents: p.body,
    contentsImage: '',
    time: Timestamp.fromDate(t),
    hashTags: p.hashTags,
    likedMember,
    likeCount: likedMember.length,
    storyNumber: realCount + i + 1,
    trackName: p.name,
    artistsName: p.artistsName,
    trackImage: p.image,
    isDummy: true,
    dummySet: 'stories',
  };
});

const first = times[0];
const days = new Set(times.map((t) => t.toDateString())).size;
console.log(`\n새 더미 이야기 ${docs.length}개: ${first.toLocaleDateString('ko-KR')} ~ 오늘, 기록한 날 ${days}일, 서로 다른 곡 ${new Set(docs.map((d) => d.trackImage)).size}곡`);
const realFirst = realRecord().firstStoryAt;
const firstStoryAt = realFirst instanceof Timestamp && realFirst.toDate() < first ? realFirst : Timestamp.fromDate(first);
console.log(`UserInfo: storyCount ${info.storyCount ?? 0} → ${realCount + docs.length}, firstStoryAt → ${firstStoryAt.toDate().toLocaleDateString('ko-KR')}`);
if (oldDummies.length) console.log(`(기존 더미 이야기 ${oldDummies.length}개는 지우고 새로 만든다)`);

if (!apply) {
  console.log('\n--apply를 붙이면 실제로 씁니다.');
  process.exit(0);
}
await deleteDocs(oldDummies);
for (let i = 0; i < docs.length; i += 400) {
  const batch = db.batch();
  docs.slice(i, i + 400).forEach((d) => batch.set(contents.doc(), d));
  await batch.commit();
}
await infoRef.update({ storyCount: realCount + docs.length, firstStoryAt });
console.log('\n완료');
process.exit(0);
