import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';
import 'package:music_is_life/presentation/friends/widgets/follow_button.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/models/friend_relations.dart';
import 'package:music_is_life/domain/models/content.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';
import 'package:music_is_life/presentation/core/controllers/contents_controller.dart';
import 'package:music_is_life/presentation/content/widgets/content_detail_screen.dart';
import 'package:music_is_life/presentation/content/widgets/create_content_screen.dart';
import 'package:music_is_life/presentation/core/utils/story_stats.dart';
import 'package:music_is_life/presentation/friends/widgets/add_friends_fragment.dart';
import 'package:music_is_life/presentation/friends/widgets/favorites_fragment.dart';
import 'package:music_is_life/presentation/core/controllers/friends_controller.dart';
import 'package:music_is_life/presentation/music/widgets/playlist_screen.dart';
import 'package:music_is_life/presentation/music/widgets/track_player_sheet.dart';
import 'package:music_is_life/presentation/my_page/controllers/profile_controller.dart';
import 'package:music_is_life/presentation/my_page/widgets/album_detail_screen.dart';
import 'package:music_is_life/presentation/my_page/widgets/edit_profile_screen.dart';
import 'package:music_is_life/presentation/my_page/widgets/my_page_sections.dart';
import 'package:music_is_life/presentation/my_page/widgets/timeline_calendar.dart';
import 'package:music_is_life/presentation/settings/widgets/settings_screen.dart';

/// 마이페이지 "내 레코드": 인생 스펙트럼 · 칭호 · 디스코그래피 · 타임라인
///
/// 개인 사진(프로필·배경)은 올리지 않고, 나의 인생곡 앨범이 나를 대표한다.
/// [uid]를 주면 그 사용자의 레코드를 같은 구성으로 보여 준다. (미니 프로필의 "이야기"에서 연다)
/// 다른 사람의 레코드에서는 이야기 쓰기·프로필 수정·바로가기처럼 내 것에만 있는 동작을 숨긴다.
class MyScreen extends StatefulWidget {
  const MyScreen({super.key, this.uid, this.userName, this.showBack = true});

  /// 하단 탭(레코드) 안에서 열 때는 false: 뒤로 가기 버튼을 숨긴다.
  final bool showBack;

  /// 볼 사용자. null이면 나.
  final String? uid;

  /// 볼 사용자의 이름 (제목 "○○님의 레코드"). 프로필을 불러오기 전에 쓴다.
  final String? userName;

  @override
  State<MyScreen> createState() => _MyScreenState();
}

class _MyScreenState extends State<MyScreen> {
  ProfileController get _profile => Get.find<ProfileController>();
  ContentsController get _contents => Get.find<ContentsController>();
  FriendsController get _friends => Get.find<FriendsController>();

  bool get _isMine => widget.uid == null || widget.uid == _contents.uid;

