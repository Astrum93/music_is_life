import 'package:freezed_annotation/freezed_annotation.dart';

part 'track.freezed.dart';

/// 곡 (지금은 Apple Music 한국 스토어에서 찾는다)
@freezed
abstract class Track with _$Track {
  const factory Track({
    /// 곡 ID. Apple Music 곡은 `apple:{id}`, 예전에 Spotify로 고른 곡은 Spotify 곡 ID다.
    required String id,
    required String name,
    required String artistsName,
    required String imageUrl,
  }) = _Track;
}

/// 내 플레이리스트에 담긴 곡 (users/{uid}/playlist/{docId})
@freezed
abstract class PlaylistEntry with _$PlaylistEntry {
  const factory PlaylistEntry({
    /// 문서 ID. 아주 예전에 담은 곡은 곡 제목, 그 뒤로는 곡 ID([Track.id])다.
    required String docId,
    required Track track,
    required DateTime addedAt,
  }) = _PlaylistEntry;
}
