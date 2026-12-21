import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_is_life/presentation/core/widgets/wide_frame.dart';

/// 화면 크기를 [size]로 두고, 안쪽 화면이 받은 MediaQuery 폭을 [seen]에 적는다.
Future<void> _pump(WidgetTester tester, Size size, List<double> seen,
    {Widget? home}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    builder: (context, child) => WideFrame(child: child!),
    home: home ??
        Builder(builder: (context) {
          seen.add(MediaQuery.sizeOf(context).width);
          return const Scaffold(body: Text('본문'));
        }),
  ));
}

void main() {
  testWidgets('폰(600 미만)에서는 화면을 그대로 꽉 채운다', (tester) async {
    final seen = <double>[];
    await _pump(tester, const Size(430, 932), seen);

    expect(seen.last, 430);
    expect(tester.getSize(find.byType(Scaffold)).width, 430);
  });

  testWidgets('펼친 폴더블처럼 넓으면 가운데 480 폭으로 보여 주고, 안쪽도 480으로 안다', (tester) async {
    final seen = <double>[];
    await _pump(tester, const Size(880, 980), seen);

    expect(seen.last, WideFrame.maxWidth);
    final rect = tester.getRect(find.byType(Scaffold));
    expect(rect.width, WideFrame.maxWidth);
    expect(rect.center.dx, 440);
  });

  testWidgets('넓은 화면에서는 화면 좌우의 안전 여백을 가운데 틀 안으로 넘기지 않는다', (tester) async {
    tester.view.physicalSize = const Size(678, 466);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(right: 60, bottom: 20);
    addTearDown(tester.view.reset);
    EdgeInsets? seen;
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => WideFrame(child: child!),
      home: Builder(builder: (context) {
        seen = MediaQuery.paddingOf(context);
        return const SizedBox();
      }),
    ));

    expect(seen, const EdgeInsets.only(bottom: 20));
  });
}
