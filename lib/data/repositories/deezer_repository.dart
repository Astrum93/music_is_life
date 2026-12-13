import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/repositories/music_repositories.dart';

/// 좋아하는 아티스트 검색 (Deezer 공개 API, 키·로그인 없음)
///
/// 처음에는 Spotify로 찾았는데, 2026년부터 Spotify 개발 모드는 앱 소유자 계정에
/// Premium 구독이 없으면 검색을 모두 403으로 막는다. 아티스트 사진이 필요해서
/// 사진을 함께 주는 Deezer로 옮겼다. Deezer 개발자 약관상 비상업 용도로만 쓴다.
class DeezerRepository implements ArtistSearchRepository {
  DeezerRepository({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  @override
  Future<Result<List<ProfileArtist>>> searchArtists(String query) async {
    final q = query.trim();
    if (q.isEmpty) return const Success([]);
    try {
      final uri = Uri.https(
          'api.deezer.com', '/search/artist', {'q': q, 'limit': '10'});
      final response = await _client.get(uri);
      if (response.statusCode != 200) {
        return Failed(
            ServerFailure('아티스트를 검색하지 못했습니다.', code: '${response.statusCode}'));
      }
      // Deezer는 오류도 200으로 보내고 본문에 error를 담는다. (요청 한도 초과 등)
      final body = utf8.decode(response.bodyBytes);
      if ((jsonDecode(body) as Map<String, dynamic>)['error'] != null) {
        return const Failed(
            ServerFailure('아티스트를 검색하지 못했습니다.', code: 'deezer-error'));
      }
      return Success(parseDeezerArtistSearchResponse(body));
    } catch (e) {
      return Failed(UnknownFailure('아티스트를 검색하지 못했습니다.', e));
    }
  }
}

/// Deezer 아티스트 검색 응답(JSON)을 [ProfileArtist] 목록으로 바꾼다.
///
/// id는 예전에 Spotify로 고른 아티스트와 겹치지 않게 `deezer:`를 붙인다.
List<ProfileArtist> parseDeezerArtistSearchResponse(String body) {
  final json = jsonDecode(body) as Map<String, dynamic>;
  final items = (json['data'] as List?) ?? const [];
  return [
    for (final item in items.whereType<Map<String, dynamic>>())
      if (item['id'] != null)
        ProfileArtist(
          id: 'deezer:${item['id']}',
          name: item['name'] as String? ?? '',
          imageUrl: _picture(item),
        ),
  ];
}

/// 목록에 맞는 중간 크기(250px) 사진. 사진이 없는 아티스트는 Deezer가
/// 회색 기본 그림 주소(`/artist//`)를 주므로 빈 값으로 바꿔 첫 글자를 보여 준다.
String _picture(Map<String, dynamic> item) {
  final url = (item['picture_medium'] ?? item['picture']) as String? ?? '';
  return url.contains('/artist//') ? '' : url;
}
