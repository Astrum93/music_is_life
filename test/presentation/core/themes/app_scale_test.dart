import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_is_life/presentation/core/themes/app_scale.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// 기기 화면 크기를 넣고 앱과 같은 순서로 비율·방향을 정한다.
  void screen(double width, double height) {
    ScreenUtil.configure(
      data: MediaQueryData(size: Size(width, height)),
      designSize: AppScale.designSize,
      splitScreenMode: false,
      minTextAdapt: false,
    );
    AppScale.apply();
  }

  tearDown(AppScale.configureForTest);

  group('비율', () {
    // (기기, 폭, 높이, 기대 배율)
    const cases = [
      ('작은 폰', 320.0, 568.0, 320 / 390),
      ('갤럭시 S25', 360.0, 780.0, 360 / 390),
      ('Z Flip8 바깥 화면', 361.0, 399.0, 361 / 390),
      ('아이폰 16e', 390.0, 844.0, 1.0),
      ('아이폰 17 Pro', 402.0, 874.0, 402 / 390),
      ('Z Flip8 · Z Fold8 Ultra 바깥 화면', 411.0, 960.0, 411 / 390),
      ('아이폰 17 Pro Max', 440.0, 956.0, 1.1),
      ('접은 아이폰 Duo', 466.0, 678.0, 1.1),
      ('접은 Z Fold8', 475.0, 751.0, 1.1),
      ('펼친 Z Fold8', 704.0, 933.0, 1.0),
      ('펼친 Z Fold8 가로', 933.0, 704.0, 1.0),
      ('펼친 Z Fold8 Ultra', 858.0, 953.0, 1.0),
      ('태블릿 가로', 1280.0, 800.0, 1.0),
    ];
    for (final (name, w, h, scale) in cases) {
      test('$name($w×$h)은 ${scale.toStringAsFixed(2)}배', () {
        screen(w, h);
        expect(100.w, closeTo(100 * scale, 0.01));
        expect(10.sp, closeTo(10 * scale, 0.01));
      });
    }
  });

  group('화면 방향', () {
    final calls = <List<String>>[];

    setUp(() {
      calls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'SystemChrome.setPreferredOrientations') {
          calls.add((call.arguments as List).cast<String>());
        }
        return null;
      });
    });

    tearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));

    test('접기·펴기·돌리기에 따라 세로 고정과 회전 허용이 바뀐다', () {
      // 접은 Z Fold8 → 세로 고정
      screen(475, 751);
      AppScale.updateOrientation();
      // 펼침 → 회전 허용
      screen(704, 933);
      AppScale.updateOrientation();
      // 펼친 채로 가로로 돌림 → 그대로 허용 (다시 부르지 않는다)
      screen(933, 704);
      AppScale.updateOrientation();
      // 가로로 둔 채 접음 → 세로 고정
      screen(751, 475);
      AppScale.updateOrientation();
      // 접은 아이폰 Duo → 이미 세로 고정이라 다시 부르지 않는다
      screen(466, 678);
      AppScale.updateOrientation();
      // 펼친 아이폰 Duo(가로) → 회전 허용
      screen(1004, 669);
      AppScale.updateOrientation();

      expect(calls, [
        ['DeviceOrientation.portraitUp'],
        <String>[],
        ['DeviceOrientation.portraitUp'],
        <String>[],
      ]);
    });
  });
}
