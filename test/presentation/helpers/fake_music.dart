import 'dart:async';

import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/track.dart';
import 'package:music_is_life/domain/repositories/music_repositories.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';
import 'package:music_is_life/presentation/core/controllers/music_controller.dart';

class FakeMusic
    implements TrackSearchRepository, PlaylistRepository, PreviewRepository {
  /// 제목 → 미리 듣기 주소 (없으면 미리 듣기 없음)
  final previews = <String, String>{
    '밤양갱': 'https://a/bam.m4a',
    '밤': 'https://a/night.m4a'
  };

  @override
  Stream<List<PlaylistEntry>> watch(String uid) => const Stream.empty();

  @override
  Future<Result<String?>> findPreviewUrl(
          {required String title, required String artist}) async =>
      Success(previews[title]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// 재생 상태를 실제 플레이어처럼 바로 흘려 보낸다.
class FakePlayer implements PreviewPlayer {
  final _states = StreamController<PreviewState>.broadcast(sync: true);
  final calls = <String>[];

  void emit({required bool playing, int seconds = 0}) => _states.add((
        playing: playing,
        position: Duration(seconds: seconds),
        duration: const Duration(seconds: 30),
      ));

  @override
  Stream<PreviewState> get states => _states.stream;

  @override
  Future<void> play(String url) async {
    calls.add('play $url');
    emit(playing: true);
  }

  @override
  Future<void> pause() async {
    calls.add('pause');
    emit(playing: false, seconds: 12);
  }

  @override
  Future<void> resume() async {
    calls.add('resume');
    emit(playing: true, seconds: 12);
  }

  @override
  Future<void> stop() async {
    calls.add('stop');
    emit(playing: false);
  }

  @override
  Future<void> dispose() => _states.close();
}

class _Unused implements ProfileRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// 가짜 재생기로 [MusicController]를 등록한다. [previews]: 제목 → 미리 듣기 주소
(MusicController, FakePlayer) registerFakeMusic(
    {Map<String, String> previews = const {}}) {
  final music = FakeMusic()..previews.addAll(previews);
  final player = FakePlayer();
  final controller = Get.put(MusicController(
    trackSearchRepository: music,
    playlistRepository: music,
    previewRepository: music,
    previewPlayer: player,
    profileRepository: _Unused(),
    uid: 'me',
  ));
  return (controller, player);
}
