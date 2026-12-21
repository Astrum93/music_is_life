import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/data/repositories/apple_music_repository.dart';
import 'package:music_is_life/data/repositories/apple_music_token_source.dart';

const _art = {'url': 'https://is1.mzstatic.com/image/{w}x{h}bb.jpg'};

final _songs = jsonEncode({
  'results': {
    'songs': {
      'data': [
        {
          'id': '1726633870',
          'attributes': {'name': '밤양갱', 'artistName': '비비', 'artwork': _art},
        },
        {
          'id': '2',
          'attributes': {'name': '아트 없음', 'artistName': '누군가'}
        },
      ],
    },
  },
});

final _artists = jsonEncode({
  'results': {
    'artists': {
      'data': [
        {
          'id': '409076743',
          'attributes': {'name': '아이유', 'artwork': _art}
        },
        {
          'id': '9',
          'attributes': {'name': '사진 없음'}
        },
      ],
    },
  },
});

http.Response _ok(String body) => http.Response.bytes(utf8.encode(body), 200);

void main() {
  group('응답 바꾸기', () {
    test('곡: id에 apple:을 붙이고 600px 앨범 아트를 고른다', () {
      final tracks = parseAppleMusicSongs(_songs);
      expect(tracks.first.id, 'apple:1726633870');
      expect(tracks.first.name, '밤양갱');
      expect(tracks.first.artistsName, '비비');
      expect(tracks.first.imageUrl,
          'https://is1.mzstatic.com/image/600x600bb.jpg');
      expect(tracks[1].imageUrl, '');
    });

    test('아티스트: 300px 사진, 없으면 빈 값', () {
      final artists = parseAppleMusicArtists(_artists);
      expect(artists.first.id, 'apple:409076743');
      expect(artists.first.imageUrl,
          'https://is1.mzstatic.com/image/300x300bb.jpg');
      expect(artists[1].imageUrl, '');
    });

    test('결과가 없으면 빈 목록', () {
      expect(parseAppleMusicSongs(jsonEncode({'results': {}})), isEmpty);
    });
  });

  group('AppleMusicRepository', () {
    test('한국 스토어를 한국어로 토큰과 함께 찾는다', () async {
      late http.Request sent;
      final repository = AppleMusicRepository(
        token: ({bool forceRefresh = false}) async => 'tok',
        client: MockClient((request) async {
          sent = request;
          return _ok(_songs);
        }),
      );
      final result = await repository.search('  밤양갱 ');
      expect((result as Success).value, hasLength(2));
      expect(sent.url.path, '/v1/catalog/kr/search');
      expect(sent.url.queryParameters,
          {'term': '밤양갱', 'types': 'songs', 'limit': '25', 'l': 'ko'});
      expect(sent.headers['Authorization'], 'Bearer tok');
    });

    test('빈 검색어는 요청하지 않는다', () async {
      final repository = AppleMusicRepository(
        token: ({bool forceRefresh = false}) async => fail('토큰을 받으면 안 됨'),
        client: MockClient((_) async => fail('요청하면 안 됨')),
      );
      expect((await repository.searchArtists('  ') as Success).value, isEmpty);
    });

    test('401이면 토큰을 새로 받아 한 번 더 시도한다', () async {
      final refreshes = <bool>[];
      final tokens = <String?>[];
      final repository = AppleMusicRepository(
        token: ({bool forceRefresh = false}) async {
          refreshes.add(forceRefresh);
          return forceRefresh ? 'new' : 'old';
        },
        client: MockClient((request) async {
          tokens.add(request.headers['Authorization']);
          return request.headers['Authorization'] == 'Bearer old'
              ? http.Response('', 401)
              : _ok(_artists);
        }),
      );
      final result = await repository.searchArtists('아이유');
      expect(result.isSuccess, isTrue);
      expect(refreshes, [false, true]);
      expect(tokens, ['Bearer old', 'Bearer new']);
    });

    test('실패하면 ServerFailure (코드에 상태)', () async {
      final repository = AppleMusicRepository(
        token: ({bool forceRefresh = false}) async => 'tok',
        client: MockClient((_) async => http.Response('', 500)),
      );
      final result = await repository.search('iu');
      final failure = (result as Failed).failure;
      expect(failure, isA<ServerFailure>());
      expect(failure.message, '곡을 불러오지 못했어요\n잠시 뒤 다시 시도해 주세요');
    });

    test('토큰을 못 받으면 UnknownFailure', () async {
      final repository = AppleMusicRepository(
        token: ({bool forceRefresh = false}) async =>
            throw Exception('offline'),
        client: MockClient((_) async => _ok(_songs)),
      );
      expect((await repository.search('iu') as Failed).failure,
          isA<UnknownFailure>());
    });
  });

  group('미리 듣기 고르기', () {
    AppleMusicPreview p(String name, String artist) =>
        (name: name, artist: artist, url: '$name|$artist');

    test('제목·가수가 맞는 곡을 먼저 고른다', () {
      final candidates = [
        p('밤양갱 (Orchestra Ver.)', 'MOST ORCHESTRA'),
        p('밤양갱', '커버 가수'),
        p('밤양갱', 'BIBI'),
        p('밤양갱', '비비 (BIBI)'),
      ];
      expect(
          pickPreview(candidates, title: '밤양갱', artist: '비비'), '밤양갱|비비 (BIBI)');
    });

    test('괄호 속 부제와 대소문자는 무시하고, 가수가 다르면 제목만 맞는 첫 곡', () {
      expect(
          pickPreview([p('Love wins all', 'IU')],
              title: 'Love Wins All (feat. X)', artist: '아이유'),
          'Love wins all|IU');
    });

    test('제목이 맞는 곡이 없으면 null (엉뚱한 곡을 틀지 않는다)', () {
      expect(
          pickPreview([p('다른 노래', '비비')], title: '밤양갱', artist: '비비'), isNull);
    });

    test('응답에서 미리 듣기 주소가 있는 곡만 꺼낸다', () {
      final body = jsonEncode({
        'results': {
          'songs': {
            'data': [
              {
                'id': '1',
                'attributes': {
                  'name': '밤양갱',
                  'artistName': '비비',
                  'previews': [
                    {'url': 'https://audio/p.m4a'}
                  ],
                },
              },
              {
                'id': '2',
                'attributes': {'name': '없음', 'artistName': 'x'},
              },
            ],
          },
        },
      });
      expect(parseAppleMusicPreviews(body),
          [(name: '밤양갱', artist: '비비', url: 'https://audio/p.m4a')]);
    });

    test('findPreviewUrl은 제목 가수로 찾고 맞는 곡의 주소를 준다', () async {
      late Uri sent;
      final repository = AppleMusicRepository(
        token: ({bool forceRefresh = false}) async => 'tok',
        client: MockClient((request) async {
          sent = request.url;
          return _ok(jsonEncode({
            'results': {
              'songs': {
                'data': [
                  {
                    'id': '1',
                    'attributes': {
                      'name': '밤양갱',
                      'artistName': '비비',
                      'previews': [
                        {'url': 'https://audio/p.m4a'}
                      ],
                    },
                  },
                ],
              },
            },
          }));
        }),
      );
      final result =
          await repository.findPreviewUrl(title: '밤양갱', artist: '비비');
      expect((result as Success).value, 'https://audio/p.m4a');
      expect(sent.queryParameters['term'], '밤양갱 비비');
    });
  });

  group('CloudFunctionsAppleMusicToken', () {
    var now = DateTime(2026, 12, 14, 9);
    late int calls;
    late CloudFunctionsAppleMusicToken source;

    setUp(() {
      now = DateTime(2026, 12, 14, 9);
      calls = 0;
      source = CloudFunctionsAppleMusicToken(
        now: () => now,
        fetch: () async {
          calls++;
          return {
            'token': 't$calls',
            'expiresAt':
                now.add(const Duration(hours: 12)).millisecondsSinceEpoch,
          };
        },
      );
    });

    test('만료 5분 전까지는 들고 있던 토큰을 쓴다', () async {
      expect(await source(), 't1');
      now = now.add(const Duration(hours: 11, minutes: 50));
      expect(await source(), 't1');
      now = now.add(const Duration(minutes: 6));
      expect(await source(), 't2');
    });

    test('forceRefresh면 새로 받는다', () async {
      await source();
      expect(await source(forceRefresh: true), 't2');
    });

    test('동시에 여러 번 불러도 함수는 한 번만 부른다', () async {
      final tokens = await Future.wait([source(), source(), source()]);
      expect(tokens, ['t1', 't1', 't1']);
      expect(calls, 1);
    });
  });
}
