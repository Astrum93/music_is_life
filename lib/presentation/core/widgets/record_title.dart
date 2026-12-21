import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';

/// 레코드 칭호: 한 해(N집) 동안 기록한 날 수로 오르고, 새해(다음 집)가 되면 다시 시작한다.
///
/// 하루에 여러 곡을 남겨도 하루로 센다. 10일 → 50일 → 100일 → 300일.
/// 배지는 레코드판 4단계(블랙 → 실버 → 네이비 골드 → 오로라)다.
enum RecordTitle {
  gatherer(10, 'Gatherer', '모으는 이', '노래로 하루를 모으기 시작했어요',
      'assets/badges/record_badge_1_black.svg'),
  keeper(50, 'Keeper', '간직하는 이', '기록을 꾸준히 간직하고 있어요',
      'assets/badges/record_badge_2_silver.svg'),
  witness(100, 'Witness', '지켜본 이', '한 해의 순간들을 노래로 지켜봤어요',
      'assets/badges/record_badge_3_navy_gold.svg'),
  chronicler(300, 'Chronicler', '써 내려간 이', '한 해를 노래로 써 내려갔어요',
      'assets/badges/record_badge_4_aurora.svg');

  const RecordTitle(
      this.days, this.label, this.meaning, this.description, this.badgeAsset);

  /// 이 칭호를 받는 최소 기록한 날 수
  final int days;

  /// 영어 칭호 이름 (화면에 그대로 쓴다)
  final String label;

  /// 영어 이름을 풀어 쓴 한글 뜻 ("모으는 이")
  final String meaning;

  /// 설명 시트에 쓰는 한 줄 설명
  final String description;
  final String badgeAsset;

  /// 기록한 날 수에 맞는 칭호. 10일 미만이면 칭호가 없다.
  static RecordTitle? fromDays(int days) {
    RecordTitle? result;
    for (final title in values) {
      if (days >= title.days) result = title;
    }
    return result;
  }

  /// 아직 받지 못한 다음 칭호. 가장 높은 칭호까지 받았으면 null.
  static RecordTitle? nextAfter(int days) {
    for (final title in values) {
      if (days < title.days) return title;
    }
    return null;
  }
}

/// 칭호 배지(레코드판 그림). [locked]면 흑백으로 흐리게 보여 아직 받지 못했음을 나타낸다.
class RecordBadge extends StatelessWidget {
  RecordBadge(this.title, {super.key, double? size, this.locked = false})
      : size = size ?? 40.w;

  final RecordTitle title;
  final double size;
  final bool locked;

  static const _grayscale = ColorFilter.matrix(<double>[
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0, 0, 0, 1, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    final badge = SvgPicture.asset(
      title.badgeAsset,
      width: size,
      height: size,
      semanticsLabel:
          locked ? '${title.label} 배지 (아직 받지 않음)' : '${title.label} 배지',
    );
    if (!locked) return badge;
    return Opacity(
      opacity: 0.35,
      child: ColorFiltered(colorFilter: _grayscale, child: badge),
    );
  }
}

/// 이름 옆에 붙는 칭호: 작은 레코드판 + 칭호 이름
class RecordTitleBadge extends StatelessWidget {
  const RecordTitleBadge(this.title, {super.key});

  final RecordTitle title;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      height: 22.w,
      padding: EdgeInsets.fromLTRB(3.w, 0, 8.w, 0),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: AppRadius.borderFull,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(child: RecordBadge(title, size: 18.w)),
          SizedBox(width: 4.w),
          Text(
            title.label,
            style: AppTypography.display(
              size: 12.w,
              weight: FontWeight.w700,
              color: c.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

/// 닉네임 + 오른쪽 칭호 배지(레코드판 그림만). 배지 크기는 글자 크기에 맞춘다.
///
/// 이름이 길면 이름만 말줄임되고 배지는 늘 보인다. 칭호가 없으면 이름만 그린다.
class NameWithRecordBadge extends StatelessWidget {
  const NameWithRecordBadge({
    super.key,
    required this.name,
    required this.title,
    this.style,
    this.onDark,
  });

  final String name;
  final RecordTitle? title;
  final TextStyle? style;

  /// 어두운 배경(다크 모드·앨범 이미지 위) 위인지. null이면 테마 밝기로 정한다.
  /// 어두우면 검은 레코드판이 배경에 묻히지 않게 얇은 밝은 테두리를 두른다.
  final bool? onDark;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
    final t = title;
    if (t == null) return text;
    final fontSize =
        (style ?? DefaultTextStyle.of(context).style).fontSize ?? 14;
    // 동그란 그림은 글자와 같은 크기면 작아 보여서 1.2배로 둔다.
    final size = (fontSize * 1.2).roundToDouble();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: text),
        const SizedBox(width: 2),
        // 배지 그림 둘레에 그림자 자리로 비워 둔 여백(약 7%)만큼 이름 쪽으로 당긴다.
        // 배지를 누르면 칭호 설명 시트가 열린다. (이름을 누르는 동작과는 따로)
        Transform.translate(
          offset: Offset(-size * 0.07, 0),
          child: Semantics(
            button: true,
            onTapHint: '칭호 설명 보기',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => showRecordTitleSheet(context),
              child: (onDark ?? Theme.of(context).brightness == Brightness.dark)
                  ? Stack(
                      alignment: Alignment.center,
                      children: [
                        RecordBadge(t, size: size),
                        // 배지 그림의 원판 지름(크기의 86%)에 맞춘 테두리
                        IgnorePointer(
                          child: Container(
                            width: size * 0.86 + 1,
                            height: size * 0.86 + 1,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.45),
                                width: 0.8,
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  : RecordBadge(t, size: size),
            ),
          ),
        ),
      ],
    );
  }
}

/// 칭호 설명 시트: 칭호를 받는 방법과 4단계(배지 · 영어 이름 · 한글 뜻 · 설명 · 기준 날 수)
///
/// [days]를 주면(내 레코드) 올해 기록한 날로 받은 칭호를 강조하고 다음 칭호까지 남은 날을 보여 준다.
/// 다른 사람의 배지를 눌렀을 때는 [days] 없이 설명만 보여 준다.
Future<void> showRecordTitleSheet(BuildContext context, {int? days}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => Theme(
      data: AppTheme.light,
      child: RecordTitleSheet(days: days),
    ),
  );
}

class RecordTitleSheet extends StatelessWidget {
  const RecordTitleSheet({super.key, this.days});

