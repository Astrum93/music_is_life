import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'dart:math';
import 'dart:ui' as ui;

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
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/presentation/core/controllers/music_controller.dart';
import 'package:music_is_life/presentation/core/widgets/route_marker.dart';
import 'package:music_is_life/presentation/lounge/widgets/lounge_player.dart';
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

  /// 라운지에서 ▶를 누른 이야기. 같은 곡의 이야기가 여럿일 때 어느 것에서 틀었는지 구분한다.
  String? _playingId;

  void _play(BuildContext context, Content content) {
    final track = content.track!;
    setState(() => _playingId = content.id);
    playTrackPreview(
      context,
      title: track.name,
      artist: track.artistsName,
      cover: networkImageOrNull(track.imageUrl),
    );
  }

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
    return RouteMarker(
      // 라운지는 플레이어를 이야기 안과 앱바에 스스로 그리므로 아래 미니 플레이어는 띄우지 않는다.
      notifier: NowPlayingOverlay.inlineRoute,
      child: Theme(
        data: AppTheme.light,
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Builder(
            builder: (context) => Scaffold(
              backgroundColor: const Color(0xFF161618),
              body: Stack(
                children: [
                  // 세 탭을 모두 한 번 만들어 겹쳐 두고, 보이는 것만 바로 바꾼다.
                  // - 탭을 바꿀 때마다 새로 만들면 앨범 이미지·작성자 정보를 다시 읽는 동안 빈 화면이 보인다.
                  // - 겹친 두 탭을 서로 엇갈려 흐리게(크로스페이드) 바꾸면, 중간에 둘 다 반투명해져
                  //   뒤 배경이 비쳐 번쩍인다. 그래서 애니메이션 없이 바로 바꾼다.
                  // 탭마다 보던 위치도 남는다. 숨은 탭은 그리지 않고 애니메이션도 멈춘다.
                  Positioned.fill(
                    child: IndexedStack(
                      index: _tab,
                      sizing: StackFit.expand,
                      children: [
                        for (final tab in _LoungeTab.values)
                          TickerMode(
                            enabled: tab.index == _tab,
                            child: _LoungeFeed(
                              tab: tab,
                              playingId: _playingId,
                              onPlay: _play,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 16.w,
                    right: 16.w,
                    top: MediaQuery.paddingOf(context).top,
                    height: _headerHeight,
                    child: MediaQuery.withClampedTextScaling(
                      maxScaleFactor: 1.3,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '라운지',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.textStyles.headlineMedium
                                  ?.copyWith(color: Colors.white),
                            ),
                          ),
                          PillSegmentedControl(
                            labels: const ['전체', '팔로잉', '팔로워'],
                            selectedIndex: _tab,
                            onChanged: (i) => setState(() => _tab = i),
                            onImage: true,
                          ),
                        ],
                      ),
                    ),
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

/// 앱바 높이 (상태 표시줄 제외)
double get _headerHeight => 64.0.w;

enum _LoungeTab { all, following, followers }

/// 이야기 피드: 한 화면에 이야기 하나씩, 한 장씩 멈추며 넘어간다.
///
/// 곡을 튼 이야기에서 다른 이야기로 넘기면 플레이어가 앱바에 합쳐지고, 앱바가 그 앨범 색으로 물든다.
class _LoungeFeed extends StatefulWidget {
  const _LoungeFeed({
    required this.tab,
    required this.playingId,
    required this.onPlay,
  });

  final _LoungeTab tab;
  final String? playingId;
  final void Function(BuildContext context, Content content) onPlay;

  @override
  State<_LoungeFeed> createState() => _LoungeFeedState();
}

class _LoungeFeedState extends State<_LoungeFeed> {
  final _pages = PageController();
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
          title: '아직 라운지에 이야기가 없어요',
          subtitle: '인생곡과 함께 첫 이야기를 남겨 보세요',
        ),
      _LoungeTab.following => relations.following.isEmpty
          ? const _EmptyMessage(
              icon: Icons.person_add_alt_rounded,
              title: '아직 팔로우한 사람이 없어요',
              subtitle: '마음에 드는 이야기의 작성자를 팔로우해 보세요',
            )
          : const _EmptyMessage(
              icon: Icons.album_outlined,
              title: '팔로우한 사람의 이야기가 아직 없어요',
              subtitle: '새 이야기가 올라오면 여기에 모여요',
            ),
      _LoungeTab.followers => relations.followers.isEmpty
          ? const _EmptyMessage(
              icon: Icons.group_outlined,
              title: '아직 나를 팔로우한 사람이 없어요',
              subtitle: '이야기를 남기면 누군가 찾아올 거예요',
            )
          : const _EmptyMessage(
              icon: Icons.album_outlined,
              title: '나를 팔로우한 사람의 이야기가 아직 없어요',
              subtitle: '새 이야기가 올라오면 여기에 모여요',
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
    final padding = MediaQuery.paddingOf(context);
    final headerBottom = padding.top + _headerHeight;
    return Obx(() {
      final feed = _feed;
      final stories = Get.find<SafetyController>()
          .hideBlocked(feed.items, (c) => c.authorUid)
          .where((c) => c.track != null)
          .toList();
      final now = DateTime.now();

      final nowPlaying = Get.isRegistered<MusicController>()
          ? Get.find<MusicController>().nowPlaying.value
          : null;

      if (stories.isEmpty) {
        // 첫 묶음이 오기 전에는 "이야기가 없어요"를 띄우지 않는다. (잠깐 보였다 사라지는 깜빡임 방지)
        final message = feed.loaded.value
            ? _empty
            : Center(
                child: SizedBox.square(
                  dimension: 24.w,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.4.w, color: Colors.white),
                ),
              );
        // 이야기가 없는 탭에서도 듣던 곡의 플레이어는 앱바에 남는다.
        return LayoutBuilder(
          builder: (context, constraints) => Stack(
            fit: StackFit.expand,
            children: [
              message,
              if (nowPlaying != null)
                _MergingPlayer(
                  track: nowPlaying,
                  story: null,
                  now: now,
                  scroll: _pages,
                  scrolled: () => null,
                  size: constraints.biggest,
                  headerBottom: headerBottom,
                  bottomInset: padding.bottom,
                ),
            ],
          ),
        );
      }
      final current = _current.clamp(0, stories.length - 1);

      final playing = _playingIndex(stories, nowPlaying);

      return LayoutBuilder(builder: (context, constraints) {
        final height = constraints.maxHeight;
        return Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              controller: _pages,
              scrollDirection: Axis.vertical,
              // 앞뒤 이야기를 미리 만들어, 넘길 때 앨범이 늦게 나타나지 않게 한다.
              allowImplicitScrolling: true,
              itemCount: stories.length,
              onPageChanged: (i) {
                setState(() => _current = i);
                // 끝에서 세 번째 이야기에 오면 다음 게시물을 미리 불러온다.
                if (i >= stories.length - 3) feed.loadMore();
              },
              itemBuilder: (context, index) => LoungeStoryPage(
                key: ValueKey(stories[index].id),
                content: stories[index],
                now: now,
                playing: index == playing,
                onPlay: () => widget.onPlay(context, stories[index]),
                onOpenPlayer: () => showNowPlayingSheet(context),
                topInset: headerBottom,
                bottomInset: padding.bottom,
                scroll: _pages,
                scrolled: () => (_page - index) * height,
              ),
            ),
            if (nowPlaying != null)
              _MergingPlayer(
                track: nowPlaying,
                story: playing < 0 ? null : stories[playing],
                now: now,
                scroll: _pages,
                // 이 목록에 없는 곡이면(다른 화면에서 틀었거나 탭을 바꿨거나) 늘 앱바에 합쳐 둔다.
                scrolled: () => playing < 0 ? null : (_page - playing) * height,
                size: constraints.biggest,
                headerBottom: headerBottom,
                bottomInset: padding.bottom,
              ),
            // 앱바에 번지는 앨범 색에 가리지 않게 맨 위에 그린다.
            Positioned(
              right: 5.w,
              // 전체·팔로잉·팔로워 버튼 살짝 아래부터 하단 탭 바로 위까지를 눈금 자리로 쓴다.
              // (앱바에 합쳐진 플레이어의 버튼은 오른쪽 16 안쪽이라 겹치지 않는다)
              top: headerBottom,
              bottom: padding.bottom + LoungeStoryPage.playerGap,
              child: IgnorePointer(
                child: _PositionTicks(stories: stories, current: current),
              ),
            ),
          ],
        );
      });
    });
  }

  /// 지금 위치 (넘기는 중이면 1.4처럼 소수)
  double get _page => _pages.hasClients && _pages.position.haveDimensions
      ? _pages.page ?? _current.toDouble()
      : _current.toDouble();

  /// 듣는 곡의 이야기가 몇 번째인지. 라운지에서 튼 이야기를 먼저 찾고, 없으면 같은 곡의 첫 이야기.
  int _playingIndex(List<Content> stories, NowPlayingTrack? track) {
    if (track == null) return -1;
    bool same(Content c) =>
        c.track!.name == track.title && c.track!.artistsName == track.artist;
    final tapped =
        stories.indexWhere((c) => c.id == widget.playingId && same(c));
    return tapped >= 0 ? tapped : stories.indexWhere(same);
  }
}

/// 튼 이야기에서 벗어날 때 앱바로 가서 합쳐지는 플레이어와, 앱바에 번지는 앨범 색
///
/// - 다음 이야기로 넘기면: 이야기 안의 플레이어가 함께 올라가다가 앱바에 닿으면 멈추고 한 줄로 합쳐진다.
/// - 앞 이야기로 넘기면: 플레이어는 이야기와 함께 내려가고, 앱바에 한 줄이 서서히 나타난다.
///   (아래에 붙이면 그 이야기의 플레이어를 가린다)
/// - 합쳐진 줄을 옆으로 밀면 멈추고 닫힌다.
class _MergingPlayer extends StatelessWidget {
  const _MergingPlayer({
    required this.track,
    required this.story,
    required this.now,
    required this.scroll,
    required this.scrolled,
    required this.size,
    required this.headerBottom,
    required this.bottomInset,
  });

  final NowPlayingTrack track;
  final Content? story;
  final DateTime now;
  final Listenable scroll;

  /// 튼 이야기가 제자리에서 위로 올라간 거리. 이 목록에 없으면 null.
  final double? Function() scrolled;
  final Size size;
  final double headerBottom;
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    final music = Get.find<MusicController>();
    final tint = LoungeTint(
      cover: track.cover,
      solidHeight: headerBottom + LoungePlayer.mergedHeight,
    );
    final record = story == null
        ? LoungeRecord(cover: track.cover)
        : StreamBuilder<UserProfile?>(
            stream:
                Get.find<ContentsController>().watchAuthor(story!.authorUid),
            builder: (context, snapshot) => LoungeRecord(
              cover: track.cover,
              title: snapshot.data.recordTitle(now),
            ),
          );
    return AnimatedBuilder(
      animation: scroll,
      builder: (context, _) {
        final up = scrolled();
        // 이야기 안에 있을 때의 위치와, 앱바에 닿기까지의 거리
        final rest = size.height -
            bottomInset -
            LoungeStoryPage.playerGap -
            LoungePlayer.height;
        final reach = rest - headerBottom;
        final double merge; // 모양: 0 이야기 안 ~ 1 앱바 한 줄
        final double opacity;
        if (up == null) {
          merge = opacity = 1;
        } else if (up > 0) {
          merge = ((up - reach) / min(130, size.height - reach)).clamp(0, 1);
          opacity = 1;
        } else {
          merge = 1;
          opacity = ((-up / size.height - 0.6) / 0.35).clamp(0, 1);
        }
        if (opacity == 0) return const SizedBox.shrink();
        final left = ui.lerpDouble(LoungeStoryPage.left, 0, merge)!;
        final right = ui.lerpDouble(LoungeStoryPage.right, 0, merge)!;
        return Stack(
          fit: StackFit.expand,
          children: [
            Opacity(
                opacity: up == null || up <= 0 ? opacity : merge, child: tint),
            Positioned(
              left: left,
              right: right,
              top: up == null || up <= 0
                  ? headerBottom - 4.w
                  : max(rest - up, headerBottom - 4 * merge),
              child: IgnorePointer(
                ignoring: opacity < 0.5,
                child: Opacity(
                  opacity: opacity,
                  child: Dismissible(
                    key: ValueKey('${track.title}|${track.artist}'),
                    direction: merge == 1
                        ? DismissDirection.horizontal
                        : DismissDirection.none,
                    resizeDuration: null,
                    onDismissed: (_) => music.closePreview(),
                    child: LoungePlayer(
                      title: track.title,
                      artist: track.artist,
                      active: true,
                      merge: merge,
                      record: record,
                      onPlay: music.togglePreview,
                      onOpen: () => showNowPlayingSheet(context),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// 오른쪽 가장자리의 앨범 색 눈금
///
/// 이야기마다 앨범 색 눈금 하나. 지금 보는 이야기는 두 배 길고 굵고 진하게.
/// 이야기가 [_fillFrom]개 이상이면 눈금이 자리 전체를 채우고,
/// 그보다 적으면 눈금 하나가 [_maxUnit]보다 길어지지 않게 해서 막대처럼 뭉툭해 보이지 않게 한다.
class _PositionTicks extends StatelessWidget {
  const _PositionTicks({required this.stories, required this.current});

  final List<Content> stories;
  final int current;

  /// 한 번에 보여 주는 눈금 수. 지금 이야기가 맨 아래 칸을 넘어가면 창을 한 칸씩 내린다.
  static const _window = 16;
  static const _fillFrom = 8;
  static double get _gap => 4.0.w;
  static double get _maxUnit => 28.0.w;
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
                        width: i == current ? 5.w : 4.w,
                        decoration: BoxDecoration(
                          color: spectrumColorOf(stories[i])
                              .withValues(alpha: i == current ? 1 : 0.6),
                          borderRadius: BorderRadius.circular(3.w),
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
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 36.w, color: Colors.white54),
            SizedBox(height: AppSpacing.s),
            Text(title,
                textAlign: TextAlign.center,
                style: context.textStyles.titleMedium
                    ?.copyWith(color: Colors.white)),
            SizedBox(height: 2.w),
            Text(subtitle,
                textAlign: TextAlign.center,
                style: context.textStyles.bodySmall
                    ?.copyWith(color: Colors.white70)),
          ],
        ),
      ),
    );
  }
}
