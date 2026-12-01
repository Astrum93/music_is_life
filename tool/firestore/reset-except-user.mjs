// 한 계정(이메일)만 남기고 Firestore·Auth·Storage 데이터를 초기화한다. (기본 dry-run)
//
// 사용법:
//   GOOGLE_APPLICATION_CREDENTIALS=/path/to/key.json node reset-except-user.mjs <남길 이메일> [--apply] [--skip-storage]
//
// --skip-storage: Storage는 건드리지 않는다. (결제 계정이 꺼져 있으면 파일을 내려받거나 지울 수 없다)
//
// 남기는 것:
//   - 그 계정의 Auth 사용자
//   - UserInfo/{uid}, UserPrivate/{uid} 문서 (하위 컬렉션은 지운다. 예: UserPlayList)
//     UserInfo의 옛 사진 필드(userProfileImage, userProfileBgImage)도 지운다. (앱이 더 이상 쓰지 않음)
//   - UserFriends/{uid} 문서 (빈 목록으로 비운다. 팔로우가 update()라 문서가 있어야 한다)
//   - usernames/{이름} 중 그 계정의 닉네임 선점 문서
// 나머지 Firestore 문서, 다른 Auth 사용자, Storage 파일(앱이 Storage를 쓰지 않으므로 전부)은 모두 지운다.
//
// --apply 전에 반드시 `npm run backup`을 먼저 돌린다.
// Storage는 backup에 들어가지 않으므로 --apply 때 지우기 전에 backups/storage-<시각>/에 내려받는다.
import { mkdirSync, chmodSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { getStorage } from 'firebase-admin/storage';
import { FieldValue } from 'firebase-admin/firestore';
import { db, auth } from './lib/admin.mjs';

const BUCKET = 'musicislife-naspace.appspot.com';
const KEEP_DOCS = ['UserInfo', 'UserPrivate'];
const RESET_DOCS = { UserFriends: { friends: [], following: [], follower: [] } };
// 남기는 문서에서 지울 옛 필드
const STRIP_FIELDS = { UserInfo: ['userProfileImage', 'userProfileBgImage'] };

const email = process.argv[2];
const apply = process.argv.includes('--apply');
const skipStorage = process.argv.includes('--skip-storage');
if (!email || email.startsWith('--')) {
  console.error('사용법: node reset-except-user.mjs <남길 이메일> [--apply]');
  process.exit(1);
}

const keepUser = await auth.getUserByEmail(email);
const uid = keepUser.uid;
console.log(`${apply ? '[APPLY]' : '[DRY-RUN]'} 남길 계정: ${email} (${uid})\n`);

// ---- Firestore ----
const deleteRefs = []; // 통째로 지울 문서 (하위 컬렉션 포함)
const deleteSubcollections = []; // 남기는 문서의 하위 컬렉션
const resetRefs = [];
const stripUpdates = []; // [ref, { 필드: FieldValue.delete() }]

console.log('Firestore');
for (const col of await db.listCollections()) {
  const refs = await col.listDocuments();
  let kept = 0;
  for (const ref of refs) {
    if (ref.id === uid && KEEP_DOCS.includes(col.id)) {
      kept++;
      const data = (await ref.get()).data() ?? {};
      const strip = (STRIP_FIELDS[col.id] ?? []).filter((f) => f in data);
      if (strip.length > 0) {
        stripUpdates.push([ref, Object.fromEntries(strip.map((f) => [f, FieldValue.delete()]))]);
        console.log(`  - ${col.id}/${uid}: 필드 삭제 ${strip.join(', ')}`);
      }
      for (const sub of await ref.listCollections()) {
        const n = (await sub.listDocuments()).length;
        deleteSubcollections.push(sub);
        console.log(`  - ${col.id}/${uid}/${sub.id}: 하위 컬렉션 ${n}개 문서 삭제`);
      }
    } else if (col.id === 'usernames' && (await ref.get()).data()?.uid === uid) {
      kept++; // 남길 계정의 닉네임 선점 문서
    } else if (ref.id === uid && RESET_DOCS[col.id]) {
      kept++;
      resetRefs.push(ref);
      console.log(`  - ${col.id}/${uid}: 빈 목록으로 비움`);
    } else {
      deleteRefs.push(ref);
    }
  }
  const removed = refs.length - kept;
  console.log(`  ${col.id}: 문서 ${refs.length}개 중 ${removed}개 삭제, ${kept}개 유지`);
}

// ---- Auth ----
const deleteUsers = [];
let pageToken;
do {
  const page = await auth.listUsers(1000, pageToken);
  for (const u of page.users) if (u.uid !== uid) deleteUsers.push(u);
  pageToken = page.pageToken;
} while (pageToken);
console.log(`\nAuth: 사용자 ${deleteUsers.length + 1}명 중 ${deleteUsers.length}명 삭제`);
for (const u of deleteUsers) console.log(`  - ${u.email ?? '(이메일 없음)'} (${u.uid})`);

// ---- Storage ----
const bucket = getStorage().bucket(BUCKET);
const [files] = skipStorage ? [[]] : await bucket.getFiles();
const deleteFiles = files;
if (skipStorage) {
  console.log('\nStorage: 건너뜀 (--skip-storage)');
} else {
  console.log(`\nStorage: 파일 ${files.length}개 모두 삭제`);
  for (const f of files) console.log(`  - ${f.name}`);
}

if (!apply) {
  console.log('\n[DRY-RUN] 아무것도 바꾸지 않았습니다. 실제로 지우려면 --apply를 붙이세요.');
  process.exit(0);
}

// ---- 실행 ----
const here = dirname(fileURLToPath(import.meta.url));
const stamp = new Date().toISOString().replace(/[:.]/g, '-');
if (!skipStorage) {
const storageDir = join(here, 'backups', `storage-${stamp}`);
mkdirSync(storageDir, { recursive: true, mode: 0o700 });
console.log(`\nStorage 내려받는 중 → ${storageDir}`);
for (const [i, f] of files.entries()) {
  // 파일 이름에 경로 문자가 섞여 있어 순번 + 인코딩한 이름으로 저장한다.
  const out = join(storageDir, `${String(i).padStart(3, '0')}_${encodeURIComponent(f.name)}`);
  await f.download({ destination: out });
  chmodSync(out, 0o600);
}
console.log(`  ${files.length}개 저장`);
}

for (const ref of deleteRefs) await db.recursiveDelete(ref);
for (const sub of deleteSubcollections) await db.recursiveDelete(sub);
for (const ref of resetRefs) {
  const col = ref.parent.id;
  await ref.set(RESET_DOCS[col]);
}
for (const [ref, update] of stripUpdates) await ref.update(update);
console.log(`Firestore: 문서 ${deleteRefs.length}개, 하위 컬렉션 ${deleteSubcollections.length}개 삭제, ${resetRefs.length}개 비움, ${stripUpdates.length}개 필드 정리`);

if (deleteUsers.length > 0) {
  const result = await auth.deleteUsers(deleteUsers.map((u) => u.uid));
  console.log(`Auth: ${result.successCount}명 삭제, 실패 ${result.failureCount}명`);
}

if (!skipStorage) {
  for (const f of deleteFiles) await f.delete();
  console.log(`Storage: ${deleteFiles.length}개 삭제`);
}
console.log('\n완료');
