// 채팅방 목록을 상황별로 확인하려고 [대상 계정 + 더미 사용자] 채팅방을 만들거나 지운다. (기본 dry-run)
//
// 사용법:
//   GOOGLE_APPLICATION_CREDENTIALS=/path/to/key.json node seed-dummy-chats.mjs --email <메일> [--apply]
//   GOOGLE_APPLICATION_CREDENTIALS=/path/to/key.json node seed-dummy-chats.mjs --remove [--apply]
//
// - 더미 사용자(seed-dummy-users.mjs)가 먼저 있어야 한다.
// - 만든 채팅방에는 isDummy: true를 붙인다. 다시 실행하면 더미 채팅방을 모두 지우고 새로 만든다.
// - --remove: 더미 채팅방과 그 메시지를 모두 지운다. 진짜 채팅방은 건드리지 않는다.
// - 시간은 실행한 시각 기준이다. (방금, N분, N시간, 어제, 요일, N주, 날짜가 모두 보이게)
//
// --apply 전에 반드시 `npm run backup`을 먼저 돌린다.
import { Timestamp } from 'firebase-admin/firestore';
import { db, auth } from './lib/admin.mjs';
import { DUMMY_USERS } from './seed/dummy-data.mjs';

const apply = process.argv.includes('--apply');
const remove = process.argv.includes('--remove');
const emailArg = process.argv[process.argv.indexOf('--email') + 1];

console.log(`${apply ? '[APPLY]' : '[DRY-RUN]'} ${remove ? '더미 채팅방 삭제' : '더미 채팅방 만들기'}\n`);

const rooms = db.collection('UserChats');

async function deleteDummyRooms() {
  const docs = (await rooms.where('isDummy', '==', true).get()).docs;
  let messageCount = 0;
  for (const d of docs) {
    const messages = await d.ref.collection('messages').get();
    messageCount += messages.size;
    if (apply) {
      for (let i = 0; i < messages.docs.length; i += 400) {
        const batch = db.batch();
        messages.docs.slice(i, i + 400).forEach((m) => batch.delete(m.ref));
        await batch.commit();
      }
      await d.ref.delete();
    }
  }
  console.log(`기존 더미 채팅방 ${docs.length}개, 메시지 ${messageCount}개 삭제${apply ? '' : ' 예정'}`);
}

if (remove) {
  await deleteDummyRooms();
  process.exit(0);
}

if (!emailArg || emailArg.startsWith('--')) {
  console.error('--email <대상 계정 메일>을 지정하세요.');
  process.exit(1);
}

// 대상 계정과 더미 사용자
const me = await auth.getUserByEmail(emailArg);
const myName = (await db.collection('UserInfo').doc(me.uid).get()).data()?.userName ?? emailArg;
const dummies = {};
for (const u of DUMMY_USERS) {
  const uid = (await auth.getUserByEmail(`dummy-${u.key}@example.com`)).uid;
  dummies[u.key] = { uid, name: u.userName };
}
const D = dummies;
console.log(`대상: ${myName} (${me.uid})`);
console.log(`더미: ${Object.values(D).map((d) => d.name).join(', ')}\n`);

const now = Date.now();
const MIN = 60 * 1000;
const HOUR = 60 * MIN;
const DAY = 24 * HOUR;
const ago = (ms) => Timestamp.fromMillis(now - ms);

/**
 * 상황별 채팅방
 * - members: 더미 key 목록 (대상 계정은 자동으로 들어간다)
 * - messages: [보낸 사람 key('me' = 대상), 글, 몇 ms 전] (오래된 것부터)
 * - unread: 대상이 안 읽은 메시지 수 (마지막 N개가 다른 사람 메시지여야 자연스럽다)
 */
