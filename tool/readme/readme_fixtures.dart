// README 이미지 생성기용 예시 데이터와 가짜 저장소.
//
// 실제 서버(Firebase)에 연결하지 않고, 앱 화면을 예시 데이터로 그리기 위해 쓴다.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/painting.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/repositories/auth_repository.dart';
import 'package:music_is_life/domain/models/content.dart';
import 'package:music_is_life/domain/models/record_progress.dart';
import 'package:music_is_life/domain/repositories/contents_repository.dart';
import 'package:music_is_life/domain/models/friend_relations.dart';
import 'package:music_is_life/domain/repositories/friends_repository.dart';
import 'package:music_is_life/domain/models/chat.dart';
import 'package:music_is_life/domain/repositories/messenger_repository.dart';
import 'package:music_is_life/domain/models/track.dart';
import 'package:music_is_life/domain/repositories/music_repositories.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';
import 'package:music_is_life/domain/repositories/safety_repository.dart';

/// 예시 앨범 커버 (tool/readme/covers/*.jpg). 주소는 가짜 HTTP 클라이언트가 파일로 돌려준다.
abstract final class Covers {
  static const dawn = 'https://readme.local/dawn_drive.jpg';
  static const forest = 'https://readme.local/forest_room.jpg';
  static const morning = 'https://readme.local/morning.jpg';
  static const neon = 'https://readme.local/neon_night.jpg';
  static const ocean = 'https://readme.local/ocean.jpg';
  static const plum = 'https://readme.local/plum.jpg';
  static const radio = 'https://readme.local/radio.jpg';
  static const rose = 'https://readme.local/rose.jpg';
  static const sage = 'https://readme.local/sage.jpg';
  static const terra = 'https://readme.local/terracotta.jpg';

  static const all = [
    dawn,
    ocean,
    radio,
    neon,
    plum,
    forest,
    terra,
    sage,
    morning,
    rose
  ];

  static String file(String url) =>
      'tool/readme/covers/${Uri.parse(url).pathSegments.last}';

  static MemoryImage image(String url) =>
      MemoryImage(File(file(url)).readAsBytesSync());
}

const me = 'musicislife';

ProfileTrack _track(String id, String name, String artist, String cover) =>
    ProfileTrack(id: id, name: name, artistsName: artist, imageUrl: cover);

/// 예시 아티스트. 사진 자리에는 예시 앨범 커버를 쓴다.
const _artists = [
  ProfileArtist(id: 'a1', name: '늦은 봄', imageUrl: Covers.forest),
  ProfileArtist(id: 'a3', name: '바다 편지', imageUrl: Covers.sage),
  ProfileArtist(id: 'a4', name: '보라색 오후', imageUrl: Covers.plum),
  ProfileArtist(id: 'a6', name: '해변의 오후', imageUrl: Covers.ocean),
  ProfileArtist(id: 'a7', name: '라디오 정원', imageUrl: Covers.radio),
  ProfileArtist(id: 'a8', name: '구름 한 점', imageUrl: Covers.terra),
];

final profiles = <String, UserProfile>{
  me: UserProfile(
    uid: me,
    userName: 'musicislife',
    introduction: '새벽엔 조용한 노래, 낮에는 재즈. 같은 노래로 위로받은 사람 찾는 중',
    track: _track('t-me', '빈 방', '늦은 봄', Covers.forest),
    taste: const ProfileTaste(
      genres: ['indie', 'ballad', 'jazz', 'acoustic', 'citypop'],
      moods: ['새벽', '위로', '잔잔한'],
      listenTimes: ['dawn', 'night'],
      artists: _artists,
    ),
  ),
  'night_neon': UserProfile(
      uid: 'night_neon',
      userName: 'night_neon',
      track: _track('t1', '밤의 거리', '시그널', Covers.neon),
      taste: const ProfileTaste(
        genres: ['electronic', 'citypop', 'rnb'],
        moods: ['드라이브', '밤'],
        listenTimes: ['night'],
        artists: [
          ProfileArtist(id: 'a2', name: '시그널', imageUrl: Covers.neon),
          ProfileArtist(id: 'a5', name: '네온 라디오', imageUrl: Covers.dawn),
          ProfileArtist(id: 'a4', name: '보라색 오후', imageUrl: Covers.plum),
          ProfileArtist(id: 'a7', name: '라디오 정원', imageUrl: Covers.radio),
          ProfileArtist(id: 'a3', name: '바다 편지', imageUrl: Covers.sage),
        ],
      )),
  'morae_al': UserProfile(
      uid: 'morae_al',
      userName: 'morae_al',
      track: _track('t2', '수평선', '바다 편지', Covers.sage)),
  'haneul.forest': UserProfile(
      uid: 'haneul.forest',
      userName: 'haneul.forest',
      track: _track('t3', '괜찮은 척', '보라색 오후', Covers.plum)),
  'slow.afternoon': UserProfile(
      uid: 'slow.afternoon',
      userName: 'slow.afternoon',
      track: _track('t4', '마지막 인사', '졸업 앨범', Covers.rose)),
  'yeoreum_jam': UserProfile(
      uid: 'yeoreum_jam',
      userName: 'yeoreum_jam',
      track: _track('t5', '맑음', '구름 한 점', Covers.terra)),
  'banjjak': UserProfile(
      uid: 'banjjak',
      userName: 'banjjak',
      track: _track('t6', '새 신발', '첫 출근', Covers.morning)),
};

