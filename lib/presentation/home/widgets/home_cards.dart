import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:music_is_life/presentation/core/utils/keep_all.dart';
import 'package:music_is_life/presentation/core/utils/record_access.dart';
import 'package:music_is_life/presentation/content/widgets/content_detail_screen.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';
import 'package:music_is_life/presentation/core/widgets/app_snackbar.dart';
import 'package:music_is_life/domain/models/content.dart';
import 'package:music_is_life/presentation/core/controllers/contents_controller.dart';
import 'package:music_is_life/presentation/core/utils/story_stats.dart';
import 'package:music_is_life/presentation/friends/widgets/follow_button.dart';
import 'package:music_is_life/presentation/my_page/widgets/mini_profile_sheet.dart';
import 'package:music_is_life/presentation/music/widgets/track_player_sheet.dart';
import 'package:music_is_life/domain/models/user_profile.dart';

/// 홈 맨 위: "D+412 · 오늘은 288번째 이야기를 남겨볼까요?"
class MyDiaryCard extends StatelessWidget {
  const MyDiaryCard({
    super.key,
    required this.storyCount,
    required this.dayCount,
    required this.onWrite,
  });

  final int storyCount;
  final int dayCount;
  final VoidCallback onWrite;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final first = storyCount == 0;
    return _WhiteCard(
      padding: EdgeInsets.fromLTRB(16.w, 14.w, 14.w, 14.w),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  first ? 'DAY 1' : formatDayCount(dayCount),
                  style: AppTypography.display(
                    size: 13.w,
                    weight: FontWeight.w700,
                    color: c.accentText,
                  ),
                ),
                SizedBox(height: 2.w),
                Text(
                  keepAll(first
                      ? '첫 번째 이야기를 남겨 볼까요?'
                      : '오늘은 ${formatCount(storyCount + 1)}번째 이야기를 남겨 볼까요?'),
                  style: context.textStyles.titleMedium,
                ),
              ],
            ),
          ),
          SizedBox(width: AppSpacing.m),
          FilledButton(
            onPressed: onWrite,
            style: FilledButton.styleFrom(
              minimumSize: Size(0, 40.w),
              padding: EdgeInsets.symmetric(horizontal: 14.w),
              shape: RoundedRectangleBorder(borderRadius: AppRadius.borderS),
            ),
            child: const Text('기록하기'),
          ),
        ],
      ),
    );
  }
}

/// "1년 전 오늘 · 52번째 이야기"
class MemoryCard extends StatelessWidget {
  const MemoryCard({
    super.key,
    required this.content,
    required this.storyIndex,
    required this.now,
  });

