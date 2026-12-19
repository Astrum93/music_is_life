import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:music_is_life/presentation/core/controllers/session_controller.dart';
import 'package:music_is_life/data/repositories/firebase_playlist_repository.dart';
import 'package:music_is_life/data/repositories/just_audio_preview_player.dart';
import 'package:music_is_life/data/repositories/apple_music_repository.dart';
import 'package:music_is_life/data/repositories/apple_music_token_source.dart';
import 'package:music_is_life/presentation/core/controllers/music_controller.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';
import 'package:music_is_life/presentation/core/utils/user_scope.dart';

/// 곡을 고르고 듣는 화면(이야기 쓰기, 레코드, 음악 컬렉션, 재생 버튼·미니 플레이어)에서 쓰는 음악 의존성
///
/// 곡·아티스트 검색과 30초 미리 듣기는 Apple Music(한국 스토어), 토큰은 서버 함수가 준다.
class MusicBinding extends Bindings {
  @override
  void dependencies() {
    final uid = Get.find<SessionController>().requireUser.uid;

    putForUser(() {
      final appleMusic =
          AppleMusicRepository(token: CloudFunctionsAppleMusicToken().call);
      return MusicController(
        trackSearchRepository: appleMusic,
        artistSearchRepository: appleMusic,
        previewRepository: appleMusic,
        previewPlayer: JustAudioPreviewPlayer(),
        playlistRepository:
            FirebasePlaylistRepository(Get.find<FirebaseFirestore>()),
        profileRepository: Get.find<ProfileRepository>(),
        uid: uid,
      );
    });
  }
}
