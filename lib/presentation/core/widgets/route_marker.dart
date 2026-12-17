import 'package:flutter/material.dart';

/// 자신이 들어 있는 화면(라우트)을 [notifier]에 알리고, 사라지면 지운다.
///
/// 미니 플레이어가 "맨 위 화면에 탭 바가 있는지", "그 화면이 플레이어를 스스로 그리는지"를
/// 화면 이름이 아니라 실제로 그려진 위젯으로 알아내는 데 쓴다.
class RouteMarker extends StatefulWidget {
  const RouteMarker({super.key, required this.notifier, required this.child});

  final ValueNotifier<Route<Object?>?> notifier;
  final Widget child;

  @override
  State<RouteMarker> createState() => _RouteMarkerState();
}

class _RouteMarkerState extends State<RouteMarker> {
  Route<Object?>? _route;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route == _route) return;
    _route = route;
    // build 중이라 다음 프레임에 알린다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.notifier.value = route;
    });
  }

  @override
  void dispose() {
    final route = _route;
    final notifier = widget.notifier;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (notifier.value == route) notifier.value = null;
    });
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
