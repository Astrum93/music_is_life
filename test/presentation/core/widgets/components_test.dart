import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';
import 'package:music_is_life/presentation/main/widgets/app_tab_bar.dart';

/// 1x1 투명 PNG: 네트워크 없이 이미지 위젯을 그리기 위한 테스트용 이미지
final _image = MemoryImage(Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]));

Widget _wrap(Widget child) => MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: Center(child: SizedBox(width: 360, child: child))),
    );

void main() {
  group('AlbumArt', () {
    testWidgets('이미지가 없으면 공통 대체 이미지(음표)를 보여준다', (tester) async {
      await tester.pumpWidget(_wrap(const AlbumArt(image: null)));
      expect(find.byType(AlbumArtPlaceholder), findsOneWidget);
      expect(find.byIcon(Icons.music_note_rounded), findsOneWidget);
    });

    testWidgets('이미지가 있으면 대체 이미지를 보여주지 않는다', (tester) async {
      await tester.pumpWidget(_wrap(AlbumArt(image: _image)));
      expect(find.byType(AlbumArtPlaceholder), findsNothing);
    });
  });

  group('Tier', () {
    test('기록 수에 맞는 칭호를 고른다', () {
      expect(Tier.fromCount(0), isNull);
      expect(Tier.fromCount(29), isNull);
      expect(Tier.fromCount(30), Tier.collector);
      expect(Tier.fromCount(287), Tier.recorder);
      expect(Tier.fromCount(365), Tier.archivist);
      expect(Tier.fromCount(1042), Tier.chronicler);
    });

    test('다음 칭호를 알려준다', () {
      expect(Tier.nextAfter(10), Tier.collector);
      expect(Tier.nextAfter(287), Tier.archivist);
      expect(Tier.nextAfter(1000), isNull);
    });
  });

  group('숫자 표시', () {
    test('천 단위 쉼표와 D+일수', () {
      expect(formatCount(1284), '1,284');
      expect(formatDayCount(412), 'D+412');
    });

    test('반응 수는 1만부터 "만" 단위로 줄인다', () {
      expect(formatReactionCount(942), '942');
      expect(formatReactionCount(999), '999');
      expect(formatReactionCount(1000), '1.0k');
      expect(formatReactionCount(1284), '1.2k');
      expect(formatReactionCount(1999), '1.9k'); // 반올림하지 않는다
      expect(formatReactionCount(12840), '12.8k');
      expect(formatReactionCount(99999), '99.9k');
      expect(formatReactionCount(153000), '153k');
      expect(formatReactionCount(1000000), '1.0M');
      expect(formatReactionCount(12345678), '12.3M');
    });
  });

  group('LifeSpectrumPainter', () {
    test('색 목록이 같으면 다시 그리지 않고, 바뀌면 다시 그린다', () {
      final a = LifeSpectrumPainter(
          colors: const [Colors.red, Colors.blue], emptyColor: Colors.grey);
      final same = LifeSpectrumPainter(
          colors: const [Colors.red, Colors.blue], emptyColor: Colors.grey);
      final more = LifeSpectrumPainter(
          colors: const [Colors.red, Colors.blue, Colors.green],
          emptyColor: Colors.grey);
      expect(same.shouldRepaint(a), isFalse);
      expect(more.shouldRepaint(a), isTrue);
    });

    testWidgets('기록 수를 화면 읽기용 설명으로 알려준다', (tester) async {
      await tester.pumpWidget(_wrap(
          const LifeSpectrum(colors: [Colors.red, Colors.blue, Colors.green])));
      expect(find.bySemanticsLabel('기록 3개로 그린 인생 스펙트럼'), findsOneWidget);
    });
  });

  testWidgets('TierBadge는 칭호 이름을 보여준다', (tester) async {
    await tester.pumpWidget(_wrap(const TierBadge(Tier.archivist)));
    expect(find.text('아카이비스트'), findsOneWidget);
  });

  testWidgets('AuthorHeader는 이름·칭호 배지·순번·D+를 보여준다', (tester) async {
    await tester.pumpWidget(_wrap(AuthorHeader(
      name: 'night_neon',
      avatar: _image,
      storyIndex: 1042,
      dayCount: 1180,
      title: RecordTitle.chronicler,
    )));
    expect(find.text('night_neon'), findsOneWidget);
    expect(find.bySemanticsLabel('Chronicler 배지'), findsOneWidget);
    expect(find.textContaining('1,042번째 이야기'), findsOneWidget);
    expect(find.textContaining('D+1,180'), findsOneWidget);
  });

  testWidgets('StoryFlipCard는 누르면 SIDE B(추천곡)로 뒤집히고 다시 돌아온다', (tester) async {
    final flips = <bool>[];
    var played = 0;
    await tester.pumpWidget(_wrap(StoryFlipCard(
      title: '처음 혼자 떠난 바다',
      body: '모래 묻은 이어폰에서 흘러나오던 노래.',
      albumImage: _image,
      trackName: '파도 소리',
      artistName: '해변의 오후',
      onPlay: () => played++,
      onFlipChanged: flips.add,
    )));

    expect(find.text('SIDE A · 이야기'), findsOneWidget);
    expect(find.text('파도 소리'), findsNothing);
    // SIDE 표시는 카드 폭으로 늘어나지 않고 글자 폭에 맞춘 알약이다.
    final label = tester.getSize(find
        .ancestor(
            of: find.text('SIDE A · 이야기'), matching: find.byType(Container))
        .first);
    expect(label.width,
        lessThan(tester.getSize(find.byType(StoryFlipCard)).width / 1.2));

    await tester.tap(find.byType(StoryFlipCard));
    await tester.pumpAndSettle();
    expect(find.text('SIDE B · 추천곡'), findsOneWidget);
    expect(find.text('파도 소리'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    expect(played, 1);

    await tester.tap(find.text('SIDE B · 추천곡'));
    await tester.pumpAndSettle();
    expect(find.text('SIDE A · 이야기'), findsOneWidget);
    expect(flips, [true, false]);
  });

  testWidgets('ReactionBar는 공감·방명록·담기를 각각 알린다', (tester) async {
    final taps = <String>[];
    await tester.pumpWidget(_wrap(ReactionBar(
      resonanceCount: 1284,
      resonated: false,
      onResonance: () => taps.add('공감'),
      guestbookCount: 86,
      onGuestbook: () => taps.add('방명록'),
      saved: false,
      onSave: () => taps.add('담기'),
    )));

    // 울림 버튼은 글자 없이 아이콘과 숫자만 보여 주고, 툴팁으로 이름을 알려 준다.
    expect(find.byIcon(Symbols.graphic_eq_rounded), findsOneWidget);
    expect(find.text('1.2k'), findsOneWidget);
    expect(find.byTooltip('울림'), findsOneWidget);
    await tester.tap(find.text('1.2k'));
    await tester.tap(find.text('86'));
    await tester.tap(find.byTooltip('내 레코드에 담기'));
    expect(taps, ['공감', '방명록', '담기']);
  });

  testWidgets('ReactionBar: 동그란 울림 버튼 오른쪽에 울림 수를 보여 주고, 숫자를 눌러도 동작한다',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(_wrap(ReactionBar(
        resonanceCount: 1284, resonated: false, onResonance: () => taps++)));

    expect(find.byTooltip('울림'), findsOneWidget);
    expect(find.byIcon(Symbols.graphic_eq_rounded), findsOneWidget);
    // 숫자는 동그라미 오른쪽에 있다.
    expect(
        tester.getCenter(find.text('1.2k')).dx,
        greaterThan(
            tester.getCenter(find.byIcon(Symbols.graphic_eq_rounded)).dx));
    await tester.tap(find.text('1.2k'));
    await tester.tap(find.byIcon(Symbols.graphic_eq_rounded));
    expect(taps, 2);
  });

  testWidgets('ReactionBar는 좁은 폭에서도 넘치지 않고 담기 버튼이 보인다', (tester) async {
    var saved = 0;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 260,
            child: ReactionBar(
              resonanceCount: 12840,
              resonated: true,
              onResonance: () {},
              guestbookCount: 1086,
              onGuestbook: () {},
              saved: false,
              onSave: () => saved++,
            ),
          ),
        ),
      ),
    ));
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('내 레코드에 담기'));
    expect(saved, 1);
  });

  testWidgets('TimelineEntryTile은 날짜·요일·순번을 보여준다', (tester) async {
    await tester.pumpWidget(_wrap(TimelineEntryTile(
      date: DateTime(2026, 11, 24),
      storyIndex: 287,
      title: '오늘 아침 버스에서 들은 노래',
      trackLabel: '빈 방 · 늦은 봄',
      cover: _image,
      dotColor: Colors.green,
    )));
    expect(find.text('24'), findsOneWidget);
    expect(find.text('화'), findsOneWidget);
    expect(find.text('#287'), findsOneWidget);
    expect(find.text('♪ 빈 방 · 늦은 봄'), findsOneWidget);
  });

  testWidgets('DiscographyCover는 N집과 기록 중 표시를 보여준다', (tester) async {
    await tester.pumpWidget(_wrap(DiscographyCover(
        volume: 2, covers: [_image, _image], recording: true)));
    expect(find.text('2집'), findsOneWidget);
    expect(find.text('기록 중'), findsOneWidget);

    await tester
        .pumpWidget(_wrap(DiscographyCover(volume: 1, covers: [_image])));
    expect(find.text('기록 중'), findsNothing);
  });

  testWidgets('PillSegmentedControl은 누른 칸의 번호를 알린다', (tester) async {
    int? picked;
    await tester.pumpWidget(_wrap(PillSegmentedControl(
      labels: const ['전체', '내 게시물'],
      selectedIndex: 0,
      onChanged: (i) => picked = i,
    )));
    await tester.tap(find.text('내 게시물'));
    expect(picked, 1);
  });

  for (final scale in [1.0, 1.3, 2.0, 3.0]) {
    testWidgets('AppTabBar는 기본 높이이고, 좁은 폰에서 글자를 $scale배로 키워도 넘치지 않는다',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Scaffold(
          bottomNavigationBar: AppTabBar(
            currentIndex: 0,
            onTap: (_) {},
            items: [
              ...AppTabItem.defaults.take(3),
              // 실제 레코드 탭처럼 다른 아이콘보다 큰 앨범(32)
              AppTabItem(
                label: '레코드',
                icon: Icons.circle,
                selectedIcon: Icons.circle,
                iconBuilder: (_, __) => const SizedBox.square(dimension: 32),
              ),
            ],
          ),
        ),
      ));

      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(AppTabBar)).height,
          kBottomNavigationBarHeight);
    });
  }

  testWidgets('AppTabBar는 탭 4개를 보여주고 누른 탭 번호를 알린다', (tester) async {
    int? picked;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
          bottomNavigationBar:
              AppTabBar(currentIndex: 0, onTap: (i) => picked = i)),
    ));
    for (final label in ['홈', '라운지', '채팅', '레코드']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.byIcon(Icons.home_rounded), findsOneWidget);
    await tester.tap(find.text('라운지'));
    expect(picked, 1);
    await tester.tap(find.text('레코드'));
    expect(picked, 3);
  });

  testWidgets('닉네임 옆 배지를 누르면 칭호 설명 시트(4단계 뜻·기준)가 열린다', (tester) async {
    await tester.pumpWidget(_wrap(const NameWithRecordBadge(
        name: 'musicislife', title: RecordTitle.keeper)));
    await tester.tap(find.bySemanticsLabel('Keeper 배지'));
    await tester.pumpAndSettle();

    expect(find.text('레코드 칭호'), findsOneWidget);
    for (final title in RecordTitle.values) {
      expect(find.textContaining(title.meaning), findsOneWidget);
      expect(find.text(title.description), findsOneWidget);
    }
    // 다른 사람 배지에서는 진행 상황 없이 설명만
    expect(find.textContaining('올해'), findsNothing);
  });
}
