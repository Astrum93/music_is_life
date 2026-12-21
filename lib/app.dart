import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:music_is_life/config/dependencies.dart';
import 'package:music_is_life/routing/app_pages.dart';
import 'package:music_is_life/presentation/music/widgets/track_player_sheet.dart';
import 'package:music_is_life/presentation/core/themes/app_scale.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';
import 'package:music_is_life/presentation/core/widgets/wide_frame.dart';

/// 앱 루트: 테마, 전역 의존성(InitialBinding), 라우트(AppPages)
class MusicIsLifeApp extends StatelessWidget {
  const MusicIsLifeApp({super.key, required this.initialRoute});

  /// 로그인 상태에 따라 main()에서 정한 첫 화면
  final String initialRoute;

  @override
  Widget build(BuildContext context) {
    // 폰은 아이폰(390) 기준 비율로 모든 크기를 맞춘다. (AppScale)
    return ScreenUtilInit(
      designSize: AppScale.designSize,
      builder: (context, _) {
        AppScale.apply();
        AppScale.updateOrientation();
        return _app();
      },
    );
  }

  Widget _app() {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialBinding: InitialBinding(),
      initialRoute: initialRoute,
      getPages: AppPages.pages,
      navigatorObservers: [NowPlayingRouteObserver.instance],
      // 입력창 바깥의 빈 곳을 누르면 어느 화면에서든 키보드를 내린다.
      // 미리 듣기 중이면 어느 화면에서든 아래에 미니 플레이어를 띄운다.
      // 기기의 글자 크기 설정은 따르지 않고 1배로 고정한다. 키우면 카드·버튼 안 글이 넘쳐 화면이 깨진다.
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
        // 펼친 폴더블·태블릿처럼 넓으면 비율은 1배로 두고 가운데 480 폭으로 보여 준다.
        child: WideFrame(
          child: DismissKeyboardOnTap(
            child: NowPlayingOverlay(
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }
}
