import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/presentation/core/controllers/friends_controller.dart';
import 'package:music_is_life/presentation/core/controllers/safety_controller.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/album_art.dart';
import 'package:music_is_life/presentation/core/widgets/app_snackbar.dart';
import 'package:music_is_life/presentation/core/widgets/empty_notice.dart';
import 'package:music_is_life/presentation/core/widgets/screen_top_bar.dart';

/// 설정 > 차단한 사용자: 최근에 차단한 사람부터, 차단한 날과 [차단 해제]
class BlockedUsersScreen extends StatefulWidget {
  const BlockedUsersScreen({super.key});

  @override
  State<BlockedUsersScreen> createState() => _BlockedUsersScreenState();
}

class _BlockedUsersScreenState extends State<BlockedUsersScreen> {
  SafetyController get _safety => Get.find<SafetyController>();

  /// 차단한 사람의 프로필 (이름·앨범)
  final _profiles = <String, UserProfile>{};

  /// 한 번 읽어 본 uid. 탈퇴해 프로필이 없는 사람을 계속 다시 읽지 않도록 성공·실패와 상관없이 남긴다.
  final _requested = <String>{};

  void _loadMissing(Iterable<String> uids) {
    final missing = [
      for (final u in uids)
        if (_requested.add(u)) u
    ];
    if (missing.isEmpty) return;
    Get.find<FriendsController>().profilesOf(missing).then((list) {
      if (!mounted) return;
      setState(() {
        for (final p in list) {
          _profiles[p.uid] = p;
        }
      });
    });
  }

  Future<void> _unblock(String uid, String name) async {
    final result = await _safety.unblock(uid);
    if (!mounted) return;
    switch (result) {
      case Success():
        showDoneSnackBar(context, '$name님 차단을 풀었어요');
      case Failed(:final failure):
        showErrorSnackBar(context, failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.light,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Builder(builder: (context) {
          final c = context.colors;
          final t = context.textStyles;
          return Scaffold(
            body: SafeArea(
              child: Obx(() {
                final entries = _safety.blocked.entries.toList()
                  ..sort((a, b) => b.value.compareTo(a.value));
                _loadMissing(entries.map((e) => e.key));
                return ListView(
                  padding: EdgeInsets.only(bottom: AppSpacing.xxl),
                  children: [
                    const ScreenTopBar(title: '차단한 사용자'),
                    if (entries.isEmpty)
                      Padding(
                        padding: EdgeInsets.only(top: 80.w),
                        child: const EmptyNotice(
                          icon: Icons.block_rounded,
                          title: '차단한 사용자가 없어요',
                          body: '이야기나 프로필의 ⋯에서 차단할 수 있어요',
                        ),
                      )
                    else ...[
                      Padding(
                        padding: EdgeInsets.fromLTRB(20.w, 8.w, 20.w, 12.w),
                        child: Text('차단한 사람의 이야기·레코드·채팅은 내게 보이지 않아요',
                            style:
                                t.bodySmall?.copyWith(color: c.textSecondary)),
                      ),
                      Container(
                        margin: EdgeInsets.symmetric(horizontal: 16.w),
                        decoration: BoxDecoration(
                            color: c.surface, borderRadius: AppRadius.borderL),
                        child: Column(
                          children: [
                            for (final (i, e) in entries.indexed) ...[
                              if (i > 0)
                                Divider(
                                    height: 1.w,
                                    indent: 16.w,
                                    endIndent: 16.w,
                                    color: c.border),
                              _BlockedRow(
                                profile: _profiles[e.key],
                                blockedAt: e.value,
                                onUnblock: (name) => _unblock(e.key, name),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                );
              }),
            ),
          );
        }),
      ),
    );
  }
}

class _BlockedRow extends StatelessWidget {
  const _BlockedRow({
    required this.profile,
    required this.blockedAt,
    required this.onUnblock,
  });

  /// 아직 못 읽었거나 탈퇴한 사람이면 null
  final UserProfile? profile;
  final DateTime blockedAt;
  final void Function(String name) onUnblock;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final name = profile?.userName ?? '알 수 없는 사용자';
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 12.w, 12.w, 12.w),
      child: Row(
        children: [
          AlbumArt(
              image: networkImageOrNull(profile?.avatarTrack?.imageUrl),
              size: 42.w),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.titleMedium?.copyWith(fontSize: 15.sp)),
                Text('${blockedAt.month}월 ${blockedAt.day}일 차단',
                    style: t.bodySmall?.copyWith(color: c.textSecondary)),
              ],
            ),
          ),
          OutlinedButton(
            onPressed: () => onUnblock(name),
            style: OutlinedButton.styleFrom(
              visualDensity: VisualDensity.compact,
              side: BorderSide(color: c.border),
              foregroundColor: c.textPrimary,
            ),
            child: const Text('차단 해제'),
          ),
        ],
      ),
    );
  }
}
