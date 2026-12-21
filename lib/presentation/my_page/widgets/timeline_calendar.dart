import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';
import 'package:music_is_life/domain/models/content.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';
import 'package:music_is_life/presentation/core/utils/story_stats.dart';

/// 레코드 타임라인: 한 달 달력에 기록한 날을 앨범 커버로 채운다.
///
/// 달은 ‹ ›, 달력을 좌우로 밀기, 또는 "2026년 11월"을 눌러 고른다.
/// 달력 아래에는 그 달 이야기 목록이 있고, 처음엔 [_preview]개만 보인다.
/// 첫 이야기가 있는 달부터 이번 달까지 넘길 수 있다.
class TimelineCalendar extends StatefulWidget {
  const TimelineCalendar({
    super.key,
    required this.stories,
    required this.now,
    required this.indexOf,
    required this.onOpen,
  });

  /// 이야기 (순서는 상관없다). 비어 있으면 안 된다.
  final List<Content> stories;
  final DateTime now;

  /// 몇 번째 이야기인지 (#번호)
  final int Function(Content) indexOf;
  final ValueChanged<Content> onOpen;

  @override
  State<TimelineCalendar> createState() => _TimelineCalendarState();
}

class _TimelineCalendarState extends State<TimelineCalendar> {
  static const _preview = 3;
  static double get _gap => 4.0.w;
  static const _weekdays = ['일', '월', '화', '수', '목', '금', '토'];

  late PageController _controller;
  late int _page;
  var _expanded = false;

  /// 첫 이야기가 있는 달 (1일)
  DateTime get _first {
    final first = widget.stories
        .map((s) => s.createdAt)
        .reduce((a, b) => a.isBefore(b) ? a : b);
    return DateTime(first.year, first.month);
  }

  DateTime get _last => DateTime(widget.now.year, widget.now.month);

  int get _monthCount =>
      (_last.year - _first.year) * 12 + _last.month - _first.month + 1;

  DateTime _monthAt(int page) => DateTime(_first.year, _first.month + page);

  int _pageOf(DateTime month) =>
      (month.year - _first.year) * 12 + month.month - _first.month;

  @override
  void initState() {
    super.initState();
    _page = _monthCount - 1;
    _controller = PageController(initialPage: _page);
  }

