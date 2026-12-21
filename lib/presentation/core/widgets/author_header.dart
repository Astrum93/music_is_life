import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/album_art.dart';
import 'package:music_is_life/presentation/core/widgets/format.dart';
import 'package:music_is_life/presentation/core/widgets/record_title.dart';

/// 이야기 카드 위의 작성자 줄: 앨범 아바타, 이름, 레코드 칭호 배지, "142번째 이야기 · D+530"
class AuthorHeader extends StatelessWidget {
  const AuthorHeader({
    super.key,
    required this.name,
    required this.avatar,
    required this.storyIndex,
    required this.dayCount,
    this.title,
    this.trailing,
    this.onTap,
    this.onImage = false,
  });

  final String name;

  /// 작성자의 인생곡 앨범
  final ImageProvider? avatar;

  /// 이 이야기가 작성자의 몇 번째 기록인지
  final int storyIndex;

  /// 작성자의 가입일부터 지난 날
  final int dayCount;

  /// 작성자의 이번 Vol 레코드 칭호 (이름 오른쪽 배지)
  final RecordTitle? title;

  /// 오른쪽 끝 (팔로우 버튼 등)
  final Widget? trailing;

  final VoidCallback? onTap;

  /// 앨범 이미지 위에 올릴 때 true: 글자를 흰색으로 그린다.
  final bool onImage;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final primary = onImage ? Colors.white : c.textPrimary;
    final secondary =
        onImage ? Colors.white.withValues(alpha: 0.8) : c.textSecondary;

    final content = Row(
      children: [
        AlbumArt(image: avatar, size: 38.w, radius: 11.w),
        SizedBox(width: AppSpacing.s + 2.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              NameWithRecordBadge(
                name: name,
                title: title,
                style: t.titleMedium?.copyWith(fontSize: 14.sp, color: primary),
                onDark: onImage ? true : null,
              ),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${formatCount(storyIndex)}번째 이야기',
                      style: TextStyle(
                          color: primary, fontWeight: FontWeight.w700),
                    ),
                    TextSpan(text: ' · ${formatDayCount(dayCount)}'),
                  ],
                ),
                style: t.labelMedium
                    ?.copyWith(color: secondary, fontWeight: FontWeight.w400),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[
          SizedBox(width: AppSpacing.s),
          trailing!,
        ],
      ],
    );

    if (onTap == null) return content;
    return InkWell(
        onTap: onTap, borderRadius: AppRadius.borderM, child: content);
  }
}
