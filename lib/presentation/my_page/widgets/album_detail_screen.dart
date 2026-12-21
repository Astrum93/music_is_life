import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:music_is_life/domain/models/content.dart';
import 'package:music_is_life/presentation/content/widgets/content_detail_screen.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/utils/story_stats.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';

/// 디스코그래피의 한 장(N집)을 연 화면: 큰 커버 · 연도 · 그해 스펙트럼과 칭호 · 수록곡(그해 이야기)
///
/// 수록곡을 누르면 이야기 상세로 간다. 정렬은 [최신순]/[오래된 순] 글자를 눌러 바꾼다.
class AlbumDetailScreen extends StatefulWidget {
  const AlbumDetailScreen({
    super.key,
    required this.volume,
    required this.userName,
    required this.now,
    required this.indexOf,
  });

  final DiscographyVolume volume;
  final String userName;
  final DateTime now;

  /// 이야기가 전체에서 몇 번째인지 (타임라인과 같은 번호)
  final int Function(Content story) indexOf;

  @override
  State<AlbumDetailScreen> createState() => _AlbumDetailScreenState();
}

class _AlbumDetailScreenState extends State<AlbumDetailScreen> {
  var _newestFirst = true;

  void _open(Content story) => Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ContentDetailScreen(content: story)));

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.light,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Builder(builder: _build),
      ),
    );
  }

  Widget _build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final v = widget.volume;
    final recording = v.isRecording(widget.now);
    final days = recordedDayCount(v.stories);
    final title = RecordTitle.fromDays(days);
    final colors = recordVolumeColors(
      v.stories,
      RecordVolume(
          volume: v.volume, start: v.start, end: v.end, recordedDays: days),
    );
    // v.stories는 오래된 순
    final tracks = _newestFirst ? v.stories.reversed.toList() : v.stories;
    final cover = 220.0.w;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // 뒤로 가기·제목은 스크롤해도 위에 남는다.
            Padding(
              padding: EdgeInsets.fromLTRB(4.w, 4.w, 4.w, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: '뒤로 가기',
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: Icon(Icons.arrow_back_ios_new_rounded,
                        size: 20.w, color: c.textPrimary),
                  ),
                  Expanded(
                    child: Text('${v.volume}집',
                        textAlign: TextAlign.center,
                        style: t.titleMedium?.copyWith(fontSize: 16.sp)),
                  ),
                  SizedBox(width: 48.w),
                ],
              ),
            ),
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Column(
                      children: [
                        SizedBox(height: 12.w),
                        DiscographyCover(
                          volume: v.volume,
                          covers: v.stories.reversed
                              .take(4)
                              .map((s) => networkImageOrNull(s.track?.imageUrl))
                              .toList(),
                          recording: recording,
                          size: cover,
                        ),
                        SizedBox(height: 20.w),
                        Text('${v.year}',
                            style: AppTypography.display(
                                size: 30.w,
                                weight: FontWeight.w800,
                                color: c.textPrimary)),
                        SizedBox(height: 2.w),
                        Text('${widget.userName} · 정규 ${v.volume}집',
                            style:
                                t.titleSmall?.copyWith(color: c.textSecondary)),
                        SizedBox(height: 4.w),
                        Text(
                          '${formatCount(v.stories.length)}곡 · 기록한 날 ${formatCount(days)}일'
                          '${recording ? ' · 기록 중' : ''}',
                          style: t.bodySmall?.copyWith(color: c.textTertiary),
                        ),
                        SizedBox(height: 20.w),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16.w),
                          child: Container(
                            padding:
                                EdgeInsets.fromLTRB(16.w, 14.w, 16.w, 14.w),
                            decoration: BoxDecoration(
                                color: c.inverseSurface,
                                borderRadius: AppRadius.borderXl),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text('${v.year} LIFE SPECTRUM',
                                        style: AppTypography.display(
                                            size: 12.w,
                                            weight: FontWeight.w700,
                                            color: c.onInverseSurfaceMuted)),
                                    const Spacer(),
                                    // 그해 받은 칭호 (기록한 날로 다시 센다)
                                    if (title != null) ...[
                                      RecordBadge(title, size: 18.w),
                                      SizedBox(width: 4.w),
                                      Text(title.label,
                                          style: AppTypography.display(
                                              size: 12.w,
                                              weight: FontWeight.w800,
                                              color: c.gold)),
                                    ],
                                  ],
                                ),
                                SizedBox(height: 10.w),
                                LifeSpectrum(
                                  colors: colors,
                                  height: 56.w,
                                  emptyColor: c.onInverseSurface
                                      .withValues(alpha: 0.08),
                                  semanticLabel:
                                      '${v.year}년에 기록한 $days일로 그린 스펙트럼',
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: 22.w),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 20.w),
                          child: Row(
                            children: [
                              Text('수록곡',
                                  style:
                                      t.titleLarge?.copyWith(fontSize: 18.sp)),
                              const Spacer(),
                              TextButton(
                                onPressed: () => setState(
                                    () => _newestFirst = !_newestFirst),
                                style: TextButton.styleFrom(
                                  foregroundColor: c.textSecondary,
                                  padding:
                                      EdgeInsets.symmetric(horizontal: 8.w),
                                  minimumSize: Size(0, 36.w),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(_newestFirst ? '최신순' : '오래된 순',
                                        style: t.labelMedium
                                            ?.copyWith(color: c.textSecondary)),
                                    const SizedBox(width: 2),
                                    Icon(Icons.swap_vert_rounded,
                                        size: 16.w, color: c.textSecondary),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SliverPadding(
                    padding: EdgeInsets.only(bottom: 24.w),
                    sliver: SliverList.builder(
                      itemCount: tracks.length,
                      itemBuilder: (context, i) => _TrackRow(
                        story: tracks[i],
                        index: widget.indexOf(tracks[i]),
                        onTap: () => _open(tracks[i]),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 수록곡 한 줄: #번호 · 앨범 · 이야기 제목 · ♪ 곡 · 가수 · 날짜
class _TrackRow extends StatelessWidget {
  const _TrackRow({
    required this.story,
    required this.index,
    required this.onTap,
  });

  final Content story;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final track = story.track;
    final d = story.createdAt;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20.w, 8.w, 16.w, 8.w),
        child: Row(
          children: [
            SizedBox(
              width: 34.w,
              child: Text('$index',
                  style: AppTypography.display(
                      size: 13.w,
                      weight: FontWeight.w700,
                      color: c.textTertiary)),
            ),
            AlbumArt(
                image: networkImageOrNull(track?.imageUrl),
                size: 46.w,
                radius: 10.w),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(story.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleSmall?.copyWith(fontSize: 15.sp)),
                  Text(
                    track == null
                        ? '곡 없음'
                        : '♪ ${track.name} · ${track.artistsName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodySmall?.copyWith(color: c.textSecondary),
                  ),
                ],
              ),
            ),
            SizedBox(width: 8.w),
            Text(
              '${d.month.toString().padLeft(2, '0')}.${d.day.toString().padLeft(2, '0')}',
              style: t.labelMedium?.copyWith(
                  fontWeight: FontWeight.w400, color: c.textTertiary),
            ),
          ],
        ),
      ),
    );
  }
}
