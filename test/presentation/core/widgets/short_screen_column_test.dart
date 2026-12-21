import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_is_life/presentation/core/widgets/short_screen_column.dart';

void main() {
  Future<void> pump(WidgetTester tester, double height) async {
    tester.view.physicalSize = Size(360, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ShortScreenColumn(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 200, child: Text('위쪽 줄')),
            Expanded(child: ListView(children: const [Text('목록')])),
            const SizedBox(height: 40, child: Text('아래쪽 줄')),
          ],
        ),
      ),
    ));
  }

  testWidgets('보통 높이에서는 Column처럼 목록이 남은 높이를 채운다', (tester) async {
    await pump(tester, 640);

    expect(find.byType(SingleChildScrollView), findsNothing);
    expect(tester.getSize(find.byType(ListView)).height, 400);
  });

  testWidgets('아주 짧으면 위쪽 줄까지 전체를 스크롤하고 넘치지 않는다', (tester) async {
    await pump(tester, 155);

    expect(tester.takeException(), isNull);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expect(tester.getSize(find.byType(ListView)).height, 155);
  });
}
