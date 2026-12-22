import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:music_is_life/data/services/fcm_manager.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/auth/widgets/logout_dialog.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/presentation/main/widgets/app_tab_bar.dart';
import 'package:music_is_life/presentation/home/widgets/home_screen.dart';
import 'package:music_is_life/presentation/lounge/widgets/lounge_fragment.dart';
import 'package:get/get.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';
import 'package:music_is_life/presentation/home/controllers/home_controller.dart';
import 'package:music_is_life/presentation/messenger/widgets/messenger_fragment.dart';
import 'package:music_is_life/presentation/core/controllers/music_controller.dart';
import 'package:music_is_life/presentation/music/widgets/track_player_sheet.dart';
import 'package:music_is_life/presentation/my_page/widgets/my_page_screen.dart';

class HomeFragment extends StatefulWidget {
  const HomeFragment({super.key});

  @override
  State<HomeFragment> createState() => _HomeFragmentState();
}

class _HomeFragmentState extends State<HomeFragment> {
  /// 홈 · 라운지 · 채팅 · 레코드 (검색은 홈 오른쪽 위 돋보기로 들어간다)
  final List<Widget> _tabItems = <Widget>[
    const HomeScreen(),
    const LoungeFragment(),
    const MessengerFragment(),
    const MyScreen(showBack: false),
  ];

  final List<AppTabItem> _tabBarItems = homeTabBarItems();

  /// [_tabItems]에서 라운지 탭 자리
  static const _loungeTab = 1;

  /// [_tabItems]에서 레코드 탭 자리
  static const _recordTab = 3;

  HomeController get _home => Get.find<HomeController>();

  /// 미니 플레이어가 떠 있으면 그 높이, 아니면 0 (Obx 안에서 읽는다)
  double get _miniPlayerSpace => Get.isRegistered<MusicController>() &&
          Get.find<MusicController>().nowPlaying.value != null
      ? NowPlayingOverlay.tabReservedHeight
      : 0;

  @override
  void initState() {
    super.initState();
    // 푸시 알림 설정은 여기서 한 번만 한다. (예전에는 홈 화면에서도 중복 호출했다)
    // 아직 보내는 알림이 없어 권한은 묻지 않는다. 푸시를 만들 때 주석을 푼다.
    // FcmManager.requestPermission();
    FcmManager.initialize();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) confirmLogout(context);
      },
      // 로그인 확인은 /home 라우트의 AuthMiddleware가 하고, 로그아웃하면 Welcome으로 이동한다.
      // 탭 4개를 모두 리디자인 라이트 테마로 옮겼으므로 탭 틀(배경·하단 탭)도 라이트로 그린다.
      child: Theme(
        data: AppTheme.light,
        // 라운지는 앨범이 상태 표시줄부터 탭 바 뒤까지 화면을 꽉 채운다. 다른 탭은 탭 바 위까지만 쓴다.
        child: Obx(() {
          final lounge = _home.tabIndex.value == _loungeTab;
          // 상태 표시줄 글자는 기본이 검정. 라운지·레코드는 안에서 흰색으로 바꾼다.
          // (여기서 정하지 않으면 라운지에서 홈으로 왔을 때 흰색이 남아 안 보인다)
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.dark,
            child: Scaffold(
              extendBody: lounge,
              // 탭 번호는 HomeController에 둔다. 미니 프로필의 "이야기"처럼 다른 화면에서도 레코드 탭으로 보낼 수 있게.
              // 레코드 탭은 맨 위 앨범을 상태 표시줄 밑까지 깔아서, 위쪽 여백을 스스로 챙긴다.
              // 미리 듣기 중이면 탭 바 위에 미니 플레이어가 뜬다. 그 높이를 각 탭에 알려 주어 목록 끝에 여백을 두게 한다.
              body: Obx(() => MiniPlayerInset(
                    height: _miniPlayerSpace,
                    child: SafeArea(
                      top: !lounge && _home.tabIndex.value != _recordTab,
                      bottom: !lounge,
                      child: _tabItems.elementAt(_home.tabIndex.value),
                    ),
                  )),
              bottomNavigationBar: Obx(
                () => AppTabBar(
                  items: _tabBarItems,
                  currentIndex: _home.tabIndex.value,
                  onTap: _home.selectTab,
                  onImage: lounge,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// 하단 탭 4개. 레코드 탭 아이콘은 내 인생곡 앨범을 보여 준다. (개인 사진 대신 인생곡이 나를 대표한다)
///
/// README 이미지 생성기도 같은 탭을 그리려고 이 함수를 쓴다.
List<AppTabItem> homeTabBarItems() => [
      ...AppTabItem.defaults.take(3),
      AppTabItem(
        label: AppTabItem.defaults[3].label,
        icon: AppTabItem.defaults[3].icon,
        selectedIcon: AppTabItem.defaults[3].selectedIcon,
        iconBuilder: (context, selected) => MyAlbumTabIcon(selected: selected),
      ),
    ];

/// 레코드 탭 아이콘: 내 인생곡 앨범을 홈 오른쪽 위처럼 모서리 둥근 네모로. 선택되면 테두리를 두른다.
class MyAlbumTabIcon extends StatelessWidget {
  const MyAlbumTabIcon({super.key, required this.selected});

  final bool selected;

  /// 테두리까지 포함한 크기. 앨범은 그림이라 같은 크기의 선 아이콘보다 작아 보여서 더 크게 둔다.
  static double get _size => 32.0.w;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Obx(() {
      final me = Get.find<HomeController>().me.value;
      return Container(
        width: _size,
        height: _size,
        padding: EdgeInsets.all(1.w),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.s),
          border: Border.all(
            color: selected ? c.textPrimary : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: AlbumArt(
          image: networkImageOrNull(me?.avatarTrack?.imageUrl),
          size: _size - 5.w,
          radius: AppRadius.s - 2.w,
        ),
      );
    });
  }
}
