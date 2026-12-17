import 'package:music_is_life/presentation/core/controllers/safety_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/routing/app_routes.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';
import 'package:music_is_life/presentation/core/widgets/app_snackbar.dart';
import 'package:music_is_life/presentation/core/utils/story_stats.dart';
import 'package:music_is_life/presentation/core/controllers/friends_controller.dart';
import 'package:music_is_life/domain/models/chat.dart';
import 'package:music_is_life/presentation/messenger/controllers/messenger_controller.dart';
import 'package:music_is_life/presentation/messenger/utils/chat_time.dart';
import 'package:music_is_life/presentation/messenger/widgets/chat_bubble_screen.dart';
import 'package:music_is_life/presentation/messenger/widgets/room_swipe_action.dart';
import 'package:music_is_life/presentation/music/widgets/track_player_sheet.dart';
import 'package:music_is_life/domain/models/user_profile.dart';

/// 채팅 탭: 친구들의 인생곡 · 채팅방 목록
///
/// 하단 탭으로도, 마이페이지의 [메시지] 바로가기(새 화면)로도 열린다.
class MessengerFragment extends StatelessWidget {
  const MessengerFragment({super.key});

  @override
  Widget build(BuildContext context) {
    // 마이페이지에서 새 화면으로 열었을 때만 뒤로 가기 버튼이 필요하다.
    final canPop = Navigator.of(context).canPop();
    return Theme(
      data: AppTheme.light,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Builder(
          builder: (context) => Scaffold(
            body: SafeArea(
              // 채팅방 줄을 밀어 버튼을 열면, 다른 줄은 닫히고 스크롤하면 모두 닫힌다.
              // 제목과 새 채팅방 만들기 버튼은 스크롤해도 위에 남는다.
              child: StickyHeader(
                header: _Header(canPop: canPop),
                child: const SlidableAutoCloseBehavior(
                  child: CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(child: _FriendsLifeSongs()),
                      SliverToBoxAdapter(child: _RoomFilter()),
                      _RoomList(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.canPop});

  final bool canPop;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.fromLTRB(canPop ? 4 : 16, 12, 12, 0),
      child: Row(
        children: [
          if (canPop)
            IconButton(
              tooltip: '뒤로 가기',
              onPressed: () => Navigator.of(context).maybePop(),
              icon: Icon(Icons.arrow_back_ios_new_rounded,
                  size: 20, color: c.textPrimary),
            ),
          Expanded(child: Text('채팅', style: context.textStyles.headlineMedium)),
          IconButton.filled(
            tooltip: '새 채팅방 만들기',
            onPressed: () => Get.toNamed(Routes.createChat),
            style: IconButton.styleFrom(
              backgroundColor: c.textPrimary,
              foregroundColor: c.surface,
              fixedSize: const Size(44, 44),
            ),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}

/// 친구(서로 팔로우)들의 나의 인생곡: 누르면 그 곡을 재생한다.
class _FriendsLifeSongs extends StatelessWidget {
  const _FriendsLifeSongs();

  @override
  Widget build(BuildContext context) {
    final friends = Get.find<FriendsController>();
    return Obx(() {
      final withSong = Get.find<SafetyController>()
          .hideBlocked(friends.friendProfiles, (p) => p.uid)
          .where((p) => p.track != null)
          .toList();
      if (withSong.isEmpty) return const SizedBox(height: AppSpacing.s);
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                '친구들의 인생곡',
                style: context.textStyles.labelLarge?.copyWith(
                  fontSize: 13,
                  color: context.colors.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 104,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: withSong.length,
                separatorBuilder: (_, __) => const SizedBox(width: 14),
                itemBuilder: (context, index) =>
                    FriendSongBubble(profile: withSong[index]),
              ),
            ),
          ],
        ),
      );
    });
  }
}

/// 친구 한 명: 인생곡 앨범을 그 곡 색의 고리로 두르고, 아래에 이름과 곡 이름
class FriendSongBubble extends StatelessWidget {
  const FriendSongBubble({super.key, required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final track = profile.track!;
    final t = context.textStyles;
    final cover = networkImageOrNull(track.imageUrl);
    return Semantics(
      button: true,
      label: '${profile.userName}님의 인생곡 ${track.name} 듣기',
      child: InkWell(
        borderRadius: AppRadius.borderL,
        onTap: () => playTrackPreview(
          context,
          title: track.name,
          artist: track.artistsName,
          cover: cover,
        ),
        child: SizedBox(
          width: 64,
          child: Column(
            children: [
              Container(
                width: 62,
                height: 62,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: spectrumColorForKey(track.imageUrl), width: 3),
                ),
                child: ClipOval(
                    child: AlbumArt(image: cover, size: 50, radius: 0)),
              ),
              const SizedBox(height: 6),
              NameWithRecordBadge(
                name: profile.userName,
                title: profile.recordTitle(DateTime.now()),
                style: t.labelSmall?.copyWith(fontWeight: FontWeight.w500),
              ),
              Text('♪ ${track.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.labelSmall?.copyWith(
                      fontSize: 10,
                      fontWeight: FontWeight.w400,
                      color: context.colors.textTertiary)),
            ],
          ),
        ),
      ),
    );
  }
}

/// 채팅방 목록 탭: [전체 | 안 읽음 N]
///
/// 순서는 그대로 두고(최근 순) 안 읽은 방만 모아 볼 수 있게 한다.
/// 안 읽은 방을 맨 위로 올리면 읽는 순간 방이 아래로 튀어서, 정렬 대신 탭으로 나눴다.
class _RoomFilter extends StatelessWidget {
  const _RoomFilter();

  @override
  Widget build(BuildContext context) {
    final messenger = Get.find<MessengerController>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Obx(() {
          final count = Get.find<SafetyController>()
              .hideBlocked(messenger.rooms, (r) => r.peerOf(messenger.uid))
              .where((r) => r.unreadFor(messenger.uid) > 0)
              .length;
          return PillSegmentedControl(
            labels: ['전체', count > 0 ? '안 읽음 $count' : '안 읽음'],
            selectedIndex: messenger.unreadOnly.value ? 1 : 0,
            onChanged: (i) => messenger.unreadOnly.value = i == 1,
          );
        }),
      ),
    );
  }
}

class _NoUnreadRooms extends StatelessWidget {
  const _NoUnreadRooms();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.mark_chat_read_outlined,
              size: 36, color: context.colors.textTertiary),
          const SizedBox(height: AppSpacing.s),
          Text('안 읽은 메시지가 없어요.', style: context.textStyles.titleMedium),
        ],
      ),
    );
  }
}

