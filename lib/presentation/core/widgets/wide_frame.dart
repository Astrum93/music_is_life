import 'package:flutter/material.dart';
import 'package:music_is_life/presentation/core/themes/app_scale.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';

/// 넓은 화면(펼친 폴더블·태블릿)에서 앱을 가운데 폰 폭으로 보여 준다.
///
/// - 폭이 [wideFrom] 이상이면 앱 전체를 가운데 [maxWidth] 폭에 그리고,
///   안쪽 화면에는 MediaQuery 크기도 그 폭으로 알려 줘서 폰과 같은 배치가 나온다.
/// - 바깥은 앱 바탕색으로 채운다.
/// - 폭이 좁으면 아무것도 하지 않는다.
class WideFrame extends StatelessWidget {
  const WideFrame({super.key, required this.child});

  final Widget child;

  /// 이 폭부터 넓은 화면으로 본다. (구글 기준 compact와 medium의 경계)
  static const wideFrom = AppScale.wideFrom;

  /// 넓은 화면에서 앱 내용의 최대 폭
  static const maxWidth = 480.0;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (media.size.width < wideFrom) return child;
    return ColoredBox(
      color: AppTheme.light.scaffoldBackgroundColor,
      child: Center(
        child: SizedBox(
          width: maxWidth,
          child: MediaQuery(
            // 가운데 틀은 화면 좌우 끝(카메라·둥근 모서리)에서 떨어져 있으니 좌우 안전 여백은 넘기지 않는다.
            data: media
                .removePadding(removeLeft: true, removeRight: true)
                .removeViewPadding(removeLeft: true, removeRight: true)
                .removeViewInsets(removeLeft: true, removeRight: true)
                .copyWith(size: Size(maxWidth, media.size.height)),
            child: ClipRect(child: child),
          ),
        ),
      ),
    );
  }
}
