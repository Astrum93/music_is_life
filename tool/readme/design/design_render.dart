// README 이미지 생성기
//
// 실행: flutter test tool/readme
// 결과: build/cmp/*.png (3배 크기). README는 readme-assets 브랜치의 images/를 쓴다.
//
// 이 폴더(tool/readme)와 이미지는 dev·main에 두지 않고 readme-assets 브랜치에만 둔다.
// 쓸 때는 그 브랜치에서 이 폴더를 작업 폴더로 꺼내 실행하고, 결과를 브랜치에 덮어써 올린다.
//
// 앱의 실제 글꼴(Pretendard, Bricolage Grotesque)과 컴포넌트로 배너·개념 카드·디자인 견본·
// 칭호 배지를 그리고, 화면 14장은 실제 앱 화면을 예시 데이터(readme_fixtures.dart)로 렌더링한다.
// test/ 밖에 두어서 일반 `flutter test`에는 포함되지 않는다.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:music_is_life/presentation/core/themes/app_scale.dart';
import 'package:music_is_life/presentation/core/widgets/wide_frame.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';
import 'package:music_is_life/presentation/auth/login/controllers/login_controller.dart';
import 'package:music_is_life/presentation/auth/login/widgets/login_screen.dart';
import 'package:music_is_life/presentation/content/widgets/content_detail_screen.dart';
import 'package:music_is_life/presentation/content/widgets/create_content_screen.dart';
import 'package:music_is_life/domain/models/chat.dart';
import 'package:music_is_life/presentation/messenger/widgets/chat_bubble_screen.dart';
import 'package:music_is_life/domain/models/track.dart';
import 'package:music_is_life/presentation/core/controllers/music_controller.dart';
import 'package:music_is_life/presentation/music/widgets/playlist_screen.dart';
import 'package:music_is_life/presentation/my_page/widgets/mini_profile_sheet.dart';
import 'package:music_is_life/presentation/auth/welcome/widgets/welcome_screen.dart';
import 'package:music_is_life/presentation/core/controllers/contents_controller.dart';
import 'package:music_is_life/presentation/lounge/widgets/lounge_fragment.dart';
import 'package:music_is_life/presentation/core/utils/story_stats.dart';
import 'package:music_is_life/presentation/core/controllers/friends_controller.dart';
import 'package:music_is_life/presentation/core/controllers/safety_controller.dart';
import 'package:music_is_life/presentation/home/controllers/home_controller.dart';
import 'package:music_is_life/presentation/home/widgets/home_screen.dart';
import 'package:music_is_life/presentation/messenger/controllers/messenger_controller.dart';
import 'package:music_is_life/presentation/messenger/widgets/messenger_fragment.dart';
import 'package:music_is_life/presentation/my_page/widgets/my_page_screen.dart';
import 'package:music_is_life/presentation/my_page/widgets/edit_profile_screen.dart';
import 'package:music_is_life/presentation/my_page/controllers/profile_controller.dart';
import 'package:music_is_life/presentation/search/widgets/search_fragment.dart';
import 'package:music_is_life/presentation/search/controllers/search_controller.dart';
import 'package:music_is_life/presentation/main/widgets/app_tab_bar.dart';
import 'package:music_is_life/presentation/main/widgets/home_fragment.dart';