  /// 위쪽 앱바가 검정 레코드 영역 위에 있는지 (흰 아이콘·투명 바탕)
  var _overHero = true;
  final _recordKey = GlobalKey();

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical || n.depth != 0) return false;
    final box = _recordKey.currentContext?.findRenderObject() as RenderBox?;
    // 검정 영역 아래 끝이 앱바(상태 표시줄 + 56) 밑으로 올라가면 밝은 앱바로 바꾼다.
    final dark =
        (box?.size.height ?? 0) - MediaQuery.paddingOf(context).top - 56.w;
    final over = n.metrics.pixels < dark;
    if (over != _overHero) setState(() => _overHero = over);
    return false;
  }

  // 다른 사람의 레코드: 다시 그려질 때마다 스트림을 새로 만들지 않게 한 번만 만든다.
  late final Stream<UserProfile?> _otherProfile =
      _contents.watchAuthor(widget.uid ?? '');
  late final Stream<List<Content>> _otherStories =
      _contents.watchContentsOf(widget.uid ?? '');
  late final Stream<FriendRelations> _otherRelations =
      _friends.watchRelationsOf(widget.uid ?? '');

  void _push(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  /// 프로필 수정(인생곡·소개)은 전체 화면으로 연다.
  void _editProfile() => _push(const EditProfileScreen());

  /// 인생곡을 다른 곡들처럼 30초 미리 듣기로 튼다. (아래에 미니 플레이어가 뜬다)
  void _playTrack(ProfileTrack track) => playTrackPreview(
        context,
        title: track.name,
        artist: track.artistsName,
        cover: networkImageOrNull(track.imageUrl),
      );

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.light,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        // 맨 위에서는 어두운 앨범 위라 흰 글자, 내려서 밝은 바탕 위면 검은 글자
        value:
            _overHero ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: Scaffold(
          // 맨 위 앨범이 상태 표시줄 밑까지 깔리도록 위쪽 SafeArea는 쓰지 않는다.
          body: SafeArea(
            top: false,
            bottom: false,
            child: _isMine
                ? Obx(() => _page(
                      profile: _profile.profile.value,
                      stories: _contents.myContents.toList(),
                      relations: _friends.relations.value,
                    ))
                : StreamBuilder<UserProfile?>(
                    stream: _otherProfile,
                    builder: (context, profile) => StreamBuilder<List<Content>>(
                      stream: _otherStories,
                      builder: (context, stories) =>
                          StreamBuilder<FriendRelations>(
                        stream: _otherRelations,
                        builder: (context, relations) => _page(
                          profile: profile.data,
                          stories: stories.data ?? const [],
                          relations: relations.data ?? FriendRelations.empty,
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _page({
    required UserProfile? profile,
    required List<Content> stories,
    required FriendRelations relations,
  }) {
    final isMine = _isMine;
    if (profile == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final mine = [...stories]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final now = DateTime.now();
    final stats = StoryStats(mine);
    final dayCount = stats.dayCountOf(profile.uid, now);
    final recordVolume = currentRecordVolume(mine, now);
    final volumes = discographyOf(mine);
    final track = profile.track;
    // 다른 사람의 레코드는 공개 범위를 따른다. (나와의 관계는 그 사람의 팔로워·팔로잉 목록으로 본다)
    final hidden = !isMine &&
        !profile.recordVisibleTo(_contents.uid,
            following: relations.isFollowedBy(_contents.uid),
            followedBack: relations.isFollowing(_contents.uid));

    // 뒤로 가기·설정 버튼은 스크롤해도 위에 남는다. 제목은 두지 않는다. (앨범 위 이름이 대신한다)
    // 맨 위에서는 앨범 위에 투명하게 겹치고, 앨범을 지나면 밝은 바탕과 그림자가 생긴다.
    return Stack(
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: CustomScrollView(
            // 맨 위에서 당기면 앨범이 튕기며 아래 바탕이 드러나서, 위쪽만 튕기지 않게 한다.
            physics: const _TopClampedScrollPhysics(),
            slivers: [
              SliverList.list(
                children: [
                  RecordCard(
                    key: _recordKey,
                    volumes: volumes,
                    // 바로가기는 내 레코드에만, [이야기 쓰기] 바로 위에 둔다.
                    hiddenNotice: hidden
                        ? RecordHiddenNotice(
                            visibility: profile.recordVisibility,
                            userName: profile.userName,
                            follow: profile.recordVisibility !=
                                    RecordVisibility.onlyMe
                                ? FollowButton(uid: profile.uid, onImage: true)
                                : null,
                          )
                        : null,
                    shortcuts: isMine
                        ? _Actions(
                            onAddFriends: () =>
                                _push(const AddFriendsFragment()),
                            onMusic: () => _push(const MusicCollectionScreen()),
                            onFavorites: () => _push(const FavoritesFragment()),
                          )
                        : null,
                    onOpenVolume: (v) => _push(AlbumDetailScreen(
                      volume: v,
                      userName: profile.userName,
                      now: now,
                      indexOf: stats.indexOf,
                    )),
                    profile: profile,
                    stories: mine,
                    volume: recordVolume,
                    now: now,
                    dayCount: dayCount,
                    recordedDays: recordedDayCount(mine),
                    followers: relations.followers.length,
                    following: relations.following.length,
                    isMine: isMine,
                    onEditProfile: isMine ? _editProfile : null,
                    onChooseTrack: isMine
                        ? () => _push(const MusicCollectionScreen())
                        : null,
                    onWrite: isMine
                        ? () => _push(const CreateContentScreen())
                        : null,
                    onPlayTrack: () {
                      if (track != null) _playTrack(track);
                    },
                  ),
                  // 바로가기는 내 레코드에만 둔다.
                ],
              ),
              // 볼 수 없는 레코드는 타임라인도 가린다.
              if (!hidden) ...[
                _SectionTitle(
                  title: '타임라인',
                  trailing:
                      mine.isEmpty ? '' : '전체 ${formatCount(mine.length)}곡',
                ),
                if (mine.isEmpty)
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    sliver: SliverToBoxAdapter(
                        child: _EmptyTimeline(isMine: isMine)),
                  )
                else ...[
                  // 한 달 달력: 기록한 날은 앨범 커버, 좌우로 밀거나 년·월을 눌러 달을 고른다.
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    sliver: SliverToBoxAdapter(
                      child: TimelineCalendar(
                        stories: mine,
                        now: now,
                        indexOf: stats.indexOf,
                        onOpen: (story) =>
                            _push(ContentDetailScreen(content: story)),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(child: SizedBox(height: 32.w)),
                ],
              ] else
                SliverToBoxAdapter(child: SizedBox(height: 32.w)),
              SliverToBoxAdapter(
                  child: SizedBox(height: MiniPlayerInset.of(context))),
            ],
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: _Header(
            overHero: _overHero,
            showBack: widget.showBack,
            // 설정(로그아웃 등)은 내 레코드에만 둔다.
            onSettings: isMine ? () => _push(const SettingsScreen()) : null,
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(
      {required this.overHero, required this.showBack, this.onSettings});

  /// 맨 위 앨범 위에 겹쳐 있는지. 그때는 바탕 없이 흰 아이콘.
  final bool overHero;
  final bool showBack;

  /// 설정 버튼. null이면 숨긴다. (다른 사람의 레코드)
  final VoidCallback? onSettings;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final icon = overHero ? Colors.white : c.textPrimary;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      padding: EdgeInsets.fromLTRB(
          4.w, MediaQuery.paddingOf(context).top + 4.w, 4.w, 4.w),
      decoration: BoxDecoration(
        color: overHero ? Colors.transparent : c.background,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: overHero ? 0 : 0.08),
            blurRadius: 12.w,
            offset: Offset(0, 4.w),
          ),
        ],
      ),
      child: Row(
        children: [
          if (showBack)
            IconButton(
              tooltip: '뒤로 가기',
              onPressed: () => Navigator.of(context).maybePop(),
              icon: Icon(Icons.arrow_back_ios_new_rounded,
                  size: 20.w, color: icon),
            ),
          const Spacer(),
          if (onSettings != null)
            IconButton(
              tooltip: '설정',
              onPressed: onSettings,
              icon: Icon(Icons.settings_outlined, color: icon),
            )
          else
            SizedBox(height: 48.w),
        ],
      ),
    );
  }
}

/// [이야기 쓰기] [프로필 수정] + 바로가기 칩
/// 내 레코드 바로가기: [이야기 쓰기] 위 카드 한 장에 친구 찾기 · 음악 컬렉션 · 친구 목록 (칸 사이 얇은 선)
///
/// 채팅은 하단 탭에 있어서 따로 두지 않는다. (여기서 열면 레코드 위에 채팅 화면이 한 겹 더 쌓인다)
class _Actions extends StatelessWidget {
  const _Actions({
    required this.onAddFriends,
    required this.onMusic,
    required this.onFavorites,
  });

  final VoidCallback onAddFriends;
  final VoidCallback onMusic;
  final VoidCallback onFavorites;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shortcuts = <(String, IconData, VoidCallback)>[
      ('친구 찾기', Icons.person_add_alt_1_outlined, onAddFriends),
      ('음악 컬렉션', Icons.library_music_outlined, onMusic),
      ('친구 목록', Icons.people_outline_rounded, onFavorites),
    ];
    // 검정 레코드 영역 안: 살짝 밝은 카드에 흰 아이콘·글자
    final w = c.onInverseSurface;
    return Material(
      color: w.withValues(alpha: 0.06),
      borderRadius: AppRadius.borderL,
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          children: [
            for (var i = 0; i < shortcuts.length; i++) ...[
              // 칸 사이 얇은 선
              if (i > 0)
                VerticalDivider(
                  width: 1,
                  thickness: 1,
                  indent: 20.w,
                  endIndent: 20.w,
                  color: w.withValues(alpha: 0.1),
                ),
              Expanded(
                child: InkWell(
                  onTap: shortcuts[i].$3,
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 14.w),
                    child: Column(
                      children: [
                        Icon(shortcuts[i].$2, size: 22.w, color: w),
                        SizedBox(height: 6.w),
                        Text(
                          shortcuts[i].$1,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textStyles.labelMedium
                              ?.copyWith(fontSize: 12.5.sp, color: w),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.trailing});

  final String title;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(16.w, 28.w, 16.w, 12.w),
      sliver: SliverToBoxAdapter(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(child: Text(title, style: context.textStyles.titleLarge)),
            Text(trailing, style: context.textStyles.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _EmptyTimeline extends StatelessWidget {
  const _EmptyTimeline({required this.isMine});

  final bool isMine;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: AppRadius.borderL,
      ),
      child: Column(
        children: [
          Icon(Icons.edit_note_rounded,
              size: 32.w, color: context.colors.textTertiary),
          SizedBox(height: AppSpacing.s),
          Text('아직 남긴 이야기가 없어요', style: context.textStyles.titleMedium),
          SizedBox(height: 2.w),
          if (isMine)
            Text('첫 이야기가 레코드의 첫 트랙이 돼요', style: context.textStyles.bodySmall),
        ],
      ),
    );
  }
}

/// 위쪽 끝에서는 튕기지 않고 멈추고, 아래쪽 끝은 iOS처럼 튕긴다.
class _TopClampedScrollPhysics extends BouncingScrollPhysics {
  const _TopClampedScrollPhysics({super.parent});

  @override
  _TopClampedScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      _TopClampedScrollPhysics(parent: buildParent(ancestor));

  @override
  double applyBoundaryConditions(ScrollMetrics position, double value) {
    // 맨 위보다 더 올라가려는 만큼은 막는다.
    if (value < position.pixels &&
        position.pixels <= position.minScrollExtent) {
      return value - position.pixels;
    }
    if (value < position.minScrollExtent &&
        position.minScrollExtent < position.pixels) {
      return value - position.minScrollExtent;
    }
    return super.applyBoundaryConditions(position, value);
  }
}
