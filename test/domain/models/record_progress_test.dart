import 'package:flutter_test/flutter_test.dart';
import 'package:music_is_life/domain/models/record_progress.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/presentation/core/utils/story_stats.dart';
import 'package:music_is_life/presentation/core/widgets/record_title.dart';

void main() {
  final first = DateTime(2025, 3, 10, 22);

  group('recordVolumeNumber', () {
    test('첫 기록을 남긴 해가 1집, 1월 1일마다 다음 집', () {
      expect(recordVolumeNumber(first, DateTime(2025, 3, 10, 23)), 1);
      expect(recordVolumeNumber(first, DateTime(2025, 12, 31, 23)), 1);
      expect(recordVolumeNumber(first, DateTime(2026, 1, 1)), 2);
      expect(recordVolumeNumber(first, DateTime(2028, 1, 1)), 4);
      expect(recordVolumeStart(first, 2), DateTime(2026));
    });
  });

  group('nextRecordProgress', () {
    (int, int) next(
            {DateTime? f,
            DateTime? last,
            int vol = 1,
            int days = 0,
            required DateTime now}) =>
        nextRecordProgress(
            first: f, lastRecordAt: last, volume: vol, days: days, now: now);

    test('첫 기록이면 Vol.1 첫날', () {
      expect(next(now: DateTime(2026, 12, 6)), (1, 1));
    });

    test('같은 날 두 번째 기록은 그대로, 다음 날이면 하루 늘린다', () {
      final last = DateTime(2025, 6, 1, 21);
      expect(
          next(f: first, last: last, days: 40, now: DateTime(2025, 6, 1, 23)),
          (1, 40));
      expect(
          next(f: first, last: last, days: 40, now: DateTime(2025, 6, 2, 0, 5)),
          (1, 41));
    });

    test('새해가 됐거나 예전 기록(마지막 기록 시간 없음)이면 1부터 센다', () {
      expect(
          next(
              f: first,
              last: DateTime(2025, 12, 31, 23),
              days: 300,
              now: DateTime(2026, 1, 1, 0, 10)),
          (2, 1));
      expect(
          next(
              f: first, last: null, vol: 0, days: 0, now: DateTime(2025, 6, 1)),
          (1, 1));
    });
  });

  group('프로필의 레코드 칭호', () {
    test('저장된 Vol이 지금 Vol이면 기록한 날로 칭호를 정하고, 지난 Vol이면 없다', () {
      final profile = UserProfile(
          uid: 'a',
          userName: 'a',
          firstStoryAt: first,
          recordVolume: 1,
          recordDays: 60);
      expect(profile.recordTitle(DateTime(2025, 12, 31)), RecordTitle.keeper);
      expect(profile.recordTitle(DateTime(2026, 1, 1)), isNull);
      expect(
          const UserProfile(uid: 'b', userName: 'b')
              .recordTitle(DateTime(2026, 1, 1)),
          isNull);
    });
  });
}
