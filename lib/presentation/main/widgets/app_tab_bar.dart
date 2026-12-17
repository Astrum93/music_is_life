import 'package:flutter/material.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';

class AppTabItem {
  const AppTabItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.iconBuilder,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;

  /// 아이콘 대신 그릴 위젯 (레코드 탭의 내 인생곡 앨범처럼). 선택 여부를 받는다.
  final Widget Function(BuildContext context, bool selected)? iconBuilder;

  /// 홈 · 라운지 · 채팅 · 레코드
  static const defaults = <AppTabItem>[
    AppTabItem(
        label: '홈',
        icon: Icons.home_outlined,
        selectedIcon: Icons.home_rounded),
    AppTabItem(
        label: '라운지',
        icon: Icons.grid_view_outlined,
        selectedIcon: Icons.grid_view_rounded),
    AppTabItem(
        label: '채팅',
        icon: Icons.chat_bubble_outline_rounded,
        selectedIcon: Icons.chat_bubble_rounded),
    AppTabItem(
        label: '레코드',
        icon: Icons.account_circle_outlined,
        selectedIcon: Icons.account_circle_rounded),
  ];
}

/// 하단 탭: 아이콘과 글자를 함께 보여주고, 현재 탭은 채운 아이콘으로 표시한다.
class AppTabBar extends StatefulWidget {
  const AppTabBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.items = AppTabItem.defaults,
  });

  /// 탭 바 높이(폰 아래쪽 시스템 영역 제외). Flutter 기본 탭 바와 같은 56.
  /// 미니 플레이어도 이 값으로 자리를 정하므로, 바꿀 때는 여기만 고친다.
  static const height = kBottomNavigationBarHeight;

  /// 탭 이름이 폰의 글자 크기 설정을 따라 커지는 한도.
  /// 높이가 고정이라 더 커지면 레코드 탭(앨범 32)에서 글자가 넘친다.
  static const _maxLabelScale = 1.3;

  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<AppTabItem> items;

  /// 지금 탭 바가 들어 있는 화면. 미니 플레이어가 탭 바 위에 뜰지 맨 아래에 뜰지 정하는 데 쓴다.
  /// 화면 이름이 아니라 탭 바가 스스로 알리므로, 탭 바를 다른 화면에 넣거나 빼도 맞는다.
  static final route = ValueNotifier<Route<Object?>?>(null);

  @override
  State<AppTabBar> createState() => _AppTabBarState();
}

class _AppTabBarState extends State<AppTabBar> {
  Route<Object?>? _route;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route == _route) return;
    _route = route;
    // build 중이라 다음 프레임에 알린다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppTabBar.route.value = route;
    });
  }

  @override
  void dispose() {
    final route = _route;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (AppTabBar.route.value == route) AppTabBar.route.value = null;
    });
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final currentIndex = widget.currentIndex;
    final c = context.colors;
    final labelStyle = context.textStyles.labelSmall;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: AppTabBar.height,
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == currentIndex,
                    child: InkResponse(
                      onTap: () => widget.onTap(i),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          items[i]
                                  .iconBuilder
                                  ?.call(context, i == currentIndex) ??
                              Icon(
                                i == currentIndex
                                    ? items[i].selectedIcon
                                    : items[i].icon,
                                size: 24,
                                color: i == currentIndex
                                    ? c.textPrimary
                                    : c.textTertiary,
                              ),
                          const SizedBox(height: 3),
                          MediaQuery.withClampedTextScaling(
                            maxScaleFactor: AppTabBar._maxLabelScale,
                            child: Text(
                              items[i].label,
                              style: labelStyle?.copyWith(
                                color: i == currentIndex
                                    ? c.textPrimary
                                    : c.textTertiary,
                              ),
                            ),
                          ),
                        ],
                      ),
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
