import 'dart:async';

import 'package:get/get.dart';
import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/track.dart';
import 'package:music_is_life/domain/repositories/music_repositories.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';

/// Spotify 연결·곡 검색·마이 뮤직·대표곡·게시물 곡 선택·재생·유튜브 검색 상태
class MusicController extends GetxController {
  MusicController({
    required SpotifyAccountRepository spotifyAccountRepository,
    required TrackSearchRepository trackSearchRepository,
    ArtistSearchRepository? artistSearchRepository,
    required PlaylistRepository playlistRepository,
    required PlaybackRepository playbackRepository,
    required YoutubeRepository youtubeRepository,
    required ProfileRepository profileRepository,
    required this.uid,
  })  : _spotifyAccountRepository = spotifyAccountRepository,
        _trackSearchRepository = trackSearchRepository,
        _artistSearchRepository = artistSearchRepository,
        _playlistRepository = playlistRepository,
        _playbackRepository = playbackRepository,
        _youtubeRepository = youtubeRepository,
        _profileRepository = profileRepository;

  final SpotifyAccountRepository _spotifyAccountRepository;
  final TrackSearchRepository _trackSearchRepository;
  final ArtistSearchRepository? _artistSearchRepository;
  final PlaylistRepository _playlistRepository;
  final PlaybackRepository _playbackRepository;
  final YoutubeRepository _youtubeRepository;
  final ProfileRepository _profileRepository;

  /// 로그인한 나
  final String uid;

  final isSpotifyConnected = false.obs;
  final searchResults = <Track>[].obs;
  final isSearching = false.obs;
  final playlist = <PlaylistEntry>[].obs;

  /// 게시물에 붙일 곡 (게시물당 한 곡)
  final pickedTrack = Rxn<Track>();

  StreamSubscription<List<PlaylistEntry>>? _subscription;

  @override
  void onInit() {
    super.onInit();
    _subscription = _playlistRepository.watch(uid).listen(playlist.assignAll);
    refreshConnection();
  }

  Future<void> refreshConnection() async {
    isSpotifyConnected.value = await _spotifyAccountRepository.isConnected();
  }

  Future<Result<void>> connectSpotify() async {
    final result = await _spotifyAccountRepository.connect();
    await refreshConnection();
    return result;
  }

  Future<Result<void>> disconnectSpotify() async {
    final result = await _spotifyAccountRepository.disconnect();
    await refreshConnection();
    return result;
  }

  Future<Result<List<Track>>> searchTracks(String query) async {
    isSearching.value = true;
    try {
      final result = await _trackSearchRepository.search(query);
      switch (result) {
        case Success(:final value):
          searchResults.assignAll(value);
        case Failed(failure: AuthFailure(code: 'spotify-not-connected')):
          searchResults.clear();
          isSpotifyConnected.value = false;
        case Failed():
          searchResults.clear();
      }
      return result;
    } finally {
      isSearching.value = false;
    }
  }

  void clearSearch() => searchResults.clear();

  /// 좋아하는 아티스트 검색. 결과는 부른 쪽(바텀 시트)이 들고 있는다.
  Future<Result<List<ProfileArtist>>> searchArtists(String query) async {
    final repository = _artistSearchRepository;
    if (repository == null) return const Success([]);
    final result = await repository.searchArtists(query);
    if (result
        case Failed(failure: AuthFailure(code: 'spotify-not-connected'))) {
      isSpotifyConnected.value = false;
    }
    return result;
  }

  Future<Result<void>> addToPlaylist(Track track) =>
      _playlistRepository.add(uid, track);

  Future<Result<void>> removeFromPlaylist(PlaylistEntry entry) =>
      _playlistRepository.remove(uid, entry.docId);

  /// 내 프로필 (음악 컬렉션 맨 위의 "나의 인생곡" 카드)
  Stream<UserProfile?> watchMyProfile() => _profileRepository.watchProfile(uid);

  /// 마이페이지 대표곡으로 설정한다.
  Future<Result<void>> setProfileTrack(Track track) =>
      _profileRepository.updateTrack(
        uid,
        ProfileTrack(
          id: track.id,
          name: track.name,
          artistsName: track.artistsName,
          imageUrl: track.imageUrl,
        ),
      );

  /// 게시물에 붙일 곡을 고른다. 이미 골랐으면 실패를 돌려준다.
  Result<void> pickForContent(Track track) {
    if (pickedTrack.value != null) {
      return const Failed(
          InvalidRequestFailure('게시물당 한 곡만 가능합니다.', code: 'already-picked'));
    }
    pickedTrack.value = track;
    return const Success(null);
  }

  void clearPickedTrack() => pickedTrack.value = null;

  Future<Result<void>> play(String trackId) =>
      _playbackRepository.play(trackId);

  Future<Result<String>> findYoutubeVideo(
          {required String title, required String singer}) =>
      _youtubeRepository.findVideoId(title: title, singer: singer);

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
