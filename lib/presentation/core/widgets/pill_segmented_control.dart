import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';

/// 알약 모양 토글: 라운지 [전체 | 팔로잉 | 팔로워], 검색 [사용자 | 이야기], 친구 화면
///
/// 흰 알약(선택 표시) 하나가 고른 칸으로 미끄러져 이동한다. (iOS 기본 세그먼트처럼)
/// 칸 너비는 글자 길이에 맞추므로, 각 칸 너비를 글자 크기로 미리 계산해서 알약 위치·너비를 정한다.
class PillSegmentedControl extends StatelessWidget {
  const PillSegmentedControl({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    this.onImage = false,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  /// 앨범 사진 위에 올릴 때 true (라운지): 바탕은 반투명 흰색, 안 고른 글자는 흰색
  final bool onImage;

  static double get _height => 40.0.w;
  static double get _inset => 4.0.w;
  static double get _hPadding => 14.0.w;
  static const _duration = Duration(milliseconds: 240);

  /// 각 칸 너비: 굵은 글자 너비 + 좌우 여백. 선택 여부와 상관없이 같은 굵기라 칸이 흔들리지 않는다.
  List<double> _widths(BuildContext context, TextStyle? style) {
    final painter = TextPainter(
      maxLines: 1,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    final widths = [
      for (final label in labels)
        ((painter..text = TextSpan(text: label, style: style))..layout())
                .width
                .ceilToDouble() +
            _hPadding * 2,
    ];
    painter.dispose();
    return widths;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = context.textStyles.labelLarge?.copyWith(fontSize: 13.sp);
    final widths = _widths(context, style);
    final selected = selectedIndex.clamp(0, labels.length - 1);
    final thumbLeft = widths.take(selected).fold(0.0, (a, b) => a + b);

    return Container(
      height: _height,
      padding: EdgeInsets.all(_inset),
      decoration: BoxDecoration(
          color: onImage ? const Color(0x40FFFFFF) : c.surfaceMuted,
          borderRadius: AppRadius.borderFull),
      child: SizedBox(
        width: widths.fold<double>(0, (a, b) => a + b),
        child: Stack(
          children: [
            // 미끄러지는 흰 알약
            AnimatedPositioned(
              duration: _duration,
              curve: Curves.easeOutCubic,
              left: thumbLeft,
              top: 0,
              bottom: 0,
              width: widths[selected],
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: AppRadius.borderFull,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 6.w,
                      offset: Offset(0, 1.w),
                    ),
                  ],
                ),
              ),
            ),
            Row(
              children: [
                for (var i = 0; i < labels.length; i++)
                  Semantics(
                    button: true,
                    selected: i == selected,
                    child: GestureDetector(
                      onTap: () => onChanged(i),
                      behavior: HitTestBehavior.opaque,
                      child: SizedBox(
                        width: widths[i],
                        height: _height - _inset * 2,
                        child: Center(
                          // 글자색은 알약이 움직이는 속도에 맞춰 바뀐다.
                          child: AnimatedDefaultTextStyle(
                            duration: _duration,
                            curve: Curves.easeOutCubic,
                            style: (style ?? const TextStyle()).copyWith(
                              color: i == selected
                                  ? c.textPrimary
                                  : onImage
                                      ? Colors.white
                                      : c.textSecondary,
                            ),
                            child: Text(labels[i], maxLines: 1),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