  /// 올해 기록한 날. null이면 진행 상황 없이 설명만 보여 준다.
  final int? days;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final days = this.days;
    final current = days == null ? null : RecordTitle.fromDays(days);
    final next = days == null ? null : RecordTitle.nextAfter(days);
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.w)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20.w, 10.w, 20.w, 20.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40.w,
                  height: 4.w,
                  decoration: BoxDecoration(
                    color: c.surfaceMuted,
                    borderRadius: AppRadius.borderFull,
                  ),
                ),
              ),
              SizedBox(height: 18.w),
              Text('레코드 칭호', style: t.headlineSmall?.copyWith(fontSize: 20.sp)),
              SizedBox(height: 6.w),
              Text(
                '한 해 동안 기록한 날 수로 칭호가 올라요\n'
                '하루에 여러 곡을 남겨도 하루로 세요\n'
                '1월 1일에 새로 시작해요',
                style:
                    t.bodySmall?.copyWith(color: c.textSecondary, height: 1.55),
              ),
              if (days != null) ...[
                SizedBox(height: 14.w),
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.w),
                  decoration: BoxDecoration(
                    color: c.inverseSurface,
                    borderRadius: AppRadius.borderL,
                  ),
                  child: Text(
                    next == null
                        ? '올해 $days일 기록 · Chronicler를 달성했어요'
                        : '올해 $days일 기록 · ${next.label}까지 ${next.days - days}일',
                    style: t.titleSmall?.copyWith(color: c.onInverseSurface),
                  ),
                ),
              ],
              SizedBox(height: 10.w),
              for (final title in RecordTitle.values)
                _TitleRow(
                  title: title,
                  locked: days != null && days < title.days,
                  isCurrent: title == current,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TitleRow extends StatelessWidget {
  const _TitleRow({
    required this.title,
    required this.locked,
    required this.isCurrent,
  });

  final RecordTitle title;
  final bool locked;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    return Container(
      margin: EdgeInsets.only(top: 6.w),
      padding: EdgeInsets.fromLTRB(10.w, 10.w, 14.w, 10.w),
      decoration: BoxDecoration(
        color: isCurrent ? c.gold.withValues(alpha: 0.12) : c.background,
        borderRadius: AppRadius.borderL,
        border: Border.all(
          color: isCurrent ? c.gold.withValues(alpha: 0.7) : Colors.transparent,
        ),
      ),
      child: Row(
        children: [
          ExcludeSemantics(
              child: RecordBadge(title, size: 44.w, locked: locked)),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(children: [
                    TextSpan(
                      text: title.label,
                      style: AppTypography.display(
                          size: 15.w,
                          weight: FontWeight.w800,
                          color: c.textPrimary),
                    ),
                    TextSpan(text: '  ${title.meaning}'),
                    if (isCurrent)
                      TextSpan(
                        text: '  · 지금',
                        style: TextStyle(
                            color: c.accentText, fontWeight: FontWeight.w700),
                      ),
                  ]),
                  style: t.labelMedium?.copyWith(color: c.textSecondary),
                ),
                SizedBox(height: 2.w),
                Text(title.description,
                    style: t.bodySmall?.copyWith(color: c.textSecondary)),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          Text(
            '${title.days}일',
            style: t.titleSmall
                ?.copyWith(color: locked ? c.textTertiary : c.textPrimary),
          ),
        ],
      ),
    );
  }
}
