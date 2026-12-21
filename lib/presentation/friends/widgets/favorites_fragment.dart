import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:music_is_life/presentation/core/controllers/safety_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:music_is_life/presentation/core/utils/story_stats.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';
import 'package:music_is_life/presentation/core/controllers/friends_controller.dart';
import 'package:music_is_life/presentation/friends/widgets/follow_button.dart';
import 'package:music_is_life/domain/models/friend_relations.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/presentation/my_page/widgets/mini_profile_sheet.dart';

/// 친구 목록: [친구 N | 팔로잉 N | 팔로워 N] (친구 = 서로 팔로우)
///
/// 예전에는 팔로워·팔로잉 화면이 거의 같은 코드로 따로 있었고,
/// 항목마다 users 문서를 하나씩 따로 읽었다.
/// [uid]를 주면 그 사용자의 팔로잉·팔로워를 보여 준다. (미니 프로필의 숫자에서 연다)
class FavoritesFragment extends StatefulWidget {
  const FavoritesFragment(
      {super.key, this.uid, this.userName, this.initialTab = 0});

  /// 볼 사용자. null이면 나.
  final String? uid;

  /// 볼 사용자의 이름 (제목 "○○님의 친구 목록")
  final String? userName;

  /// 처음 열 탭: [friendsTab] · [followingTab] · [followersTab]
  final int initialTab;

  static const friendsTab = 0;
  static const followingTab = 1;
  static const followersTab = 2;

  @override
  State<FavoritesFragment> createState() => _FavoritesFragmentState();
}

class _FavoritesFragmentState extends State<FavoritesFragment> {
  late var _tab = widget.initialTab;

  FriendsController get _friends => Get.find<FriendsController>();

  bool get _isMine => widget.uid == null || widget.uid == _friends.uid;

  // 다른 사람의 목록: 관계는 실시간으로 받고, 프로필은 탭·목록이 바뀔 때만 다시 읽는다.
  late final Stream<FriendRelations> _otherRelations =
      _friends.watchRelationsOf(widget.uid ?? '');
  String _loadedKey = '';
  Future<List<UserProfile>> _otherPeople = Future.value(const []);

  Future<List<UserProfile>> _peopleOf(List<String> uids) {
    final key = '$_tab:${uids.join(',')}';
    if (key != _loadedKey) {
      _loadedKey = key;
      _otherPeople = _friends.profilesOf(uids);
    }
    return _otherPeople;
  }

  List<String> _uidsOf(FriendRelations r) => switch (_tab) {
        FavoritesFragment.friendsTab => r.friends,
        FavoritesFragment.followingTab => r.following,
        _ => r.followers,
      };

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.light,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Builder(
          builder: (context) => Scaffold(
            body: SafeArea(
              child: _isMine
                  ? Obx(() => _list(
                        context,
                        relations: _friends.relations.value,
                        people: switch (_tab) {
                          FavoritesFragment.friendsTab =>
                            _friends.friendProfiles,
                          FavoritesFragment.followingTab =>
                            _friends.followingProfiles,
                          _ => _friends.followerProfiles,
                        }
                            .toList(),
                      ))
                  : StreamBuilder<FriendRelations>(
                      stream: _otherRelations,
                      builder: (context, snapshot) {
                        final relations =
                            snapshot.data ?? FriendRelations.empty;
                        return FutureBuilder<List<UserProfile>>(
                          future: _peopleOf(_uidsOf(relations)),
                          builder: (context, people) => _list(
                            context,
                            relations: relations,
                            people: people.data ?? const [],
                          ),
                        );
                      },
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _list(
    BuildContext context, {
    required FriendRelations relations,
    required List<UserProfile> people,
  }) {
    final c = context.colors;
    final friends = _friends;
    final isMine = _isMine;
    // 내가 차단한 사람은 팔로잉·팔로워 목록에도 보이지 않는다.
    people = Get.find<SafetyController>().hideBlocked(people, (p) => p.uid);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ScreenTopBar(
            title: isMine ? '친구 목록' : '${widget.userName ?? ''}님의 친구 목록'),
        Padding(
          padding: EdgeInsets.fromLTRB(16.w, 4.w, 16.w, 0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: PillSegmentedControl(
              labels: [
                '친구 ${formatCount(relations.friends.length)}',
                '팔로잉 ${formatCount(relations.following.length)}',
                '팔로워 ${formatCount(relations.followers.length)}',
              ],
              selectedIndex: _tab,
              onChanged: (i) => setState(() => _tab = i),
            ),
          ),
        ),
        Expanded(
          child: people.isEmpty
              ? ListView(children: [
                  EmptyNotice(
                    icon: Icons.people_outline_rounded,
                    title: switch (_tab) {
                      FavoritesFragment.friendsTab => '아직 서로 팔로우한 친구가 없어요',
                      FavoritesFragment.followingTab => '아직 팔로우한 사람이 없어요',
                      _ => isMine ? '아직 나를 팔로우한 사람이 없어요' : '아직 팔로워가 없어요',
                    },
                    body: !isMine
                        ? ''
                        : switch (_tab) {
                            FavoritesFragment.friendsTab =>
                              '나를 팔로우한 사람을 맞팔로우하면 친구가 돼요',
                            FavoritesFragment.followingTab =>
                              '검색이나 친구 찾기에서 마음에 드는 사람을 팔로우해 보세요',
                            _ => '이야기를 남기면 같은 노래를 좋아하는 사람이 찾아와요',
                          },
                  ),
                ])
              : ListView(
                  padding: EdgeInsets.fromLTRB(16.w, 14.w, 16.w, 32.w),
                  children: [
                    Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.w),
                      decoration: BoxDecoration(
                          color: c.surface,
                          borderRadius: BorderRadius.circular(22.w)),
                      child: Column(
                        children: [
                          for (var i = 0; i < people.length; i++) ...[
                            if (i > 0)
                              Divider(height: 1.w, color: c.background),
                            FollowRow(
                                profile: people[i],
                                isMe: people[i].uid == friends.uid),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// 친구·팔로잉·팔로워 한 줄: 인생곡 앨범 · 이름 · 인생곡 · [팔로우]
///
/// 누르면 미니 프로필이 열린다.
class FollowRow extends StatelessWidget {
  const FollowRow({super.key, required this.profile, this.isMe = false});

  final UserProfile profile;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final t = context.textStyles;
    final track = profile.track;
    return InkWell(
      onTap: () => showMiniProfile(context, profile),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 10.w),
        child: Row(
          children: [
            AlbumArt(
                image: networkImageOrNull(profile.avatarTrack?.imageUrl),
                size: 48.w,
                radius: 13.w),
            SizedBox(width: AppSpacing.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NameWithRecordBadge(
                    name: profile.userName,
                    title: profile.recordTitle(DateTime.now()),
                    style: t.titleMedium,
                  ),
                  Text(
                    track == null
                        ? '인생곡을 아직 정하지 않았어요'
                        : '♪ ${track.name} · ${track.artistsName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.labelMedium?.copyWith(fontWeight: FontWeight.w400),
                  ),
                ],
              ),
            ),
            if (!isMe) ...[
              SizedBox(width: AppSpacing.s),
              FollowButton(uid: profile.uid),
            ],
          ],
        ),
      ),
    );
  }
}
