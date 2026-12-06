// 사용자의 레코드 칭호 기록(이번 Vol에 기록한 날 수)을 게시물로 계산해 채운다. (기본 dry-run, 재실행 안전)
//
// 사용법:
//   GOOGLE_APPLICATION_CREDENTIALS=/path/to/key.json node backfill-record-titles.mjs [--apply]
//
// 앱(lib/domain/models/record_progress.dart)과 같은 규칙으로 계산한다.
// - N집(recordVolume): 달력의 한 해. 첫 이야기를 남긴 해가 1집, 1월 1일마다 다음 집
// - recordDays: 올해 이야기를 남긴 서로 다른 날 수 (하루에 여러 개여도 하루)
// - lastRecordAt: 마지막 이야기 시간
// 날짜는 이 스크립트를 돌리는 컴퓨터의 시간대로 센다. (한국 시간에서 돌린다)
// 더미 사용자도 똑같이 계산한다. 이미 맞는 값이면 쓰지 않는다.
//
// --apply 전에 반드시 `npm run backup`을 먼저 돌린다.
import { db } from './lib/admin.mjs';

const apply = process.argv.includes('--apply');
console.log(apply ? '[APPLY]\n' : '[DRY-RUN]\n');
console.log(`시간대: ${Intl.DateTimeFormat().resolvedOptions().timeZone}\n`);

const TITLES = [
  [300, 'Chronicler'],
  [100, 'Witness'],
  [50, 'Keeper'],
  [10, 'Gatherer'],
];
const titleOf = (days) => TITLES.find(([min]) => days >= min)?.[1] ?? '-';

const dateKey = (d) => `${d.getFullYear()}-${d.getMonth() + 1}-${d.getDate()}`;
const volumeStart = (first, volume) => new Date(first.getFullYear() + volume - 1, 0, 1);
const volumeNumber = (first, now) => now.getFullYear() - first.getFullYear() + 1;

const now = new Date();
const posts = (await db.collection('UserContents').get()).docs;
const byAuthor = new Map();
for (const doc of posts) {
  const d = doc.data();
  const time = d.time?.toDate?.();
  if (!time) continue;
  const author = d.authorUid ?? '';
  if (!byAuthor.has(author)) byAuthor.set(author, []);
  byAuthor.get(author).push(time);
}

const writes = [];
for (const doc of (await db.collection('UserInfo').get()).docs) {
  const d = doc.data();
  const times = (byAuthor.get(doc.id) ?? []).sort((a, b) => a - b);
  const name = `${d.userName ?? doc.id}${d.isDummy ? ' (더미)' : ''}`;
  if (times.length === 0) {
    console.log(`  · ${name}: 이야기 없음, 건너뜀`);
    continue;
  }
  // 앱은 프로필의 firstStoryAt으로 몇 집인지 정한다. 없으면 첫 게시물 시간.
  const first = d.firstStoryAt?.toDate?.() ?? times[0];
  const volume = volumeNumber(first, now);
  const start = volumeStart(first, volume);
  const end = volumeStart(first, volume + 1);
  const days = new Set(times.filter((t) => t >= start && t < end).map(dateKey)).size;
  const last = times[times.length - 1];

  const update = {};
  if (d.recordVolume !== volume) update.recordVolume = volume;
  if (d.recordDays !== days) update.recordDays = days;
  if (!(d.lastRecordAt?.toMillis?.() === last.getTime())) update.lastRecordAt = last;
  const summary = `${volume}집 (${start.getFullYear()}년) 기록한 날 ${days}일 → ${titleOf(days)}`;
  if (Object.keys(update).length) {
    writes.push([doc.ref, update]);
    console.log(`  - ${name}: ${summary}`);
  } else {
    console.log(`  · ${name}: ${summary} (이미 맞음)`);
  }
}

console.log(`\n바꿀 문서: ${writes.length}개`);
if (!apply) {
  console.log('[DRY-RUN] 아무것도 바꾸지 않았습니다. 실제로 쓰려면 --apply를 붙이세요.');
  process.exit(0);
}
for (let i = 0; i < writes.length; i += 400) {
  const batch = db.batch();
  for (const [ref, update] of writes.slice(i, i + 400)) batch.update(ref, update);
  await batch.commit();
}
console.log('완료');
