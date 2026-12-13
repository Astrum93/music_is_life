/// 레코드 칭호를 세는 "N집" 계산 (코드에서는 volume)
///
/// 한 집은 달력의 한 해다. 첫 기록을 남긴 해가 1집이고, 1월 1일마다 다음 집이 시작된다.
/// 일기처럼 "그해 몇 번 썼나"를 세기 위해서다.
/// 날짜는 기기의 현지 날짜로 센다. 하루에 여러 번 기록해도 하루다.
library;

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// [first]로 시작한 기록의 [volume]집 첫날 (그해 1월 1일 자정)
DateTime recordVolumeStart(DateTime first, int volume) =>
    DateTime(first.toLocal().year + volume - 1);

/// [now]가 [first]로 시작한 기록의 몇 집인지 (첫 기록을 남긴 해가 1집)
int recordVolumeNumber(DateTime first, DateTime now) =>
    now.toLocal().year - first.toLocal().year + 1;

/// 새 이야기를 남길 때 프로필에 저장할 (집 번호, 올해 기록한 날 수)
///
/// - 첫 기록이면 (1, 1)
/// - 저장된 집이 올해 집과 다르면 새해 첫 기록 → (올해 집, 1)
/// - 마지막 기록이 오늘이면 그대로, 아니면 하루 늘린다.
(int volume, int days) nextRecordProgress({
  required DateTime? first,
  required DateTime? lastRecordAt,
  required int volume,
  required int days,
  required DateTime now,
}) {
  if (first == null) return (1, 1);
  final current = recordVolumeNumber(first, now);
  if (current != volume || lastRecordAt == null) return (current, 1);
  final sameDay = _dateOnly(lastRecordAt.toLocal()) == _dateOnly(now.toLocal());
  return (current, sameDay ? days : days + 1);
}
