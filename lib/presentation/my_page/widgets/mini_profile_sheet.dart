import 'package:music_is_life/presentation/core/utils/record_access.dart';
import 'package:music_is_life/domain/models/report.dart';
import 'package:music_is_life/presentation/core/controllers/safety_controller.dart';
import 'package:music_is_life/presentation/safety/widgets/safety_sheets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:music_is_life/presentation/my_page/widgets/taste_widgets.dart';
import 'package:music_is_life/presentation/my_page/widgets/edit_profile_screen.dart';
import 'package:music_is_life/presentation/friends/widgets/favorites_fragment.dart';
import 'package:music_is_life/presentation/my_page/widgets/my_page_screen.dart';
import 'package:music_is_life/routing/app_routes.dart';
import 'package:music_is_life/presentation/home/controllers/home_controller.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';
import 'package:music_is_life/presentation/core/widgets/app_snackbar.dart';
import 'package:music_is_life/domain/models/content.dart';
import 'package:music_is_life/presentation/core/controllers/contents_controller.dart';
import 'package:music_is_life/presentation/core/utils/story_stats.dart';
import 'package:music_is_life/domain/models/friend_relations.dart';
import 'package:music_is_life/presentation/core/controllers/friends_controller.dart';
import 'package:music_is_life/presentation/music/widgets/track_player_sheet.dart';
import 'package:music_is_life/domain/models/user_profile.dart';

/// 홈·검색에서 사람을 누르면 아래에서 올라오는 미니 프로필
Future<void> showMiniProfile(BuildContext context, UserProfile profile) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => Theme(
      data: AppTheme.light,
      child: MiniProfileSheet(profile: profile),
    ),
  );
}

/// 인생곡 앨범 · 이름 · 칭호 · 소개 · 인생 스펙트럼 · 숫자 · 인생곡 · [팔로우]
///
/// 개인 사진 대신 그 사람의 인생곡 앨범을 보여준다.
class MiniProfileSheet extends StatefulWidget {
  const MiniProfileSheet({super.key, required this.profile});

  final UserProfile profile;

  @override
  State<MiniProfileSheet> createState() => _MiniProfileSheetState();
}

class _MiniProfileSheetState extends State<MiniProfileSheet> {
  FriendsController get _friends => Get.find<FriendsController>();

  // 스트림을 build마다 새로 만들지 않도록 한 번만 만든다.
  late final Stream<FriendRelations> _relations =
      _friends.watchRelationsOf(widget.profile.uid);
  // 스펙트럼은 최근 이야기만 그린다. 기록 수·칭호·D+는 프로필에 저장된 값을 쓴다.
  late final Stream<List<Content>> _stories = Get.find<ContentsController>()
      .watchContentsOf(widget.profile.uid,
          limit: ContentsController.spectrumLimit);

  bool get _isMe => widget.profile.uid == _friends.uid;

  /// 시트를 닫고 [screen]으로 간다.
  void _closeAndPush(Widget screen) {
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push(MaterialPageRoute(builder: (_) => screen));
  }

  /// 그 사람의 레코드. 나라면 내 마이페이지 화면으로 간다.
  void _openDiary() {
    if (_isMe) {
      // 내 레코드는 하단 레코드 탭으로 간다. 상세 화면 등 위에 쌓인 화면은 닫고 홈 탭 틀로 돌아간다.
      Navigator.of(context).pop();
      Get.until((route) => route.settings.name == Routes.home);
      Get.find<HomeController>().selectTab(HomeController.diaryTab);
      return;
    }
    _closeAndPush(
        MyScreen(uid: widget.profile.uid, userName: widget.profile.userName));
  }

  /// 그 사람의 친구 목록 ([tab] 0 팔로잉, 1 팔로워)
  void _openFriends(int tab) => _closeAndPush(FavoritesFragment(
        uid: _isMe ? null : widget.profile.uid,
        userName: widget.profile.userName,
        initialTab: tab,
      ));

  SafetyController get _safety => Get.find<SafetyController>();

