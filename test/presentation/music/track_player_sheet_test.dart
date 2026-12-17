import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/track.dart';
import 'package:music_is_life/domain/repositories/music_repositories.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';
import 'package:music_is_life/presentation/core/controllers/music_controller.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/main/widgets/app_tab_bar.dart';
import 'package:music_is_life/presentation/music/widgets/track_player_sheet.dart';

class _FakeMusic
    implements TrackSearchRepository, PlaylistRepository, PreviewRepository {
  /// 제목 → 미리 듣기 주소 (없으면 미리 듣기 없음)
  final previews = <String, String>{
    '밤양갱': 'https://a/bam.m4a',
    '밤': 'https://a/night.m4a'
  };

  @override
  Stream<List<PlaylistEntry>> watch(String uid) => const Stream.empty();

  @override
  Future<Result<String?>> findPreviewUrl(
          {required String title, required String artist}) async =>
      Success(previews[title]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// 재생 상태를 실제 플레이어처럼 바로 흘려 보낸다.
class _FakePlayer implements PreviewPlayer {
  final _states = StreamController<PreviewState>.broadcast(sync: true);
  final calls = <String>[];

  void emit({required bool playing, int seconds = 0}) => _states.add((
        playing: playing,
        position: Duration(seconds: seconds),
        duration: const Duration(seconds: 30),
      ));

  @override
  Stream<PreviewState> get states => _states.stream;

  @override
  Future<void> play(String url) async {
    calls.add('play $url');
    emit(playing: true);
  }

  @override
  Future<void> pause() async {
    calls.add('pause');
    emit(playing: false, seconds: 12);
  }

  @override
  Future<void> resume() async {
    calls.add('resume');
    emit(playing: true, seconds: 12);
  }

  @override
  Future<void> stop() async {
    calls.add('stop');
    emit(playing: false);
  }

  @override
  Future<void> dispose() => _states.close();
}

class _Unused implements ProfileRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

(MusicController, _FakePlayer) _register() {
  final music = _FakeMusic();
  final player = _FakePlayer();
  final controller = Get.put(MusicController(
    trackSearchRepository: music,
    playlistRepository: music,
    previewRepository: music,
    previewPlayer: player,
    profileRepository: _Unused(),
    uid: 'me',
  ));
  return (controller, player);
}

const NowPlayingTrack _bam = (title: '밤양갱', artist: '비비', cover: null);

Future<void> _pumpApp(WidgetTester tester, Widget body) async {
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(body: Center(child: body)),
  ));
  await tester.pump();
}

