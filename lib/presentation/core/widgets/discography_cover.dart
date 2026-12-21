import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/album_art.dart';

/// 디스코그래피: 한 해의 기록을 묶은 "N집" 커버 (그해 앨범 4장을 모자이크)
class DiscographyCover extends StatelessWidget {
  DiscographyCover({
    super.key,
    required this.volume,
    required this.covers,
    this.recording = false,
    double? size,
  }) : size = size ?? 150.w;

  /// 몇 집인지 (첫 기록을 남긴 해가 1집)
  final int volume;

  /// 모자이크에 쓸 앨범 (앞의 4장만 쓴다. 모자라면 회색 칸)
  final List<ImageProvider?> covers;

  /// 올해처럼 아직 기록이 쌓이는 중인지
  final bool recording;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tile = size / 2;
    final four = List<ImageProvider?>.generate(
        4, (i) => i < covers.length ? covers[i] : null);
    return Semantics(
      label: '$volume집${recording ? ', 기록 중' : ''}',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.m),
          boxShadow: [
            BoxShadow(
                color: const Color(0x2E111111),
                blurRadius: 22.w,
                offset: Offset(0, 10.w))
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.m),
          child: Stack(
            children: [
              Wrap(
                children: [
                  for (final cover in four)
                    AlbumArt(image: cover, size: tile, radius: 0)
                ],
              ),
              Positioned(
                left: 8.w,
                bottom: 8.w,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.w),
                  decoration: BoxDecoration(
                      color: const Color(0xB8111111),
                      borderRadius: AppRadius.borderXs),
                  child: Text('$volume집',
                      style: AppTypography.display(
                          size: 13.w, color: Colors.white)),
                ),
              ),
              if (recording)
                Positioned(
                  right: 8.w,
                  top: 8.w,
                  child: Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 7.w, vertical: 3.w),
                    decoration: BoxDecoration(
                        color: c.live, borderRadius: AppRadius.borderXs),
                    child: Text(
                      '기록 중',
                      style: context.textStyles.labelSmall?.copyWith(
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w800,
                          color: Colors.white),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
