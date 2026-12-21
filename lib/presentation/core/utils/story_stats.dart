import 'package:flutter/painting.dart';
import 'package:music_is_life/presentation/core/widgets/record_title.dart';
import 'package:music_is_life/presentation/core/widgets/tier_badge.dart';
import 'package:music_is_life/domain/models/content.dart';
import 'package:music_is_life/domain/models/record_progress.dart';
import 'package:music_is_life/domain/models/user_profile.dart';

/// 게시물 목록에서 작성자별 기록(몇 번째 이야기, 기록 수, DAY 1)을 계산한다.
///
/// 목록에 작성자의 게시물이 전부 있을 때만 맞는 값이 나온다. (내 게시물, 검색 화면)
/// 피드처럼 일부만 읽은 목록에서 다른 사람의 기록은 [ProfileStoryRecord]로 프로필에서 읽는다.
/// 몇 번째 이야기인지는 게시물에 저장된 storyNumber를 먼저 쓴다.
///
/// 사용자 데이터에 가입일이 없어서, 지금은 첫 이야기를 남긴 날을 DAY 1로 본다.
/// TODO(redesign): 프로필에 가입일(joinedAt)을 저장하면 그 날짜로 바꾼다.
class StoryStats {
  StoryStats(List<Content> contents) {
    for (final content in contents) {
      (_byAuthor[content.authorUid] ??= []).add(content);
    }
    for (final stories in _byAuthor.values) {
      stories.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      for (var i = 0; i < stories.length; i++) {
        _indexById[stories[i].id] = i + 1;
      }
    }
  }

  final _byAuthor = <String, List<Content>>{};
  final _indexById = <String, int>{};

  /// 작성자의 몇 번째 이야기인지 (1부터). 저장된 storyNumber가 있으면 그 값을 쓴다.
  int indexOf(Content content) => content.storyNumber > 0
      ? content.storyNumber
      : _indexById[content.id] ?? 1;

  /// 작성자가 남긴 이야기 수
  int countOf(String authorUid) => _byAuthor[authorUid]?.length ?? 0;

  Tier? tierOf(String authorUid) => Tier.fromCount(countOf(authorUid));

  /// 작성자의 이야기 (오래된 순)
  List<Content> storiesOf(String authorUid) =>
      List.unmodifiable(_byAuthor[authorUid] ?? const <Content>[]);

  /// DAY 1부터 오늘까지의 날 수. DAY 1 당일이 D+1이다. 기록이 없으면 0.
  int dayCountOf(String authorUid, DateTime now) {
    final stories = _byAuthor[authorUid];
    if (stories == null || stories.isEmpty) return 0;
    return dayCountSince(stories.first.createdAt, now);
  }
}

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// 게시물에 저장된 "몇 번째 이야기" (예전 게시물처럼 값이 없으면 1)
int storyIndexOf(Content content) =>
    content.storyNumber > 0 ? content.storyNumber : 1;

/// [first]부터 [now]까지의 날 수. [first] 당일이 D+1이다. [first]가 없으면 0.
int dayCountSince(DateTime? first, DateTime now) =>
    first == null ? 0 : _dateOnly(now).difference(_dateOnly(first)).inDays + 1;

/// 프로필에 저장된 작성자 기록(storyCount·firstStoryAt). 게시물을 쓸 때 함께 갱신된다.
/// 프로필을 아직 불러오지 못했으면(null) 기록이 없는 것으로 본다.
extension ProfileStoryRecord on UserProfile? {
  int get storyCount => this?.storyCount ?? 0;

  Tier? get tier => Tier.fromCount(storyCount);

  int dayCount(DateTime now) => dayCountSince(this?.firstStoryAt, now);

  /// 이번 Vol의 레코드 칭호. 저장된 기록이 지난 Vol 것이면 이번 Vol에는 아직 없다(null).
  RecordTitle? recordTitle(DateTime now) {
    final first = this?.firstStoryAt;
    if (first == null) return null;
    if (this!.recordVolume != recordVolumeNumber(first, now)) return null;
    return RecordTitle.fromDays(this!.recordDays);
  }
}

/// 홈 "지금 공감받는 이야기": 곡이 붙은 이야기 중 공감이 많은 순 (같으면 최신순)
List<Content> pickHotStories(List<Content> contents, {int limit = 10}) {
  final withTrack = contents.where((c) => c.track != null).toList()
    ..sort((a, b) {
      final byResonance = b.likeCount.compareTo(a.likeCount);
      return byResonance != 0
          ? byResonance
          : b.createdAt.compareTo(a.createdAt);
    });
  return withTrack.take(limit).toList();
}

