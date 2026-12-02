import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/format.dart';

/// 이야기 아래 반응 줄: #해시태그 ··· 방명록 · (울림) 1.2k · 내 일기장에 담기
///
/// 하트 대신 "울림" 하나만 둔다. 이야기와 노래가 마음에 울렸다는 뜻으로,
/// 동그란 유리 버튼(소리 파동 아이콘)과 그 오른쪽의 숫자로 보여 준다.
class ReactionBar extends StatelessWidget {
  const ReactionBar({
    super.key,
    required this.resonanceCount,
    required this.resonated,
    required this.onResonance,
    this.hashTags = const [],
    this.guestbookCount,
    this.onGuestbook,
    this.saved,
    this.onSave,
    this.onImage = false,
  });

  final int resonanceCount;

  /// 내가 이미 울림을 눌렀는지
  final bool resonated;
  final VoidCallback? onResonance;

  /// 줄 왼쪽에 보여 줄 해시태그. 빈 태그는 빼고, 넘치면 말줄임으로 자른다.
  final List<String> hashTags;

  /// 방명록 글 수. null이면 방명록 버튼을 숨긴다.
  final int? guestbookCount;
  final VoidCallback? onGuestbook;

  /// 내 일기장에 담았는지. null이면 담기 버튼을 숨긴다.
  final bool? saved;
  final VoidCallback? onSave;

  /// 앨범 이미지 위에 올릴 때 true (라운지 몰입형 카드)
  final bool onImage;

  @override
  Widget build(BuildContext context) {
    final iconColor = onImage ? Colors.white : context.colors.textPrimary;
    final tags = [
      for (final tag in hashTags)
        if (tag.trim().isNotEmpty) '#${tag.trim()}',
    ].join(' ');
    // 해시태그는 왼쪽에서 남는 폭을 모두 쓰고, 울림은 오른쪽 끝에 붙는다. (spaceBetween처럼)
    // 오른쪽 버튼 묶음은 줄 폭의 75%까지만 써서, 아주 좁거나 글자가 크면 울림 숫자가 줄어들고 넘치지 않는다.
    return LayoutBuilder(
      builder: (context, constraints) => Row(
        children: [
          Expanded(
            child: tags.isEmpty
                ? const SizedBox.shrink()
                : Text(
                    tags,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textStyles.bodySmall?.copyWith(
                      color: onImage
                          ? Colors.white.withValues(alpha: 0.8)
                          : context.colors.textSecondary,
                    ),
                  ),
          ),
          const SizedBox(width: AppSpacing.s),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.75),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (guestbookCount != null) ...[
                  TextButton.icon(
                    onPressed: onGuestbook,
                    style: TextButton.styleFrom(
                      foregroundColor: iconColor,
                      minimumSize: const Size(44, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      textStyle:
                          context.textStyles.labelLarge?.copyWith(fontSize: 13),
                    ),
                    icon: const Icon(Icons.sticky_note_2_outlined, size: 20),
                    label: Text(formatReactionCount(guestbookCount!)),
                  ),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: ResonanceButton(
                    count: resonanceCount,
                    active: resonated,
                    onPressed: onResonance,
                    onImage: onImage,
                  ),
                ),
                if (saved != null)
                  IconButton(
                    onPressed: onSave,
                    tooltip: saved! ? '내 일기장에서 빼기' : '내 일기장에 담기',
                    color: iconColor,
                    icon: Icon(saved!
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 울림 버튼(공감): 동그란 리퀴드 글래스 버튼(소리 파동 아이콘) + 오른쪽에 울림 수.
///
/// 뒤를 흐리게 비추는 반투명 유리 위에 형광 초록을 살짝 입힌다.
/// 눌렀으면 초록을 진하게 채우고 빛나게, 아니면 아주 옅게 둔다.
/// 앨범 위(라운지)에서는 뒤가 어두우므로 흰 숫자와 형광 초록 아이콘을 쓴다.
/// 버튼에 글자가 없으므로 화면 읽기 프로그램과 툴팁(길게 누르기)에는 [label]을 알려 준다.
class ResonanceButton extends StatelessWidget {
  const ResonanceButton({
    super.key,
    required this.count,
    required this.active,
    required this.onPressed,
    this.onImage = false,
  });

  final int count;
  final bool active;
  final VoidCallback? onPressed;
  final bool onImage;

  static const label = '울림';

  /// 동그라미 지름. 누르는 영역도 이 높이에 맞춰, 버튼 위아래에 보이지 않는 여백이 생기지 않게 한다.
  static const diameter = 30.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (double tintTop, double tintBottom) =
        active ? (0.85, 0.62) : (onImage ? (0.26, 0.10) : (0.16, 0.05));
    final Color iconColor =
        active ? c.onResonance : (onImage ? c.resonance : c.resonanceIcon);
    final Color border = active
        ? Colors.white.withValues(alpha: 0.55)
        : (onImage
            ? Colors.white.withValues(alpha: 0.45)
            : c.resonance.withValues(alpha: 0.7));

    final glass = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        // 형광 느낌을 살리는 빛 번짐(글로우). 눌렀으면 또렷하게, 아니면 아주 살짝.
        boxShadow: [
          BoxShadow(
            color: c.resonance.withValues(alpha: active ? 0.5 : 0.16),
            blurRadius: active ? 16 : 8,
            spreadRadius: active ? 1 : 0,
          ),
        ],
      ),
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: border, width: 1.2),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  c.resonance.withValues(alpha: tintTop),
                  c.resonance.withValues(alpha: tintBottom),
                ],
              ),
            ),
            // 위쪽에 얇은 반사광을 겹쳐 유리처럼 보이게 한다.
            foregroundDecoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.center,
                colors: [
                  Colors.white.withValues(alpha: active ? 0.28 : 0.35),
                  Colors.white.withValues(alpha: 0),
                ],
              ),
            ),
            child: Center(
              child:
                  Icon(Symbols.graphic_eq_rounded, size: 16, color: iconColor),
            ),
          ),
        ),
      ),
    );

    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        toggled: active,
        // 동그라미와 숫자를 함께 누를 수 있게 한다.
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onPressed,
          child: SizedBox(
            height: diameter,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                glass,
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    formatReactionCount(count),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textStyles.labelLarge?.copyWith(
                      fontSize: 13,
                      color: onImage ? Colors.white : c.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