import 'package:music_is_life/presentation/auth/join/widgets/join_screen.dart';
import 'package:music_is_life/presentation/auth/join/controllers/join_controller.dart';
import 'package:music_is_life/presentation/auth/widgets/logout_dialog.dart';
import 'package:music_is_life/presentation/music/widgets/content_track_search_screen.dart';
import 'package:music_is_life/presentation/music/widgets/playlist_search_screen.dart';
import 'package:music_is_life/presentation/messenger/widgets/create_chat_screen.dart';
import 'package:music_is_life/presentation/messenger/controllers/create_chat_controller.dart';
import 'package:music_is_life/presentation/friends/widgets/add_friends_fragment.dart';
import 'package:music_is_life/presentation/friends/widgets/favorites_fragment.dart';
import 'package:music_is_life/presentation/my_page/widgets/album_detail_screen.dart';
import 'package:music_is_life/presentation/safety/widgets/safety_sheets.dart';
import 'package:music_is_life/presentation/settings/widgets/contact_sheet.dart';
import 'package:music_is_life/presentation/settings/widgets/blocked_users_screen.dart';
import 'package:music_is_life/presentation/settings/widgets/settings_screen.dart';
import 'package:music_is_life/domain/models/report.dart';
import 'package:music_is_life/domain/models/content.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/repositories/music_repositories.dart';
import 'package:music_is_life/domain/repositories/name_repository.dart';
import 'package:music_is_life/domain/repositories/safety_repository.dart';
import 'package:music_is_life/common/result.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../readme_fixtures.dart';
import 'scene_export.dart';
import 'package:music_is_life/domain/models/auth_user.dart';
import 'package:music_is_life/domain/repositories/auth_repository.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';
import 'package:music_is_life/presentation/core/controllers/session_controller.dart';
import 'package:music_is_life/presentation/settings/widgets/change_name_screen.dart';
import 'package:music_is_life/presentation/settings/widgets/change_password_screen.dart';
import 'package:music_is_life/presentation/settings/widgets/record_visibility_screen.dart';
import 'package:music_is_life/presentation/settings/widgets/delete_account_screen.dart';
import 'package:music_is_life/presentation/auth/password_reset/widgets/password_reset_screen.dart';
import 'package:music_is_life/presentation/auth/verify_email/controllers/verify_email_controller.dart';
import 'package:music_is_life/presentation/auth/verify_email/widgets/verify_email_screen.dart';

const _out = 'build/cmp';

/// 저장 배율. 골든 파일(matchesGoldenFile)은 배율과 상관없이 1배로 저장해서,
/// 화면을 이 배율로 직접 그려 PNG로 쓴다.
const _dpr = 2.0;

Future<void> _loadFont(String family, List<String> assets) async {
  final loader = FontLoader(family);
  for (final asset in assets) {
    loader.addFont(rootBundle.load(asset));
  }
  await loader.load();
}

