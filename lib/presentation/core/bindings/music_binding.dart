import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:get/get.dart';
import 'package:music_is_life/presentation/core/controllers/session_controller.dart';
import 'package:music_is_life/data/repositories/firebase_playlist_repository.dart';
import 'package:music_is_life/data/repositories/naver_youtube_repository.dart';
import 'package:music_is_life/data/repositories/spotify_playback_repository.dart';
import 'package:music_is_life/data/repositories/deezer_repository.dart';
import 'package:music_is_life/data/repositories/spotify_repository.dart';
import 'package:music_is_life/presentation/core/controllers/music_controller.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';
import 'package:music_is_life/presentation/core/utils/user_scope.dart';

/// 홈(유튜브 검색)과 마이페이지(마이 뮤직, 대표곡, 게시물 곡 선택)에서 쓰는 음악 의존성
///
/// .env에는 CLIENT_ID와 REDIRECT_URI만 있으면 된다. (CLIENT_SECRET은 더 이상 쓰지 않는다)
class MusicBinding extends Bindings {
  // Spotify 대시보드와 AndroidManifest·Info.plist에 등록한 앱 scheme
  static const _customUriScheme = 'com.naspace.musicislife';

  @override
  void dependencies() {
    final clientId = dotenv.env['CLIENT_ID'] ?? '';
    final redirectUri =
        dotenv.env['REDIRECT_URI'] ?? '$_customUriScheme://callback';
    final uid = Get.find<SessionController>().requireUser.uid;

    putForUser(() {
      final spotify = SpotifyRepository(
        clientId: clientId,
        redirectUri: redirectUri,
        customUriScheme: _customUriScheme,
      );
      return MusicController(
        spotifyAccountRepository: spotify,
        trackSearchRepository: spotify,
        artistSearchRepository: DeezerRepository(),
        playlistRepository:
            FirebasePlaylistRepository(Get.find<FirebaseFirestore>()),
        playbackRepository: SpotifyPlaybackRepository(
            clientId: clientId, redirectUri: redirectUri),
        youtubeRepository: NaverYoutubeRepository(),
        profileRepository: Get.find<ProfileRepository>(),
        uid: uid,
      );
    });
  }
}
