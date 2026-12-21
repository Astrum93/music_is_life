import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/track.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/repositories/music_repositories.dart';

/// Apple Music API 개발자 토큰을 받아 온다. (서버 함수가 서명해서 준다)
///
/// [forceRefresh]가 true면 들고 있던 토큰을 버리고 새로 받는다. (401을 받았을 때)
typedef AppleMusicTokenSource = Future<String> Function({bool forceRefresh});

/// Apple Music 카탈로그 검색 (곡 · 좋아하는 아티스트)
///
/// Spotify 개발 모드는 5명까지만 쓸 수 있고 앱 소유자에게 Premium이 필요하며,
/// Deezer는 한국에서 서비스하지 않아 한국 곡이 거의 나오지 않았다.
/// 한국 스토어(kr)를 한국어(ko)로 찾으면 "밤양갱 · 비비"처럼 멜론과 같은 표기로 나온다.
/// 사용자는 Apple Music 계정이 없어도 된다. (카탈로그 검색은 개발자 토큰만 필요)
class AppleMusicRepository
    implements
        TrackSearchRepository,
        ArtistSearchRepository,
        PreviewRepository {
  AppleMusicRepository({
    required AppleMusicTokenSource token,
    http.Client? client,
    this.storefront = 'kr',
  })  : _token = token,
        _client = client ?? http.Client();

  final AppleMusicTokenSource _token;
  final http.Client _client;
  final String storefront;

  @override
  Future<Result<List<Track>>> search(String query) => _search(query,
      type: 'songs', limit: 25, what: '곡을', parse: parseAppleMusicSongs);

  @override
  Future<Result<List<ProfileArtist>>> searchArtists(String query) =>
      _search(query,
          type: 'artists',
          limit: 15,
          what: '아티스트를',
          parse: parseAppleMusicArtists);

  /// 제목·가수로 찾아 제목이 같은 곡의 미리 듣기를 고른다. (예전에 Spotify로 고른 곡도 찾을 수 있게)
  @override
  Future<Result<String?>> findPreviewUrl(
      {required String title, required String artist}) async {
    final result = await _search('$title $artist',
        type: 'songs',
        limit: 10,
        what: '미리 듣기를',
        parse: parseAppleMusicPreviews);
    return switch (result) {
      Success(:final value) =>
        Success(pickPreview(value, title: title, artist: artist)),
      Failed(:final failure) => Failed(failure),
    };
  }

  Future<Result<List<T>>> _search<T>(String query,
      {required String type,
      required int limit,
      required String what,
      required List<T> Function(String body) parse}) async {
    final q = query.trim();
    if (q.isEmpty) return const Success([]);
    try {
      final uri =
          Uri.https('api.music.apple.com', '/v1/catalog/$storefront/search', {
        'term': q,
        'types': type,
        'limit': '$limit',
        'l': 'ko',
      });
      var response = await _get(uri, await _token());
      // 토큰이 만료됐거나 키가 바뀌었으면 한 번만 새로 받아 다시 시도한다.
      if (response.statusCode == 401) {
        response = await _get(uri, await _token(forceRefresh: true));
      }
      if (response.statusCode != 200) {
        return Failed(ServerFailure('$what 불러오지 못했어요\n잠시 뒤 다시 시도해 주세요',
            code: 'apple-music-${response.statusCode}'));
      }
      return Success(parse(utf8.decode(response.bodyBytes)));
    } catch (e) {
      return Failed(UnknownFailure('$what 불러오지 못했어요\n잠시 뒤 다시 시도해 주세요', e));
    }
  }

  Future<http.Response> _get(Uri uri, String token) =>
      _client.get(uri, headers: {'Authorization': 'Bearer $token'});
}

/// 곡 검색 응답을 [Track] 목록으로 바꾼다.
///
/// id는 예전에 Spotify로 고른 곡과 겹치지 않게 `apple:`을 붙인다.
List<Track> parseAppleMusicSongs(String body) => [
      for (final item in _data(body, 'songs'))
        if (item['id'] != null)
          Track(
            id: 'apple:${item['id']}',
            name: _attr(item)['name'] as String? ?? '',
            artistsName: _attr(item)['artistName'] as String? ?? '',
            imageUrl: appleArtworkUrl(_attr(item)['artwork'], size: 600),
          ),
    ];

/// 아티스트 검색 응답을 [ProfileArtist] 목록으로 바꾼다. 사진이 없으면 빈 값(첫 글자로 보임).
List<ProfileArtist> parseAppleMusicArtists(String body) => [
      for (final item in _data(body, 'artists'))
        if (item['id'] != null)
          ProfileArtist(
            id: 'apple:${item['id']}',
            name: _attr(item)['name'] as String? ?? '',
            imageUrl: appleArtworkUrl(_attr(item)['artwork'], size: 300),
          ),
    ];

/// 곡 검색 응답에서 미리 듣기 후보 (제목·가수·주소)
List<AppleMusicPreview> parseAppleMusicPreviews(String body) => [
      for (final item in _data(body, 'songs'))
        if ((_attr(item)['previews'] as List?)?.firstOrNull
            case {'url': final String url} when url.isNotEmpty)
          (
            name: _attr(item)['name'] as String? ?? '',
            artist: _attr(item)['artistName'] as String? ?? '',
            url: url,
          ),
    ];

typedef AppleMusicPreview = ({String name, String artist, String url});

/// 제목이 같은 후보 중 가수까지 맞는 것을 먼저, 없으면 제목만 맞는 것을 고른다.
/// 제목이 맞는 곡이 없으면 엉뚱한 곡을 틀지 않도록 null.
String? pickPreview(List<AppleMusicPreview> candidates,
    {required String title, required String artist}) {
  final t = _normalize(title);
  final a = _normalize(artist);
  final sameTitle = candidates.where((c) => _normalize(c.name) == t).toList();
  bool sameArtist(AppleMusicPreview c) {
    final ca = _normalize(c.artist);
    return a.isNotEmpty && (ca.contains(a) || a.contains(ca));
  }

  return (sameTitle.where(sameArtist).firstOrNull ?? sameTitle.firstOrNull)
      ?.url;
}

/// 대소문자·공백·문장부호와 괄호 속 부제((feat. …), [Remastered] 등)를 빼고 비교한다.
/// 한글·영문·숫자가 하나도 없으면(일본어 제목 등) 공백만 빼고 비교한다.
String _normalize(String value) {
  final lower = value.toLowerCase();
  final kept = lower
      .replaceAll(RegExp(r'\([^)]*\)|\[[^\]]*\]'), '')
      .replaceAll(RegExp(r'[^0-9a-z가-힣ㄱ-ㅎㅏ-ㅣ]'), '');
  return kept.isNotEmpty ? kept : lower.replaceAll(RegExp(r'\s'), '');
}

/// 아트워크 주소의 `{w}x{h}` 자리에 원하는 크기를 넣는다.
String appleArtworkUrl(Object? artwork, {required int size}) {
  if (artwork is! Map) return '';
  final url = artwork['url'];
  if (url is! String || url.isEmpty) return '';
  return url.replaceAll('{w}', '$size').replaceAll('{h}', '$size');
}

Iterable<Map<String, dynamic>> _data(String body, String type) {
  final json = jsonDecode(body) as Map<String, dynamic>;
  final list = (json['results']?[type]?['data'] as List?) ?? const [];
  return list.whereType<Map<String, dynamic>>();
}

Map<String, dynamic> _attr(Map<String, dynamic> item) =>
    (item['attributes'] as Map?)?.cast<String, dynamic>() ?? const {};
