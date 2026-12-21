import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:music_is_life/presentation/core/utils/user_scope.dart';

var _loggedInUid = 'old';

class _UserController extends GetxController {
  _UserController(this.uid);
  final String uid;
}

class _HomeBinding extends Bindings {
  @override
  void dependencies() {
    final uid = _loggedInUid;
    putForUser(() => _UserController(uid));
  }
}

void main() {
  tearDown(Get.reset);

  testWidgets('Navigator.push로 연 화면에서 처음 쓴 컨트롤러도, 다른 계정으로 다시 홈에 오면 새 uid로 바뀐다',
      (tester) async {
    _loggedInUid = 'old';
    await tester.pumpWidget(GetMaterialApp(
      initialRoute: '/home',
      getPages: [
        GetPage(name: '/welcome', page: () => const Text('웰컴')),
        GetPage(
          name: '/home',
          binding: _HomeBinding(),
          page: () => Builder(
            builder: (context) => TextButton(
              // 레코드에서 프로필 수정을 여는 것처럼 Navigator.push로 연 화면에서 처음 찾는다.
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => Text(Get.find<_UserController>().uid))),
              child: const Text('열기'),
            ),
          ),
        ),
      ],
    ));
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
    expect(find.text('old'), findsOneWidget);
    Get.back();
    await tester.pumpAndSettle();

    // 로그아웃 → 다른 계정으로 로그인
    Get.offAllNamed('/welcome');
    await tester.pumpAndSettle();
    _loggedInUid = 'new';
    Get.offAllNamed('/home');
    await tester.pumpAndSettle();

    expect(Get.find<_UserController>().uid, 'new');
  });

  testWidgets('로그아웃으로 홈이 닫히면 컨트롤러도 지워진다 (이전 계정 구독이 남지 않는다)', (tester) async {
    _loggedInUid = 'old';
    await tester.pumpWidget(GetMaterialApp(
      initialRoute: '/home',
      getPages: [
        GetPage(name: '/welcome', page: () => const Text('웰컴')),
        GetPage(
            name: '/home',
            binding: _HomeBinding(),
            page: () => const Text('홈')),
      ],
    ));
    final controller = Get.find<_UserController>();

    Get.offAllNamed('/welcome');
    await tester.pumpAndSettle();

    expect(Get.isRegistered<_UserController>(), isFalse);
    expect(controller.isClosed, isTrue);
  });
}
