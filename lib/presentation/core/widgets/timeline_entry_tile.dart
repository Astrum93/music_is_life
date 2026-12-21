import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/album_art.dart';
import 'package:music_is_life/presentation/core/widgets/format.dart';

/// 마이페이지 타임라인의 한 줄: 날짜 · 세로선과 앨범 색 점 · 기록 카드
class TimelineEntryTile extends StatelessWidget {
  const TimelineEntryTile({
    super.key,
    required this.date,
    required this.storyIndex,
    required this.title,
    required this.trackLabel,
    required this.cover,
    required this.dotColor,
    this.onTap,
  });

  final DateTime date;

  /// 몇 번째 이야기인지 (#287)
  final int storyIndex;
  final String title;

  /// "곡 · 아티스트"
  final String trackLabel;
  final ImageProvider? cover;

  /// 이 곡의 앨범 대표색 (스펙트럼과 같은 색)
  final Color dotColor;
  final VoidCallback? onTap;

  static const _weekdays = ['월', '화', '수', '목', '금', '토', '일'];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 34.w,
            child: Padding(
              padding: EdgeInsets.only(top: 14.w),
              child: Column(
                children: [
                  Text('${date.day}',
                      style: AppTypography.display(
                          size: 18.w, color: c.textPrimary)),
                  SizedBox(height: 2.w),
                  Text(_weekdays[date.weekday - 1],
                      style: t.labelSmall?.copyWith(
                          color: c.textTertiary, fontWeight: FontWeight.w400)),
                ],
              ),
            ),
          ),
          SizedBox(width: AppSpacing.m),
          SizedBox(
            width: 10.w,
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                Positioned.fill(
                  child: Center(child: Container(width: 2, color: c.border)),
                ),
                Positioned(
                  top: 20.w,
                  child: Container(
                    width: 10.w,
                    height: 10.w,
                    decoration:
                        BoxDecoration(color: dotColor, shape: BoxShape.circle),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: AppSpacing.m),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 4.w, bottom: 8.w),
              child: Material(
                color: c.surface,
                borderRadius: BorderRadius.circular(16.w),
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(16.w),
                  child: Padding(
                    padding: EdgeInsets.all(10.w),
                    child: Row(
                      children: [
                        AlbumArt(image: cover, size: 48.w),
                        SizedBox(width: AppSpacing.s + 2.w),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style:
                                      t.titleMedium?.copyWith(fontSize: 14.sp)),
                              Text('♪ $trackLabel',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: t.labelMedium
                                      ?.copyWith(fontWeight: FontWeight.w400)),
                            ],
                          ),
                        ),
                        Text('#${formatCount(storyIndex)}',
                            style:
                                t.labelSmall?.copyWith(color: c.textTertiary)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
