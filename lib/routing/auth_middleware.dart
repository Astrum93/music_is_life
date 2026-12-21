import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:music_is_life/routing/app_routes.dart';
import 'package:music_is_life/presentation/core/controllers/session_controller.dart';

/// 로그인이 필요한 화면에 붙이는 미들웨어.
///
/// 로그인하지 않은 상태로 들어오면 [Routes.welcome]으로,
/// 메일 인증을 마치지 않은 계정이면 [Routes.verifyEmail]로 보낸다.
class AuthMiddleware extends GetMiddleware {
  @override
  RouteSettings? redirect(String? route) {
    final session = Get.find<SessionController>();
    if (!session.isLoggedIn) return const RouteSettings(name: Routes.welcome);
    if (session.needsEmailVerification) {
      return const RouteSettings(name: Routes.verifyEmail);
    }
    return null;
  }
}

/// 메일 인증 화면에 붙이는 미들웨어.
///
/// 로그인하지 않았으면 [Routes.welcome]으로, 이미 인증을 마쳤으면 [Routes.home]으로 보낸다.
class VerifyEmailMiddleware extends GetMiddleware {
  @override
  RouteSettings? redirect(String? route) {
    final session = Get.find<SessionController>();
    if (!session.isLoggedIn) return const RouteSettings(name: Routes.welcome);
    if (!session.needsEmailVerification) {
      return const RouteSettings(name: Routes.home);
    }
    return null;
  }
}
