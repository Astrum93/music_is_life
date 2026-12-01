// 이미 가입한 사용자의 닉네임 선점 문서(usernames/{userName} = { uid })를 채운다. (기본 dry-run, 재실행 안전)
//
// 사용법:
//   GOOGLE_APPLICATION_CREDENTIALS=/path/to/key.json node backfill-usernames.mjs [--apply]
//
// 회원가입이 usernames 문서로 닉네임 중복을 막도록 바뀌기 전(2026-12)에 가입한 사용자에게 필요하다.
// 이름이 비었거나 '/'가 들어 있거나, 두 사람이 같은 이름이면 만들지 않고 알려 준다.
//
// --apply 전에 반드시 `npm run backup`을 먼저 돌린다.
import { db } from './lib/admin.mjs';

const apply = process.argv.includes('--apply');
console.log(apply ? '[APPLY]\n' : '[DRY-RUN]\n');

const byName = new Map();
for (const doc of (await db.collection('UserInfo').get()).docs) {
  const name = typeof doc.data().userName === 'string' ? doc.data().userName.trim() : '';
  if (!byName.has(name)) byName.set(name, []);
  byName.get(name).push(doc.id);
}

const toCreate = [];
const problems = [];
for (const [name, uids] of byName) {
  if (!name || name.includes('/')) problems.push(`쓸 수 없는 이름 "${name}": ${uids.join(', ')}`);
  else if (uids.length > 1) problems.push(`같은 이름 "${name}": ${uids.join(', ')}`);
  else {
    const existing = await db.collection('usernames').doc(name).get();
    if (!existing.exists) toCreate.push([name, uids[0]]);
    else if (existing.data().uid !== uids[0]) problems.push(`"${name}"을 다른 uid(${existing.data().uid})가 이미 선점함`);
  }
}

console.log(`만들 usernames 문서: ${toCreate.length}개`);
for (const [name, uid] of toCreate) console.log(`  + ${name} → ${uid}`);
if (problems.length) {
  console.log(`\n건너뛴 것: ${problems.length}개`);
  for (const p of problems) console.log(`  ! ${p}`);
}

if (!apply) {
  console.log('\n[DRY-RUN] 아무것도 바꾸지 않았습니다. 실제로 만들려면 --apply를 붙이세요.');
  process.exit(0);
}
const batch = db.batch();
for (const [name, uid] of toCreate) batch.create(db.collection('usernames').doc(name), { uid });
await batch.commit();
console.log('\n완료');
