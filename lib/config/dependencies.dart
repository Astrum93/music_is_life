import 'package:music_is_life/data/repositories/firebase_name_repository.dart';
import 'package:music_is_life/domain/repositories/name_repository.dart';
import 'package:music_is_life/data/repositories/firebase_safety_repository.dart';
import 'package:music_is_life/domain/repositories/safety_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:get/get.dart';
import 'package:music_is_life/config/firebase/firebase_config.dart';
import 'package:music_is_life/data/repositories/firebase_auth_repository.dart';
import 'package:music_is_life/domain/repositories/auth_repository.dart';
import 'package:music_is_life/presentation/core/controllers/session_controller.dart';
import 'package:music_is_life/data/repositories/firebase_contents_repository.dart';
import 'package:music_is_life/domain/repositories/contents_repository.dart';
import 'package:music_is_life/data/repositories/firebase_friends_repository.dart';
import 'package:music_is_life/domain/repositories/friends_repository.dart';
import 'package:music_is_life/data/repositories/firebase_messenger_repository.dart';
import 'package:music_is_life/domain/repositories/messenger_repository.dart';
import 'package:music_is_life/data/repositories/firebase_profile_repository.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';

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
    Get.put<FirebaseFirestore>(
        FirebaseFirestore.instanceFor(
            app: Firebase.app(),
            databaseId: FirebaseConfig.firestoreDatabaseId),
        permanent: true);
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
    Get.put<SafetyRepository>(FirebaseSafetyRepository(firestore),
        permanent: true);
    Get.put<NameRepository>(
        FirebaseNameRepository(Get.find<FirebaseAuth>(), firestore),
        permanent: true);
  }
}