/// [child]를 [size] 크기로 그려 build/cmp/[name]에 [_dpr]배로 저장한다.
Future<void> _capture(
  WidgetTester tester, {
  required String name,
  required Size size,
  required Widget child,
  Future<void> Function()? before,
}) async {
  tester.view.physicalSize = size * _dpr;
  tester.view.devicePixelRatio = _dpr;
  addTearDown(tester.view.reset);

  // 앨범 커버 주소(readme.local)를 tool/readme/covers 파일로 돌려준다.
  // 테스트가 끝나기 전에 원래대로 돌려놓아야 한다. (Flutter 테스트가 검사한다)
  debugNetworkImageHttpClientProvider = CoverHttpClient.new;

  final key = GlobalKey();
  // DESIGN_PAD=l,t,r,b 로 기기 안전 여백을 바꿀 수 있다. (가로로 돌린 폴더블의 옆 카메라 등)
  final pad = (Platform.environment['DESIGN_PAD'] ?? '0,48,0,20').split(',').map((v) => double.parse(v) * _dpr).toList();
  tester.view.padding = FakeViewPadding(left: pad[0], top: pad[1], right: pad[2], bottom: pad[3]);
  tester.view.viewPadding = FakeViewPadding(left: pad[0], top: pad[1], right: pad[2], bottom: pad[3]);
  await tester.pumpWidget(RepaintBoundary(key: key, child: MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    // 앱과 같이 넓은 화면이면 가운데 폰 폭으로 그린다. (좁으면 아무것도 안 함)
    builder: (context, child) => WideFrame(child: child!),
    // Material이 없으면 글자 밑에 노란 디버그 밑줄이 그려진다.
    home: Material(type: MaterialType.transparency, child: child),
  )));
  await before?.call();
  final kb = Platform.environment['DESIGN_KB'];
  if (kb != null) {
    // 키보드 점검: 입력칸이 있는 화면만 키보드 높이만큼 아래를 가린다. (키보드가 올라오면 홈 표시줄 여백은 0)
    if (find.byType(EditableText).evaluate().isEmpty) {
      debugNetworkImageHttpClientProvider = null;
      debugDisableShadows = true;
      return;
    }
    tester.view.viewInsets = FakeViewPadding(bottom: double.parse(kb) * _dpr);
    tester.view.padding = FakeViewPadding(left: pad[0], top: pad[1], right: pad[2]);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }
  if (Platform.environment['SWEEP'] != null) {
    // 크기 점검만: 넘침이 있으면 여기까지 오는 동안 테스트가 실패한다. 이미지는 만들지 않는다.
    await tester.pump(const Duration(milliseconds: 300));
    debugNetworkImageHttpClientProvider = null;
    debugDisableShadows = true;
    return;
  }
  // 이미지(앨범 커버) 디코딩은 실제 비동기 작업이라 runAsync로 기다린다.
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 250)));
    await tester.pump(const Duration(milliseconds: 100));
  }
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: _dpr);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    File('$_out/$name')
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
  final ex = SceneExporter(size);
  ex.paintChild(boundary.child!, Offset.zero);
  await tester.runAsync(ex.finishMasks);
  File('$_out/${name.replaceAll('.png', '.json')}').writeAsStringSync(ex.toJson());
  debugNetworkImageHttpClientProvider = null;
  final b = StringBuffer();
  String hex(Color? c) => c == null ? '-' : '#${c.toARGB32().toRadixString(16).padLeft(8, '0')}';
  String rect(RenderBox r) {
    final o = MatrixUtils.transformRect(r.getTransformTo(null), Offset.zero & r.size);
    String f(double v) => (v).toStringAsFixed(1).replaceAll('.0', '');
    return '${f(o.left)},${f(o.top)} ${f(o.width)}x${f(o.height)}';
  }
  void walk(RenderObject o, int d) {
    if (o is RenderOffstage && o.offstage) return;
    if (o is RenderOpacity && o.opacity == 0) return;
    final pad = ' ' * (d ~/ 6);
    if (o is RenderParagraph) {
      final st = o.text.style;
      TextStyle? inner; o.text.visitChildren((sp) { if (sp is TextSpan && sp.style != null) inner ??= sp.style; return true; });
      final t = inner ?? st;
      b.writeln('$pad T ${rect(o)} ${t?.fontSize}/${t?.fontWeight?.value} ${hex(t?.color)} ls${t?.letterSpacing ?? 0} lh${t?.height ?? 0} ${t?.fontFamily == 'Pretendard' ? '' : t?.fontFamily} "${o.text.toPlainText().runes.map((r) => r > 0xE000 && r < 0xFFFFF ? 'U+${r.toRadixString(16)}' : String.fromCharCode(r)).join().replaceAll('\n', '\\n')}"');
    } else if (o is RenderDecoratedBox && o.decoration is BoxDecoration) {
      final x = o.decoration as BoxDecoration;
      if (x.color != null || x.border != null || x.gradient != null || x.image != null) {
        final bd = x.border is Border ? (x.border as Border).bottom : null;
        b.writeln('$pad B ${rect(o)} ${hex(x.color)} r${x.borderRadius is BorderRadius ? (x.borderRadius as BorderRadius).topLeft.x : x.shape == BoxShape.circle ? 'circle' : 0}${bd != null && bd.width > 0 && bd.style != BorderStyle.none ? ' border ${bd.width} ${hex(bd.color)}' : ''}${x.gradient != null ? ' grad' : ''}${x.boxShadow != null ? ' shadow' : ''}');
      }
    } else if (o is RenderImage) {
      b.writeln('$pad I ${rect(o)}');
    } else if (o is RenderPhysicalShape) {
      b.writeln('$pad M ${rect(o)} ${hex(o.color)} ${o.clipper is ShapeBorderClipper ? (o.clipper as ShapeBorderClipper).shape : ''}');
    } else if (o is RenderPhysicalModel) {
      b.writeln('$pad M ${rect(o)} ${hex(o.color)} r${o.borderRadius?.topLeft.x}');
    } else if (o is RenderEditable) {
      b.writeln('$pad E ${rect(o)} ${o.text?.style?.fontSize}/${o.text?.style?.fontWeight?.value} "${o.plainText}"');
    } else if (o is RenderCustomPaint && (o.painter != null || o.foregroundPainter != null)) {
      b.writeln('$pad C ${rect(o)} ${o.painter.runtimeType}');
    }
    final ty = o.runtimeType.toString();
    if (ty.contains('Theater') || ty.contains('IndexedStack')) { o.visitChildrenForSemantics((c) => walk(c, d + 1)); } else { o.visitChildren((c) => walk(c, d + 1)); }
  }
  walk(boundary, 0);
  debugDisableShadows = true;
  File('$_out/${name.replaceAll('.png', '.txt')}').writeAsStringSync(b.toString());
}

