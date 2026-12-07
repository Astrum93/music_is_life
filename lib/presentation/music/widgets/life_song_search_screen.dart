import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:music_is_life/domain/models/track.dart';
import 'package:music_is_life/presentation/core/controllers/music_controller.dart';
import 'package:music_is_life/presentation/music/widgets/spotify_track_search.dart';

/// 인생곡 고르기: Spotify에서 곡을 찾아 고르면 그 곡(Track)을 돌려주며 닫는다.
///
/// 저장은 하지 않는다. 프로필 수정 화면에서 [완료]를 눌러야 저장된다.
/// 음악 컬렉션에 담지 않아도 바로 고를 수 있다.
class LifeSongSearchScreen extends StatelessWidget {
  const LifeSongSearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void pick(Track track) {
      Get.find<MusicController>().clearSearch();
      Navigator.of(context).pop(track);
    }

    return SpotifyTrackSearchPage(
      title: '인생곡 고르기',
      resultNote: '고른 곡의 앨범이 프로필 사진이 돼요',
      onTapTrack: pick,
      trailingOf: (track) =>
          SmallPillButton(label: '고르기', onPressed: () => pick(track)),
    );
  }
}
