import 'dart:async';

import 'package:flutter/painting.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/track.dart';
import 'package:music_is_life/domain/repositories/music_repositories.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';

/// 지금 미리 듣기 중인 곡
typedef NowPlayingTrack = ({String title, String artist, ImageProvider? cover});

/// 미리 듣기 주소를 찾는 중 · 찾음 · 없음
enum PreviewStatus { loading, ready, missing }

/// Spotify 연결·곡 검색·마이 뮤직·대표곡·게시물 곡 선택·미리 듣기 상태
class MusicController extends GetxController {
  MusicController({
    required SpotifyAccountRepository spotifyAccountRepository,
    required TrackSearchRepository trackSearchRepository,
    ArtistSearchRepository? artistSearchRepository,
    required PlaylistRepository playlistRepository,
    required PlaybackRepository playbackRepository,
    PreviewRepository? previewRepository,
    this.previewPlayer,
    required ProfileRepository profileRepository,
    required this.uid,
  })  : _spotifyAccountRepository = spotifyAccountRepository,
        _trackSearchRepository = trackSearchRepository,
        _artistSearchRepository = artistSearchRepository,
        _playlistRepository = playlistRepository,
        _playbackRepository = playbackRepository,
        _previewRepository = previewRepository,
        _profileRepository = profileRepository;

  final SpotifyAccountRepository _spotifyAccountRepository;
  final TrackSearchRepository _trackSearchRepository;
  final ArtistSearchRepository? _artistSearchRepository;
  final PlaylistRepository _playlistRepository;
  final PlaybackRepository _playbackRepository;
  final PreviewRepository? _previewRepository;

  /// 미리 듣기 재생기 (없으면 재생 시트가 미리 듣기 없이 YouTube 버튼만 보여 준다)
  final PreviewPlayer? previewPlayer;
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

  /// 미리 듣기 중인 곡. 있으면 화면 아래에 미니 플레이어가 뜬다.
  final nowPlaying = Rxn<NowPlayingTrack>();
  final previewStatus = PreviewStatus.loading.obs;
  final previewState = Rxn<PreviewState>();
  String? _previewUrl;
  StreamSubscription<PreviewState>? _previewSubscription;

  /// 곡을 빠르게 바꿔 누르면 늦게 도착한 앞 곡의 검색 결과는 버린다.
  var _previewRequest = 0;

  @override
  void onInit() {
    super.onInit();
    _subscription = _playlistRepository.watch(uid).listen(playlist.assignAll);
    _previewSubscription = previewPlayer?.states.listen(previewState.call);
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
    return repository.searchArtists(query);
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

  /// 곡 제목·가수로 30초 미리 듣기 주소를 찾는다. 없으면 `Success(null)`.
  Future<Result<String?>> findPreviewUrl(
      {required String title, required String artist}) async {
    final repository = _previewRepository;
    if (repository == null) return const Success(null);
    return repository.findPreviewUrl(title: title, artist: artist);
  }

  bool _isNowPlaying(String title, String artist) {
    final current = nowPlaying.value;
    return current != null &&
        current.title == title &&
        current.artist == artist;
  }

  /// 이 곡을 지금 듣고 있는지 (Obx 안에서 읽으면 바뀔 때 다시 그린다)
  bool isPlayingTrack(String title, String artist) =>
      _isNowPlaying(title, artist) && (previewState.value?.playing ?? false);

  /// 곡의 30초 미리 듣기를 튼다. 이미 그 곡이면 멈춘 곳부터 이어 듣는다.
  Future<void> playPreview(NowPlayingTrack track) async {
    final player = previewPlayer;
    if (player == null) return;
    if (_isNowPlaying(track.title, track.artist)) {
      if (!(previewState.value?.playing ?? false)) await togglePreview();
      return;
    }
    final request = ++_previewRequest;
    await player.stop();
    nowPlaying.value = track;
    previewStatus.value = PreviewStatus.loading;
    previewState.value = null;
    _previewUrl = null;
    final result =
        await findPreviewUrl(title: track.title, artist: track.artist);
    if (request != _previewRequest) return;
    final url = result.valueOrNull;
    _previewUrl = url;
    previewStatus.value =
        url == null ? PreviewStatus.missing : PreviewStatus.ready;
    if (url != null) await player.play(url);
  }

  /// 재생 중이면 멈추고, 멈춰 있으면 이어 듣는다. (끝까지 들었으면 처음부터)
  Future<void> togglePreview() async {
    final player = previewPlayer;
    final url = _previewUrl;
    if (player == null || url == null) return;
    final state = previewState.value;
    if (state?.playing ?? false) {
      await player.pause();
    } else if (state == null) {
      await player.play(url);
    } else {
      await player.resume();
    }
  }

  /// 미니 플레이어의 ×: 멈추고 미니 플레이어를 내린다.
  Future<void> closePreview() async {
    _previewRequest++;
    nowPlaying.value = null;
    previewState.value = null;
    _previewUrl = null;
    await previewPlayer?.stop();
  }

  @override
  void onClose() {
    _subscription?.cancel();
    _previewSubscription?.cancel();
    previewPlayer?.dispose();
    super.onClose();
  }
}
