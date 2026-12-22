// 신고를 확인하고 조치한다. (조치는 기본 dry-run)
//
// 사용법:
//   node reports.mjs                                          # 처리 안 된 신고 목록
//   node reports.mjs show <신고 ID> [--messages 30]           # 신고와 대상 내용
//   node reports.mjs act <신고 ID> --action <조치> [--uid <멤버>] [--note "메모"] [--apply]
//   node reports.mjs unsuspend <uid> [--apply]                # 이용 정지 풀기
//
// 조치: dismiss(문제 없음) · delete-story · warn · suspend · delete-account
//       쉼표로 묶을 수 있다. 예) --action delete-story,warn
//
// --apply면 대상 내용을 백업 폴더의 moderation-<시각>.json에 먼저 저장한다.
import { chmodSync, mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { parseArgs } from 'node:util';
import { auth, db, serialize } from './lib/admin.mjs';
import {
  applyActions, checkActions, docsToKeep, loadCase, openReports, setSuspended,
} from './lib/moderation.mjs';
import { backupDir } from './lib/paths.mjs';

const TARGETS = { story: '이야기', user: '사용자', chat: '대화' };
const REASONS = {
  spam: '스팸 · 광고', abuse: '욕설 · 비하 · 혐오 표현', sexual: '성적인 내용',
  privacy: '개인정보 노출', copyright: '저작권 침해', other: '기타',
};

// 사용자가 쓴 글의 제어 문자가 터미널을 건드리지 못하게 지운다.
const clean = (v) => String(v ?? '').replace(/[\u0000-\u0009\u000b-\u001f\u007f-\u009f]/g, '');
const when = (t) => t?.toDate().toLocaleString('ko-KR') ?? '-';

const { values: opt, positionals } = parseArgs({
  allowPositionals: true,
  options: {
    action: { type: 'string', default: '' },
    uid: { type: 'string' },
    note: { type: 'string', default: '' },
    messages: { type: 'string', default: '30' },
    apply: { type: 'boolean', default: false },
  },
});
const [command = 'list', id] = positionals;

try {
  if (command === 'list') await list();
  else if (!id) throw new Error('ID를 지정하세요.');
  else if (command === 'show') await show();
  else if (command === 'act') await act();
  else if (command === 'unsuspend') await unsuspend();
  else throw new Error(`모르는 명령: ${command}`);
} catch (e) {
  console.error(e.message);
  process.exitCode = 1;
}

async function list() {
  const reports = await openReports(db);
  console.log(`처리 안 된 신고 ${reports.length}건 (오래된 순)`);
  for (const doc of reports) {
    const r = doc.data();
    console.log(`\n${doc.id}\n  ${when(r.createdAt)} · ${TARGETS[r.target]} · ${REASONS[r.reason]}`);
    if (r.detail) console.log(`  ${clean(r.detail)}`);
  }
}

function load() {
  const messages = Number(opt.messages);
  if (!Number.isInteger(messages) || messages < 1) throw new Error('--messages는 1 이상의 정수입니다.');
  return loadCase(db, id, { uid: opt.uid, messages });
}

async function show() {
  const found = await load();
  const r = found.report.data();
  console.log(`${TARGETS[r.target]} · ${REASONS[r.reason]} · ${when(r.createdAt)} · ${r.status}`);
  if (r.detail) console.log(`신고 내용: ${clean(r.detail)}`);

  if (found.target === 'story' && found.content) {
    console.log('\n[이야기]');
    for (const [k, v] of Object.entries(found.content.data())) {
      if (typeof v === 'string' && v) console.log(`  ${k}: ${clean(v)}`);
    }
  } else if (found.target === 'chat' && found.content) {
    const room = found.content.data();
    console.log(`\n[대화] ${clean(room.chatName)}`);
    for (const uid of room.member) console.log(`  멤버 ${clean(room.memberNames?.[uid])} (${uid})`);
    for (const m of found.messages) {
      const d = m.data();
      console.log(`  ${when(d.timestamp)} ${clean(d.senderName)}: ${clean(d.text)}`);
    }
  } else if (found.target !== 'user') {
    console.log('\n대상이 이미 지워졌거나, 신고자가 그 대화의 멤버가 아닙니다.');
  }

  if (found.ownerUid) {
    const u = found.owner.data();
    console.log(`\n[대상 사용자] ${clean(u?.userName) || '(프로필 없음)'} (${found.ownerUid})`);
    if (u?.userProfileInfo) console.log(`  소개: ${clean(u.userProfileInfo)}`);
    console.log(`  지난 조치 ${found.history.length}건`);
    for (const h of found.history) {
      const d = h.data();
      console.log(`  - ${when(d.at)} ${d.actions.join(', ')} (${REASONS[d.reason]}) ${clean(d.note)}`);
    }
  }
}

async function act() {
  const actions = [...new Set(opt.action.split(',').map((a) => a.trim()).filter(Boolean))];
  const found = await load();
  checkActions(found, actions);
  const keep = await docsToKeep(db, found, actions);
  console.log(`조치: ${actions.join(', ')}`);
  console.log(`대상: ${TARGETS[found.target]} ${found.targetId}`);
  if (found.ownerUid) console.log(`사용자: ${clean(found.owner.data()?.userName)} (${found.ownerUid})`);
  console.log(`먼저 저장할 문서: ${keep.length}건`);
  if (!opt.apply) {
    console.log('(dry-run) 아무것도 변경하지 않았습니다. 실행하려면 --apply를 붙이세요.');
    return;
  }

  // 계정을 지우면 메일 주소도 사라지므로 먼저 읽는다.
  const email = found.ownerUid
    ? (await auth.getUser(found.ownerUid).catch(() => null))?.email : null;
  if (keep.length > 0) {
    mkdirSync(backupDir, { recursive: true, mode: 0o700 });
    const file = join(backupDir, `moderation-${new Date().toISOString().replace(/[:.]/g, '-')}.json`);
    const docs = keep.map((d) => ({ path: d.ref.path, data: serialize(d.data()) }));
    writeFileSync(file, JSON.stringify(docs, null, 2), { mode: 0o600 });
    chmodSync(file, 0o600);
    console.log(`저장: ${file}`);
  }
  const closed = await applyActions(db, auth, found, actions, opt.note);
  console.log(`완료. 같은 대상의 신고 ${closed}건을 닫았습니다.`);
  if (actions.some((a) => a !== 'dismiss')) {
    console.log(`안내 메일은 직접 보내세요: ${email ?? '(메일 없음)'}`);
  }
}

async function unsuspend() {
  const user = await auth.getUser(id);
  console.log(`${id}: ${user.disabled ? '이용 정지 중' : '정지 상태가 아님'}`);
  if (!user.disabled) return;
  if (!opt.apply) return console.log('(dry-run) 풀려면 --apply를 붙이세요.');
  await setSuspended(auth, id, false);
  console.log('이용 정지를 풀었습니다.');
}