  final Content content;
  final int storyIndex;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final t = context.textStyles;
    final years = now.year - content.createdAt.year;
    final track = content.track;
    return _WhiteCard(
      padding: EdgeInsets.fromLTRB(10.w, 10.w, 14.w, 10.w),
      child: Row(
        children: [
          AlbumArt(
              image: networkImageOrNull(track?.imageUrl),
              size: 52.w,
              radius: 12.w),
          SizedBox(width: AppSpacing.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$years년 전 오늘 · ${formatCount(storyIndex)}번째 이야기',
                    style:
                        t.labelMedium?.copyWith(fontWeight: FontWeight.w700)),
                Text(content.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.titleMedium),
                if (track != null)
                  Text('♪ ${track.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 검은 기념 카드: "○○님이 365번째 이야기를 남겼어요 · 아카이비스트 달성"
class MilestoneCard extends StatelessWidget {
  const MilestoneCard({
    super.key,
    required this.milestone,
    required this.stories,
    required this.author,
  });

  final Milestone milestone;

  /// 작성자의 최근 이야기 (오래된 순). 기념 이야기까지의 스펙트럼을 그린다.
  final List<Content> stories;

  /// 작성자 프로필 (인생곡 앨범). 아직 불러오지 못했으면 null.
  final UserProfile? author;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final content = milestone.content;
    final tier = milestone.reachedTier;
    final colors = stories
        .where((s) => !s.createdAt.isAfter(content.createdAt))
        .map(spectrumColorOf)
        .toList();
    final onDark =
        t.bodyMedium?.copyWith(color: c.onInverseSurface, height: 1.4);

    return Container(
      padding: EdgeInsets.fromLTRB(16.w, 18.w, 16.w, 16.w),
      decoration: BoxDecoration(
        color: c.inverseSurface,
        borderRadius: BorderRadius.circular(22.w),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AlbumArt(
                image: networkImageOrNull(author?.avatarTrack?.imageUrl),
                size: 36.w,
                radius: 10.w,
              ),
              SizedBox(width: AppSpacing.s + 2.w),
              // 좁은 폰에서 "님이"가 닉네임과 떨어지지 않게, 첫 줄은 한 줄로 두고 긴 닉네임은 줄인다.
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(children: [
                        TextSpan(
                          text: content.authorName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const TextSpan(text: '님이'),
                      ]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: onDark?.copyWith(fontSize: 14.sp),
                    ),
                    Text(
                      keepAll('${formatCount(milestone.index)}번째 이야기를 남겼어요'),
                      style: onDark?.copyWith(fontSize: 14.sp),
                    ),
                  ],
                ),
              ),
              if (tier != null)
                Container(
                  height: 26.w,
                  padding: EdgeInsets.symmetric(horizontal: 10.w),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.gold,
                    borderRadius: AppRadius.borderFull,
                  ),
                  child: Text(
                    '${tier.label} 달성',
                    style: t.labelSmall?.copyWith(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w800,
                      color: c.inverseSurface,
                    ),
                  ),
                ),
            ],
          ),
          // 레코드를 볼 수 없는 사람이면 스펙트럼 대신 기념 문구만 남긴다.
          if (canSeeRecordOf(author)) ...[
            SizedBox(height: 14.w),
            LifeSpectrum(
              colors: colors,
              height: 34.w,
              radius: 8.w,
              semanticLabel:
                  '${content.authorName}님의 ${formatCount(milestone.index)}개 기록으로 그린 스펙트럼',
            ),
            SizedBox(height: 6.w),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('DAY 1',
                    style: t.labelSmall?.copyWith(
                        color: c.onInverseSurfaceMuted,
                        fontWeight: FontWeight.w400)),
                Text('오늘',
                    style: t.labelSmall?.copyWith(
                        color: c.onInverseSurfaceMuted,
                        fontWeight: FontWeight.w400)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// "지금 공감받는 이야기" 카드: 작성자 줄 + SIDE A/B 카드 + 반응 줄
class HomeStoryCard extends StatelessWidget {
  const HomeStoryCard({
    super.key,
    required this.content,
    required this.now,
  });

  static double get width => 334.0.w;

  final Content content;
  final DateTime now;

  ContentsController get _contents => Get.find<ContentsController>();

  Future<void> _toggleResonance(BuildContext context) async {
    final result = await _contents.toggleLike(content);
    if (result case Failed(:final failure) when context.mounted) {
      showErrorSnackBar(context, failure.message);
    }
  }

  void _openAuthor(BuildContext context, UserProfile profile) =>
      showMiniProfile(context, profile);

  @override
  Widget build(BuildContext context) {
    // pickHotStories가 곡이 붙은 이야기만 고르므로 track은 항상 있다.
    final track = content.track!;
    final cover = networkImageOrNull(track.imageUrl);
    final isMine = content.authorUid == _contents.uid;

    return SizedBox(
      width: width,
      child: _WhiteCard(
        // 울림 버튼 아래 여백은 위쪽 여백(카드 끝 ~ 프로필 사진, 14)과 같게 둔다.
        padding: EdgeInsets.all(14.w),
        // 내용 높이만큼만 차지한다. (기본값 max면 바깥 목록 높이까지 늘어나 버튼 아래가 비어 보였다)
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            StreamBuilder<UserProfile?>(
              stream: _contents.watchAuthor(content.authorUid),
              builder: (context, snapshot) {
                final profile = snapshot.data;
                return AuthorHeader(
                  name: content.authorName,
                  avatar: networkImageOrNull(profile?.avatarTrack?.imageUrl),
                  // 피드는 일부만 읽으므로 작성자 기록은 프로필에 저장된 값으로 보여 준다.
                  storyIndex: storyIndexOf(content),
                  dayCount: profile.dayCount(now),
                  title: profile.recordTitle(DateTime.now()),
                  trailing:
                      isMine ? null : FollowButton(uid: content.authorUid),
                  onTap: profile == null
                      ? null
                      : () => _openAuthor(context, profile),
                );
              },
            ),
            SizedBox(height: AppSpacing.m),
            if (cover == null)
              SizedBox(height: 306.w)
            else
              StoryFlipCard(
                title: content.title,
                body: content.body,
                albumImage: cover,
                trackName: track.name,
                artistName: track.artistsName,
                // 본문이 잘리면 "더보기"로 원문 전체가 있는 게시물 상세를 연다.
                onReadMore: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => ContentDetailScreen(content: content))),
                onPlay: () => playTrackPreview(
                  context,
                  title: track.name,
                  artist: track.artistsName,
                  cover: cover,
                ),
              ),
            SizedBox(height: AppSpacing.s),
            ReactionBar(
              hashTags: content.hashTags,
              resonanceCount: content.likeCount,
              resonated: _contents.isLikedByMe(content),
              onResonance: () => _toggleResonance(context),
            ),
          ],
        ),
      ),
    );
  }
}

/// 이야기가 하나도 없을 때
class EmptyStoriesCard extends StatelessWidget {
  const EmptyStoriesCard({super.key});

  @override
  Widget build(BuildContext context) {
    return _WhiteCard(
      padding: EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          Icon(Icons.library_music_outlined,
              size: 32.w, color: context.colors.textTertiary),
          SizedBox(height: AppSpacing.s),
          Text('아직 공감받은 이야기가 없어요', style: context.textStyles.titleMedium),
          SizedBox(height: 2.w),
          Text('인생곡과 함께 첫 이야기를 남겨 보세요', style: context.textStyles.bodySmall),
        ],
      ),
    );
  }
}

class _WhiteCard extends StatelessWidget {
  const _WhiteCard({required this.child, required this.padding});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: AppRadius.borderXl,
      ),
      child: child,
    );
  }
}
