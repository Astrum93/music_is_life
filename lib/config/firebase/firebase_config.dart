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

  /// Firestore 데이터베이스 이름. dev·prod 모두 서울(asia-northeast3)에 있다.
  ///
  /// Firestore는 만든 뒤 위치를 바꿀 수 없어서, prod는 미국에 있던 (default) 대신 서울에 새로 만든 main을 쓴다.
  /// dev의 (default)는 예전 데이터베이스라 쓰지 않는다.
  /// Functions(functions/index.js)와 관리 스크립트(tool/firestore/lib/admin.mjs)도 이 이름에 맞춘다.
  static String get firestoreDatabaseId => isDev ? 'seoul' : 'main';
}
