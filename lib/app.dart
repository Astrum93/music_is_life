import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:music_is_life/config/dependencies.dart';
import 'package:music_is_life/routing/app_pages.dart';
import 'package:music_is_life/routing/app_routes.dart';
import 'package:music_is_life/presentation/music/widgets/track_player_sheet.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';

/// 앱 루트: 테마, 전역 의존성(InitialBinding), 라우트(AppPages)
class MusicIsLifeApp extends StatelessWidget {
  const MusicIsLifeApp({super.key, required this.initialRoute});

  /// 로그인 상태에 따라 main()에서 정한 첫 화면
  final String initialRoute;

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialBinding: InitialBinding(),
      initialRoute: initialRoute,
      getPages: AppPages.pages,
      navigatorObservers: [NowPlayingRouteObserver.instance],
      // 입력창 바깥의 빈 곳을 누르면 어느 화면에서든 키보드를 내린다.
      // 미리 듣기 중이면 어느 화면에서든 아래에 미니 플레이어를 띄운다.
      builder: (context, child) => DismissKeyboardOnTap(
        child: NowPlayingOverlay(
          homeRouteName: Routes.home,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    );
  }
}
