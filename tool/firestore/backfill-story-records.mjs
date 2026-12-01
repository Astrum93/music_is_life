// 게시물의 순번·공감 수와 사용자의 기록(이야기 수·첫 이야기 날짜)을 채운다. (기본 dry-run, 재실행 안전)
//
// 사용법:
//   GOOGLE_APPLICATION_CREDENTIALS=/path/to/key.json node backfill-story-records.mjs [--apply]
//
// 피드를 페이지 단위로 읽게 바꾸면서(2026-12) 화면이 전체 게시물로 계산하던 값을 미리 저장한다.
// - UserContents: storyNumber (작성자의 몇 번째 이야기, 작성 시간순), likeCount (likedMember 수)
// - UserInfo: storyCount (남긴 이야기 수), firstStoryAt (첫 이야기 시간, 없으면 필드 삭제)
// 이미 맞는 값이면 쓰지 않는다.
//
// --apply 전에 반드시 `npm run backup`을 먼저 돌린다.
import { FieldValue } from 'firebase-admin/firestore';
import { db } from './lib/admin.mjs';

const apply = process.argv.includes('--apply');
console.log(apply ? '[APPLY]\n' : '[DRY-RUN]\n');

const posts = (await db.collection('UserContents').get()).docs;
const byAuthor = new Map();
for (const doc of posts) {
  const author = doc.data().authorUid ?? '';
  if (!byAuthor.has(author)) byAuthor.set(author, []);
  byAuthor.get(author).push(doc);
}

const millis = (doc) => doc.data().time?.toMillis?.() ?? 0;
const writes = [];

for (const [author, docs] of byAuthor) {
  docs.sort((a, b) => millis(a) - millis(b) || a.id.localeCompare(b.id));
  docs.forEach((doc, i) => {
    const d = doc.data();
    const update = {};
    if (d.storyNumber !== i + 1) update.storyNumber = i + 1;
    const likes = Array.isArray(d.likedMember) ? d.likedMember.length : 0;
    if (d.likeCount !== likes) update.likeCount = likes;
    if (Object.keys(update).length) writes.push([doc.ref, update, `게시물 ${doc.id} (${author.slice(0, 6)})`]);
  });
}

for (const doc of (await db.collection('UserInfo').get()).docs) {
  const d = doc.data();
  const mine = byAuthor.get(doc.id) ?? [];
  const update = {};
  if (d.storyCount !== mine.length) update.storyCount = mine.length;
  const first = mine[0]?.data().time ?? null;
  if (first && !(d.firstStoryAt && d.firstStoryAt.isEqual(first))) update.firstStoryAt = first;
  if (!first && d.firstStoryAt != null) update.firstStoryAt = FieldValue.delete();
  if (Object.keys(update).length) writes.push([doc.ref, update, `사용자 ${d.userName ?? doc.id}`]);
}

const show = (u) => Object.entries(u).map(([k, v]) => `${k}=${v?.toDate ? v.toDate().toISOString().slice(0, 10) : v instanceof FieldValue ? '(삭제)' : v}`).join(', ');
console.log(`바꿀 문서: ${writes.length}개`);
for (const [, update, label] of writes) console.log(`  - ${label}: ${show(update)}`);

if (!apply) {
  console.log('\n[DRY-RUN] 아무것도 바꾸지 않았습니다. 실제로 쓰려면 --apply를 붙이세요.');
  process.exit(0);
}
for (let i = 0; i < writes.length; i += 400) {
  const batch = db.batch();
  for (const [ref, update] of writes.slice(i, i + 400)) batch.update(ref, update);
  await batch.commit();
}
console.log('\n완료');
