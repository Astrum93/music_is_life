import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:get/get.dart';
import 'package:music_is_life/presentation/core/controllers/session_controller.dart';
import 'package:music_is_life/data/repositories/firebase_playlist_repository.dart';
import 'package:music_is_life/data/repositories/just_audio_preview_player.dart';
import 'package:music_is_life/data/repositories/spotify_playback_repository.dart';
import 'package:music_is_life/data/repositories/apple_music_repository.dart';
import 'package:music_is_life/data/repositories/apple_music_token_source.dart';
import 'package:music_is_life/data/repositories/spotify_repository.dart';
import 'package:music_is_life/presentation/core/controllers/music_controller.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';
import 'package:music_is_life/presentation/core/utils/user_scope.dart';

/// 홈(유튜브 검색)과 마이페이지(마이 뮤직, 대표곡, 게시물 곡 선택)에서 쓰는 음악 의존성
///
/// 곡·아티스트 검색은 Apple Music(한국 스토어), 토큰은 서버 함수가 준다.
/// .env의 CLIENT_ID·REDIRECT_URI는 아직 남아 있는 Spotify 연결·재생용이다.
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
      final appleMusic =
          AppleMusicRepository(token: CloudFunctionsAppleMusicToken().call);
      return MusicController(
        spotifyAccountRepository: spotify,
        trackSearchRepository: appleMusic,
        artistSearchRepository: appleMusic,
        playlistRepository:
            FirebasePlaylistRepository(Get.find<FirebaseFirestore>()),
        playbackRepository: SpotifyPlaybackRepository(
            clientId: clientId, redirectUri: redirectUri),
        previewRepository: appleMusic,
        previewPlayer: JustAudioPreviewPlayer(),
        profileRepository: Get.find<ProfileRepository>(),
        uid: uid,
      );
    });
  }
}
