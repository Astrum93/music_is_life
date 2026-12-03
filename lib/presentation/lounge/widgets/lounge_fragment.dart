import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';
import 'package:music_is_life/domain/models/content.dart';
import 'package:music_is_life/presentation/core/controllers/contents_controller.dart';
import 'package:music_is_life/presentation/lounge/widgets/lounge_story_page.dart';
import 'package:music_is_life/presentation/content/widgets/content_detail_screen.dart';
import 'package:music_is_life/presentation/core/utils/story_stats.dart';

/// 라운지: [전체] 세로로 넘기는 몰입형 이야기 피드 / [내 게시물] 내 이야기 2열 목록
///
/// 리디자인 라이트 테마를 이 화면에 적용한다.
class LoungeFragment extends StatefulWidget {
  const LoungeFragment({super.key});

  @override
  State<LoungeFragment> createState() => _LoungeFragmentState();
}

class _LoungeFragmentState extends State<LoungeFragment> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.light,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Builder(
          builder: (context) => Scaffold(
            body: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '라운지',
                          style: context.textStyles.headlineMedium,
                        ),
                      ),
                      PillSegmentedControl(
                        labels: const ['전체', '내 게시물'],
                        selectedIndex: _tab,
                        onChanged: (i) => setState(() => _tab = i),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _tab == 0 ? const _LoungeFeed() : const _MyStories(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 전체: 한 장씩 멈추며 넘어가고, 이전·다음 이야기가 위아래로 살짝 비친다.
class _LoungeFeed extends StatefulWidget {
  const _LoungeFeed();

  @override
  State<_LoungeFeed> createState() => _LoungeFeedState();
}

class _LoungeFeedState extends State<_LoungeFeed> {
  // 한 장이 화면의 88%를 차지하고, 가운데 두어서 위아래로 이전·다음 카드가 조금씩 보이게 한다.
  final _pages = PageController(viewportFraction: 0.88);
  int _current = 0;

  ContentsController get _contents => Get.find<ContentsController>();

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final stories = _contents.recentContents
          .where((c) => c.track != null)
          .toList();
      final now = DateTime.now();

      if (stories.isEmpty) {
        return const _EmptyMessage(
          icon: Icons.album_outlined,
          title: '아직 라운지에 이야기가 없어요.',
          subtitle: '인생곡과 함께 첫 이야기를 남겨보세요.',
        );
      }
      final current = _current.clamp(0, stories.length - 1);

      return Stack(
        children: [
          PageView.builder(
            controller: _pages,
            scrollDirection: Axis.vertical,
            padEnds: true,
            itemCount: stories.length,
            onPageChanged: (i) {
              setState(() => _current = i);
              // 끝에서 세 번째 카드에 오면 다음 게시물을 미리 불러온다.
              if (i >= stories.length - 3) _contents.loadMoreFeed();
            },
            itemBuilder: (context, index) => Padding(
              padding: const EdgeInsets.fromLTRB(12, 5, 16, 5),
              child: LoungeStoryPage(
                key: ValueKey(stories[index].id),
                content: stories[index],
                now: now,
              ),
            ),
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

  @override
  Widget build(BuildContext context) {
    // 지금 이야기가 창 안에서 위에서 아래로 내려가다가, 맨 아래 칸에 닿으면 거기 붙고
    // 그 뒤로는 창이 한 칸씩 내려간다. (실제 스크롤바가 끝에 닿은 느낌)
    final start = (current - (_window - 1)).clamp(
      0,
      (stories.length - _window).clamp(0, stories.length),
    );
    final end = (start + _window).clamp(0, stories.length);
    final count = end - start;
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          // 눈금 한 칸 길이. 지금 이야기는 두 칸 몫을 쓴다.
          final fill =
              (constraints.maxHeight - _gap * (count - 1)) / (count + 1);
          final unit = count >= _fillFrom ? fill : fill.clamp(6.0, _maxUnit);
          return Column(
            children: [
              for (var i = start; i < end; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  width: i == current ? 5 : 4,
                  height: i == current ? unit * 2 : unit,
                  margin: EdgeInsets.only(bottom: i == end - 1 ? 0 : _gap),
                  decoration: BoxDecoration(
                    color: spectrumColorOf(
                      stories[i],
                    ).withValues(alpha: i == current ? 1 : 0.6),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// 내 게시물: 내가 남긴 이야기를 최신순 2열로
class _MyStories extends StatelessWidget {
  const _MyStories();

  @override
  Widget build(BuildContext context) {
    final contents = Get.find<ContentsController>();
    final date = DateFormat('MM.dd');
    return Obx(() {
      final mine = contents.myContents.toList();
      if (mine.isEmpty) {
        return const _EmptyMessage(
          icon: Icons.edit_note_rounded,
          title: '아직 남긴 이야기가 없어요.',
          subtitle: '홈의 [기록하기]로 첫 이야기를 남겨보세요.',
        );
      }
      final stats = StoryStats(mine);
      return CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            sliver: SliverToBoxAdapter(
              child: Text(
                '내가 남긴 이야기 ${formatCount(mine.length)}개 · 최신순',
                style: context.textStyles.bodySmall,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            sliver: SliverLayoutBuilder(
              builder: (context, constraints) {
                const gap = AppSpacing.s + 2;
                final tile = (constraints.crossAxisExtent - gap) / 2;
                return SliverGrid.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: gap,
                    mainAxisSpacing: gap,
                    mainAxisExtent: tile + 76,
                  ),
                  itemCount: mine.length,
                  itemBuilder: (context, index) {
                    final content = mine[index];
                    return _MyStoryTile(
                      content: content,
                      label:
                          '#${formatCount(stats.indexOf(content))} · ${date.format(content.createdAt)}',
                      size: tile,
                    );
                  },
                );
              },
            ),
          ),
        ],
      );
    });
  }
}

class _MyStoryTile extends StatelessWidget {
  const _MyStoryTile({
    required this.content,
    required this.label,
    required this.size,
  });

  final Content content;
  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    return Material(
      color: c.surface,
      borderRadius: AppRadius.borderL,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ContentDetailScreen(content: content),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AlbumArt(
              image: networkImageOrNull(content.track?.imageUrl),
              size: size,
              radius: 0,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: t.labelSmall?.copyWith(color: c.textTertiary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    content.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.titleMedium?.copyWith(fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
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