  @override
  void didUpdateWidget(TimelineCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 이야기가 늘거나 줄어 넘길 수 있는 달이 바뀌면 범위 안으로 맞춘다.
    if (_page >= _monthCount) _page = _monthCount - 1;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// 그 달 이야기, 최신순
  List<Content> _storiesIn(DateTime month) => widget.stories
      .where((s) =>
          s.createdAt.year == month.year && s.createdAt.month == month.month)
      .toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  void _go(int page) {
    if (page < 0 || page >= _monthCount) return;
    _controller.animateToPage(page,
        duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  Future<void> _pickMonth() async {
    final picked = await showModalBottomSheet<DateTime>(
      context: context,
      showDragHandle: true,
      builder: (_) => _MonthPicker(
        first: _first,
        last: _last,
        selected: _monthAt(_page),
        countOf: (m) => _storiesIn(m).length,
      ),
    );
    if (picked != null && mounted) _controller.jumpToPage(_pageOf(picked));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final month = _monthAt(_page);
    final stories = _storiesIn(month);
    final shown = _expanded ? stories : stories.take(_preview).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              tooltip: '이전 달',
              onPressed: _page > 0 ? () => _go(_page - 1) : null,
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Expanded(
              child: Center(
                child: InkWell(
                  onTap: _pickMonth,
                  borderRadius: AppRadius.borderS,
                  child: Padding(
                    padding:
                        EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.w),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${month.year}년 ${month.month}월 · ${formatCount(stories.length)}곡',
                          style: t.titleSmall,
                        ),
                        Icon(Icons.expand_more_rounded,
                            size: 20.w, color: c.textSecondary),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: '다음 달',
              onPressed: _page < _monthCount - 1 ? () => _go(_page + 1) : null,
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
        SizedBox(height: 6.w),
        Row(
          children: [
            for (final d in _weekdays)
              Expanded(
                child: Center(
                  child: Text(d,
                      style: t.labelSmall?.copyWith(color: c.textTertiary)),
                ),
              ),
          ],
        ),
        SizedBox(height: 6.w),
        LayoutBuilder(builder: (context, constraints) {
          final cell = (constraints.maxWidth - _gap * 6) / 7;
          // 6주 높이로 고정해서 달을 넘겨도 아래 목록이 들썩이지 않게 한다.
          return SizedBox(
            height: cell * 6 + _gap * 5,
            child: PageView.builder(
              controller: _controller,
              itemCount: _monthCount,
              onPageChanged: (p) => setState(() {
                _page = p;
                _expanded = false;
              }),
              itemBuilder: (context, p) {
                final m = _monthAt(p);
                return _MonthGrid(
                  month: m,
                  now: widget.now,
                  cell: cell,
                  gap: _gap,
                  stories: _storiesIn(m),
                  onOpen: widget.onOpen,
                );
              },
            ),
          );
        }),
        SizedBox(height: 16.w),
        if (stories.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 12.w),
            child: Text('이 달에는 남긴 이야기가 없어요',
                textAlign: TextAlign.center,
                style: t.bodySmall?.copyWith(color: c.textSecondary)),
          )
        else ...[
          Text('이 달의 이야기',
              style: t.labelLarge
                  ?.copyWith(fontSize: 13.sp, color: c.textSecondary)),
          SizedBox(height: 6.w),
          for (final story in shown)
            TimelineEntryTile(
              date: story.createdAt,
              storyIndex: widget.indexOf(story),
              title: story.title,
              trackLabel: story.track == null
                  ? '곡 없음'
                  : '${story.track!.name} · ${story.track!.artistsName}',
              cover: networkImageOrNull(story.track?.imageUrl),
              dotColor: spectrumColorOf(story),
              onTap: () => widget.onOpen(story),
            ),
          if (stories.length > _preview)
            TextButton(
              onPressed: () => setState(() => _expanded = !_expanded),
              child: Text(_expanded
                  ? '접기'
                  : '${formatCount(stories.length - _preview)}곡 더 보기'),
            ),
        ],
      ],
    );
  }
}

/// 한 달 달력 (일요일 시작). 기록한 날은 그날 마지막 이야기의 앨범 커버, 누르면 그 이야기.
class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.now,
    required this.cell,
    required this.gap,
    required this.stories,
    required this.onOpen,
  });

  final DateTime month;
  final DateTime now;
  final double cell;
  final double gap;

  /// 그 달 이야기, 최신순
  final List<Content> stories;
  final ValueChanged<Content> onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final byDay = <int, Content>{};
    for (final s in stories) {
      byDay.putIfAbsent(s.createdAt.day, () => s); // 최신순이라 먼저 온 게 그날 마지막
    }
    final lead = DateTime(month.year, month.month).weekday % 7;
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    final today = DateUtils.dateOnly(now);
    return Wrap(
      spacing: gap,
      runSpacing: gap,
      children: [
        for (var i = 0; i < lead; i++) SizedBox(width: cell, height: cell),
        for (var d = 1; d <= days; d++)
          _DayCell(
            day: d,
            size: cell,
            story: byDay[d],
            isToday: DateTime(month.year, month.month, d) == today,
            isFuture: DateTime(month.year, month.month, d).isAfter(today),
            onOpen: onOpen,
            surface: c.surface,
          ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.size,
    required this.story,
    required this.isToday,
    required this.isFuture,
    required this.onOpen,
    required this.surface,
  });

  final int day;
  final double size;
  final Content? story;
  final bool isToday;
  final bool isFuture;
  final ValueChanged<Content> onOpen;
  final Color surface;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final story = this.story;
    final radius = BorderRadius.circular(8.w);
    final border = isToday ? Border.all(color: c.accent, width: 2) : null;
    if (story == null) {
      return Container(
        width: size,
        height: size,
        alignment: Alignment.topLeft,
        padding: EdgeInsets.only(left: 5.w, top: 3.w),
        decoration: BoxDecoration(
          color: isFuture ? Colors.transparent : surface,
          borderRadius: radius,
          border: border,
        ),
        child: Text('$day',
            style: AppTypography.display(
                size: 10.w,
                weight: FontWeight.w700,
                color: isFuture
                    ? c.textTertiary.withValues(alpha: 0.5)
                    : c.textTertiary)),
      );
    }
    return Semantics(
      button: true,
      label: '$day일 ${story.title}',
      child: GestureDetector(
        onTap: () => onOpen(story),
        child: Container(
          width: size,
          height: size,
          foregroundDecoration:
              BoxDecoration(borderRadius: radius, border: border),
          child: ClipRRect(
            borderRadius: radius,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AlbumArt(
                  image: networkImageOrNull(story.track?.imageUrl),
                  size: size,
                  radius: 0,
                ),
                Positioned(
                  left: 5.w,
                  top: 3.w,
                  child: ExcludeSemantics(
                    child: Text(
                      '$day',
                      style: AppTypography.display(
                        size: 10.w,
                        weight: FontWeight.w800,
                        color: Colors.white,
                      ).copyWith(shadows: [Shadow(blurRadius: 3.w)]),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 년·월 고르기 시트: 위에 연도, 아래에 12달. 기록할 수 있는 범위 밖의 달은 누르지 못한다.
class _MonthPicker extends StatefulWidget {
  const _MonthPicker({
    required this.first,
    required this.last,
    required this.selected,
    required this.countOf,
  });

  final DateTime first;
  final DateTime last;
  final DateTime selected;
  final int Function(DateTime month) countOf;

  @override
  State<_MonthPicker> createState() => _MonthPickerState();
}

class _MonthPickerState extends State<_MonthPicker> {
  late int _year = widget.selected.year;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final years = [
      for (var y = widget.last.year; y >= widget.first.year; y--) y,
    ];
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 20.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('달 고르기', style: t.titleMedium),
            SizedBox(height: 14.w),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final y in years)
                    Padding(
                      padding: EdgeInsets.only(right: 8.w),
                      child: ChoiceChip(
                        label: Text('$y년'),
                        selected: y == _year,
                        onSelected: (_) => setState(() => _year = y),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(height: 14.w),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8.w,
              crossAxisSpacing: 8.w,
              childAspectRatio: 1.5,
              children: [
                for (var m = 1; m <= 12; m++)
                  _monthButton(context, DateTime(_year, m), c, t),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _monthButton(
      BuildContext context, DateTime month, AppColorTokens c, TextTheme t) {
    final enabled =
        !month.isBefore(widget.first) && !month.isAfter(widget.last);
    final selected = month == widget.selected;
    final count = enabled ? widget.countOf(month) : 0;
    final fg = selected
        ? c.onInverseSurface
        : enabled
            ? c.textPrimary
            : c.textTertiary.withValues(alpha: 0.5);
    return Material(
      color: selected ? c.inverseSurface : c.surface,
      borderRadius: AppRadius.borderM,
      child: InkWell(
        borderRadius: AppRadius.borderM,
        onTap: enabled ? () => Navigator.of(context).pop(month) : null,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('${month.month}월', style: t.titleSmall?.copyWith(color: fg)),
            if (enabled)
              Text('${formatCount(count)}곡',
                  style: t.labelSmall?.copyWith(
                      color:
                          selected ? c.onInverseSurfaceMuted : c.textSecondary,
                      fontWeight: FontWeight.w400)),
          ],
        ),
      ),
    );
  }
}