/// "N년 전 오늘": 예전 해의 오늘과 같은 날짜에 남긴 내 이야기 중 가장 최근 것
Content? pickMemory(List<Content> mine, DateTime now) {
  Content? best;
  for (final c in mine) {
    final d = c.createdAt;
    if (d.year < now.year && d.month == now.month && d.day == now.day) {
      if (best == null || d.isAfter(best.createdAt)) best = c;
    }
  }
  return best;
}

/// 기념할 만한 순번: 칭호 기준(30·100·365·1,000)이거나 100 단위
bool isMilestoneIndex(int index) =>
    Tier.values.any((t) => t.threshold == index) ||
    (index >= 100 && index % 100 == 0);

class Milestone {
  const Milestone({required this.content, required this.index});

  final Content content;

  /// 몇 번째 이야기인지
  final int index;

  /// 이 이야기로 새로 받은 칭호 (칭호 기준이 아닌 기념이면 null)
  Tier? get reachedTier {
    for (final tier in Tier.values) {
      if (tier.threshold == index) return tier;
    }
    return null;
  }
}

/// 최근 [within] 안에 나온 기념 이야기 중 가장 최근 것
Milestone? pickRecentMilestone(
  List<Content> contents,
  StoryStats stats,
  DateTime now, {
  Duration within = const Duration(days: 7),
}) {
  Milestone? best;
  for (final c in contents) {
    if (now.difference(c.createdAt) > within) continue;
    final index = stats.indexOf(c);
    if (!isMilestoneIndex(index)) continue;
    if (best == null || c.createdAt.isAfter(best.content.createdAt)) {
      best = Milestone(content: c, index: index);
    }
  }
  return best;
}

const _spectrumPalette = <Color>[
  Color(0xFFE76F51), Color(0xFF264653), Color(0xFF2A9D8F), Color(0xFFE9C46A), //
  Color(0xFFF4A261), Color(0xFF6D597A), Color(0xFF1D3557), Color(0xFFA8DADC),
  Color(0xFFC8553D), Color(0xFF84A59D), Color(0xFF355E3B), Color(0xFFB5838D),
  Color(0xFFFF5C8A), Color(0xFF3FD0E0), Color(0xFF9B7BFF), Color(0xFFF2CC8F),
];

/// 스펙트럼 팔레트 (웰컴 화면 예시처럼 곡 없이 스펙트럼을 그릴 때 쓴다)
List<Color> get spectrumPalette => _spectrumPalette;

/// 스펙트럼에 쓸 이야기의 색.
///
/// 앨범 대표색이 아직 저장돼 있지 않아서, 같은 곡이면 늘 같은 색이 나오도록
/// 곡 정보로 팔레트에서 고른다.
/// TODO(redesign): 게시물을 저장할 때 앨범 대표색을 함께 저장하고 그 값을 쓴다.
Color spectrumColorOf(Content content) => spectrumColorForKey(
    content.track?.imageUrl ?? content.track?.name ?? content.id);

/// [spectrumColorOf]와 같은 규칙으로, 곡 정보(앨범 주소 등) 문자열에서 색을 고른다.
/// 프로필의 나의 인생곡처럼 게시물이 아닌 곳에서 같은 곡에 같은 색을 쓰기 위해서다.
Color spectrumColorForKey(String key) {
  final hash = key.codeUnits.fold<int>(0, (h, u) => (h * 31 + u) & 0x7fffffff);
  return _spectrumPalette[hash % _spectrumPalette.length];
}

/// 이야기를 남긴 서로 다른 날의 수 ("기록한 날 241일")
int recordedDayCount(List<Content> stories) =>
    stories.map((c) => _dateOnly(c.createdAt)).toSet().length;

/// 레코드 칭호를 세는 한 해: 달력의 한 해가 "N집" (첫 기록을 남긴 해가 1집, 디스코그래피와 같은 기준)
class RecordVolume {
  const RecordVolume({
    required this.volume,
    required this.start,
    required this.end,
    required this.recordedDays,
  });

  /// 1부터
  final int volume;

  /// 이 Vol의 첫날 (자정)
  final DateTime start;

  /// 다음 Vol의 첫날 (이 날은 포함하지 않는다)
  final DateTime end;

  /// 이 Vol 안에서 이야기를 남긴 서로 다른 날의 수
  final int recordedDays;

