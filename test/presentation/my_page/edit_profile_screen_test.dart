import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';
import 'package:music_is_life/presentation/my_page/controllers/profile_controller.dart';
import 'package:music_is_life/presentation/my_page/widgets/edit_profile_screen.dart';

class _FakeProfiles implements ProfileRepository {
  _FakeProfiles({this.track});

  final ProfileTrack? track;
  String? savedIntroduction;
  ProfileTrack? savedTrack;

  @override
  Stream<UserProfile?> watchProfile(String uid) => Stream.value(UserProfile(
      uid: uid,
      userName: 'musicislife',
      introduction: '새벽엔 조용한 노래',
      track: track));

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

const _song =
    ProfileTrack(id: 't', name: '빈 방', artistsName: '늦은 봄', imageUrl: '');

/// 내 레코드처럼 버튼을 눌러 프로필 수정 화면을 연다.
Future<_FakeProfiles> _open(WidgetTester tester, {ProfileTrack? track}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final profiles = _FakeProfiles(track: track);
  Get.put(ProfileController(profiles, uid: 'me'));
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

TextButton _doneButton(WidgetTester tester) =>
    tester.widget<TextButton>(find.widgetWithText(TextButton, '완료'));

void main() {
  tearDown(Get.reset);

  testWidgets('전체 화면으로 열리고, 지금 인생곡과 소개를 채워 보여준다', (tester) async {
    await _open(tester, track: _song);

    expect(find.text('프로필 수정'), findsOneWidget);
    expect(find.text('빈 방'), findsOneWidget);
    expect(find.text('늦은 봄'), findsOneWidget);
    expect(find.text('인생곡 바꾸기'), findsOneWidget);
    expect(find.text('새벽엔 조용한 노래'), findsOneWidget);
    // 바꾼 것이 없으면 완료가 꺼져 있다.
    expect(_doneButton(tester).onPressed, isNull);
  });

  testWidgets('인생곡을 정하지 않았으면 정하기 버튼', (tester) async {
    await _open(tester);
    expect(find.text('아직 인생곡을 정하지 않았어요'), findsOneWidget);
    expect(find.text('인생곡 정하기'), findsOneWidget);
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
}
