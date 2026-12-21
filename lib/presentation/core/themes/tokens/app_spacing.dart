import 'package:flutter/widgets.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// 간격 토큰: 여백과 위젯 사이 간격은 4의 배수 단계만 쓴다.
///
/// `SizedBox(height: 10)`, `height20` 대신 `AppSpacing.gapM`처럼 쓰고,
/// 패딩은 `EdgeInsets.all(AppSpacing.l)`처럼 쓴다.
abstract final class AppSpacing {
  static double get xxs => 2.w;
  static double get xs => 4.w;
  static double get s => 8.w;
  static double get m => 12.w;
  static double get l => 16.w;
  static double get xl => 24.w;
  static double get xxl => 32.w;
  static double get xxxl => 48.w;

  /// 화면 좌우 여백
  static double get screenHorizontal => l;

  /// 섹션과 섹션 사이 간격
  static double get section => xxl;

  static EdgeInsets get screenPadding =>
      EdgeInsets.symmetric(horizontal: screenHorizontal);

  // 세로·가로 간격 위젯 (Column, Row 안에서 사용)
  static SizedBox get gapXs => SizedBox(width: xs, height: xs);
  static SizedBox get gapS => SizedBox(width: s, height: s);
  static SizedBox get gapM => SizedBox(width: m, height: m);
  static SizedBox get gapL => SizedBox(width: l, height: l);
  static SizedBox get gapXl => SizedBox(width: xl, height: xl);
  static SizedBox get gapXxl => SizedBox(width: xxl, height: xxl);
  static SizedBox get gapSection => SizedBox(width: section, height: section);
}
