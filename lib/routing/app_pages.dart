import 'package:get/get.dart';
import 'package:music_is_life/routing/app_routes.dart';
import 'package:music_is_life/routing/auth_middleware.dart';
import 'package:music_is_life/presentation/auth/join/bindings/join_binding.dart';
import 'package:music_is_life/presentation/auth/join/widgets/join_screen.dart';
import 'package:music_is_life/presentation/auth/login/bindings/login_binding.dart';
import 'package:music_is_life/presentation/auth/login/widgets/login_screen.dart';
import 'package:music_is_life/presentation/auth/password_reset/widgets/password_reset_screen.dart';
import 'package:music_is_life/presentation/auth/verify_email/bindings/verify_email_binding.dart';
import 'package:music_is_life/presentation/auth/verify_email/widgets/verify_email_screen.dart';
import 'package:music_is_life/presentation/auth/welcome/widgets/welcome_screen.dart';
import 'package:music_is_life/presentation/core/bindings/contents_binding.dart';
import 'package:music_is_life/presentation/core/bindings/friends_binding.dart';
import 'package:music_is_life/presentation/home/bindings/home_binding.dart';
import 'package:music_is_life/presentation/search/bindings/search_binding.dart';
import 'package:music_is_life/presentation/messenger/bindings/messenger_binding.dart';
import 'package:music_is_life/presentation/messenger/widgets/create_chat_screen.dart';
import 'package:music_is_life/presentation/core/bindings/music_binding.dart';
import 'package:music_is_life/presentation/my_page/bindings/profile_binding.dart';
import 'package:music_is_life/presentation/main/widgets/home_fragment.dart';

/// 앱의 화면 목록.
///
/// 아직 옮기지 않은 화면은 기존 위젯을 그대로 연결해 두고,
/// 기능을 클린 아키텍처로 옮길 때 각 GetPage에 Binding을 추가한다.
abstract final class AppPages {
  static final pages = <GetPage>[
    GetPage(name: Routes.welcome, page: () => const WelcomeScreen()),
    GetPage(
      name: Routes.login,
      page: () => const LogInScreen(),
      binding: LoginBinding(),
    ),
    GetPage(
      name: Routes.join,
      page: () => const JoinScreen(),
      binding: JoinBinding(),
    ),
    GetPage(
      name: Routes.passwordReset,
      page: () => PasswordResetScreen(initialEmail: Get.arguments as String?),
    ),
    GetPage(
      name: Routes.verifyEmail,
      page: () => const VerifyEmailScreen(),
      binding: VerifyEmailBinding(),
      middlewares: [VerifyEmailMiddleware()],
    ),
    GetPage(
      name: Routes.home,
      page: () => const HomeFragment(),
      bindings: [
        HomeBinding(),
        // 하단 탭의 레코드(마이페이지)가 쓴다.
        ProfileBinding(),
        ContentsBinding(),
        FriendsBinding(),
        MessengerBinding(),
        MusicBinding(),
        SearchBinding(),
      ],
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: Routes.createChat,
      page: () => const CreateChatScreen(),
      binding: CreateChatBinding(),
      middlewares: [AuthMiddleware()],
    ),
  ];
}
