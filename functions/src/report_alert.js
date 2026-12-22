// 새 신고를 Slack으로 알릴 때 쓰는 순수 함수들.
//
// 외부 서비스로 나가는 글이라 종류·사유만 담는다. uid·닉네임·신고 내용은 넣지 않는다.
// 내용은 운영자가 tool/firestore/reports.mjs로 본다.

const TARGETS = { story: '이야기', user: '사용자', chat: '대화' };

// 사유 이름은 앱의 report.dart와 같다. hours는 확인 목표 시간.
const REASONS = {
  spam: { label: '스팸 · 광고', hours: 72 },
  abuse: { label: '욕설 · 비하 · 혐오 표현', hours: 24 },
  sexual: { label: '성적인 내용', hours: 24 },
  privacy: { label: '개인정보 노출', hours: 24 },
  copyright: { label: '저작권 침해', hours: 72 },
  other: { label: '기타', hours: 72 },
};

/** 새로 열린 신고만 알린다. 처리 전에 같은 대상을 다시 신고한 것은 건너뛴다. */
export function shouldAlert(before, after) {
  return after?.status === 'open' && before?.status !== 'open';
}

export function alertText(report, { isProd }) {
  const target = TARGETS[report.target] ?? '알 수 없음';
  const reason = REASONS[report.reason] ?? REASONS.other;
  const due = reason.hours === 24 ? '24시간 안' : '3일 안';
  return `${isProd ? '' : '[개발용] '}🚨 새 신고: ${target} / ${reason.label}\n확인 목표: ${due}`;
}

/**
 * Slack 웹훅으로 보낸다.
 * 잠깐의 장애(429·5xx·네트워크)는 던져서 Functions가 다시 시도하게 하고,
 * 주소가 틀린 것처럼 다시 해도 안 되는 실패는 false를 돌려준다.
 */
export async function sendToSlack(url, text, fetchFn = fetch) {
  const response = await fetchFn(url, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ text }),
  });
  if (response.ok) return true;
  if (response.status === 429 || response.status >= 500) {
    throw new Error(`Slack 응답 ${response.status}`);
  }
  return false;
}
