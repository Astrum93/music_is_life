import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';

/// 앱바 아래 그림자의 진하기 (0이면 그림자 없음)
double _shadowAlpha(WidgetTester tester) {
  final box = tester.widget<AnimatedContainer>(find.descendant(
      of: find.byType(StickyHeader), matching: find.byType(AnimatedContainer)));
  return (box.decoration! as BoxDecoration).boxShadow!.single.color.a;
}

Widget _list(String prefix) => ListView(
      children: [
        for (var i = 0; i < 40; i++)
          SizedBox(height: 60, child: Text('$prefix $i')),
      ],
    );

void main() {
  testWidgets('맨 위에서는 그림자가 없고, 내리면 생기고, 다시 올리면 사라진다', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StickyHeader(
          header: const SizedBox(height: 56, child: Text('앱바')),
          child: _list('줄'),
        ),
      ),
    ));
    expect(_shadowAlpha(tester), 0);

    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(_shadowAlpha(tester), closeTo(0.08, 0.001));
    expect(find.text('앱바'), findsOneWidget); // 앱바는 그대로

    await tester.drag(find.byType(ListView), const Offset(0, 1000));
    await tester.pumpAndSettle();
    expect(_shadowAlpha(tester), 0);
  });

  testWidgets('가로 스크롤은 그림자를 켜지 않는다', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StickyHeader(
          header: const SizedBox(height: 56),
          child: ListView(
            children: [
              SizedBox(
                height: 100,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (var i = 0; i < 20; i++)
                      SizedBox(width: 100, child: Text('카드 $i')),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ));
    await tester.drag(find.text('카드 0'), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(_shadowAlpha(tester), 0);
  });

  testWidgets('탭마다 스크롤 위치를 따로 기억한다 (section)', (tester) async {
    var tab = 0;
    late StateSetter setTab;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StatefulBuilder(builder: (context, setState) {
          setTab = setState;
          return StickyHeader(
            section: tab,
            header: const SizedBox(height: 56),
            child: IndexedStack(
              index: tab,
              sizing: StackFit.expand,
              children: [_list('가'), _list('나')],
            ),
          );
        }),
      ),
    ));
    await tester.drag(find.text('가 0'), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(_shadowAlpha(tester), closeTo(0.08, 0.001));

    // 아직 스크롤하지 않은 탭으로 바꾸면 그림자가 없다.
    setTab(() => tab = 1);
    await tester.pumpAndSettle();
    expect(_shadowAlpha(tester), 0);

    // 다시 스크롤해 둔 탭으로 오면 그림자가 돌아온다.
    setTab(() => tab = 0);
    await tester.pumpAndSettle();
    expect(_shadowAlpha(tester), closeTo(0.08, 0.001));
  });
}
