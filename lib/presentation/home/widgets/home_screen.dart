import 'dart:math';

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:music_is_life/presentation/core/controllers/safety_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/recent_stories_builder.dart';
import 'package:music_is_life/presentation/core/controllers/contents_controller.dart';
import 'package:music_is_life/presentation/content/widgets/create_content_screen.dart';
import 'package:music_is_life/presentation/home/widgets/home_cards.dart';
import 'package:music_is_life/presentation/core/utils/story_stats.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/presentation/music/widgets/track_player_sheet.dart';
import 'package:music_is_life/presentation/search/widgets/search_fragment.dart';
import 'package:music_is_life/presentation/settings/widgets/settings_screen.dart';

/// 홈: 내 레코드 카드, N년 전 오늘, 기념 카드, 지금 공감받는 이야기
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.light,
      child: const AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(body: _HomeBody()),
      ),
    );
  }
}

class _HomeBody extends StatefulWidget {
  const _HomeBody();

  @override
  State<_HomeBody> createState() => _HomeBodyState();
}

class _HomeBodyState extends State<_HomeBody> {
  /// 내용이 조금이라도 스크롤됐는지. 앱바에 그림자를 띄우는 데 쓴다.
  final _scrolled = ValueNotifier(false);

  @override
  void dispose() {
    _scrolled.dispose();
    super.dispose();
  }

  ContentsController get _contents => Get.find<ContentsController>();

  void _write(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const CreateContentScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final miniPlayer = MiniPlayerInset.of(context);
    return Obx(() {
      // 내가 차단한 사람의 이야기는 피드·공감받는 이야기에서 뺀다.
      final safety = Get.find<SafetyController>();
      final feed =
          safety.hideBlocked(_contents.recentContents, (c) => c.authorUid);
      final mine = _contents.myContents.toList();
      final now = DateTime.now();
      // 내 게시물은 전부 받으므로 내 기록은 목록으로 계산한다.
      final myStats = StoryStats(mine);
      final hot = pickHotStories(
          safety.hideBlocked(_contents.hotContents, (c) => c.authorUid));
      final memory = pickMemory(mine, now);
      final milestone = pickRecentMilestone(feed, StoryStats(feed), now);

      // 앱바(로고·검색·설정)는 위에 고정하고, 그 아래 내용만 스크롤한다.
      // 앱바는 목록 위에 겹쳐 그려야 아래로 번지는 그림자가 목록에 덮이지 않는다.
      // 목록은 앱바 높이만큼 위를 비워서 시작한다.
      return Stack(
        children: [
          Positioned.fill(
            // 세로 스크롤 위치만 보고 그림자를 켜고 끈다. (공감 카드의 가로 스크롤은 무시)
            child: NotificationListener<ScrollNotification>(
              onNotification: (n) {
                if (n.metrics.axis == Axis.vertical && n.depth == 0) {
                  _scrolled.value = n.metrics.pixels > 0;
                }
                return false;
              },
              child: ListView(
                padding: EdgeInsets.only(
                    top: _HomeHeader.height,
                    bottom: AppSpacing.xxl + miniPlayer),
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(16.w, 8.w, 16.w, 0),
                    child: Column(
                      children: [
                        MyDiaryCard(
                          storyCount: mine.length,
                          dayCount: myStats.dayCountOf(_contents.uid, now),
                          onWrite: () => _write(context),
                        ),
                        if (memory != null) ...[
                          SizedBox(height: AppSpacing.s + 2.w),
                          MemoryCard(
                            content: memory,
                            storyIndex: myStats.indexOf(memory),
                            now: now,
                          ),
                        ],
                        if (milestone != null) ...[
                          SizedBox(height: AppSpacing.s + 2.w),
                          StreamBuilder<UserProfile?>(
                            stream: _contents
                                .watchAuthor(milestone.content.authorUid),
                            builder: (context, snapshot) =>
                                RecentStoriesBuilder(
                              uid: milestone.content.authorUid,
                              builder: (context, stories) => MilestoneCard(
                                milestone: milestone,
                                stories: stories,
                                author: snapshot.data,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(16.w, 22.w, 16.w, 10.w),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text('지금 공감받는 이야기',
                              style: context.textStyles.titleLarge),
                        ),
                        if (hot.isNotEmpty)
                          Text('${hot.length}개',
                              style: context.textStyles.bodySmall),
                      ],
                    ),
                  ),
                  if (hot.isEmpty)
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.w),
                      child: const EmptyStoriesCard(),
                    )
                  else
                    SizedBox(
                      // 공감 카드 높이(432)에, 울림 버튼 빛 번짐이 잘리지 않을 여유 8을 더한다.
                      // 팔로우 버튼의 누르는 영역(최소 48)은 작은 폰에서도 줄지 않아서, 줄어든 만큼 높이를 더한다.
                      height: 440.w + max(0.0, kMinInteractiveDimension - 48.w),
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: EdgeInsets.symmetric(horizontal: 16.w),
                        itemCount: hot.length,
                        separatorBuilder: (_, __) =>
                            SizedBox(width: AppSpacing.m),
                        itemBuilder: (context, index) => Align(
                          alignment: Alignment.topCenter,
                          child: HomeStoryCard(
                            key: ValueKey(hot[index].id),
                            content: hot[index],
                            now: now,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ValueListenableBuilder<bool>(
              valueListenable: _scrolled,
              builder: (context, scrolled, _) =>
                  _HomeHeader(elevated: scrolled),
            ),
          ),
        ],
      );
    });
  }
}

/// 로고 · 검색 · 설정 (내 레코드는 하단 탭으로 들어간다)
class _HomeHeader extends StatelessWidget {
  const _HomeHeader({this.elevated = false});

  /// 앱바 높이 (위아래 여백 4 + 아이콘 버튼 48 + 4). 목록은 이만큼 위를 비운다.
  static double get height => 56.0.w;

  /// 아래 내용이 스크롤됐으면 true: 그림자를 띄워 앱바가 떠 있는 느낌을 준다.
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        // 그림자가 내용 위에 보이도록 바탕을 칠한다.
        color: c.background,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: elevated ? 0.08 : 0),
            blurRadius: 12.w,
            offset: Offset(0, 4.w),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16.w, 4.w, 8.w, 4.w),
        child: Row(
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(children: [
                  const TextSpan(text: 'music is life'),
                  TextSpan(text: '.', style: TextStyle(color: c.accent)),
                ]),
                style: AppTypography.display(size: 25.w, color: c.textPrimary),
              ),
            ),
            IconButton(
              tooltip: '검색',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SearchFragment()),
              ),
              icon: Icon(Icons.search_rounded, color: c.textPrimary),
            ),
            IconButton(
              tooltip: '설정',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              ),
              icon: Icon(Icons.settings_outlined, color: c.textPrimary),
            ),
          ],
        ),
      ),
    );
  }
}
