import 'package:flutter/material.dart';

/// 입력창 바깥의 빈 곳을 누르면 키보드를 내린다.
///
/// 앱 루트(GetMaterialApp.builder)에서 모든 화면·다이얼로그·바텀 시트를 감싼다.
/// 버튼·목록 항목·입력창처럼 스스로 누름을 받는 위젯을 누르면 그쪽이 먼저 이기므로
/// 키보드는 그대로다. (예: 채팅 전송 버튼을 눌러도 키보드가 내려가지 않는다)
class DismissKeyboardOnTap extends StatelessWidget {
  const DismissKeyboardOnTap({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: child,
    );
  }
}
