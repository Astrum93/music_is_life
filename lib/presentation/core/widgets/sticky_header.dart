import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';

/// 위에 고정된 앱바 + 그 아래 스크롤되는 내용.
///
/// 내용이 조금이라도 세로로 스크롤되면 앱바 아래에 그림자를 띄운다. (홈 앱바와 같은 그림자)
/// 그림자는 내용 영역 맨 위에 겹쳐 그려서, 앱바 아래로 번지는 그림자가 내용에 덮이지 않는다.
class StickyHeader extends StatefulWidget {
  const StickyHeader({
    super.key,
    required this.header,
    required this.child,
    this.section,
  });

  /// 위에 고정되는 앱바
  final Widget header;

  /// 스크롤되는 내용. 가로 스크롤과 안쪽에 겹친 스크롤은 그림자에 영향을 주지 않는다.
  final Widget child;

  /// 내용이 여러 장(탭)이라 장마다 스크롤 위치가 다를 때, 지금 보이는 장.
  /// 장을 바꾸면 그 장이 스크롤돼 있는지에 맞춰 그림자를 켜고 끈다. (라운지 탭)
  final Object? section;

  @override
  State<StickyHeader> createState() => _StickyHeaderState();
}

class _StickyHeaderState extends State<StickyHeader> {
  /// 장마다 스크롤됐는지
  final _scrolled = <Object?, bool>{};

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis == Axis.vertical && n.depth == 0) {
      final scrolled = n.metrics.pixels > 0;
      if (_scrolled[widget.section] != scrolled) {
        setState(() => _scrolled[widget.section] = scrolled);
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final elevated = _scrolled[widget.section] ?? false;
    return Column(
      children: [
        widget.header,
        Expanded(
          child: Stack(
            // 내용 영역 밖(앱바 쪽)으로 나가는 부분은 잘라서 그림자만 남긴다.
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned.fill(
                child: NotificationListener<ScrollNotification>(
                  onNotification: _onScroll,
                  child: widget.child,
                ),
              ),
              // 앱바와 같은 너비의 상자를 내용 바로 위(앱바 자리)에 두고 그 그림자만 보이게 한다.
              Positioned(
                left: 0,
                right: 0,
                top: -_shadowBoxHeight,
                height: _shadowBoxHeight,
                child: IgnorePointer(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOut,
                    decoration: BoxDecoration(
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: elevated ? 0.08 : 0),
                          blurRadius: 12.w,
                          offset: Offset(0, 4.w),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 그림자를 만드는 상자 높이. 앱바 높이보다 커도 잘리니 넉넉하면 된다.
  static double get _shadowBoxHeight => 56.0.w;
}
