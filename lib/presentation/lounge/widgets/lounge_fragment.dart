import 'dart:math';

import 'package:music_is_life/presentation/core/controllers/safety_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';
import 'package:music_is_life/domain/models/content.dart';
import 'package:music_is_life/domain/models/friend_relations.dart';
import 'package:music_is_life/presentation/core/controllers/contents_controller.dart';
import 'package:music_is_life/presentation/core/controllers/friends_controller.dart';
import 'package:music_is_life/presentation/core/controllers/paged_feed.dart';
import 'package:music_is_life/presentation/lounge/widgets/lounge_story_page.dart';
import 'package:music_is_life/presentation/core/utils/story_stats.dart';
import 'package:music_is_life/presentation/music/widgets/track_player_sheet.dart';

/// 라운지: 세로로 넘기는 몰입형 이야기 피드
///
/// [전체] 모든 이야기 / [팔로잉] 내가 팔로우하는 사람의 이야기 / [팔로워] 나를 팔로우하는 사람의 이야기
///
/// 리디자인 라이트 테마를 이 화면에 적용한다.
class LoungeFragment extends StatefulWidget {
  const LoungeFragment({super.key});

  @override
  State<LoungeFragment> createState() => _LoungeFragmentState();
}

class _LoungeFragmentState extends State<LoungeFragment> {
  int _tab = 0;
  late final Worker _relationsWorker;

  @override
  void initState() {
    super.initState();
    // 팔로잉·팔로워 피드를 라운지를 열 때 미리 만들어 둔다. 탭을 누른 뒤에야 읽기 시작하면
    // 빈 화면이 잠깐 보였다가 카드가 나타나서 깜빡여 보이기 때문이다. (관계가 바뀌면 다시 만든다)
    final friends = Get.find<FriendsController>();
    _warmUp(friends.relations.value);
    _relationsWorker = ever(friends.relations, _warmUp);
  }

  void _warmUp(FriendRelations relations) {
    final contents = Get.find<ContentsController>();
    contents.authorsFeed('following', relations.following);
    contents.authorsFeed('followers', relations.followers);
  }

