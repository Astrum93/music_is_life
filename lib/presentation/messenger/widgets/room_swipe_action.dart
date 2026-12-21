import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';

/// 채팅방 줄을 왼쪽으로 밀면 나오는 둥근 아이콘 버튼 하나 (즐겨찾기·삭제)
///
/// iOS 26 목록의 밀어서 나오는 버튼처럼 글자 없이 원만 붙어서 나온다. ([label]은 화면 읽기·툴팁용)
/// 밀리는 만큼 작은 원이 커지며 나타나고, [order]가 클수록(바깥쪽일수록) 조금 늦게 나온다.
class RoomSwipeAction extends StatelessWidget {
  const RoomSwipeAction({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.foreground,
    required this.onPressed,
    this.order = 0,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color foreground;
  final VoidCallback onPressed;

  /// 0 = 줄에 가장 가까운 버튼
  final int order;

  /// 원 지름
  static double get size => 44.0.w;

  @override
  Widget build(BuildContext context) {
    final controller = Slidable.of(context);
    return AnimatedBuilder(
      animation: controller?.animation ?? const AlwaysStoppedAnimation(1.0),
      builder: (context, child) {
        // 0(닫힘) ~ 1(다 열림). 바깥 버튼은 조금 늦게 시작한다.
        final extent = controller?.endActionPaneExtentRatio ?? 1;
        final open = extent == 0
            ? 1.0
            : ((controller?.animation.value ?? extent) / extent)
                .clamp(0.0, 1.0);
        final start = order * 0.2;
        final t = Curves.easeOutBack
            .transform(((open - start) / (1 - start)).clamp(0.0, 1.0));
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.scale(scale: 0.5 + 0.5 * t, child: child),
        );
      },
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            controller?.close();
            onPressed();
          },
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.35),
                  blurRadius: 10.w,
                  offset: Offset(0, 3.w),
                ),
              ],
            ),
            child: SizedBox.square(
              dimension: size,
              child: Icon(icon, color: foreground, size: 21.w),
            ),
          ),
        ),
      ),
    );
  }
}
