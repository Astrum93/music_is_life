// 컬렉션 이름을 일반 관례(소문자 camelCase 복수형)로 옮긴다. (기본 dry-run, 재실행 안전)
//
// 사용법:
//   GOOGLE_APPLICATION_CREDENTIALS=/path/to/key.json node rename-collections.mjs            # 무엇을 옮길지 보기
//   GOOGLE_APPLICATION_CREDENTIALS=/path/to/key.json node rename-collections.mjs --apply    # 새 이름으로 복사
//   GOOGLE_APPLICATION_CREDENTIALS=/path/to/key.json node rename-collections.mjs --delete-old [--apply]
//                                                                                           # 예전 컬렉션 지우기
//
// UserInfo → users (하위 UserPlayList → playlist), UserPrivate → privateProfiles, UserFriends → friendLists,
// UserContents → stories, UserChats → chatRooms (하위 messages는 그대로).
// usernames, reports는 이미 관례에 맞아 그대로 둔다.
//
// 순서: npm run backup → (dry-run) → --apply로 복사 → 새 앱·보안 규칙·색인 배포 후 확인
//       → --delete-old로 확인(dry-run) → --delete-old --apply로 예전 컬렉션 삭제.
// 복사는 문서 ID와 필드를 그대로 옮긴다. (Timestamp·배열·맵 포함) 이미 있으면 덮어쓴다.
// --delete-old는 새 컬렉션에 같은 문서가 모두 있을 때만 지운다.
import { db } from './lib/admin.mjs';

const apply = process.argv.includes('--apply');
const deleteOld = process.argv.includes('--delete-old');
console.log(`${apply ? '[APPLY]' : '[DRY-RUN]'} ${deleteOld ? '예전 컬렉션 지우기' : '새 이름으로 복사'}\n`);

// [예전, 새, 하위 컬렉션 [예전, 새]]
const plan = [
  ['UserInfo', 'users', [['UserPlayList', 'playlist']]],
  ['UserPrivate', 'privateProfiles', []],
  ['UserFriends', 'friendLists', []],
  ['UserContents', 'stories', []],
  ['UserChats', 'chatRooms', [['messages', 'messages']]],
];

const BATCH = 400;
let pending = [];
async function flush() {
  if (!apply || pending.length === 0) { pending = []; return; }
  const batch = db.batch();
  for (const op of pending) op(batch);
  await batch.commit();
  pending = [];
}
async function queue(op) {
  pending.push(op);
  if (pending.length >= BATCH) await flush();
}

let problems = 0;
for (const [from, to, subs] of plan) {
  const docs = (await db.collection(from).get()).docs;
  let subCount = 0;
  let missing = 0;

  for (const doc of docs) {
    const target = db.collection(to).doc(doc.id);
    for (const [subFrom, subTo] of subs) {
      const subDocs = (await doc.ref.collection(subFrom).get()).docs;
      subCount += subDocs.length;
      for (const sub of subDocs) {
        const subTarget = target.collection(subTo).doc(sub.id);
        if (deleteOld) {
          if (!(await subTarget.get()).exists) { missing++; continue; }
          await queue((b) => b.delete(sub.ref));
        } else {
          await queue((b) => b.set(subTarget, sub.data()));
        }
      }
    }
    if (deleteOld) {
      if (!(await target.get()).exists) { missing++; continue; }
      await queue((b) => b.delete(doc.ref));
    } else {
      await queue((b) => b.set(target, doc.data()));
    }
  }
  await flush();

  const subText = subs.length ? ` (+ 하위 ${subs.map((s) => s.join('→')).join(', ')} ${subCount}개)` : '';
  if (deleteOld) {
    console.log(`${from}: ${docs.length}개${subText} 지우기${missing ? ` — 새 컬렉션에 없는 문서 ${missing}개는 남김` : ''}`);
  } else {
    const existing = (await db.collection(to).get()).size;
    console.log(`${from} → ${to}: ${docs.length}개${subText} 복사 (지금 ${to}에 ${existing}개)`);
  }
  problems += missing;
}

if (deleteOld && problems) console.log(`\n⚠️ 새 컬렉션에 없는 문서 ${problems}개가 있어 지우지 않았다. 먼저 복사(--apply)를 다시 돌릴 것.`);
console.log(apply ? '\n완료' : '\n바꾼 것 없음 (dry-run). 실제로 하려면 --apply');