class _RoomList extends StatelessWidget {
  const _RoomList();

  @override
  Widget build(BuildContext context) {
    final messenger = Get.find<MessengerController>();
    final miniPlayer = MiniPlayerInset.of(context);
    return Obx(() {
      // 차단한 사람과의 1:1 대화방은 목록에서 뺀다.
      final rooms = Get.find<SafetyController>()
          .hideBlocked(messenger.visibleRooms, (r) => r.peerOf(messenger.uid));
      if (rooms.isEmpty) {
        return SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: EdgeInsets.only(bottom: miniPlayer),
            child: messenger.unreadOnly.value && messenger.rooms.isNotEmpty
                ? const _NoUnreadRooms()
                : const _EmptyRooms(),
          ),
        );
      }
      return SliverPadding(
        padding: EdgeInsets.fromLTRB(16, 10, 16, 24 + miniPlayer),
        sliver: DecoratedSliver(
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(22),
          ),
          sliver: SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            sliver: SliverList.separated(
              itemCount: rooms.length,
              separatorBuilder: (_, __) =>
                  Divider(height: 1, color: context.colors.background),
              itemBuilder: (context, index) => ChatRoomTile(
                  key: ValueKey(rooms[index].id), room: rooms[index]),
            ),
          ),
        ),
      );
    });
  }
}

/// 채팅방 한 줄: 상대 멤버의 인생곡 앨범 · 방 이름 · 인원 · 멤버(또는 안 읽은 마지막 메시지) · 시간 · 안 읽은 수
///
/// 왼쪽으로 밀면 즐겨찾기·삭제 버튼이 나온다.
class ChatRoomTile extends StatelessWidget {
  const ChatRoomTile({super.key, required this.room});

  final ChatRoom room;

