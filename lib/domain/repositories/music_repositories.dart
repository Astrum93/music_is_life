import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/track.dart';
import 'package:music_is_life/domain/models/user_profile.dart';

/// 곡 검색 (지금은 Apple Music 한국 스토어)
abstract interface class TrackSearchRepository {
  Future<Result<List<Track>>> search(String query);
}

/// 아티스트 검색 (나의 취향 · 좋아하는 아티스트, 지금은 Apple Music)
abstract interface class ArtistSearchRepository {
  Future<Result<List<ProfileArtist>>> searchArtists(String query);
}

/// 내 음악 컬렉션
abstract interface class PlaylistRepository {
  /// 최근에 담은 순
  Stream<List<PlaylistEntry>> watch(String uid);

  Future<Result<void>> add(String uid, Track track);

  Future<Result<void>> remove(String uid, String docId);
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