  /// ⋯ → 사용자 신고 · 차단. 차단했으면 시트를 닫는다.
  Future<void> _openSafetyMenu() async {
    final profile = widget.profile;
    final outcome = await showSafetyMenu(
      context,
      SafetyTarget(
        kind: ReportTarget.user,
        id: profile.uid,
        // 이미 차단한 사람이면 차단 메뉴 없이 신고만 보여 준다.
        ownerUid: _safety.isBlocked(profile.uid) ? null : profile.uid,
        ownerName: profile.userName,
      ),
    );
    if (outcome == SafetyOutcome.blocked && mounted) {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _unblock() async {
    final result = await _safety.unblock(widget.profile.uid);
    if (!mounted) return;
    switch (result) {
      case Success():
        showDoneSnackBar(context, '${widget.profile.userName}님 차단을 풀었어요.');
      case Failed(:final failure):
        showErrorSnackBar(context, failure.message);
    }
  }

  Future<void> _toggleFollow() async {
    final result = await _friends.toggleFollow(widget.profile.uid);
    if (result case Failed(:final failure) when mounted) {
      showErrorSnackBar(context, failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final profile = widget.profile;
    final track = profile.track;
    final cover = networkImageOrNull(track?.imageUrl);
    final avatar = profile.avatarTrack;

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
          child: StreamBuilder<List<Content>>(
            stream: _stories,
            builder: (context, snapshot) {
              final stories = [...?snapshot.data]
                ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
              final count = profile.storyCount;
              final title = profile.recordTitle(DateTime.now());
              final days = profile.dayCount(DateTime.now());

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 손잡이는 가운데, 다른 사람이면 오른쪽에 ⋯ (신고·차단)
                  SizedBox(
                    height: 28,
                    child: Stack(
                      alignment: Alignment.topCenter,
                      children: [
                        Container(
                          width: 40,
                          height: 5,
                          decoration: BoxDecoration(
                              color: c.border,
                              borderRadius: AppRadius.borderFull),
                        ),
                        if (!_isMe)
                          Positioned(
                            right: -8,
                            top: -10,
                            child: IconButton(
                              tooltip: '더 보기',
                              onPressed: _openSafetyMenu,
                              icon: Icon(Icons.more_horiz_rounded,
                                  color: c.textSecondary),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      AlbumArt(
                        image: networkImageOrNull(avatar?.imageUrl),
                        size: 68,
                        radius: AppRadius.l,
                        semanticLabel: avatar == null
                            ? null
                            : '${profile.userName}님의 프로필 앨범 ${avatar.name}',
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            NameWithRecordBadge(
                              name: profile.userName,
                              title: title,
                              style: t.headlineSmall,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              count == 0
                                  ? '아직 남긴 이야기가 없어요'
                                  : '${formatDayCount(days)} · 이야기 ${formatCount(count)}개',
                              style: t.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (profile.introduction.trim().isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(profile.introduction.trim(),
                        maxLines: EditProfileScreen.maxLines,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodyMedium?.copyWith(fontSize: 14)),
                  ],
                  if (count > 0 && canSeeRecordOf(profile)) ...[
                    const SizedBox(height: 14),
                    LifeSpectrum(
                      colors: [for (final s in stories) spectrumColorOf(s)],
                      height: 40,
                      radius: AppRadius.s,
                      semanticLabel:
                          '${profile.userName}님의 인생 스펙트럼, 기록 ${formatCount(count)}개',
                    ),
                  ],
                  const SizedBox(height: 14),
                  StreamBuilder<FriendRelations>(
                    stream: _relations,
                    builder: (context, snapshot) {
                      final relations = snapshot.data;
                      return _Numbers(
                        stories: count,
                        following: relations?.following.length,
                        followers: relations?.followers.length,
                        // 이야기는 그 사람의 레코드, 팔로잉·팔로워는 그 사람의 목록으로 간다.
                        onStories: _openDiary,
                        onFollowing: () => _openFriends(0),
                        onFollowers: () => _openFriends(1),
                      );
                    },
                  ),
                  if (track != null) ...[
                    const SizedBox(height: 14),
                    _LifeSongCard(
                      title: track.name,
                      artist: track.artistsName,
                      cover: cover,
                    ),
                  ],
                  if (!profile.taste.isEmpty) ...[
                    const SizedBox(height: 18),
                    TasteSummary(taste: profile.taste),
                  ],
                  if (!_isMe) ...[
                    const SizedBox(height: AppSpacing.m),
                    Obx(() {
                      if (_safety.isBlocked(profile.uid)) {
                        return _BlockedNotice(onUnblock: _unblock);
                      }
                      final following = _friends.isFollowing(profile.uid);
                      return FilledButton(
                        onPressed: _toggleFollow,
                        // 팔로잉은 다른 화면의 팔로우 버튼처럼 울림 초록을 살짝 입혀 구분한다.
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                          backgroundColor: following
                              ? c.resonance.withValues(alpha: 0.14)
                              : c.textPrimary,
                          foregroundColor:
                              following ? c.resonanceIcon : c.surface,
                          side: following
                              ? BorderSide(
                                  color: c.resonance.withValues(alpha: 0.7))
                              : null,
                        ),
                        child: Text(following ? '팔로잉' : '팔로우'),
                      );
                    }),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// 차단한 사람의 미니 프로필에서 팔로우 버튼 대신 보여 준다.
class _BlockedNotice extends StatelessWidget {
  const _BlockedNotice({required this.onUnblock});

  final VoidCallback onUnblock;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
      decoration:
          BoxDecoration(color: c.background, borderRadius: AppRadius.borderL),
      child: Row(
        children: [
          Icon(Icons.block_rounded, size: 18, color: c.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text('차단한 사용자예요',
                style: t.bodyMedium?.copyWith(color: c.textSecondary)),
          ),
          TextButton(onPressed: onUnblock, child: const Text('차단 해제')),
        ],
      ),
    );
  }
}

/// 이야기 · 팔로잉 · 팔로워 (불러오는 중이면 -)
class _Numbers extends StatelessWidget {
  const _Numbers({
    required this.stories,
    this.following,
    this.followers,
    this.onStories,
    this.onFollowing,
    this.onFollowers,
  });

  final int stories;
  final int? following;
  final int? followers;
  final VoidCallback? onStories;
  final VoidCallback? onFollowing;
  final VoidCallback? onFollowers;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    Widget cell(String label, int? value, VoidCallback? onTap) => Expanded(
          child: Semantics(
            button: onTap != null,
            child: InkWell(
              onTap: onTap,
              borderRadius: AppRadius.borderM,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  children: [
                    Text(label,
                        style: t.labelSmall?.copyWith(
                            fontWeight: FontWeight.w400,
                            color: c.textSecondary)),
                    const SizedBox(height: 2),
                    Text(value == null ? '-' : formatCount(value),
                        style: AppTypography.display(
                            size: 18,
                            weight: FontWeight.w800,
                            color: c.textPrimary)),
                  ],
                ),
              ),
            ),
          ),
        );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.m),
      decoration:
          BoxDecoration(color: c.background, borderRadius: AppRadius.borderL),
      child: Row(
        children: [
          cell('이야기', stories, onStories),
          cell('팔로잉', following, onFollowing),
          cell('팔로워', followers, onFollowers),
        ],
      ),
    );
  }
}

/// 검은 인생곡 카드: 누르면 그 곡을 재생한다.
class _LifeSongCard extends StatelessWidget {
  const _LifeSongCard(
      {required this.title, required this.artist, required this.cover});

  final String title;
  final String artist;
  final ImageProvider? cover;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
          color: c.inverseSurface, borderRadius: AppRadius.borderL),
      child: Row(
        children: [
          AlbumArt(image: cover, size: 44, radius: AppRadius.s),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('LIFE SONG',
                    style: AppTypography.display(
                        size: 11,
                        weight: FontWeight.w700,
                        color: c.onInverseSurfaceMuted)),
                Text('$title · $artist',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.titleMedium
                        ?.copyWith(fontSize: 14, color: c.onInverseSurface)),
              ],
            ),
          ),
          IconButton.filled(
            tooltip: '인생곡 듣기',
            onPressed: () => showTrackPlayerSheet(context,
                title: title, artist: artist, cover: cover),
            style: IconButton.styleFrom(
              backgroundColor: c.onInverseSurface,
              foregroundColor: c.inverseSurface,
              fixedSize: const Size(44, 44),
            ),
            icon: const Icon(Icons.play_arrow_rounded),
          ),
        ],
      ),
    );
  }
}
