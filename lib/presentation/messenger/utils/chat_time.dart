/// 채팅방 목록의 보낸 시간 (짧게)
///
/// 1분 안: 방금 / 1시간 안: N분 / 오늘: N시간 / 어제: 어제 / 7일 안: N일 /
/// 4주 안: N주 / 1년 안: N개월 / 그 전: N년
String formatRoomTime(DateTime time, DateTime now) {
  final diff = now.difference(time);
  if (diff.inMinutes < 1) return '방금';
  if (diff.inHours < 1) return '${diff.inMinutes}분';

  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(time.year, time.month, time.day);
  final days = today.difference(day).inDays;
  if (days <= 0) return '${diff.inHours}시간';
  if (days == 1) return '어제';
  // 요일("월")은 "N개월"과 헷갈려서 쓰지 않는다.
  if (days < 7) return '$days일';
  if (days < 28) return '${days ~/ 7}주';
  // 달력 기준으로 센 개월 수 (날짜가 아직 안 지났으면 한 달 덜 지난 것)
  var months = (now.year - time.year) * 12 + now.month - time.month;
  if (now.day < time.day) months--;
  if (months < 1) return '4주';
  if (months < 12) return '$months개월';
  return '${months ~/ 12}년';
}
