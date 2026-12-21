// "공감하지 않아요"를 없애면서 남은 빈 필드를 지운다. (기본 dry-run, 여러 번 실행해도 안전)
//
// 사용법:
//   GOOGLE_APPLICATION_CREDENTIALS=/path/to/key.json node remove-dislike-fields.mjs [--apply]
//
// - 모든 UserContents 문서에서 dislikedMember, dislikeCount 필드를 지운다.
// - 비어 있지 않은 값(누군가 눌러 둔 기록)이 있어도 함께 지운다. dry-run에서 값을 보여 준다.
//
// --apply 전에 반드시 `npm run backup`을 먼저 돌린다.
import { FieldValue } from 'firebase-admin/firestore';
import { db } from './lib/admin.mjs';

const FIELDS = ['dislikedMember', 'dislikeCount'];
const apply = process.argv.includes('--apply');

console.log(apply ? '[APPLY]\n' : '[DRY-RUN]\n');

const updates = [];
for (const doc of (await db.collection('UserContents').get()).docs) {
  const data = doc.data();
  const fields = FIELDS.filter((f) => f in data);
  if (fields.length === 0) continue;
  updates.push([doc.ref, Object.fromEntries(fields.map((f) => [f, FieldValue.delete()]))]);
  const values = fields.map((f) => `${f}=${JSON.stringify(data[f])}`).join(', ');
  console.log(`UserContents/${doc.id} (${data.title ?? ''}): ${values}`);
}

if (updates.length === 0) {
  console.log('지울 필드가 없습니다.');
  process.exit(0);
}

if (!apply) {
  console.log(`\n[DRY-RUN] 문서 ${updates.length}개에서 지울 예정. 아무것도 바꾸지 않았습니다. 실제로 지우려면 --apply를 붙이세요.`);
  process.exit(0);
}

for (const [ref, update] of updates) await ref.update(update);
console.log(`\n완료: 문서 ${updates.length}개 정리`);