  @override
  Widget build(BuildContext context) {
    final messenger = Get.find<MessengerController>();
    final c = context.colors;
    final t = context.textStyles;
    final others = room.memberUids.where((u) => u != messenger.uid).toList();
    final liked = room.isLikedBy(messenger.uid);
    final unread = room.unreadFor(messenger.uid);
    final last = room.lastMessage;

    Future<void> toggleLike() async {
      final result = await messenger.toggleLike(room);
      if (result case Failed(:final failure) when context.mounted) {
        showErrorSnackBar(context, failure.message);
      }
    }

    Future<void> hide() async {
      if (!await confirmHideRoom(context)) return;
      final result = await messenger.hide(room);
      if (result case Failed(:final failure) when context.mounted) {
        showErrorSnackBar(context, failure.message);
      }
    }

    // 왼쪽으로 밀면 글자 없는 둥근 즐겨찾기·삭제 버튼이 오른쪽 끝에 붙어서 나온다. (iOS 26 목록 방식)
    // 한 번에 한 줄만 열린다. (SlidableAutoCloseBehavior)
    const gap = 8.0;
    const paneWidth = RoomSwipeAction.size * 2 + gap * 3;
    return LayoutBuilder(
      builder: (context, constraints) => Slidable(
        groupTag: 'chat-rooms',
        endActionPane: ActionPane(
          motion: const BehindMotion(),
          // 화면 너비와 상관없이 버튼 두 개 + 간격만큼만 열린다.
          extentRatio: (paneWidth / constraints.maxWidth).clamp(0.0, 1.0),
          children: [
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  RoomSwipeAction(
                    key: ValueKey('like-${room.id}'),
                    label: liked ? '즐겨찾기 해제' : '즐겨찾기',
                    icon:
                        liked ? Icons.star_outline_rounded : Icons.star_rounded,
                    color: c.gold,
                    foreground: c.textPrimary,
                    onPressed: toggleLike,
                  ),
                  const SizedBox(width: gap),
                  RoomSwipeAction(
                    key: ValueKey('hide-${room.id}'),
                    order: 1,
                    label: '삭제',
                    icon: Icons.delete_outline_rounded,
                    color: c.danger,
                    foreground: Colors.white,
                    onPressed: hide,
                  ),
                  const SizedBox(width: gap / 2),
                ],
              ),
            ),
          ],
        ),
        // 화면 읽기 사용자는 밀 수 없으니 같은 동작을 사용자 지정 동작으로 준다.
        child: Semantics(
          customSemanticsActions: {
            CustomSemanticsAction(label: liked ? '즐겨찾기 해제' : '즐겨찾기'):
                toggleLike,
            const CustomSemanticsAction(label: '삭제'): hide,
          },
          child: Builder(
            builder: (context) => Material(
              color: c.surface,
              child: InkWell(
                onTap: () {
                  // 버튼이 열려 있으면 들어가지 않고 닫기만 한다.
                  final slidable = Slidable.of(context);
                  if (slidable != null && slidable.ratio != 0) {
                    slidable.close();
                    return;
                  }
                  Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => ChatBubbleScreen(room: room)),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      // 채팅방 사진 대신 상대 멤버의 프로필 앨범을 보여준다. (개인 사진은 쓰지 않는다)
                      StreamBuilder<UserProfile?>(
                        stream: others.isEmpty
                            ? null
                            : messenger.watchSender(others.first),
                        builder: (context, snapshot) => AlbumArt(
                          image: networkImageOrNull(
                              snapshot.data?.avatarTrack?.imageUrl),
                          size: 50,
                          radius: 14,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.m),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    room.name.isEmpty ? '이름 없는 채팅방' : room.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: t.titleMedium,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text('${room.memberUids.length}',
                                    style: t.labelMedium
                                        ?.copyWith(color: c.textTertiary)),
                                if (liked) ...[
                                  const SizedBox(width: 4),
                                  Icon(Icons.star_rounded,
                                      size: 15,
                                      color: c.gold,
                                      semanticLabel: '즐겨찾기'),
                                ],
                              ],
                            ),
                            // 안 읽은 메시지가 있으면 마지막 메시지를 진하게, 없으면 멤버 이름 요약
                            if (unread > 0 && last != null)
                              Text(
                                last.text,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.bodySmall?.copyWith(
                                    color: c.textPrimary,
                                    fontWeight: FontWeight.w700),
                              )
                            else
                              Text(
                                room.memberSummary,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.bodySmall,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s),
                      // 보낸 시간과 안 읽은 메시지 수
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            last == null
                                ? ''
                                : formatRoomTime(last.sentAt, DateTime.now()),
                            style:
                                t.labelSmall?.copyWith(color: c.textTertiary),
                          ),
                          const SizedBox(height: 6),
                          if (unread > 0)
                            Container(
                              constraints: const BoxConstraints(minWidth: 20),
                              height: 20,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 6),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: c.accent,
                                borderRadius: AppRadius.borderFull,
                              ),
                              child: Text(
                                unread > 99 ? '99+' : '$unread',
                                semanticsLabel: '안 읽은 메시지 $unread개',
                                style: t.labelSmall?.copyWith(
                                    color: c.onAccent,
                                    fontWeight: FontWeight.w800),
                              ),
                            )
                          else
                            const SizedBox(height: 20),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyRooms extends StatelessWidget {
  const _EmptyRooms();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.forum_outlined,
              size: 36, color: context.colors.textTertiary),
          const SizedBox(height: AppSpacing.s),
          Text('아직 채팅방이 없어요.', style: context.textStyles.titleMedium),
          const SizedBox(height: 2),
          Text('오른쪽 위 + 버튼으로 친구와 대화를 시작해 보세요.',
              textAlign: TextAlign.center, style: context.textStyles.bodySmall),
        ],
      ),
    );
  }
}

/// 채팅방을 내 목록에서 지울지 묻는다. [삭제]를 누르면 true.
Future<bool> confirmHideRoom(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) {
      final c = context.colors;
      final t = context.textStyles;
      return AlertDialog(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderXxl),
        title: Text('채팅방을 삭제할까요?', style: t.titleLarge),
        content: Text(
          '내 목록과 지금까지의 대화가 나에게서만 사라져요.\n새 메시지가 오면 다시 나타나요.',
          style: t.bodyMedium?.copyWith(color: c.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('취소', style: TextStyle(color: c.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('삭제',
                style: TextStyle(color: c.danger, fontWeight: FontWeight.w700)),
          ),
        ],
      );
    },
  );
  return ok == true;
}
