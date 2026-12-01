import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:music_is_life/features/auth/data/repositories/firebase_auth_repository.dart';
import 'package:music_is_life/features/auth/domain/repositories/auth_repository.dart';
import 'package:music_is_life/features/auth/presentation/session/session_controller.dart';
import 'package:music_is_life/features/contents/data/repositories/firebase_contents_repository.dart';
import 'package:music_is_life/features/contents/domain/repositories/contents_repository.dart';
import 'package:music_is_life/features/friends/data/repositories/firebase_friends_repository.dart';
import 'package:music_is_life/features/friends/domain/repositories/friends_repository.dart';
import 'package:music_is_life/features/messenger/data/repositories/firebase_messenger_repository.dart';
import 'package:music_is_life/features/messenger/domain/repositories/messenger_repository.dart';
import 'package:music_is_life/features/profile/data/repositories/firebase_profile_repository.dart';
import 'package:music_is_life/features/profile/domain/repositories/profile_repository.dart';

/// 앱 시작 시 한 번 등록하는 전역 의존성.
///
/// `Get.find`로 꺼내 쓰는 저장소는 모두 여기서 등록하고,
/// 각 기능의 Binding은 `Get.find`로 받아 컨트롤러 생성자로 넘긴 뒤 컨트롤러만 등록한다.
/// (한 컨트롤러만 쓰는 저장소는 그 Binding 안에서 바로 만들어 넘긴다. 예: MusicBinding)
/// Controller, Repository 안에서는 `Get.find`를 직접 호출하지 않는다.
class InitialBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<FirebaseAuth>(FirebaseAuth.instance, permanent: true);
    Get.put<FirebaseFirestore>(FirebaseFirestore.instance, permanent: true);
    final firestore = Get.find<FirebaseFirestore>();

    Get.put<AuthRepository>(
      FirebaseAuthRepository(Get.find<FirebaseAuth>(), firestore),
      permanent: true,
    );
    Get.put(SessionController(Get.find<AuthRepository>()), permanent: true);

    Get.put<ProfileRepository>(FirebaseProfileRepository(firestore),
        permanent: true);
    Get.put<ContentsRepository>(FirebaseContentsRepository(firestore),
        permanent: true);
    Get.put<FriendsRepository>(FirebaseFriendsRepository(firestore),
        permanent: true);
    Get.put<MessengerRepository>(FirebaseMessengerRepository(firestore),
        permanent: true);
  }
}