const SCENARIOS = [
  {
    name: '새벽산책',
    note: '1:1 · 안 읽은 메시지 3개 · 방금',
    members: ['dawn'],
    messages: [
      ['me', '어제 추천해 준 곡 계속 듣고 있어요', 2 * HOUR],
      ['dawn', '그쵸? 새벽에 들으면 더 좋아요', 90 * MIN],
      ['dawn', '하나 더 추천해도 돼요?', 5 * MIN],
      ['dawn', '이건 비 오는 날 아침에 들으면 진짜 좋아요', 3 * MIN],
      ['dawn', '이 곡 새벽에 들으면 진짜 좋아요. 처음 들었을 때 버스 창밖으로 해 뜨는 거 보면서 들었는데 그때 생각이 나요', 20 * 1000],
    ],
    unread: 3,
  },
  {
    name: '주말 플레이리스트 모임',
    note: '5명 · 안 읽은 메시지 120개(99+) · N분',
    members: ['dawn', 'commute', 'summer', 'cafe'],
    messages: [
      ['me', '이번 주 주제는 "비 오는 날"로 해요', 3 * HOUR],
      // 안 읽은 메시지 120개 (아래에서 채운다)
    ],
    flood: { count: 120, from: ['dawn', 'commute', 'summer', 'cafe'], endAgo: 12 * MIN },
    unread: 120,
  },
  {
    name: '퇴근길DJ',
    note: '1:1 · 다 읽음(내가 마지막) · N시간',
    members: ['commute'],
    messages: [
      ['commute', '오늘 퇴근길 곡 뭐 들어요?', 4 * HOUR],
      ['me', '저는 요즘 재즈만 들어요', 3 * HOUR],
    ],
    unread: 0,
  },
  {
    name: '카페 음악 추천',
    note: '3명 · 즐겨찾기 · 안 읽은 메시지 1개 · 어제',
    members: ['cafe', 'summer'],
    liked: true,
    messages: [
      ['me', '가게에서 틀 만한 곡 추천해 주세요', 30 * HOUR],
      ['summer', '보사노바 어때요?', 29 * HOUR],
      ['cafe', '내일 오픈할 때 틀어 볼게요!', 26 * HOUR],
    ],
    unread: 1,
  },
  {
    name: '여름바다',
    note: '1:1 · 다 읽음 · 요일(4일 전)',
    members: ['summer'],
    messages: [
      ['summer', '파도 소리 들어간 곡 좋더라', 4 * DAY + HOUR],
      ['me', '저도 그 곡 좋아해요', 4 * DAY],
    ],
    unread: 0,
  },
  {
    name: '런닝 BGM',
    note: '4명 · 다 읽음 · N주',
    members: ['run', 'commute', 'dawn'],
    messages: [
      ['run', '이번 주말 10km 같이 뛰어요', 15 * DAY],
      ['commute', 'BPM 170짜리로 모아 볼게요', 15 * DAY - HOUR],
    ],
    unread: 0,
  },
  {
    name: '작년 겨울 노래',
    note: '6명(외 N명) · 다 읽음 · 작년 날짜',
    members: ['dawn', 'commute', 'summer', 'cafe', 'run'],
    messages: [
      ['cafe', '눈 오는 날 듣던 노래 기억나요?', 400 * DAY],
      ['me', '그럼요, 아직도 들어요', 399 * DAY],
    ],
    unread: 0,
  },
  {
    name: '런닝크루',
    note: '1:1 · 지웠다가 새 메시지가 와서 다시 나타남 · 지우기 전 대화는 안 보임',
    members: ['run'],
    hiddenAgo: 2 * DAY,
    messages: [
      ['run', '(지우기 전 대화라 안 보여야 해요)', 3 * DAY],
      ['me', '(지우기 전 대화라 안 보여야 해요)', 3 * DAY - HOUR],
      ['run', '오랜만이에요! 요즘도 뛰어요?', 40 * MIN],
    ],
    unread: 1,
  },
  {
    name: '새로 만든 방',
    note: '2명 · 메시지 없음 · 시간 없음',
    members: ['cafe'],
    createdAgo: 20 * MIN,
    messages: [],
    unread: 0,
  },
  {
    name: '내가 지운 방',
    note: '1:1 · 지운 뒤 새 메시지 없음 → 목록에 안 보여야 함',
    members: ['summer'],
    hiddenAgo: HOUR,
    messages: [['summer', '(이 방은 목록에 안 보여야 해요)', 2 * HOUR]],
    unread: 0,
  },
];

// 120개 같은 많은 메시지 채우기
const FLOOD_LINES = ['좋아요!', '이 곡 어때요?', '저도 추천할게요', 'ㅋㅋㅋ 공감', '플리에 넣었어요', '오 처음 들어봐요', '비 오는 날엔 이거죠'];
for (const s of SCENARIOS) {
  if (!s.flood) continue;
  const { count, from, endAgo } = s.flood;
  for (let i = 0; i < count; i++) {
    const sender = from[i % from.length];
    const line = i === count - 1 ? '다들 오늘 올린 곡 한 번씩 들어 봐요 🎧' : FLOOD_LINES[i % FLOOD_LINES.length];
    s.messages.push([sender, line, endAgo + (count - 1 - i) * MIN]);
  }
}

await deleteDummyRooms();

for (const s of SCENARIOS) {
  const memberKeys = s.members;
  const member = [me.uid, ...memberKeys.map((k) => D[k].uid)];
  const memberNames = { [me.uid]: myName, ...Object.fromEntries(memberKeys.map((k) => [D[k].uid, D[k].name])) };
  const uidOf = (k) => (k === 'me' ? me.uid : D[k].uid);
  const nameOf = (k) => (k === 'me' ? myName : D[k].name);
  const first = s.messages[0];
  const last = s.messages.at(-1);

  // 더미 멤버의 안 읽은 수: 자기가 보낸 마지막 메시지 뒤로 남이 보낸 수 (자연스럽게 보이게)
  const unread = { [me.uid]: s.unread };
  for (const k of memberKeys) {
    let n = 0;
    for (let i = s.messages.length - 1; i >= 0 && s.messages[i][0] !== k; i--) n++;
    unread[D[k].uid] = n;
  }

  const data = {
    chatName: s.name,
    chatImage: '',
    managerUid: me.uid,
    member,
    memberNames,
    likedMember: s.liked ? [me.uid] : [],
    createdAt: ago(s.createdAgo ?? (first ? first[2] + MIN : MIN)),
    unread,
    isDummy: true,
    ...(last && {
      lastMessage: { text: last[1], senderUid: uidOf(last[0]), senderName: nameOf(last[0]), sentAt: ago(last[2]) },
    }),
    ...(s.hiddenAgo && { hiddenAt: { [me.uid]: ago(s.hiddenAgo) } }),
  };
  console.log(`- ${s.name}  [${s.note}]  멤버 ${member.length}명, 메시지 ${s.messages.length}개, 안 읽음 ${s.unread}`);

  if (!apply) continue;
  const ref = rooms.doc();
  await ref.set(data);
  for (let i = 0; i < s.messages.length; i += 400) {
    const batch = db.batch();
    for (const [k, text, msAgo] of s.messages.slice(i, i + 400)) {
      batch.set(ref.collection('messages').doc(), { sender: uidOf(k), senderName: nameOf(k), text, timestamp: ago(msAgo) });
    }
    await batch.commit();
  }
}

console.log(apply ? '\n완료' : '\n--apply를 붙이면 실제로 씁니다.');
process.exit(0);
