import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';

/// [text]를 [maxWidth] 폭, [maxLines] 줄로 그렸을 때 잘리는지 잰다.
///
/// 카드처럼 높이가 정해진 곳에서 본문이 잘릴 때만 "더보기"를 보여 주기 위해 쓴다.
bool textExceedsLines(
  BuildContext context, {
  required String text,
  required TextStyle? style,
  required int maxLines,
  required double maxWidth,
}) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    maxLines: maxLines,
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
  )..layout(maxWidth: maxWidth);
  final exceeded = painter.didExceedMaxLines;
  painter.dispose();
  return exceeded;
}

/// 잘린 본문의 원문 전체를 보러 가는 "더보기" 버튼
///
/// 카드 위(어두운 배경)에 올라가므로 기본 색은 흰색이다.
/// 카드를 누르면 뒤집히는 곳에서도 이 버튼을 누른 것은 카드로 넘어가지 않는다.
class ReadMoreButton extends StatelessWidget {
  const ReadMoreButton({super.key, required this.onTap, this.color});

  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final fg = color ?? Colors.white;
    return Semantics(
      button: true,
      label: '원문 전체 보기',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 4.w),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '더보기',
                style: Theme.of(context)
                    .textTheme
                    .labelLarge
                    ?.copyWith(fontSize: 13.sp, color: fg),
              ),
              Icon(Icons.chevron_right_rounded, size: 18.w, color: fg),
            ],
          ),
        ),
      ),
    );
  }
}
