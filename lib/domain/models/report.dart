/// 신고 사유 (신고 시트에 이 순서로 보여 준다)
enum ReportReason {
  spam('스팸 · 광고'),
  abuse('욕설 · 비하 · 혐오 표현'),
  sexual('성적인 내용'),
  privacy('개인정보 노출'),
  copyright('저작권 침해'),
  other('기타');

  const ReportReason(this.label);

  final String label;
}

/// 무엇을 신고하는지
enum ReportTarget {
  story('이야기'),
  user('사용자'),
  chat('대화');

  const ReportTarget(this.label);

  final String label;
}

/// 신고 한 건. 운영자가 Firebase 콘솔의 `reports`에서 확인한다.
class Report {
  const Report({
    required this.target,
    required this.targetId,
    required this.reason,
    this.targetUid,
    this.detail = '',
  });

  final ReportTarget target;

  /// 이야기 ID, 사용자 uid, 채팅방 ID
  final String targetId;

  /// 신고당한 사람 (단체 대화처럼 한 사람을 가리킬 수 없으면 null)
  final String? targetUid;

  final ReportReason reason;

  /// [ReportReason.other]일 때 적은 내용
  final String detail;

  /// 짧게 쓰는 칸의 최대 글자 수
  static const maxDetailLength = 300;
}