void main() {
  // 앱과 같은 크기 비율(아이폰 390 기준 1배)로 그린다.
  AppScale.configureForTest();
  final now = DateTime.now();
  final stories = buildStories(now);

  setUpAll(() async {
    await _loadFont('Pretendard', [
      'assets/fonts/Pretendard-Regular.otf',
      'assets/fonts/Pretendard-Medium.otf',
      'assets/fonts/Pretendard-Bold.otf',
      'assets/fonts/Pretendard-ExtraBold.otf',
    ]);
    await _loadFont(
        'BricolageGrotesque', ['assets/fonts/BricolageGrotesque-Variable.ttf']);
    await _loadFont('MaterialIcons', ['fonts/MaterialIcons-Regular.otf']);
    // 울림 버튼의 소리 파동 아이콘 (material_symbols_icons)
    await _loadFont('packages/material_symbols_icons/MaterialSymbolsRounded', [
      'packages/material_symbols_icons/lib/fonts/MaterialSymbolsRounded.ttf'
    ]);
  });

  tearDown(Get.reset);

  void putControllers() {
    final contents = FakeContentsRepository(stories);
    final profileRepository = FakeProfileRepository(stories);
    Get.put(ContentsController(contents, profileRepository,
        uid: me, userName: 'musicislife'));
    Get.put(
        FriendsController(FakeFriendsRepository(), profileRepository, uid: me));
    Get.put(SafetyController(_Safety(), FakeFriendsRepository(),
        uid: me));
    Get.put(HomeController(profileRepository, uid: me));
    Get.put(ProfileController(profileRepository, uid: me));
    Get.put(MessengerController(FakeMessengerRepository(), profileRepository,
        uid: me, userName: 'musicislife'));
    Get.put(AppSearchController(profileRepository, contents));
    Get.put(MusicController(
      trackSearchRepository: _Tracks(),
      playlistRepository: FakePlaylistRepository(),
      profileRepository: profileRepository,
      uid: me,
    ));
    Get.put(CreateChatController(FakeMessengerRepository(), uid: me, userName: 'musicislife'));
    Get.put(JoinController(UnusedAuthRepository(), _Names()));
    Get.put(SessionController(_Auth()));
    Get.lazyPut(() => VerifyEmailController(Get.find<SessionController>()));
    Get.put<NameRepository>(_Names());
    Get.put<ProfileRepository>(profileRepository);
    Get.put(LoginController(UnusedAuthRepository()));
  }


  final featured = stories.firstWhere((c) => c.authorUid == 'night_neon');
  const room = ChatRoom(id: 'r1', name: '새벽 감성 모임', memberUids: [me, 'night_neon', 'haneul.forest', 'morae_al'], memberNames: {me: 'musicislife', 'night_neon': 'night_neon', 'haneul.forest': 'haneul.forest', 'morae_al': 'morae_al'});
  final mine = stories.where((c) => c.authorUid == me).toList();
  BuildContext ctx(WidgetTester t) => t.element(find.byType(Scaffold).first);
  const target = SafetyTarget(kind: ReportTarget.story, id: 'x', ownerUid: 'night_neon', ownerName: 'night_neon');
  // 짧은 화면에서는 대상이 화면 밖이라 아직 안 만들어졌을 수 있어 아래로 스크롤하며 찾는다.
  Future<void> reveal(WidgetTester t, Finder base, [int at = 0]) async {
    final scroll = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down);
    for (var k = 0; k < 30 && base.evaluate().length <= at; k++) {
      if (scroll.evaluate().isEmpty) return;
      await t.drag(scroll.first, const Offset(0, -120), warnIfMissed: false);
      await t.pump();
    }
  }
  Future<void> text(WidgetTester t, int i, String v) async {
    await t.pump();
    await reveal(t, find.byType(TextField), i);
    await t.enterText(find.byType(TextField).at(i), v);
    await t.pump();
  }
  final night = withRecordForTest(stories, 'night_neon');
  final screens = <String, (double, Widget, Future<void> Function(WidgetTester)?)>{
    'Welcome': (844, const WelcomeScreen(), null),
    'Login': (844, const LogInScreen(), null),
    'Join': (960, const JoinScreen(), (t) async {
      await text(t, 0, '뮤직러버');
      await t.pump(const Duration(seconds: 2));
      await text(t, 1, 'lover@example.com');
      await text(t, 2, 'secret123');
      await text(t, 3, 'secret1');
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pump();
      await reveal(t, find.text('가입하기'));
      await t.ensureVisible(find.text('가입하기'));
      await t.tap(find.text('가입하기'));
      await t.pumpAndSettle();
    }),
    'Main': (1100, const _TabFrame(index: 0, child: HomeScreen()), null),
    'MainTall': (2000, const _TabFrame(index: 0, child: HomeScreen()), null),
    'CreateContent': (844, const CreateContentScreen(), (t) async {
      await t.pump();
      Get.find<MusicController>().pickForContent(const Track(id: 'w1', name: '도시의 불빛', artistsName: '네온 라디오', imageUrl: Covers.dawn));
      final f = find.byType(TextField);
      await t.enterText(f.at(0), '새벽, 무작정 강변을 달렸다');
      await t.enterText(f.at(1), '창문을 조금 내리고 이 노래를 틀었을 때 그제야 숨이 쉬어졌다.');
      await reveal(t, f, 2);
      await t.enterText(f.at(2), '#새벽 #위로');
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pump();
    }),
    'CreateContentEmpty': (844, const CreateContentScreen(), null),
    'TrackSearch': (844, const ContentTrackSearchScreen(), (t) async {
      await text(t, 0, '불빛');
      await t.testTextInput.receiveAction(TextInputAction.search);
      await t.pump();
      FocusManager.instance.primaryFocus?.unfocus();
    }),
    'CollectionSearch': (844, const PlaylistSearchScreen(), (t) async {
      await text(t, 0, '밤');
      await t.testTextInput.receiveAction(TextInputAction.search);
      await t.pump();
      FocusManager.instance.primaryFocus?.unfocus();
    }),
    'ContentDetail': (1020, ContentDetailScreen(content: featured), null),
    'Search': (844, const SettingsScreen(), (t) async {
      await t.pump();
      Navigator.of(ctx(t)).push(PageRouteBuilder<void>(transitionDuration: Duration.zero, pageBuilder: (_, __, ___) => const SearchFragment()));
      await t.pumpAndSettle();
      await text(t, 0, 'a');
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pump();
    }),
    'SearchEmpty': (844, const SearchFragment(), null),
    'MiniProfile': (844, const SettingsScreen(), (t) async {
      await t.pump();
      Navigator.of(ctx(t)).push(PageRouteBuilder<void>(transitionDuration: Duration.zero, pageBuilder: (_, __, ___) => const SearchFragment()));
      await t.pumpAndSettle();
      await text(t, 0, 'a');
      FocusManager.instance.primaryFocus?.unfocus();
      showModalBottomSheet<void>(context: t.element(find.byType(SearchFragment)), isScrollControlled: true, useSafeArea: true, backgroundColor: Colors.transparent, builder: (_) => Theme(data: AppTheme.light, child: MiniProfileSheet(profile: night)));
      await t.pumpAndSettle();
    }),
    'Lounge': (844, const _TabFrame(index: 1, child: LoungeFragment()), null),
    'Messenger': (844, const _TabFrame(index: 2, child: MessengerFragment()), null),
    'ChatRoom': (844, const ChatBubbleScreen(room: room), null),
    'CreateChat': (844, const CreateChatScreen(), (t) async {
      await t.pump();
      final c = Get.find<CreateChatController>();
      c.toggleMember('night_neon', 'night_neon');
      c.toggleMember('haneul.forest', 'haneul.forest');
      await text(t, 0, '새벽 감성 모임');
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pump();
    }),
    'Settings': (1020, const SettingsScreen(), null),
    'Logout': (844, const SettingsScreen(), (t) async {
      await t.pump();
      showDialog<void>(context: ctx(t), builder: (_) => Theme(data: AppTheme.light, child: const LogoutDialog()));
      await t.pumpAndSettle();
    }),
    'MyPage': (2040, const _TabFrame(index: 3, child: MyScreen(showBack: false)), null),
    'AddFriends': (844, const AddFriendsFragment(), null),
    'Favorites': (844, const FavoritesFragment(), null),
    'MusicCollection': (844, const MusicCollectionScreen(), null),
    'AlbumDetail': (1100, AlbumDetailScreen(volume: discographyOf(mine).reduce((a, b) => a.year > b.year ? a : b), userName: 'musicislife', now: now, indexOf: StoryStats(mine).indexOf), null),
    'TitleSheet': (844, const _TabFrame(index: 3, child: MyScreen(showBack: false)), (t) async {
      await t.pump();
      showRecordTitleSheet(ctx(t), days: 241);
      await t.pumpAndSettle();
    }),
    'EditProfile': (1440, const EditProfileScreen(), null),
    'GenreSheet': (844, const EditProfileScreen(), (t) async {
      await t.pumpAndSettle();
      await t.scrollUntilVisible(find.text('좋아하는 장르'), 200, scrollable: find.byType(Scrollable).first);
      await t.pumpAndSettle();
      Scrollable.ensureVisible(t.element(find.text('좋아하는 장르')), alignment: 0.3);
      await t.pumpAndSettle();
      final gy = t.getCenter(find.text('좋아하는 장르')).dy;
      final bs = find.text('바꾸기').evaluate().toList()..sort((a, b) => ((a.renderObject! as RenderBox).localToGlobal(Offset.zero).dy - gy).abs().compareTo(((b.renderObject! as RenderBox).localToGlobal(Offset.zero).dy - gy).abs()));
      await t.tapAt((bs.first.renderObject! as RenderBox).localToGlobal(const Offset(5, 5)));
      await t.pumpAndSettle();
    }),
    'SafetyMenu': (844, ContentDetailScreen(content: featured), (t) async {
      await t.pump();
      showSafetyMenu(ctx(t), target);
      await t.pumpAndSettle();
    }),
    'ReportSheet': (844, ContentDetailScreen(content: featured), (t) async {
      await t.pump();
      showReportSheet(ctx(t), target);
      await t.pumpAndSettle();
    }),
    'BlockDialog': (844, ContentDetailScreen(content: featured), (t) async {
      await t.pump();
      confirmBlock(ctx(t), uid: 'night_neon', name: 'night_neon');
      await t.pumpAndSettle();
    }),
    'ContactSheet': (844, const SettingsScreen(), (t) async {
      await t.pump();
      showModalBottomSheet<void>(context: ctx(t), isScrollControlled: true, backgroundColor: Colors.transparent, builder: (_) => Theme(data: AppTheme.light, child: ContactSheet(open: (_) async => true, os: 'iOS 27.1')));
      await t.pumpAndSettle();
    }),
    'BlockedUsers': (844, const BlockedUsersScreen(), null),
    'ChangeName': (844, const ChangeNameScreen(), (t) async {
      await text(t, 0, '새벽라디오');
      await t.pump(const Duration(milliseconds: 500));
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pumpAndSettle();
    }),
    'ChangePassword': (844, const ChangePasswordScreen(), (t) async {
      await text(t, 0, 'secret12');
      await text(t, 1, 'music2026');
      await text(t, 2, 'music2025');
      FocusManager.instance.primaryFocus?.unfocus();
      await t.tap(find.text('비밀번호 바꾸기').last, warnIfMissed: false);
      await t.pumpAndSettle();
    }),
    'PasswordReset': (844, const PasswordResetScreen(initialEmail: 'musicislife@gmail.com'), null),
    'PasswordResetSent': (844, const PasswordResetScreen(initialEmail: 'musicislife@gmail.com'), (t) async {
      await t.tap(find.text('재설정 메일 보내기'));
      await t.pumpAndSettle();
    }),
    'VerifyEmail': (844, const VerifyEmailScreen(), null),
    'VerifyEmailLeave': (844, const VerifyEmailScreen(), (t) async {
      await t.pump();
      await t.tap(find.text('처음 화면으로'));
      await t.pumpAndSettle();
    }),
    'RecordVisibility': (844, const RecordVisibilityScreen(), null),
    'DeleteAccount': (920, const DeleteAccountScreen(), (t) async {
      await t.pump();
      await t.tap(find.text('위 내용을 확인했어요'), warnIfMissed: false);
      await text(t, 0, 'secret12');
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pumpAndSettle();
    }),
  };

  Future<void> tapText(WidgetTester t, String s, {int at = 0}) async {
    await t.pumpAndSettle();
    await reveal(t, find.text(s), at);
    await t.tap(find.text(s).at(at), warnIfMissed: false);
    await t.pumpAndSettle();
  }
  final states = <String, (String, Future<void> Function(WidgetTester))>{
    'Login@error': ('Login', (t) async { await text(t, 0, 'not-mail'); FocusManager.instance.primaryFocus?.unfocus(); await tapText(t, '로그인'); }),
    'Join@match': ('Join', (t) async {
      await text(t, 0, '뮤직러버');
      await t.pump(const Duration(seconds: 2));
      await text(t, 1, 'lover@example.com');
      await text(t, 2, 'secret123');
      await text(t, 3, 'secret123');
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pump();
    }),
    // 다시 보낸 뒤 15초 기다리는 상태. (타이머를 남기지 않게 값만 바꾼다)
    'VerifyEmail@wait': ('VerifyEmail', (t) async {
      Get.find<VerifyEmailController>().cooldown.value = 15;
      await t.pump();
    }),
    'Search@story': ('Search', (t) async { await tapText(t, '이야기'); await t.enterText(find.byType(TextField).first, '새벽'); await t.pump(const Duration(milliseconds: 600)); await t.pumpAndSettle(); }),
    'AddFriends@name': ('AddFriends', (t) async => tapText(t, '닉네임으로 찾기')),
    'Favorites@1': ('Favorites', (t) async => tapText(t, '팔로잉 5')),
    'Favorites@2': ('Favorites', (t) async => tapText(t, '팔로워 5')),
    'Messenger@unread': ('Messenger', (t) async => tapText(t, '안 읽음 2')),
    'AlbumDetail@old': ('AlbumDetail', (t) async => tapText(t, '최신순')),
    'Lounge@1': ('Lounge', (t) async => tapText(t, '팔로잉')),
    'Lounge@2': ('Lounge', (t) async => tapText(t, '팔로워')),
    'Main@liked': ('Main', (t) async => tapText(t, '1.2k')),
    'Main@flip': ('Main', (t) async => tapText(t, '잠이 오지 않던 새벽, 무작정 강변을 달렸다')),
    'ContentDetail@liked': ('ContentDetail', (t) async => tapText(t, '1.2k')),
    'CreateChat@all': ('CreateChat', (t) async {
      final c = Get.find<CreateChatController>();
      for (final u in ['night_neon', 'morae_al', 'haneul.forest', 'slow.afternoon']) { c.toggleMember(u, u); }
      await t.pumpAndSettle();
    }),
    'CollectionSearch@all': ('CollectionSearch', (t) async {
      final m = Get.find<MusicController>();
      final res = (await _Tracks().search('')) as Success<List<Track>>;
      m.playlist.addAll([for (final tr in res.value) PlaylistEntry(docId: 'x${tr.id}', track: tr, addedAt: DateTime(2026))]);
      await t.pumpAndSettle();
    }),
    'GenreSheet@alt': ('GenreSheet', (t) async {
      for (final g in ['인디', '발라드', '재즈', '어쿠스틱·포크', '시티팝']) { await tapText(t, g, at: 1); }
      for (final g in ['K-POP', '힙합', 'R&B', '록', '팝', '클래식', '일렉트로닉', 'OST', 'J-POP', '로파이']) {
        final f = find.text(g);
        if (f.evaluate().isEmpty) continue;
        await t.ensureVisible(f.last);
        await t.tap(f.last, warnIfMissed: false);
        await t.pumpAndSettle();
      }
    }),
    for (var i = 1; i < 5; i++)
      'EditProfile@$i': ('EditProfile', (t) async {
        await t.pumpAndSettle();
        for (var k = 0; k < i; k++) {
          await t.fling(find.byType(PageView).first, const Offset(-300, 0), 1500);
          await t.pumpAndSettle();
        }
      }),
  };
  states.forEach((name, v) {
    final base = screens[v.$1]!;
    screens[name] = (base.$1, base.$2, (t) async {
      if (base.$3 != null) await base.$3!(t);
      await v.$2(t);
    });
  });
  setUp(() => PackageInfo.setMockInitialValues(appName: 'Music is Life', packageName: 'x', version: '2.4.0', buildNumber: '7', buildSignature: ''));
  screens.forEach((name, v) {
    testWidgets(name, (tester) async {
      _blockSome = name == 'BlockedUsers';
      putControllers();
      debugDisableShadows = false;
      // 화면 크기 점검용: DESIGN_SIZE=880x980 이면 그 크기로 그리고 이름 앞에 크기를 붙인다.
      final override = Platform.environment['DESIGN_SIZE']?.split('x').map(double.parse).toList();
      final size = override == null ? Size(390, v.$1) : Size(override[0], override[1]);
      final file = override == null ? '$name.png' : '${Platform.environment['DESIGN_SIZE']}_$name.png';
      if (override != null) {
        // 앱과 같은 비율 규칙(AppScale)을 그 크기에 적용한다.
        ScreenUtil.configure(data: MediaQueryData(size: size), designSize: AppScale.designSize, splitScreenMode: false, minTextAdapt: false);
        AppScale.apply();
      }
      await _capture(tester, name: file, size: size, child: v.$2,
          before: v.$3 == null ? null : () => v.$3!(tester));
    });
  });
}