const _songs = [
  ('도시의 불빛', '네온 라디오', Covers.dawn),
  ('파도 소리', '해변의 오후', Covers.ocean),
  ('오래된 주파수', '라디오 정원', Covers.radio),
  ('밤의 거리', '시그널', Covers.neon),
  ('괜찮은 척', '보라색 오후', Covers.plum),
  ('빈 방', '늦은 봄', Covers.forest),
  ('맑음', '구름 한 점', Covers.terra),
  ('수평선', '바다 편지', Covers.sage),
  ('새 신발', '첫 출근', Covers.morning),
  ('마지막 인사', '졸업 앨범', Covers.rose),
];

const _titles = [
  '퇴근길 버스 맨 뒷자리',
  '비가 그친 오후',
  '오래 연락 못 한 친구에게',
  '가을이 오는 소리',
  '네온사인 아래에서',
  '주말 아침 늦잠',
  '첫눈 오던 밤',
  '혼자 걷던 한강',
  '여름의 끝',
  '할머니 댁 가는 길',
];

DateTime _day(DateTime now, int daysAgo, {int hour = 21}) {
  final d = now.subtract(Duration(days: daysAgo));
  return DateTime(d.year, d.month, d.day, hour);
}

Content _story(String author, int n, DateTime at,
    {String? title,
    String? body,
    int song = -1,
    int likes = 0,
    List<String> tags = const []}) {
  final s =
      _songs[(song >= 0 ? song : (n * 7 + author.length)) % _songs.length];
  return Content(
    id: '$author-$n',
    authorUid: author,
    authorName: author == me ? 'musicislife' : author,
    title: title ?? _titles[(n + author.length) % _titles.length],
    body: body ?? '그날 들었던 이 노래가 아직도 귀에 남아 있다. 다시 들어도 그때의 공기가 느껴진다.',
    imageUrl: '',
    createdAt: at,
    likedBy: List.generate(likes, (i) => 'u$i'),
    hashTags: tags,
    storyNumber: n,
    track: ContentTrack(
        name: s.$1,
        artistsName: s.$2,
        imageUrl: song >= 0 ? s.$3 : '${s.$3}?n=$author-$n'),
  );
}

/// 작성자의 이야기를 [count]개 만든다. 첫 이야기는 [firstDaysAgo]일 전, 마지막은 [lastDaysAgo]일 전.
List<Content> _diary(String author, DateTime now,
    {required int count, required int firstDaysAgo, int lastDaysAgo = 1}) {
  return [
    for (var i = 0; i < count; i++)
      _story(
        author,
        i + 1,
        _day(
            now,
            firstDaysAgo -
                ((firstDaysAgo - lastDaysAgo) * i / (count - 1)).round(),
            hour: 8 + i % 14),
      ),
  ];
}