  RecordTitle? get title => RecordTitle.fromDays(recordedDays);

  RecordTitle? get next => RecordTitle.nextAfter(recordedDays);

  /// [now]부터 이 Vol이 끝날 때까지 남은 날 수 (오늘 포함)
  int daysLeft(DateTime now) => end.difference(_dateOnly(now)).inDays;
}

/// [volume] 안에서 기록한 날마다 한 줄씩 칠할 색 (날짜순). 하루에 여러 곡이면 그날 첫 곡의 색.
List<Color> recordVolumeColors(List<Content> stories, RecordVolume volume) {
  final byDay = <DateTime, Content>{};
  for (final c in stories) {
    final d = _dateOnly(c.createdAt);
    if (d.isBefore(volume.start) || !d.isBefore(volume.end)) continue;
    final first = byDay[d];
    if (first == null || c.createdAt.isBefore(first.createdAt)) byDay[d] = c;
  }
  final days = byDay.keys.toList()..sort();
  return [for (final d in days) spectrumColorOf(byDay[d]!)];
}

/// [now]가 속한 Vol. 기록이 없으면 null.
RecordVolume? currentRecordVolume(List<Content> stories, DateTime now) {
  if (stories.isEmpty) return null;
  final first =
      stories.map((c) => c.createdAt).reduce((a, b) => a.isBefore(b) ? a : b);
  final volume = recordVolumeNumber(first, now);
  final start = recordVolumeStart(first, volume);
  final end = recordVolumeStart(first, volume + 1);
  final days = stories
      .map((c) => _dateOnly(c.createdAt))
      .where((d) => !d.isBefore(start) && d.isBefore(end))
      .toSet()
      .length;
  return RecordVolume(
      volume: volume, start: start, end: end, recordedDays: days);
}

/// 디스코그래피의 한 장: 한 해의 이야기를 묶은 "N집" (레코드 칭호와 같은 기준)
class DiscographyVolume {
  const DiscographyVolume({
    required this.volume,
    required this.start,
    required this.end,
    required this.stories,
  });

  /// 첫 기록을 남긴 해가 1집
  final int volume;

  /// 몇 년도인지
  int get year => start.year;

  /// 이 집의 첫날 (그해 1월 1일)
  final DateTime start;

  /// 다음 해 1월 1일 (이 날은 포함하지 않는다)
  final DateTime end;

  /// 그해 이야기 (오래된 순)
  final List<Content> stories;

  /// 올해라서 아직 기록이 쌓이는 중인지
  bool isRecording(DateTime now) {
    final today = _dateOnly(now);
    return !today.isBefore(start) && today.isBefore(end);
  }
}

/// 내 이야기를 해마다 묶는다. 최신 집이 앞에 온다.
///
/// 이야기가 없는 해가 있어도 번호는 첫 해부터 해마다 하나씩 센다.
List<DiscographyVolume> discographyOf(List<Content> stories) {
  if (stories.isEmpty) return const [];
  final first =
      stories.map((c) => c.createdAt).reduce((a, b) => a.isBefore(b) ? a : b);
  final byVolume = <int, List<Content>>{};
  for (final c in stories) {
    (byVolume[recordVolumeNumber(first, c.createdAt)] ??= []).add(c);
  }
  final volumes = byVolume.keys.toList()..sort((a, b) => b.compareTo(a));
  return [
    for (final volume in volumes)
      DiscographyVolume(
        volume: volume,
        start: recordVolumeStart(first, volume),
        end: recordVolumeStart(first, volume + 1),
        stories: byVolume[volume]!
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt)),
      ),
  ];
}

/// 타임라인의 한 달 묶음
class MonthGroup {
  const MonthGroup({
    required this.year,
    required this.month,
    required this.stories,
  });

  final int year;
  final int month;

  /// 그달 이야기 (최신순)
  final List<Content> stories;
}

/// 이야기를 달마다 묶는다. 최신 달이 앞에 오고, 달 안에서도 최신순이다.
List<MonthGroup> groupByMonth(List<Content> stories) {
  final sorted = [...stories]
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  final groups = <MonthGroup>[];
  for (final c in sorted) {
    final last = groups.isEmpty ? null : groups.last;
    if (last != null &&
        last.year == c.createdAt.year &&
        last.month == c.createdAt.month) {
      last.stories.add(c);
    } else {
      groups.add(MonthGroup(
        year: c.createdAt.year,
        month: c.createdAt.month,
        stories: [c],
      ));
    }
  }
  return groups;
}
