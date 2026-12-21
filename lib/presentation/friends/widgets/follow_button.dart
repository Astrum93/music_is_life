import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/app_snackbar.dart';
import 'package:music_is_life/presentation/core/controllers/friends_controller.dart';

/// 팔로우 버튼 (이야기 카드, 친구 찾기·친구 목록 등)
///
/// 나와의 관계에 따라 팔로우 · 맞팔로우 · 팔로잉 · 친구(서로 팔로우)로 보인다.
class FollowButton extends StatelessWidget {
  const FollowButton({super.key, required this.uid, this.onImage = false});

  final String uid;

  /// 앨범 이미지 위에 올릴 때 true: 흰 테두리 버튼으로 그린다.
  final bool onImage;

  @override
  Widget build(BuildContext context) {
    final friends = Get.find<FriendsController>();
    final c = context.colors;
    return Obx(() {
      final following = friends.isFollowing(uid);
      final (Color background, Color foreground, BorderSide side) =
          switch ((onImage, following)) {
        (true, false) => (
            Colors.transparent,
            Colors.white,
            const BorderSide(color: Color(0x80FFFFFF)),
          ),
        // 팔로잉은 울림과 같은 초록을 살짝 입혀 팔로우 전과 구분한다.
        (true, true) => (
            c.resonance.withValues(alpha: 0.28),
            Colors.white,
            BorderSide(color: c.resonance.withValues(alpha: 0.8)),
          ),
        // 밝은 바탕에서는 아래 울림 버튼(안 눌렀을 때)과 같은 회색 테두리·글자로 맞춘다.
        (false, false) => (
            Colors.transparent,
            c.textTertiary,
            BorderSide(color: c.border, width: 1.2),
          ),
        (false, true) => (
            c.resonance.withValues(alpha: 0.14),
            c.resonanceIcon,
            BorderSide(color: c.resonance.withValues(alpha: 0.7)),
          ),
      };
      return TextButton(
        onPressed: () async {
          final result = await friends.toggleFollow(uid);
          if (result case Failed(:final failure) when context.mounted) {
            showErrorSnackBar(context, failure.message);
          }
        },
        style: TextButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          minimumSize: Size(0, 32.w),
          padding: EdgeInsets.symmetric(horizontal: 12.w),
          tapTargetSize: MaterialTapTargetSize.padded,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.borderS,
            side: side,
          ),
          textStyle: context.textStyles.labelLarge?.copyWith(fontSize: 13.sp),
        ),
        child: Text(friends.followLabelOf(uid)),
      );
    });
  }
}
