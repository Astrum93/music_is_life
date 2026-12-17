import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_is_life/presentation/core/widgets/app_snackbar.dart';

void main() {
  Future<BuildContext> pumpScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(padding: const EdgeInsets.only(top: 50, bottom: 34)),
        child: child!,
      ),
      home: const Scaffold(body: Text('화면')),
    ));
    return tester.element(find.text('화면'));
  }

  testWidgets('완료 안내는 상태 표시줄 바로 아래에 뜨고 2초 뒤 사라진다', (tester) async {
    showDoneSnackBar(await pumpScreen(tester), '저장했어요.');
    await tester.pumpAndSettle();
    final rect = tester.getRect(find.text('저장했어요.'));
    expect(rect.top, greaterThan(50));
    expect(rect.bottom, lessThan(120));

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('저장했어요.'), findsNothing);
  });

  testWidgets('오류 안내는 4초 동안 보인다', (tester) async {
    showErrorSnackBar(await pumpScreen(tester), '실패했어요.');
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('실패했어요.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('실패했어요.'), findsNothing);
  });

  testWidgets('새 안내가 오면 쌓지 않고 바꾸고, 앞 안내의 시간에 닫히지 않는다', (tester) async {
    final context = await pumpScreen(tester);
    showDoneSnackBar(context, '첫째');
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 1500));
    showErrorSnackBar(context, '둘째');
    await tester.pumpAndSettle();
    expect(find.text('첫째'), findsNothing);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('둘째'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.text('둘째'), findsNothing);
  });

  testWidgets('위로 밀면 바로 닫힌다', (tester) async {
    showErrorSnackBar(await pumpScreen(tester), '실패했어요.');
    await tester.pumpAndSettle();
    await tester.fling(find.text('실패했어요.'), const Offset(0, -60), 1500);
    await tester.pumpAndSettle();
    expect(find.text('실패했어요.'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('바텀시트가 열려 있어도 그 위에 보이고, 시트를 닫아도 남는다', (tester) async {
    final context = await pumpScreen(tester);
    showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => const SizedBox(height: 800, child: Text('시트')));
    await tester.pumpAndSettle();
    showDoneSnackBar(tester.element(find.text('시트')), '복사했어요.');
    await tester.pumpAndSettle();
    expect(find.text('복사했어요.').hitTestable(), findsOneWidget);

    Navigator.of(context).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('시트'), findsNothing);
    expect(find.text('복사했어요.'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 3));
  });

  testWidgets('안내를 띄우고 모든 화면을 갈아 끼워도(탈퇴·로그아웃) 새 화면 위에 남는다', (tester) async {
    final context = await pumpScreen(tester);
    final navigator = Navigator.of(context);
    navigator.pushAndRemoveUntil(
        MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('웰컴'))),
        (_) => false);
    showDoneSnackBar(context, '탈퇴가 끝났어요.');
    await tester.pumpAndSettle();
    expect(find.text('웰컴'), findsOneWidget);
    expect(find.text('탈퇴가 끝났어요.').hitTestable(), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('탈퇴가 끝났어요.'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('접는 폰을 펼친 화면처럼 넓으면 가운데에 480까지만 넓어진다', (tester) async {
    final context = await pumpScreen(tester);
    tester.view.physicalSize = const Size(951, 669);
    showDoneSnackBar(context, '저장했어요.');
    await tester.pumpAndSettle();
    final card = tester.getRect(find
        .ancestor(of: find.text('저장했어요.'), matching: find.byType(Material))
        .first);
    expect(card.width, 480);
    expect(card.center.dx, closeTo(951 / 2, 0.5));
    await tester.pumpAndSettle(const Duration(seconds: 3));
  });
}
