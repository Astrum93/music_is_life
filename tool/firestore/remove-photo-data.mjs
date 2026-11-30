// 앱이 더 이상 쓰지 않는 사진 데이터를 지운다. (기본 dry-run, 여러 번 실행해도 안전)
//
// 사용법:
//   GOOGLE_APPLICATION_CREDENTIALS=/path/to/key.json node remove-photo-data.mjs [--apply]
//
// - 모든 UserInfo 문서에서 userProfileImage, userProfileBgImage 필드를 지운다.
// - Storage 파일을 모두 지운다. (사진 업로드 기능을 없애서 앱은 Storage를 쓰지 않는다)
//   --apply 때 지우기 전에 backups/storage-<시각>/에 내려받는다.
//
// --apply 전에 반드시 `npm run backup`을 먼저 돌린다.
import { mkdirSync, chmodSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { getStorage } from 'firebase-admin/storage';
import { FieldValue } from 'firebase-admin/firestore';
import { db } from './lib/admin.mjs';

const BUCKET = 'musicislife-naspace.appspot.com';
const PHOTO_FIELDS = ['userProfileImage', 'userProfileBgImage'];
const apply = process.argv.includes('--apply');

console.log(apply ? '[APPLY]\n' : '[DRY-RUN]\n');

const updates = [];
for (const doc of (await db.collection('UserInfo').get()).docs) {
  const fields = PHOTO_FIELDS.filter((f) => f in doc.data());
  if (fields.length === 0) continue;
  updates.push([doc.ref, Object.fromEntries(fields.map((f) => [f, FieldValue.delete()]))]);
  console.log(`UserInfo/${doc.id}: 필드 삭제 ${fields.join(', ')}`);
}
if (updates.length === 0) console.log('UserInfo: 지울 사진 필드 없음');

const [files] = await getStorage().bucket(BUCKET).getFiles();
console.log(`\nStorage: 파일 ${files.length}개 모두 삭제`);
for (const f of files) console.log(`  - ${f.name}`);

if (!apply) {
  console.log('\n[DRY-RUN] 아무것도 바꾸지 않았습니다. 실제로 지우려면 --apply를 붙이세요.');
  process.exit(0);
}

if (files.length > 0) {
  const here = dirname(fileURLToPath(import.meta.url));
  const stamp = new Date().toISOString().replace(/[:.]/g, '-');
  const storageDir = join(here, 'backups', `storage-${stamp}`);
  mkdirSync(storageDir, { recursive: true, mode: 0o700 });
  for (const [i, f] of files.entries()) {
    const out = join(storageDir, `${String(i).padStart(3, '0')}_${encodeURIComponent(f.name)}`);
    await f.download({ destination: out });
    chmodSync(out, 0o600);
  }
  console.log(`\nStorage ${files.length}개 내려받음 → ${storageDir}`);
}

for (const [ref, update] of updates) await ref.update(update);
console.log(`UserInfo: ${updates.length}개 문서 정리`);
for (const f of files) await f.delete();
console.log(`Storage: ${files.length}개 삭제`);
console.log('\n완료');
