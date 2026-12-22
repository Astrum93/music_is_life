import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:music_is_life/presentation/core/themes/app_scale.dart';
import 'package:music_is_life/presentation/core/utils/blocked_words.dart';
import 'package:music_is_life/routing/app_routes.dart';
import 'package:music_is_life/config/firebase/firebase_config.dart';

import 'package:music_is_life/app.dart';
import 'package:music_is_life/data/repositories/firebase_auth_repository.dart';
import 'package:music_is_life/domain/models/auth_user.dart';

void main() async {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  // 폰은 세로 화면만 쓰고, 펼친 폴더블·큰 화면은 가로도 허용한다.
  // 첫 화면이 그려지기 전에 정하고, 접기·펴기로 크기가 바뀌면 AppScale이 다시 정한다.
  final view = widgetsBinding.platformDispatcher.views.first;
  if ((view.physicalSize / view.devicePixelRatio).shortestSide <
      AppScale.phoneShortestSide) {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }

  await Firebase.initializeApp(
    options: FirebaseConfig.currentPlatform,
  );

  await loadBlockedWords();

  // 저장된 로그인 정보가 복원될 때까지 기다린 뒤 첫 화면을 정한다.
  // (앱 시작 직후에는 currentUser가 잠깐 null일 수 있다.)
  final user = await FirebaseAuth.instance.authStateChanges().first;

  runApp(MusicIsLifeApp(initialRoute: await _firstRoute(user)));
  FlutterNativeSplash.remove();
}

/// 로그인 상태와 메일 인증 여부로 첫 화면을 정한다.
///
/// 앱이 꺼진 사이 다른 곳에서 메일 링크를 눌렀을 수 있어서, 인증이 필요한 계정이면 서버에 한 번 물어본다.
/// 인터넷이 느리면 오래 기다리지 않고 저장된 값으로 정한다. (인증 화면이 열릴 때 다시 확인한다)
Future<String> _firstRoute(User? user) async {
  if (user == null) return Routes.welcome;
  if (!user.toEntity().needsEmailVerification) return Routes.home;
  try {
    await user.reload().timeout(const Duration(seconds: 3));
  } catch (_) {}
  final fresh = FirebaseAuth.instance.currentUser;
  if (fresh == null) return Routes.welcome;
  return fresh.toEntity().needsEmailVerification
      ? Routes.verifyEmail
      : Routes.home;
}
