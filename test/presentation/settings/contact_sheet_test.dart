import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:music_is_life/presentation/settings/legal/legal_documents.dart';
import 'package:music_is_life/presentation/settings/widgets/contact_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  String? clipboard;
  late List<Uri> opened;
  late bool canOpen;

  setUp(() {
    PackageInfo.setMockInitialValues(
        appName: 'Music is Life',
        packageName: 'x',
        version: '2.2.0',
        buildNumber: '5',
        buildSignature: '');
    clipboard = null;
    opened = [];
    canOpen = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        clipboard = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
  });

  Future<void> pumpSheet(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // 실제처럼 설정 화면 위에 시트로 띄운다. (시트가 닫혀도 알림은 아래 화면에 남는다)
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              builder: (_) => ContactSheet(
                os: 'iOS 18.2',
                open: (uri) async {
                  opened.add(uri);
                  return canOpen;
                },
              ),
            ),
            child: const Text('문의하기'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('문의하기'));
    await tester.pumpAndSettle();
  }

  testWidgets('앱 정보는 버전과 운영체제만 보여 주고 복사할 수 있다', (tester) async {
    await pumpSheet(tester);

    expect(find.text('Music is Life 2.2.0 (5) · iOS 18.2'), findsOneWidget);
    expect(find.text(legalContactEmail), findsOneWidget);
    await tester.tap(find.byTooltip('앱 정보 복사'));
    await tester.pump();
    expect(clipboard, 'Music is Life 2.2.0 (5) · iOS 18.2');
  });

  testWidgets('카카오톡: 앱 정보를 복사해 두고 채널 대화를 연다', (tester) async {
    await pumpSheet(tester);

    await tester.tap(find.text('카카오톡으로 문의하기'));
    await tester.pumpAndSettle();

    expect(opened.single.toString(), kakaoChannelChatUrl);
    expect(clipboard, 'Music is Life 2.2.0 (5) · iOS 18.2');
    expect(find.text('앱 정보를 복사했어요. 카카오톡 대화창에 붙여 넣어 주세요.'), findsOneWidget);
  });

  testWidgets('메일: 받는 사람·제목·앱 정보를 채운 메일을 연다', (tester) async {
    await pumpSheet(tester);

    await tester.tap(find.text('메일로 문의하기'));
    await tester.pumpAndSettle();

    final uri = opened.single;
    expect(uri.scheme, 'mailto');
    expect(uri.path, legalContactEmail);
    expect(uri.query,
        contains('subject=%5BMusic%20is%20Life%20%EB%AC%B8%EC%9D%98%5D'));
    expect(Uri.decodeComponent(uri.query),
        contains('Music is Life 2.2.0 (5) · iOS 18.2'));
  });

  testWidgets('메일 앱이 없으면 주소를 복사해 알려 준다', (tester) async {
    canOpen = false;
    await pumpSheet(tester);

    await tester.tap(find.text('메일로 문의하기'));
    await tester.pumpAndSettle();

    expect(clipboard, legalContactEmail);
    expect(find.textContaining('주소를 복사했어요'), findsOneWidget);
  });

  testWidgets('카카오톡을 열지 못하면 메일로 안내한다', (tester) async {
    canOpen = false;
    await pumpSheet(tester);

    await tester.tap(find.text('카카오톡으로 문의하기'));
    await tester.pumpAndSettle();

    expect(find.text('카카오톡을 열지 못했어요. 메일로 문의해 주세요.'), findsOneWidget);
  });
}
