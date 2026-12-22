import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/content.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/repositories/contents_repository.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';
import 'package:music_is_life/presentation/core/controllers/contents_controller.dart';
import 'package:music_is_life/presentation/my_page/controllers/profile_controller.dart';
import 'package:music_is_life/presentation/my_page/widgets/edit_profile_screen.dart';

class _FakeProfiles implements ProfileRepository {
  _FakeProfiles({this.track, this.avatar});

  final ProfileTrack? track;
  final ProfileTrack? avatar;
  String? savedIntroduction;
  ProfileTrack? savedTrack;
  var avatarSaved = false;
  ProfileTrack? savedAvatar;

  @override
  Stream<UserProfile?> watchProfile(String uid) => Stream.value(UserProfile(
      uid: uid,
      userName: 'musicislife',
      introduction: '새벽엔 조용한 노래',
      track: track,
      avatar: avatar));

  @override
  Future<Result<void>> updateAvatar(String uid, ProfileTrack? avatar) async {
    avatarSaved = true;
    savedAvatar = avatar;
    return const Success(null);
  }

  @override
  Future<Result<void>> updateIntroduction(
      String uid, String introduction) async {
    savedIntroduction = introduction;
    return const Success(null);
  }

  @override
  Future<Result<void>> updateTrack(String uid, ProfileTrack track) async {
    savedTrack = track;
    return const Success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// 내 이야기 목록만 내보내는 게시물 저장소
class _FakeContents implements ContentsRepository {
  _FakeContents(this.mine);

  final List<Content> mine;

  @override
  Stream<List<Content>> watchRecent(
          {int limit = 20, List<String>? authorUids}) =>
      const Stream.empty();

  @override
  Stream<List<Content>> watchHot({int limit = 10}) => const Stream.empty();

  @override
  Stream<List<Content>> watchByAuthor(String authorUid, {int? limit}) =>
      Stream.value(mine);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _song =
    ProfileTrack(id: 't', name: '빈 방', artistsName: '늦은 봄', imageUrl: '');

Content _story(String id, String trackId, String trackName, int day) => Content(
      id: id,
      authorUid: 'me',
      authorName: 'musicislife',
      title: '',
      body: '이야기 $id',
      imageUrl: '',
      createdAt: DateTime(2026, 12, day),
      track: ContentTrack(
          id: trackId,
          name: trackName,
          artistsName: '가수',
          imageUrl: 'https://img/$trackId.png'),
    );

/// 내 레코드처럼 버튼을 눌러 프로필 수정 화면을 연다.
Future<_FakeProfiles> _open(WidgetTester tester,
    {ProfileTrack? track,
    ProfileTrack? avatar,
    List<Content> stories = const []}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final profiles = _FakeProfiles(track: track, avatar: avatar);
  Get.put(ProfileController(profiles, uid: 'me'));
  Get.put(ContentsController(_FakeContents(stories), profiles,
      uid: 'me', userName: 'musicislife'));
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const EditProfileScreen())),
          child: const Text('OPEN'),
        ),
      ),
    ),
  ));
  await tester.pump();
  await tester.tap(find.text('OPEN'));
  await tester.pumpAndSettle();
  return profiles;
}

Future<void> _openSheet(WidgetTester tester) async {
  await tester.tap(find.text('다른 앨범 고르기'));
  await tester.pumpAndSettle();
}

IconButton _checkButton(WidgetTester tester) => tester
    .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.check_rounded));

Future<void> _confirmSheet(WidgetTester tester) async {
  await tester.tap(find.byTooltip('이 앨범으로 하기'));
  await tester.pumpAndSettle();
}

TextButton _doneButton(WidgetTester tester) =>
    tester.widget<TextButton>(find.widgetWithText(TextButton, '완료'));

