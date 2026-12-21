import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// 화면 크기 비율 (flutter_screenutil)
///
/// - 폰(폭 [wideFrom] 미만)은 아이폰 [designSize] 기준으로 모든 크기를 같은 비율로 키우고 줄인다.
///   그래서 320 폭 폰에서는 0.82배, 430 폭 폰에서는 1.1배로 보이고 배치는 아이폰과 같다.
/// - 넓은 화면(펼친 폴더블·태블릿)은 1배로 두고, WideFrame이 가운데 480 폭으로 보여 준다.
///
/// 크기는 폭 기준인 `.w`, 글자는 `.sp`만 쓴다. 폰마다 세로 비율이 달라서 `.h`·`.r`은 쓰지 않는다.
abstract final class AppScale {
  /// 기준이 되는 아이폰 화면
  static const designSize = Size(390, 844);

  /// 폰에서 키우는 최대 배율
  static const maxScale = 1.1;

  /// 이 폭부터 넓은 화면으로 보고 비율을 적용하지 않는다.
  static const wideFrom = 600.0;

  /// ScreenUtilInit이 실제 화면 크기를 넣은 뒤 부른다. 넓은 화면이면 기준을 화면 크기로 바꿔 1배로 만든다.
  static void apply() {
    final screen = Size(ScreenUtil().screenWidth, ScreenUtil().screenHeight);
    // 폰은 최대 [maxScale]배까지만 키운다. (폭이 넓고 짧은 접은 폴더블에서 너무 커지지 않게)
    final phone =
        Size(max(designSize.width, screen.width / maxScale), designSize.height);
    ScreenUtil.configure(
      designSize: screen.width < wideFrom ? phone : screen,
    );
  }

  /// 화면의 짧은 쪽이 이보다 작으면 폰으로 보고 세로로 고정한다.
  /// (접은 아이폰 Duo 466 · 큰 폰 440은 세로 고정, 펼친 Duo 669 · 펼친 Z Fold 928은 가로도 허용)
  static const phoneShortestSide = 600.0;

  static bool? _portraitOnly;

  /// 폰은 세로로 고정하고, 펼친 폴더블·큰 화면은 가로도 허용한다.
  /// 펼친 화면이 가로로 놓인 기기(아이폰 Duo 등)에서 돌리지 않고 바로 보게 하려고.
  /// 화면 크기가 바뀔 때마다(접기·펴기) 다시 정한다.
  static void updateOrientation() {
    final screen = Size(ScreenUtil().screenWidth, ScreenUtil().screenHeight);
    final portraitOnly = screen.shortestSide < phoneShortestSide;
    if (portraitOnly == _portraitOnly) return;
    _portraitOnly = portraitOnly;
    SystemChrome.setPreferredOrientations(
        portraitOnly ? const [DeviceOrientation.portraitUp] : const []);
  }

  /// 테스트처럼 ScreenUtilInit 없이 그릴 때: 1배로 둔다.
  static void configureForTest() {
    ScreenUtil.configure(
      data: const MediaQueryData(size: designSize),
      designSize: designSize,
      splitScreenMode: false,
      minTextAdapt: false,
    );
  }
}
