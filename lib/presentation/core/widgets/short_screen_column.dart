import 'package:flutter/widgets.dart';

/// 평소에는 [Column]과 같다. 보이는 높이가 아주 짧을 때만(Z Flip 바깥 화면에 키보드가 올라온 경우 등)
/// 화면 전체를 스크롤하게 바꿔 고정된 위쪽 줄이 넘치지 않게 한다.
///
/// 짧을 때는 [Expanded] 자리(목록)를 보이는 높이만큼의 칸으로 바꿔, 위쪽 줄과 함께 스크롤한다.
class ShortScreenColumn extends StatelessWidget {
  const ShortScreenColumn({
    super.key,
    required this.children,
    this.crossAxisAlignment = CrossAxisAlignment.center,
  });

  /// 이 높이보다 짧으면 전체를 스크롤한다. (일반 폰은 키보드가 올라와도 380 이상 남는다)
  static const shortHeight = 300.0;

  final List<Widget> children;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      if (box.maxHeight >= shortHeight) {
        return Column(
            crossAxisAlignment: crossAxisAlignment, children: children);
      }
      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: crossAxisAlignment,
          children: [
            for (final child in children)
              if (child is Expanded)
                SizedBox(height: box.maxHeight, child: child.child)
              else
                child,
          ],
        ),
      );
    });
  }
}
