import 'package:flutter_test/flutter_test.dart';
import 'package:music_is_life/presentation/messenger/utils/chat_time.dart';

void main() {
  // 2026-12-04(금) 15:00
  final now = DateTime(2026, 12, 4, 15);

  test('채팅방 목록의 보낸 시간을 짧게 보여 준다', () {
    expect(
        formatRoomTime(now.subtract(const Duration(seconds: 30)), now), '방금');
    expect(formatRoomTime(now.subtract(const Duration(minutes: 2)), now), '2분');
    expect(formatRoomTime(DateTime(2026, 12, 4, 9), now), '6시간');
    expect(formatRoomTime(DateTime(2026, 12, 3, 23), now), '어제');
    expect(formatRoomTime(DateTime(2026, 11, 30, 10), now), '4일');
    expect(formatRoomTime(DateTime(2026, 11, 20), now), '2주');
    // 28일은 넘었지만 아직 한 달이 안 됨 (11/5 → 12/4)
    expect(formatRoomTime(DateTime(2026, 11, 5), now), '4주');
    expect(formatRoomTime(DateTime(2026, 11, 4), now), '1개월');
    expect(formatRoomTime(DateTime(2026, 10, 1), now), '2개월');
    expect(formatRoomTime(DateTime(2025, 12, 5), now), '11개월');
    expect(formatRoomTime(DateTime(2025, 12, 4), now), '1년');
    expect(formatRoomTime(DateTime(2023, 1, 1), now), '3년');
  });
}