void main() {
  tearDown(Get.reset);

  testWidgets('전체 화면으로 열리고, 지금 인생곡과 소개를 채워 보여준다', (tester) async {
    await _open(tester, track: _song);

    expect(find.text('프로필 수정'), findsOneWidget);
    // 검정 카드(프로필 사진)와 나의 인생곡 줄에 함께 보인다.
    expect(find.text('빈 방'), findsNWidgets(2));
    expect(find.text('늦은 봄'), findsNWidgets(2));
    expect(find.bySemanticsLabel('인생곡 바꾸기'), findsOneWidget);
    expect(find.text('새벽엔 조용한 노래'), findsOneWidget);
    // 바꾼 것이 없으면 완료가 꺼져 있다.
    expect(_doneButton(tester).onPressed, isNull);
  });

  testWidgets('검정 카드를 넘기면 홈·라운지·채팅·레코드 예시가 같은 높이로 나온다', (tester) async {
    await _open(tester, track: _song);
    final pager = find.byType(PageView);
    final height = tester.getSize(pager).height;

    Future<void> next() async {
      await tester.fling(pager, const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
    }

    expect(find.text('프로필 사진'), findsOneWidget);
    for (final label in ['홈 · 지금 공감받는 이야기', '라운지', '채팅', '레코드']) {
      await next();
      expect(find.text(label), findsOneWidget, reason: label);
      expect(find.text('musicislife'), findsWidgets, reason: label);
      expect(tester.getSize(pager).height, height, reason: label);
    }
  });

  testWidgets('인생곡을 정하지 않았으면 정하기 버튼', (tester) async {
    await _open(tester);
    expect(find.text('아직 인생곡을 정하지 않았어요'), findsOneWidget);
    expect(find.bySemanticsLabel('인생곡 정하기'), findsOneWidget);
  });

  testWidgets('소개를 바꾸고 완료하면 앞뒤 공백을 지워 저장하고 닫는다 (인생곡은 그대로)', (tester) async {
    final profiles = await _open(tester, track: _song);

    await tester.enterText(find.byType(TextField), '  낮에는 재즈  ');
    await tester.pump();
    await tester.tap(find.text('완료'));
    await tester.pumpAndSettle();

    expect(profiles.savedIntroduction, '낮에는 재즈');
    expect(profiles.savedTrack, isNull); // 안 바꾼 인생곡은 다시 저장하지 않는다
    expect(find.text('프로필 수정'), findsNothing);
  });

  testWidgets('바꾼 채로 뒤로 가면 버릴지 묻고, 버리면 저장하지 않고 닫는다', (tester) async {
    final profiles = await _open(tester);

    await tester.enterText(find.byType(TextField), '바꾼 소개');
    await tester.pump();
    await tester.tap(find.byTooltip('뒤로 가기'));
    await tester.pumpAndSettle();
    expect(find.text('수정한 내용을 버릴까요?'), findsOneWidget);

    // 계속 수정하면 그대로 남는다.
    await tester.tap(find.text('계속 수정'));
    await tester.pumpAndSettle();
    expect(find.text('바꾼 소개'), findsOneWidget);

    await tester.tap(find.byTooltip('뒤로 가기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('버리기'));
    await tester.pumpAndSettle();
    expect(profiles.savedIntroduction, isNull);
    expect(find.text('프로필 수정'), findsNothing);
  });

  testWidgets('바꾼 것이 없으면 묻지 않고 바로 닫는다', (tester) async {
    await _open(tester);
    await tester.tap(find.byTooltip('뒤로 가기'));
    await tester.pumpAndSettle();
    expect(find.text('수정한 내용을 버릴까요?'), findsNothing);
    expect(find.text('프로필 수정'), findsNothing);
  });

  testWidgets('카드에서 3줄을 넘으면 입력은 그대로 두고 안내와 함께 완료를 막는다', (tester) async {
    final profiles = await _open(tester);

    const long = '첫째 줄\n둘째 줄\n셋째 줄\n넷째 줄';
    await tester.enterText(find.byType(TextField), long);
    await tester.pump();

    expect(find.text('내 소개 입력 가능 글자 수를 초과했어요'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        long);
    expect(_doneButton(tester).onPressed, isNull);
    expect(profiles.savedIntroduction, isNull);

    // 3줄로 줄이면 다시 완료할 수 있다.
    await tester.enterText(find.byType(TextField), '첫째 줄\n둘째 줄\n셋째 줄');
    await tester.pump();
    expect(find.text('내 소개 입력 가능 글자 수를 초과했어요'), findsNothing);
    expect(_doneButton(tester).onPressed, isNotNull);
  });

  group('프로필 사진 고르기', () {
    final stories = [
      _story('1', 'a', '첫 곡', 1),
      _story('2', 'b', '둘째 곡', 3),
      _story('3', 'a', '첫 곡', 5), // 같은 곡은 한 번만
      _story('4', 't', '빈 방', 6), // 인생곡과 같은 곡은 [인생곡]으로 고른다
    ];

    testWidgets('인생곡이 기본으로 골라져 있고, 내 이야기의 앨범을 최근 것부터 한 번씩 보여준다',
        (tester) async {
      await _open(tester, track: _song, stories: stories);

      expect(find.text('인생곡 앨범이 프로필 사진이 돼요'), findsOneWidget);
      // 처음엔 고르기 목록이 없고, [다른 앨범 고르기]를 눌러야 시트로 열린다.
      expect(find.text('프로필 사진으로 쓸 앨범'), findsNothing);
      await _openSheet(tester);
      expect(find.text('프로필 사진으로 쓸 앨범'), findsOneWidget);
      expect(find.bySemanticsLabel('인생곡 앨범을 프로필 사진으로'), findsOneWidget);
      expect(find.bySemanticsLabel('첫 곡 앨범을 프로필 사진으로'), findsOneWidget);
      expect(find.bySemanticsLabel('둘째 곡 앨범을 프로필 사진으로'), findsOneWidget);
      expect(find.bySemanticsLabel('빈 방 앨범을 프로필 사진으로'), findsNothing);
      // 최근 것부터: 첫 곡(5일) → 둘째 곡(3일)
      final first = tester.getTopLeft(find.text('첫 곡'));
      final second = tester.getTopLeft(find.text('둘째 곡'));
      expect(first.dx, lessThan(second.dx));
    });

    testWidgets('이야기 앨범을 고르고 완료하면 그 앨범만 저장한다', (tester) async {
      final profiles = await _open(tester, track: _song, stories: stories);

      await _openSheet(tester);
      // 처음엔 바꾼 것이 없어 체크가 꺼져 있다.
      expect(_checkButton(tester).onPressed, isNull);
      await tester.tap(find.text('둘째 곡'));
      await tester.pumpAndSettle();
      // 누르기만 하면 시트는 그대로 있고 체크가 켜진다.
      expect(find.text('프로필 사진으로 쓸 앨범'), findsOneWidget);
      expect(_checkButton(tester).onPressed, isNotNull);
      await _confirmSheet(tester);
      // 체크를 누르면 시트가 닫히고 검정 카드에 그 곡이 보인다.
      expect(find.text('프로필 사진으로 쓸 앨범'), findsNothing);
      expect(find.text('둘째 곡'), findsOneWidget);
      expect(find.text('고른 앨범이 프로필 사진이 돼요'), findsOneWidget);
      await tester.tap(find.text('완료'));
      await tester.pumpAndSettle();

      expect(profiles.avatarSaved, isTrue);
      expect(profiles.savedAvatar?.id, 'b');
      expect(profiles.savedAvatar?.imageUrl, 'https://img/b.png');
      expect(profiles.savedTrack, isNull);
      expect(profiles.savedIntroduction, isNull);
    });

    testWidgets('[인생곡]을 다시 고르면 인생곡 앨범을 따라가게 지운다', (tester) async {
      final profiles = await _open(tester,
          track: _song,
          avatar: const ProfileTrack(
              id: 'b', name: '둘째 곡', artistsName: '가수', imageUrl: 'x'),
          stories: stories);

      expect(find.text('고른 앨범이 프로필 사진이 돼요'), findsOneWidget);
      await _openSheet(tester);
      await tester.tap(find.bySemanticsLabel('인생곡 앨범을 프로필 사진으로'));
      await tester.pumpAndSettle();
      await _confirmSheet(tester);
      expect(find.text('인생곡 앨범이 프로필 사진이 돼요'), findsOneWidget);
      await tester.tap(find.text('완료'));
      await tester.pumpAndSettle();

      expect(profiles.avatarSaved, isTrue);
      expect(profiles.savedAvatar, isNull);
    });

    testWidgets('이야기가 없으면 안내를 보여준다', (tester) async {
      await _open(tester, track: _song);
      await _openSheet(tester);
      expect(find.text('이야기를 남기면 그 곡의 앨범도 고를 수 있어요'), findsOneWidget);
    });

    testWidgets('같은 앨범을 다시 고르면 완료가 꺼진 채로 남는다', (tester) async {
      await _open(tester, track: _song, stories: stories);
      await _openSheet(tester);
      await tester.tap(find.text('첫 곡'));
      await tester.pumpAndSettle();
      await _confirmSheet(tester);
      expect(_doneButton(tester).onPressed, isNotNull);
      await _openSheet(tester);
      await tester.tap(find.bySemanticsLabel('인생곡 앨범을 프로필 사진으로'));
      await tester.pumpAndSettle();
      await _confirmSheet(tester);
      expect(_doneButton(tester).onPressed, isNull);
    });

    testWidgets('시트에서 곡 이름·가수로 찾을 수 있고, 없으면 안내한다', (tester) async {
      await _open(tester, track: _song, stories: [
        _story('1', 'a', 'Night Drive', 1),
        _story('2', 'b', '둘째 곡', 3),
      ]);
      await _openSheet(tester);

      final sheet = find.ancestor(
          of: find.text('프로필 사진으로 쓸 앨범'), matching: find.byType(Container));
      final height = tester.getSize(sheet.last).height;

      // 대소문자·띄어쓰기는 무시한다.
      await tester.enterText(
          find.widgetWithText(TextField, '곡 이름이나 가수로 찾기'), 'nightdr');
      await tester.pump();
      expect(find.bySemanticsLabel('Night Drive 앨범을 프로필 사진으로'), findsOneWidget);
      expect(find.bySemanticsLabel('둘째 곡 앨범을 프로필 사진으로'), findsNothing);
      // 찾는 중에는 [인생곡]을 숨기고 결과만 보여 준다.
      expect(find.bySemanticsLabel('인생곡 앨범을 프로필 사진으로'), findsNothing);
      // 결과에 가수 이름도 함께 보인다.
      expect(find.text('가수'), findsOneWidget);

      await tester.enterText(
          find.widgetWithText(TextField, 'nightdr'), '없는 노래');
      await tester.pump();
      expect(find.text('찾는 곡의 이야기가 없어요'), findsOneWidget);
      // 결과 수가 바뀌어도 시트 높이는 그대로다.
      expect(tester.getSize(sheet.last).height, height);

      // 지우면 다시 전부 보인다.
      await tester.tap(find.byTooltip('지우기'));
      await tester.pump();
      expect(find.bySemanticsLabel('인생곡 앨범을 프로필 사진으로'), findsOneWidget);
      expect(find.bySemanticsLabel('둘째 곡 앨범을 프로필 사진으로'), findsOneWidget);
    });
  });

  testWidgets('소개에 금칙어가 있으면 저장하지 않고 화면에 남는다', (tester) async {
    final profiles = await _open(tester);
    await tester.enterText(find.byType(TextField), '병신 같은 하루');
    await tester.pump();
    await tester.tap(find.text('완료'));
    await tester.pump();

    expect(find.text('소개에 쓸 수 없는 표현이 있어요\n고칠 표현: 병신'), findsOneWidget);
    expect(profiles.savedIntroduction, isNull);
    expect(find.text('프로필 수정'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });
}
