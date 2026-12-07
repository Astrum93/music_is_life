import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';

void main() {
  Future<FocusNode> pump(WidgetTester tester, {VoidCallback? onSend}) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => DismissKeyboardOnTap(child: child!),
      home: Scaffold(
        body: Column(
          children: [
            TextField(key: const Key('input'), focusNode: focus),
            TextButton(onPressed: onSend ?? () {}, child: const Text('보내기')),
            const Expanded(child: SizedBox.expand()),
          ],
        ),
      ),
    ));
    await tester.tap(find.byKey(const Key('input')));
    await tester.pump();
    expect(focus.hasFocus, isTrue);
    // 바로 이어서 누르면 두 번 누르기로 묶이니, 사람이 누르듯 잠깐 쉰다.
    await tester.pump(const Duration(milliseconds: 500));
    return focus;
  }

  testWidgets('입력창 바깥의 빈 곳을 누르면 키보드(포커스)가 내려간다', (tester) async {
    final focus = await pump(tester);
    await tester.tapAt(const Offset(200, 450)); // 아래쪽 빈 곳 (테스트 화면은 800×600)
    await tester.pump();
    expect(focus.hasFocus, isFalse);
  });

  testWidgets('버튼을 누르면 버튼 동작만 하고 키보드는 그대로다', (tester) async {
    var sent = 0;
    final focus = await pump(tester, onSend: () => sent++);
    await tester.tap(find.text('보내기'));
    await tester.pump();
    expect(sent, 1);
    expect(focus.hasFocus, isTrue);
  });
}