/// 예시 이야기 전체 (최신순)
List<Content> buildStories(DateTime now) {
  final stories = <Content>[
    // 오래 기록한 사람들
    ..._diary('night_neon', now,
        count: 1041, firstDaysAgo: 1179, lastDaysAgo: 1),
    _story('night_neon', 1042, _day(now, 0, hour: 9),
        title: '잠이 오지 않던 새벽, 무작정 강변을 달렸다',
        body:
            '창문을 조금 내리고 이 노래를 틀었을 때 그제야 숨이 쉬어졌어. 다리 위 가로등이 하나씩 지나갈 때마다 머릿속 생각도 하나씩 내려놓았다. 집에 돌아오는 길엔 하늘이 조금씩 밝아지고 있었고, 그날 처음으로 아침이 반가웠어. 요즘 잠 못 드는 사람들한테 꼭 들려주고 싶은 곡.',
        song: 0,
        likes: 1284,
        tags: ['새벽', '위로', '드라이브']),
    ..._diary('haneul.forest', now,
        count: 364, firstDaysAgo: 364, lastDaysAgo: 2),
    _story('haneul.forest', 365, _day(now, 1, hour: 23),
        title: '1년 동안 매일 한 곡씩', song: 4, likes: 214),
    ..._diary('slow.afternoon', now,
        count: 370, firstDaysAgo: 401, lastDaysAgo: 3),
    _story('slow.afternoon', 371, _day(now, 2),
        title: '할머니 집 마루의 낡은 라디오',
        body: '지지직거리던 소리 사이로 흘러나오던 이 노래를 할머니는 늘 따라 불렀다.',
        song: 2,
        likes: 611,
        tags: ['할머니', '라디오']),
    ..._diary('morae_al', now, count: 141, firstDaysAgo: 529, lastDaysAgo: 4),
    _story('morae_al', 142, _day(now, 3),
        title: '스무 살, 처음 혼자 떠난 바다',
        body: '모래 묻은 이어폰에서 흘러나오던 노래. 지금 들어도 그날의 바람 냄새가 난다.',
        song: 1,
        likes: 942,
        tags: ['여행', '바다', '스무살']),
    ..._diary('yeoreum_jam', now,
        count: 210, firstDaysAgo: 387, lastDaysAgo: 5),
    ..._diary('banjjak', now, count: 46, firstDaysAgo: 60, lastDaysAgo: 6),
    _story('banjjak', 47, _day(now, 4),
        title: '헤어진 다음 날 아침',
        body: '아무렇지 않은 척 출근했는데 버스에서 이 노래가 나와서 결국 울었다.',
        song: 4,
        likes: 488,
        tags: ['이별', '출근길']),
    // 나: 412일 전 첫 트랙, 1년 전 오늘의 기록 포함
    ..._myDiary(now),
  ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return stories;
}

List<Content> _myDiary(DateTime now) {
  final days = <int>{411, 365, 0};
  for (var i = 0; days.length < 287; i++) {
    days.add((411 - i * 1.44).round().clamp(1, 411));
  }
  final ordered = days.toList()..sort((a, b) => b.compareTo(a));
  return [
    for (var i = 0; i < ordered.length; i++)
      _story(
        me,
        i + 1,
        _day(now, ordered[i], hour: ordered[i] == 0 ? 8 : 22),
        title: switch (ordered[i]) {
          411 => '첫 출근 날 아침 지하철',
          365 => '할머니 집 낡은 라디오에서',
          0 => '오늘 아침 버스에서 들은 노래',
          _ => null,
        },
        song: switch (ordered[i]) { 411 => 8, 365 => 2, 0 => 5, _ => -1 },
      ),
  ];
}

class FakeContentsRepository implements ContentsRepository {
  FakeContentsRepository(this.stories);

  final List<Content> stories;

  @override
  Stream<List<Content>> watchRecent(
          {int limit = 20, List<String>? authorUids}) =>
      Stream.value(stories);

  @override
  Future<Result<List<Content>>> fetchOlder(
          {required Content after,
          int limit = 20,
          List<String>? authorUids}) async =>
      const Success([]);

  @override
  Stream<List<Content>> watchHot({int limit = 10}) => watchRecent();

  @override
  Future<Result<List<Content>>> fetchAll() async =>
      Success(await watchRecent().first);

  @override
  Stream<List<Content>> watchByAuthor(String authorUid, {int? limit}) =>
      Stream.value(stories.where((c) => c.authorUid == authorUid).toList());

  @override
  Future<Result<void>> setLiked(
          {required String contentId,
          required String uid,
          required bool liked}) async =>
      const Success(null);

  @override
  Future<Result<Content>> create(
          {required String authorUid,
          required String authorName,
          required NewContent content}) =>
      throw UnimplementedError();
}

/// 예시 프로필. 앱처럼 프로필에 기록 수·첫 기록 날짜(storyCount·firstStoryAt)와
/// 레코드 칭호 기록(올해 집 번호·올해 기록한 날·마지막 기록)을 채워서 돌려준다.
class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository([List<Content> stories = const []])
      : _profiles = {
          for (final MapEntry(:key, :value) in profiles.entries)
            key: _withRecord(value, [
              for (final c in stories)
                if (c.authorUid == key) c,
            ]),
        };

  final Map<String, UserProfile> _profiles;

  static UserProfile _withRecord(UserProfile p, List<Content> mine) {
    if (mine.isEmpty) return p;
    final first = mine
        .map((c) => c.createdAt)
        .whereType<DateTime>()
        .reduce((a, b) => a.isBefore(b) ? a : b);
    final times = mine.map((c) => c.createdAt).toList();
    final last = times.reduce((a, b) => a.isAfter(b) ? a : b);
    final now = DateTime.now();
    final volume = recordVolumeNumber(first, now);
    final start = recordVolumeStart(first, volume);
    final days = {
      for (final t in times)
        if (!t.isBefore(start)) DateTime(t.year, t.month, t.day),
    }.length;
    return p.copyWith(
      storyCount: mine.length,
      firstStoryAt: first,
      recordVolume: volume,
      recordDays: days,
      lastRecordAt: last,
    );
  }

  @override
  Stream<UserProfile?> watchProfile(String uid) => Stream.value(_profiles[uid]);

  @override
  Future<Result<List<UserProfile>>> fetchProfiles(List<String> uids) async =>
      Success([
        for (final uid in uids)
          if (_profiles[uid] != null) _profiles[uid]!
      ]);

  @override
  Future<Result<List<UserProfile>>> fetchAllProfiles() async =>
      Success(_profiles.values.toList());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeFriendsRepository implements FriendsRepository {
  @override
  Stream<FriendRelations> watchRelations(String uid) =>
      Stream.value(const FriendRelations(
        followers: [
          'night_neon',
          'morae_al',
          'haneul.forest',
          'slow.afternoon',
          'banjjak'
        ],
        following: [
          'night_neon',
          'morae_al',
          'haneul.forest',
          'slow.afternoon',
          'yeoreum_jam'
        ],
      ));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeMessengerRepository implements MessengerRepository {
  /// 채팅방 화면 예시 대화 (최신순)
  @override
  Stream<List<ChatMessage>> watchMessages(String roomId) {
    final today = DateTime.now();
    DateTime at(int daysAgo, int h, int m) =>
        DateTime(today.year, today.month, today.day - daysAgo, h, m);
    ChatMessage msg(
            String id, String uid, String name, String text, DateTime t) =>
        ChatMessage(
            id: id, senderUid: uid, senderName: name, text: text, sentAt: t);
    return Stream.value([
      msg('8', me, 'musicislife', '오늘 밤에 또 틀어야겠다', at(0, 21, 9)),
      msg('7', me, 'musicislife', '맞아 그 노래 진짜 위로돼. 나도 작년 겨울에 그 곡으로 버텼어',
          at(0, 21, 8)),
      msg('6', 'haneul.forest', 'haneul.forest', '나도 방금 들었는데 가사가 딱 그때 얘기 같더라',
          at(0, 21, 7)),
      msg('5', 'night_neon', 'night_neon', '어제 올린 이야기 봤어? 「도시의 불빛」',
          at(0, 21, 6)),
      msg('4', 'night_neon', 'night_neon', '새벽에 강변 달리면서 듣던 노래야', at(0, 21, 6)),
      msg('3', me, 'musicislife', '응 잘 자!', at(1, 23, 40)),
      msg('2', 'morae_al', 'morae_al', '먼저 잘게~ 내일 또 얘기해', at(1, 23, 38)),
    ]);
  }

  /// 예시 화면이라 읽음 표시는 저장하지 않는다.
  @override
  Future<Result<void>> markRead(
          {required String roomId, required String uid}) async =>
      const Success(null);

  /// 채팅방 목록 예시: 안 읽은 방(마지막 메시지·배지)과 다 읽은 방(멤버 요약), 시간은 지금 기준
  @override
  Stream<List<ChatRoom>> watchRooms(String uid) {
    final now = DateTime.now();
    ChatLastMessage last(String uid, String text, Duration ago) =>
        ChatLastMessage(
            text: text,
            senderUid: uid,
            senderName: uid,
            sentAt: now.subtract(ago));
    return Stream.value([
      ChatRoom(
        id: 'r2',
        name: 'night_neon',
        memberUids: const [me, 'night_neon'],
        memberNames: const {me: 'musicislife', 'night_neon': 'night_neon'},
        likedBy: const [me],
        lastMessage: last(me, '내일 그 곡 꼭 들어 봐', const Duration(hours: 5)),
      ),
      ChatRoom(
        id: 'r1',
        name: '새벽 감성 모임',
        memberUids: const [me, 'night_neon', 'haneul.forest', 'morae_al'],
        memberNames: const {
          me: 'musicislife',
          'night_neon': 'night_neon',
          'haneul.forest': 'haneul.forest',
          'morae_al': 'morae_al'
        },
        lastMessage: last('haneul.forest', '나도 방금 들었는데 가사가 딱 그때 얘기 같더라',
            const Duration(minutes: 2)),
        unreadCounts: const {me: 3},
      ),
      ChatRoom(
        id: 'r3',
        name: '재즈 듣는 밤',
        memberUids: const [me, 'slow.afternoon', 'yeoreum_jam'],
        memberNames: const {
          me: 'musicislife',
          'slow.afternoon': 'slow.afternoon',
          'yeoreum_jam': 'yeoreum_jam'
        },
        lastMessage:
            last('yeoreum_jam', '주말에 같이 들어요', const Duration(hours: 3)),
        unreadCounts: const {me: 1},
      ),
      ChatRoom(
        id: 'r4',
        name: 'morae_al',
        memberUids: const [me, 'morae_al'],
        memberNames: const {me: 'musicislife', 'morae_al': 'morae_al'},
        lastMessage:
            last('morae_al', '먼저 잘게~ 내일 또 얘기해', const Duration(days: 1)),
      ),
      ChatRoom(
        id: 'r5',
        name: '출근길 메이트',
        memberUids: const [me, 'banjjak', 'yeoreum_jam'],
        memberNames: const {
          me: 'musicislife',
          'banjjak': 'banjjak',
          'yeoreum_jam': 'yeoreum_jam'
        },
        lastMessage: last('banjjak', '오늘 아침 곡 추천해요', const Duration(days: 9)),
      ),
    ]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// NetworkImage가 readme.local 주소를 요청하면 tool/readme/covers의 파일을 돌려준다.
class CoverHttpClient implements HttpClient {
  @override
  bool autoUncompress = true;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async =>
      _CoverRequest(File(Covers.file(url.toString())).readAsBytesSync());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CoverRequest implements HttpClientRequest {
  _CoverRequest(this.bytes);

  final Uint8List bytes;

  @override
  HttpHeaders get headers => _NoHeaders();

  @override
  Future<HttpClientResponse> close() async => _CoverResponse(bytes);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoHeaders implements HttpHeaders {
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CoverResponse extends Stream<List<int>> implements HttpClientResponse {
  _CoverResponse(this.bytes);

  final Uint8List bytes;

  @override
  int get statusCode => 200;

  @override
  int get contentLength => bytes.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(void Function(List<int> event)? onData,
          {Function? onError, void Function()? onDone, bool? cancelOnError}) =>
      Stream<List<int>>.value(bytes).listen(onData,
          onError: onError, onDone: onDone, cancelOnError: cancelOnError);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// 곡 검색 화면용 (README 이미지에서는 검색하지 않는다)
class FakeTrackSearchRepository implements TrackSearchRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakePlaylistRepository implements PlaylistRepository {
  @override
  Stream<List<PlaylistEntry>> watch(String uid) => Stream.value([
        for (final (i, (name, artist, cover)) in _songs.indexed)
          PlaylistEntry(
            docId: 'p$i',
            // 내 인생곡(빈 방)은 프로필 곡 ID와 같게 둔다.
            track: Track(
                id: name == '빈 방' ? 't-me' : 'p$i',
                name: name,
                artistsName: artist,
                imageUrl: cover),
            addedAt: DateTime(2026, 11, 1),
          ),
      ]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class UnusedAuthRepository implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// 차단: README 예시에서는 아무도 차단하지 않은 상태
class FakeSafetyRepository implements SafetyRepository {
  @override
  Stream<Map<String, DateTime>> watchBlocked(String uid) =>
      Stream.value(const {});

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
