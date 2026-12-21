import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart' show appFlavor;

import 'firebase_options_dev.dart' as dev;
import 'firebase_options_prod.dart' as prod;

/// 빌드한 flavor(`--flavor dev|prod`)에 맞는 Firebase 프로젝트 설정.
///
/// dev는 개발용 프로젝트(musicislife-naspace-dev), prod는 운영 프로젝트(musicislife-naspace)를 쓴다.
/// flavor 없이 빌드하면(웹·데스크톱 등) 운영 설정을 쓴다.
abstract final class FirebaseConfig {
  static bool get isDev => appFlavor == 'dev';

  static FirebaseOptions get currentPlatform => isDev
      ? dev.DefaultFirebaseOptions.currentPlatform
      : prod.DefaultFirebaseOptions.currentPlatform;
}
