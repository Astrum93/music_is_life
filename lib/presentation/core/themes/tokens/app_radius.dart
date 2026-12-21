import 'package:flutter/widgets.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// 모서리 토큰: 둥글기는 아래 단계만 쓴다.
abstract final class AppRadius {
  /// 칭호 배지, 작은 태그
  static double get xs => 6.w;

  /// 팔로우 버튼, 작은 앨범 썸네일
  static double get s => 10.w;

  /// 입력창, 주요 버튼, 프로필 앨범
  static double get m => 14.w;

  /// 목록 카드, 타임라인 항목, 디스코그래피 커버
  static double get l => 18.w;

  /// 이야기 카드, 스펙트럼 카드
  static double get xl => 24.w;

  /// 라운지 몰입형 카드, 바텀시트 윗모서리
  static double get xxl => 28.w;

  /// 알약 모양 (토글, 반응 버튼)
  static double get full => 999.w;

  static BorderRadius get borderXs => BorderRadius.all(Radius.circular(xs));
  static BorderRadius get borderS => BorderRadius.all(Radius.circular(s));
  static BorderRadius get borderM => BorderRadius.all(Radius.circular(m));
  static BorderRadius get borderL => BorderRadius.all(Radius.circular(l));
  static BorderRadius get borderXl => BorderRadius.all(Radius.circular(xl));
  static BorderRadius get borderXxl => BorderRadius.all(Radius.circular(xxl));
  static BorderRadius get borderFull => BorderRadius.all(Radius.circular(full));
}
