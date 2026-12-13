/// 프로필 "나의 취향" 고르기 목록과 개수 제한
///
/// 장르·시간대는 글자 대신 [code]로 저장한다. 이름을 바꾸거나 다른 언어를 붙여도
/// 저장된 데이터가 깨지지 않게 하려는 것이다. 분위기는 이야기 태그와 같은 말을 쓰므로 글자 그대로 저장한다.
library;

/// 좋아하는 장르 (최대 [maxGenres]개)
enum Genre {
  ballad('발라드'),
  kpop('K-POP'),
  indie('인디'),
  hiphop('힙합'),
  rnb('R&B'),
  rock('록'),
  pop('팝'),
  jazz('재즈'),
  classical('클래식'),
  electronic('일렉트로닉'),
  ost('OST'),
  acoustic('어쿠스틱·포크'),
  citypop('시티팝'),
  jpop('J-POP'),
  lofi('로파이'),
  trot('트로트'),
  soul('소울'),
  blues('블루스'),
  metal('메탈'),
  punk('펑크'),
  newage('뉴에이지'),
  ambient('앰비언트'),
  gospel('가스펠·CCM'),
  gugak('국악'),
  reggae('레게'),
  latin('라틴'),
  country('컨트리'),
  musical('뮤지컬');

  const Genre(this.label);

  final String label;

  String get code => name;

  static Genre? fromCode(String code) =>
      values.where((g) => g.name == code).firstOrNull;
}

/// 음악 듣는 시간대 (최대 [maxListenTimes]개)
enum ListenTime {
  dawn('새벽', '0–6시'),
  morning('아침', '6–9시'),
  commute('출퇴근길', '이동할 때'),
  day('낮', '9–18시'),
  evening('저녁', '18–22시'),
  night('잠들기 전', '22시 이후');

  const ListenTime(this.label, this.hint);

  final String label;
  final String hint;

  String get code => name;

  static ListenTime? fromCode(String code) =>
      values.where((t) => t.name == code).firstOrNull;

  /// 이야기를 남긴 시각으로 짐작하는 시간대 (출퇴근길은 시각만으로 알 수 없어 고르지 않는다)
  static ListenTime ofHour(int hour) => switch (hour) {
        < 6 => dawn,
        < 9 => morning,
        < 18 => day,
        < 22 => evening,
        _ => night,
      };
}

/// 분위기 칩 묶음 (이야기 태그와 같은 말)
const moodGroups = <(String, List<String>)>[
  ('감정', ['위로', '설렘', '그리움', '벅참', '쓸쓸함', '담담함']),
  ('장면', ['새벽', '비 오는 날', '드라이브', '산책', '혼자 있을 때', '여행']),
  ('결', ['잔잔한', '신나는', '몽환적인', '따뜻한']),
];

const maxGenres = 10;
const maxMoods = 3;
const maxListenTimes = 2;

/// 화면에는 제한을 드러내지 않지만, 프로필 문서가 너무 커지지 않게 막아 둔다.
const maxArtists = 50;

/// 직접 쓰는 분위기 글자 수
const maxMoodLength = 10;