  @override
  void dispose() {
    _relationsWorker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.light,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Builder(
          builder: (context) => Scaffold(
            body: StickyHeader(
              // 탭마다 보던 위치가 달라서, 지금 탭이 스크롤됐는지로 그림자를 켜고 끈다.
              section: _tab,
              header: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child:
                          Text('라운지', style: context.textStyles.headlineMedium),
                    ),
                    PillSegmentedControl(
                      labels: const ['전체', '팔로잉', '팔로워'],
                      selectedIndex: _tab,
                      onChanged: (i) => setState(() => _tab = i),
                    ),
                  ],
                ),
              ),
              // 세 탭을 모두 한 번 만들어 겹쳐 두고, 보이는 것만 바로 바꾼다.
              // - 탭을 바꿀 때마다 새로 만들면 앨범 이미지·작성자 정보를 다시 읽는 동안 빈 카드가 보인다.
              // - 겹친 두 탭을 서로 엇갈려 흐리게(크로스페이드) 바꾸면, 중간에 둘 다 반투명해져
              //   뒤 배경이 비쳐 번쩍인다. 그래서 애니메이션 없이 바로 바꾼다.
              // 탭마다 보던 위치도 남는다. 숨은 탭은 그리지 않고 애니메이션도 멈춘다.
              child: IndexedStack(
                index: _tab,
                sizing: StackFit.expand,
                children: [
                  for (final tab in _LoungeTab.values)
                    TickerMode(
                      enabled: tab.index == _tab,
                      child: _LoungeFeed(tab: tab),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _LoungeTab { all, following, followers }

/// 이야기 피드: 한 장씩 멈추며 넘어가고, 이전·다음 이야기가 위아래로 살짝 비친다.
class _LoungeFeed extends StatefulWidget {
  const _LoungeFeed({required this.tab});

  final _LoungeTab tab;

  @override
  State<_LoungeFeed> createState() => _LoungeFeedState();
}

class _LoungeFeedState extends State<_LoungeFeed> {
  // 한 장이 화면의 88%를 차지하고, 가운데 두어서 위아래로 이전·다음 카드가 조금씩 보이게 한다.
  static const _cardFraction = 0.88;
  static const _cardGap = 5.0;
  final _pages = PageController(viewportFraction: _cardFraction);
  int _current = 0;

  ContentsController get _contents => Get.find<ContentsController>();
  FriendsController get _friends => Get.find<FriendsController>();

  /// 지금 탭의 피드. 팔로잉·팔로워는 관계가 바뀌면(팔로우·언팔로우) 새 피드가 된다.
  PagedFeed get _feed {
    final relations = _friends.relations.value;
    return switch (widget.tab) {
      _LoungeTab.all => _contents.feed,
      _LoungeTab.following =>
        _contents.authorsFeed('following', relations.following),
      _LoungeTab.followers =>
        _contents.authorsFeed('followers', relations.followers),
    };
  }

  _EmptyMessage get _empty {
    final relations = _friends.relations.value;
    return switch (widget.tab) {
      _LoungeTab.all => const _EmptyMessage(
          icon: Icons.album_outlined,
          title: '아직 라운지에 이야기가 없어요.',
          subtitle: '인생곡과 함께 첫 이야기를 남겨보세요.',
        ),
      _LoungeTab.following => relations.following.isEmpty
          ? const _EmptyMessage(
              icon: Icons.person_add_alt_rounded,
              title: '아직 팔로우한 사람이 없어요.',
              subtitle: '마음에 드는 이야기의 작성자를 팔로우해 보세요.',
            )
          : const _EmptyMessage(
              icon: Icons.album_outlined,
              title: '팔로우한 사람의 이야기가 아직 없어요.',
              subtitle: '새 이야기가 올라오면 여기에 모여요.',
            ),
      _LoungeTab.followers => relations.followers.isEmpty
          ? const _EmptyMessage(
              icon: Icons.group_outlined,
              title: '아직 나를 팔로우한 사람이 없어요.',
              subtitle: '이야기를 남기면 누군가 찾아올 거예요.',
            )
          : const _EmptyMessage(
              icon: Icons.album_outlined,
              title: '나를 팔로우한 사람의 이야기가 아직 없어요.',
              subtitle: '새 이야기가 올라오면 여기에 모여요.',
            ),
    };
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final miniPlayer = MiniPlayerInset.of(context);
    return Obx(() {
      final feed = _feed;
      final stories = Get.find<SafetyController>()
          .hideBlocked(feed.items, (c) => c.authorUid)
          .where((c) => c.track != null)
          .toList();
      final now = DateTime.now();

      if (stories.isEmpty) {
        // 첫 묶음이 오기 전에는 "이야기가 없어요"를 띄우지 않는다. (잠깐 보였다 사라지는 깜빡임 방지)
        return feed.loaded.value
            ? _empty
            : const Center(
                child: SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.4),
                ),
              );
      }
      final current = _current.clamp(0, stories.length - 1);

      return Stack(
        children: [
          // 미니 플레이어가 떠도 카드 크기는 그대로 두고, 카드 안의 버튼 줄만 그 위로 올린다.
          LayoutBuilder(
            builder: (context, constraints) {
              // 카드 아래 끝에서 화면(탭 바 위) 아래 끝까지의 거리
              final below =
                  constraints.maxHeight * (1 - _cardFraction) / 2 + _cardGap;
              return PageView.builder(
                controller: _pages,
                scrollDirection: Axis.vertical,
                padEnds: true,
                itemCount: stories.length,
                onPageChanged: (i) {
                  setState(() => _current = i);
                  // 끝에서 세 번째 카드에 오면 다음 게시물을 미리 불러온다.
                  if (i >= stories.length - 3) feed.loadMore();
                },
                itemBuilder: (context, index) => Padding(
                  padding:
                      const EdgeInsets.fromLTRB(12, _cardGap, 16, _cardGap),
                  child: LoungeStoryPage(
                    key: ValueKey(stories[index].id),
                    content: stories[index],
                    now: now,
                    coveredBottom: max(0, miniPlayer - below),
                  ),
                ),
              );
            },
          ),
          // 카드 위쪽에서 조금 내려온 곳(24)부터 하단 탭 바로 위까지를 눈금 자리로 쓴다.
          Positioned(
            right: 5,
            top: 24,
            bottom: 0,
            child: _PositionTicks(stories: stories, current: current),
          ),
        ],
      );
    });
  }
}

/// 오른쪽 가장자리의 앨범 색 눈금
///
/// 이야기마다 앨범 색 눈금 하나. 지금 보는 이야기는 두 배 길고 굵고 진하게.
/// 이야기가 [_fillFrom]개 이상이면 눈금이 자리 전체(하단 탭 바로 위까지)를 채우고,
/// 그보다 적으면 눈금 하나가 [_maxUnit]보다 길어지지 않게 해서 막대처럼 뭉툭해 보이지 않게 한다.
class _PositionTicks extends StatelessWidget {
  const _PositionTicks({required this.stories, required this.current});

  final List<Content> stories;
  final int current;

  /// 한 번에 보여 주는 눈금 수. 지금 이야기가 맨 아래 칸을 넘어가면 창을 한 칸씩 내린다.
  static const _window = 16;
  static const _fillFrom = 8;
  static const _gap = 4.0;
  static const _maxUnit = 28.0;
  static const _duration = Duration(milliseconds: 250);

  @override
  Widget build(BuildContext context) {
    // 지금 이야기가 창 안에서 위에서 아래로 내려가다가, 맨 아래 칸에 닿으면 거기 붙고
    // 그 뒤로는 창이 한 칸씩 내려간다. (실제 스크롤바가 끝에 닿은 느낌)
    final start = (current - (_window - 1))
        .clamp(0, (stories.length - _window).clamp(0, stories.length));
    final end = (start + _window).clamp(0, stories.length);
    final count = end - start;
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          // 눈금 한 칸 길이. 지금 이야기는 두 칸 몫을 쓴다.
          final fill =
              (constraints.maxHeight - _gap * (count - 1)) / (count + 1);
          final unit = count >= _fillFrom ? fill : fill.clamp(6.0, _maxUnit);
          final total = unit * (count + 1) + _gap * (count - 1);
          return Align(
            alignment: Alignment.topCenter,
            widthFactor: 1,
            child: SizedBox(
              height: total.clamp(0.0, constraints.maxHeight),
              // 눈금마다 길이를 정하지 않고 비율(지금 이야기 2 : 나머지 1)로 나눠 갖게 한다.
              // 자리 크기가 갑자기 바뀌어도 바로 맞춰져 넘치지 않는다.
              child: Column(
                spacing: _gap,
                children: [
                  for (var i = start; i < end; i++)
                    TweenAnimationBuilder<double>(
                      tween: Tween(end: i == current ? 2 : 1),
                      duration: _duration,
                      curve: Curves.easeOutCubic,
                      builder: (context, share, child) =>
                          Expanded(flex: (share * 1000).round(), child: child!),
                      child: AnimatedContainer(
                        duration: _duration,
                        curve: Curves.easeOutCubic,
                        width: i == current ? 5 : 4,
                        decoration: BoxDecoration(
                          color: spectrumColorOf(stories[i])
                              .withValues(alpha: i == current ? 1 : 0.6),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _EmptyMessage extends StatelessWidget {
  const _EmptyMessage({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 36, color: context.colors.textTertiary),
            const SizedBox(height: AppSpacing.s),
            Text(title, style: context.textStyles.titleMedium),
            const SizedBox(height: 2),
            Text(subtitle, style: context.textStyles.bodySmall),
          ],
        ),
      ),
    );
  }
}
