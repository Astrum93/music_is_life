import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/track.dart';
import 'package:music_is_life/domain/models/user_profile.dart';

/// 내 Spotify 계정 연결 (PKCE 로그인)
///
/// 앱에 client secret을 넣지 않기 위해, 사용자가 자기 Spotify 계정으로 로그인해서 받은
/// 토큰으로 Web API를 호출한다. 토큰은 기기의 보안 저장소에 보관되고 자동으로 갱신된다.
abstract interface class SpotifyAccountRepository {
  Future<bool> isConnected();

  /// Spotify 로그인 화면을 띄워 계정을 연결한다.
  Future<Result<void>> connect();

  /// 저장된 토큰을 지운다.
  Future<Result<void>> disconnect();
}

/// 곡 검색 (지금은 Apple Music 한국 스토어)
abstract interface class TrackSearchRepository {
  Future<Result<List<Track>>> search(String query);
}

/// 아티스트 검색 (나의 취향 · 좋아하는 아티스트, 지금은 Apple Music)
abstract interface class ArtistSearchRepository {
  Future<Result<List<ProfileArtist>>> searchArtists(String query);
}

/// 내 플레이리스트 (마이 뮤직)
abstract interface class PlaylistRepository {
  /// 최근에 담은 순
  Stream<List<PlaylistEntry>> watch(String uid);

  Future<Result<void>> add(String uid, Track track);

  Future<Result<void>> remove(String uid, String docId);
}

/// Spotify 앱으로 곡 재생 (기기에 Spotify 앱이 있어야 한다)
abstract interface class PlaybackRepository {
  Future<Result<void>> play(String trackId);
}

/// 곡의 30초 미리 듣기 주소 찾기
abstract interface class PreviewRepository {
  /// 곡 제목·가수로 찾는다. 맞는 곡이 없거나 미리 듣기가 없으면 `Success(null)`.
  Future<Result<String?>> findPreviewUrl(
      {required String title, required String artist});
}

/// 미리 듣기 재생 상태
typedef PreviewState = ({bool playing, Duration position, Duration duration});

/// 미리 듣기 오디오 재생 (한 번에 한 곡)
abstract interface class PreviewPlayer {
  Stream<PreviewState> get states;

  /// [url]을 처음부터 재생한다. 다른 곡이 재생 중이면 멈추고 바꾼다.
  Future<void> play(String url);

  Future<void> pause();

  /// 멈춘 곳부터 다시. 끝까지 들었으면 처음부터.
  Future<void> resume();

  Future<void> stop();

  /// 다 쓰고 나면 부른다. (로그아웃해서 컨트롤러가 사라질 때)
  Future<void> dispose();
}