var _blockSome = false;

UserProfile withRecordForTest(List<Content> all, String uid) {
  UserProfile? out;
  FakeProfileRepository(all).watchProfile(uid).listen((p) => out = p);
  final mine = all.where((c) => c.authorUid == uid).toList()..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  return out ?? profiles[uid]!.copyWith(introduction: '', storyCount: mine.length, firstStoryAt: mine.first.createdAt, recordVolume: 4, recordDays: 330, lastRecordAt: mine.last.createdAt);
}

class _Safety implements SafetyRepository {
  @override
  Stream<Map<String, DateTime>> watchBlocked(String uid) => Stream.value(
      _blockSome ? {'yeoreum_jam': DateTime(2026, 12, 10), 'banjjak': DateTime(2026, 12, 2)} : const {});
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Auth implements AuthRepository {
  @override
  Stream<AuthUser?> authStateChanges() => const Stream.empty();
  @override
  // 메일 인증 화면을 그릴 수 있게 인증 전 새 계정으로 둔다.
  AuthUser? get currentUser => AuthUser(uid: me, email: 'musicislife@gmail.com', emailVerified: false, createdAt: DateTime(2026, 12, 20));
  @override
  Future<Result<void>> sendPasswordResetEmail({required String email}) async => const Success(null);
  @override
  Future<Result<AuthUser>> reloadCurrentUser() async => Success(currentUser!);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Names implements NameRepository {
  @override
  Future<Result<bool>> isAvailable(String name) async => const Success(true);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Tracks implements TrackSearchRepository {
  @override
  Future<Result<List<Track>>> search(String q) async => const Success([
        Track(id: 'p0', name: '도시의 불빛', artistsName: '네온 라디오', imageUrl: Covers.dawn),
        Track(id: 's2', name: '밤의 거리', artistsName: '시그널', imageUrl: Covers.neon),
        Track(id: 's3', name: '빈 방', artistsName: '늦은 봄', imageUrl: Covers.forest),
        Track(id: 's4', name: '파도 소리', artistsName: '해변의 오후', imageUrl: Covers.ocean),
        Track(id: 's5', name: '오래된 주파수', artistsName: '라디오 정원', imageUrl: Covers.radio),
      ]);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// 미니 프로필: 검색 화면 위로 올라온 바텀시트처럼 그린다.
class _MiniProfilePreview extends StatelessWidget {
  const _MiniProfilePreview();

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const SearchFragment(),
        const ColoredBox(color: Color(0x73111111)),
        Align(
          alignment: Alignment.bottomCenter,
          child: Theme(
            data: AppTheme.light,
            child: MiniProfileSheet(profile: profiles['night_neon']!),
          ),
        ),
      ],
    );
  }
}

/// 휴대폰 테두리: 화면을 390x844로 그리고 상단 안전 영역(44)을 비워 둔다.
/// 하단 탭이 있는 화면: 앱의 탭 틀(HomeFragment)처럼 하단 탭을 붙여 그린다.
/// HomeFragment는 푸시 알림 설정을 하므로 그대로 쓰지 않고 같은 탭 목록만 가져온다.
class _TabFrame extends StatelessWidget {
  const _TabFrame({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.light,
      child: Scaffold(
        // 앱처럼 라운지는 탭 바 뒤까지, 레코드는 상태 표시줄 뒤까지 앨범을 깐다.
        extendBody: index == 1,
        body: SafeArea(
          top: index != 1 && index != 3,
          bottom: index != 1,
          child: child,
        ),
        bottomNavigationBar: AppTabBar(
          items: homeTabBarItems(),
          currentIndex: index,
          onTap: (_) {},
          onImage: index == 1,
        ),
      ),
    );
  }
}

class _PhoneFrame extends StatelessWidget {
  const _PhoneFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
          color: const Color(0xFF111111),
          borderRadius: BorderRadius.circular(54)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(44),
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(
            size: const Size(390, 844),
            padding: const EdgeInsets.only(top: 44, bottom: 20),
            viewPadding: const EdgeInsets.only(top: 44, bottom: 20),
          ),
          child: SizedBox(width: 390, height: 844, child: child),
        ),
      ),
    );
  }
}

