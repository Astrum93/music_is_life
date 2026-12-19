import 'package:intl/intl.dart';

final _thousands = NumberFormat('#,##0');

/// 1284 → "1,284"
String formatCount(int value) => _thousands.format(value);

/// 반응 수(울림·방명록) 표시: 942 → "942", 1000 → "1.0k", 1284 → "1.2k", 153000 → "153k", 1200000 → "1.2M"
///
/// 반올림하지 않고 버려서 실제보다 커 보이지 않게 한다. (1999 → "1.9k")
String formatReactionCount(int value) {
  if (value < 1000) return '$value';
  if (value < 1000000) return _compact(value, 1000, 'k');
  return _compact(value, 1000000, 'M');
}

/// [unit]으로 나눈 값을 100 미만이면 소수점 한 자리, 그 이상은 정수로 (모두 버림)
String _compact(int value, int unit, String suffix) {
  final tenths = value * 10 ~/ unit; // 0.1 단위로 버림
  return tenths < 1000
      ? '${tenths ~/ 10}.${tenths % 10}$suffix'
      : '${tenths ~/ 10}$suffix';
}

/// 가입일부터 지난 날: 412 → "D+412"
String formatDayCount(int days) => 'D+${formatCount(days)}';
