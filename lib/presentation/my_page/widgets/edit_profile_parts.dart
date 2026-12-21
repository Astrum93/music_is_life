import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';

// 프로필 수정 화면과 그 바텀 시트들이 같이 쓰는 조각

/// 섹션 제목: 한글 제목 + 작은 회색 영문 · 오른쪽 동작/상태
class ProfileSectionHeader extends StatelessWidget {
  const ProfileSectionHeader(
      {super.key,
      required this.title,
      required this.tag,
      required this.trailing});

  final String title;
  final String tag;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 4.w),
      child: Row(
        children: [
          // 한글 제목과 영문은 글자 바닥선을 맞춘다.
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Semantics(header: true, child: Text(title, style: t.titleMedium)),
              SizedBox(width: 6.w),
              ExcludeSemantics(
                child: Text(tag,
                    style: AppTypography.display(
                        size: 11.w,
                        weight: FontWeight.w700,
                        color: c.textTertiary)),
              ),
            ],
          ),
          const Spacer(),
          trailing,
        ],
      ),
    );
  }
}

/// 섹션 제목 오른쪽의 보라색 글자 버튼 (바꾸기·정하기)
class ProfileHeaderAction extends StatelessWidget {
  const ProfileHeaderAction(
      {super.key,
      required this.label,
      required this.semanticLabel,
      required this.onPressed});

  final String label;
  final String semanticLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: c.accentText,
        textStyle: t.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        padding: EdgeInsets.symmetric(horizontal: 4.w),
        minimumSize: Size(0, 32.w),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      // 화면 읽기 프로그램에는 무엇을 바꾸는지까지 읽어 준다.
      child: Text(label, semanticsLabel: semanticLabel),
    );
  }
}

/// 시트 오른쪽 위 동그란 체크: 바탕 없이 테두리·아이콘 색만 바뀐다.
/// 바꾼 것이 있으면 초록(success)으로 켜지고, 없으면 회색으로 꺼진다.
class SheetCheckButton extends StatelessWidget {
  const SheetCheckButton(
      {super.key, required this.onPressed, this.tooltip = '이 앨범으로 하기'});

  final VoidCallback? onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final active = onPressed != null;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        fixedSize: Size.square(40.w),
        foregroundColor: c.success,
        disabledForegroundColor: c.textTertiary,
        shape: CircleBorder(
            side: BorderSide(
                color: active ? c.success : c.border,
                width: active ? 1.6.w : 1.2.w)),
      ),
      icon: Icon(Icons.check_rounded, size: 22.w),
    );
  }
}