void main() {
  tearDown(Get.reset);

  test('YouTube Music 검색 주소: 제목과 가수로 찾는다', () {
    final uri = youtubeSearchUri(title: '밤양갱', artist: '비비');
    expect(uri.host, 'music.youtube.com');
    expect(uri.path, '/search');
    expect(uri.queryParameters, {'q': '밤양갱 비비'});
  });

  group('MusicController 미리 듣기', () {
    test('찾은 주소를 틀고, 지금 듣는 곡을 기억한다', () async {
      final (music, player) = _register();
      await music.playPreview(_bam);
      expect(player.calls, ['stop', 'play https://a/bam.m4a']);
      expect(music.nowPlaying.value?.title, '밤양갱');
      expect(music.previewStatus.value, PreviewStatus.ready);
      expect(music.isPlayingTrack('밤양갱', '비비'), isTrue);
    });

    test('같은 곡을 다시 누르면 처음부터가 아니라 이어 듣는다', () async {
      final (music, player) = _register();
      await music.playPreview(_bam);
      await music.togglePreview();
      await music.playPreview(_bam);
      expect(player.calls.skip(2), ['pause', 'resume']);
    });

    test('다른 곡을 누르면 앞 곡을 멈추고 바꾼다', () async {
      final (music, player) = _register();
      await music.playPreview(_bam);
      await music.playPreview((title: '밤', artist: '누군가', cover: null));
      expect(player.calls.skip(2), ['stop', 'play https://a/night.m4a']);
      expect(music.isPlayingTrack('밤양갱', '비비'), isFalse);
    });

    test('미리 듣기가 없으면 틀지 않고 없음으로 둔다', () async {
      final (music, player) = _register();
      await music.playPreview((title: '없는 곡', artist: 'x', cover: null));
      expect(player.calls, ['stop']);
      expect(music.previewStatus.value, PreviewStatus.missing);
      expect(music.nowPlaying.value, isNotNull);
    });

    test('닫으면 멈추고 미니 플레이어를 내린다', () async {
      final (music, player) = _register();
      await music.playPreview(_bam);
      await music.closePreview();
      expect(player.calls.last, 'stop');
      expect(music.nowPlaying.value, isNull);
    });
  });

  group('미니 플레이어', () {
    testWidgets('듣는 곡이 없으면 안 보인다', (tester) async {
      _register();
      await _pumpApp(tester, MiniPlayer(onOpen: () {}));
      expect(find.text('미리 듣기'), findsNothing);
    });

    testWidgets('제목·칩·가수를 보여 주고 ⏸로 멈추고, 밀면 닫는다', (tester) async {
      final (music, player) = _register();
      var opened = 0;
      await _pumpApp(tester, MiniPlayer(onOpen: () => opened++));
      await music.playPreview(_bam);
      await tester.pump();

      expect(find.text('밤양갱'), findsOneWidget);
      expect(find.text('미리 듣기'), findsOneWidget);
      expect(find.text('비비'), findsOneWidget);

      await tester.tap(find.byTooltip('미리 듣기 멈추기'));
      await tester.pump();
      expect(player.calls.last, 'pause');
      expect(find.byTooltip('미리 듣기 재생'), findsOneWidget);

      await tester.tap(find.text('밤양갱'));
      expect(opened, 1);

      await tester.drag(find.text('밤양갱'), const Offset(-500, 0));
      await tester.pumpAndSettle();
      expect(music.nowPlaying.value, isNull);
      expect(find.text('밤양갱'), findsNothing);
    });

    testWidgets('미리 듣기가 없으면 눌러서 전곡을 들으라고 안내한다', (tester) async {
      final (music, _) = _register();
      await _pumpApp(tester, MiniPlayer(onOpen: () {}));
      await music.playPreview((title: '없는 곡', artist: 'x', cover: null));
      await tester.pump();
      expect(find.text('미리 듣기가 없어요 · 눌러서 전곡 듣기'), findsOneWidget);
      expect(find.text('미리 듣기'), findsNothing);
    });
  });

  group('재생 시트', () {
    testWidgets('전곡 듣기: 미리 듣기를 멈추고 YouTube Music 검색을 연다', (tester) async {
      final (music, player) = _register();
      await music.playPreview(_bam);
      final opened = <Uri>[];
      await _pumpApp(tester, NowPlayingSheet(openYoutube: (uri) async {
        opened.add(uri);
        return true;
      }));
      expect(find.text('미리 듣기 제공: Apple Music'), findsOneWidget);

      await tester.tap(find.text('YouTube Music에서 전곡 듣기'));
      await tester.pumpAndSettle();
      expect(player.calls.last, 'pause');
      expect(opened.single.queryParameters['q'], '밤양갱 비비');
    });

    testWidgets('YouTube Music을 못 열면 알려 준다', (tester) async {
      final (music, _) = _register();
      await music.playPreview(_bam);
      await _pumpApp(tester, NowPlayingSheet(openYoutube: (_) async => false));
      await tester.tap(find.text('YouTube Music에서 전곡 듣기'));
      await tester.pumpAndSettle();
      expect(find.text('YouTube Music을 열지 못했어요.'), findsOneWidget);
    });
  });

  testWidgets('들어보기 버튼: 누르면 틀고 "듣는 중", 다시 누르면 멈춘다', (tester) async {
    final (_, player) = _register();
    await _pumpApp(
        tester,
        const ListenButton(
            title: '밤양갱',
            artist: '비비',
            background: Colors.white,
            foreground: Colors.black));
    await tester.tap(find.text('들어보기'));
    await tester.pumpAndSettle();
    expect(find.text('듣는 중'), findsOneWidget);

    await tester.tap(find.text('듣는 중'));
    await tester.pumpAndSettle();
    expect(player.calls.last, 'pause');
    expect(find.text('들어보기'), findsOneWidget);
  });

  testWidgets('앱 맨 바깥(Navigator 밖)에 띄워도 오류 없이 보이고, 시트가 열리면 숨는다',
      (tester) async {
    final (music, _) = _register();
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      navigatorKey: Get.key, // GetMaterialApp처럼
      navigatorObservers: [NowPlayingRouteObserver.instance],
      builder: (context, child) => NowPlayingOverlay(child: child!),
      home: const Scaffold(body: Text('본문')),
    ));
    await music.playPreview(_bam);
    await tester.pumpAndSettle();

    expect(find.byType(MiniPlayer), findsOneWidget);
    expect(find.byTooltip('미리 듣기 멈추기'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('비비'));
    await tester.pumpAndSettle();
    expect(find.byType(NowPlayingSheet), findsOneWidget);
    expect(find.byType(MiniPlayer), findsNothing);
  });

  testWidgets('화면 이름과 상관없이 탭 바가 있으면 그 위, 새 화면을 열면 맨 아래, 돌아오면 다시 탭 바 위',
      (tester) async {
    final (music, _) = _register();
    await tester.pumpWidget(GetMaterialApp(
      theme: AppTheme.light,
      navigatorObservers: [NowPlayingRouteObserver.instance],
      builder: (context, child) => NowPlayingOverlay(child: child!),
      home: Scaffold(
        body: const Text('탭 화면'),
        bottomNavigationBar: AppTabBar(currentIndex: 0, onTap: (_) {}),
      ),
    ));
    await music.playPreview(_bam);
    await tester.pumpAndSettle();
    double bottom() => tester.getBottomLeft(find.byType(MiniPlayer)).dy;
    final screen = tester.getSize(find.byType(GetMaterialApp)).height;
    final tabTop = screen - AppTabBar.height;
    expect(bottom(), tabTop - 8);

    unawaited(Get.to<void>(() => const Scaffold(body: Text('상세'))));
    await tester.pumpAndSettle();
    expect(bottom(), screen - 8);

    Get.back<void>();
    await tester.pumpAndSettle();
    expect(bottom(), tabTop - 8);
  });

  testWidgets('밀어서 닫으면 빈자리를 남기지 않고 밀리자마자 사라진다', (tester) async {
    final (music, _) = _register();
    await _pumpApp(tester, MiniPlayer(onOpen: () {}));
    await music.playPreview(_bam);
    await tester.pump();

    await tester.fling(find.text('밤양갱'), const Offset(0, 300), 2000);
    await tester.pump();
    // 미는 움직임(0.2초)만 지나면 닫혀 있어야 한다.
    await tester.pump(const Duration(milliseconds: 210));
    expect(music.nowPlaying.value, isNull);
  });

  testWidgets('로그인하고 홈으로 가도(이전 화면을 모두 치움) 하단 탭 바 바로 위에 뜬다', (tester) async {
    final (music, _) = _register();
    Widget page(String text) => Scaffold(
          body: Text(text),
          bottomNavigationBar: AppTabBar(currentIndex: 0, onTap: (_) {}),
        );
    await tester.pumpWidget(GetMaterialApp(
      theme: AppTheme.light,
      initialRoute: '/welcome',
      getPages: [
        GetPage(name: '/welcome', page: () => page('시작')),
        GetPage(name: '/login', page: () => page('로그인')),
        GetPage(name: '/home', page: () => page('홈 화면')),
      ],
      navigatorObservers: [NowPlayingRouteObserver.instance],
      builder: (context, child) => NowPlayingOverlay(child: child!),
    ));
    unawaited(Get.toNamed<void>('/login'));
    await tester.pumpAndSettle();
    unawaited(Get.offAllNamed<void>('/home'));
    await tester.pumpAndSettle();
    await music.playPreview(_bam);
    await tester.pumpAndSettle();

    expect(find.text('홈 화면'), findsOneWidget);
    // 실제 탭 바 바로 위에 8만큼 띄운다.
    expect(tester.getBottomLeft(find.byType(MiniPlayer)).dy,
        tester.getTopLeft(find.byType(AppTabBar)).dy - 8);
  });

  for (final (name, offset) in [
    ('위', const Offset(0, -300)),
    ('아래', const Offset(0, 300)),
    ('왼쪽', const Offset(-500, 0)),
    ('오른쪽', const Offset(500, 0)),
  ]) {
    testWidgets('미니 플레이어를 $name으로 밀면 멈추고 사라진다', (tester) async {
      final (music, player) = _register();
      await _pumpApp(tester, MiniPlayer(onOpen: () {}));
      await music.playPreview(_bam);
      await tester.pump();

      await tester.drag(find.text('밤양갱'), offset);
      await tester.pumpAndSettle();

      expect(music.nowPlaying.value, isNull);
      expect(player.calls.last, 'stop');
      expect(find.text('밤양갱'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
