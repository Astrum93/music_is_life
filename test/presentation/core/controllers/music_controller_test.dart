import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/track.dart';
import 'package:music_is_life/domain/repositories/music_repositories.dart';
import 'package:music_is_life/presentation/core/controllers/music_controller.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';

const _track = Track(id: 't1', name: '곡', artistsName: '가수', imageUrl: 'img');

class _FakeSearch implements TrackSearchRepository {
  Result<List<Track>> searchResult = const Success([_track]);

  @override
  Future<Result<List<Track>>> search(String query) async => searchResult;
}

class _FakePlaylist implements PlaylistRepository {
  final entries = StreamController<List<PlaylistEntry>>.broadcast();
  final calls = <String>[];

  @override
  Stream<List<PlaylistEntry>> watch(String uid) => entries.stream;

  @override
  Future<Result<void>> add(String uid, Track track) async {
    calls.add('add:$uid:${track.id}');
    return const Success(null);
  }

  @override
  Future<Result<void>> remove(String uid, String docId) async {
    calls.add('remove:$uid:$docId');
    return const Success(null);
  }
}

class _FakeProfile implements ProfileRepository {
  ProfileTrack? updated;

  @override
  Future<Result<void>> updateTrack(String uid, ProfileTrack track) async {
    updated = track;
    return const Success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeSearch search;
  late _FakePlaylist playlist;
  late _FakeProfile profile;
  late MusicController controller;

  setUp(() async {
    search = _FakeSearch();
    playlist = _FakePlaylist();
    profile = _FakeProfile();
    controller = MusicController(
      trackSearchRepository: search,
      playlistRepository: playlist,
      profileRepository: profile,
      uid: 'me',
    )..onInit();
    await Future<void>.delayed(Duration.zero);
  });

  tearDown(() => controller.onClose());

  test('검색 성공 시 결과를 채우고, 실패하면 결과를 비운다', () async {
    await controller.searchTracks('곡');
    expect(controller.searchResults, [_track]);

    search.searchResult =
        const Failed(ServerFailure('검색 실패', code: 'apple-music-500'));
    await controller.searchTracks('곡');

    expect(controller.searchResults, isEmpty);
  });

  test('게시물 곡은 한 곡만 고를 수 있고, 비우면 다시 고를 수 있다', () {
    expect(controller.pickForContent(_track).isSuccess, isTrue);
    expect(controller.pickForContent(_track).isFailed, isTrue);

    controller.clearPickedTrack();

    expect(controller.pickForContent(_track).isSuccess, isTrue);
  });

  test('플레이리스트 추가·삭제는 내 uid로 한다', () async {
    await controller.addToPlaylist(_track);
    await controller.removeFromPlaylist(
      PlaylistEntry(docId: 'doc', track: _track, addedAt: DateTime(2024)),
    );

    expect(playlist.calls, ['add:me:t1', 'remove:me:doc']);
  });

  test('대표곡 설정은 곡 정보를 ProfileTrack으로 넘긴다', () async {
    await controller.setProfileTrack(_track);

    expect(
        profile.updated,
        const ProfileTrack(
            id: 't1', name: '곡', artistsName: '가수', imageUrl: 'img'));
  });

  test('미리 듣기 저장소가 없으면 미리 듣기는 없다', () async {
    final preview = await controller.findPreviewUrl(title: '곡', artist: '가수');

    expect(preview.valueOrNull, isNull);
    expect(preview.isSuccess, isTrue);
  });
}
