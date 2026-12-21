import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:music_is_life/presentation/core/utils/keep_all.dart';
import 'package:music_is_life/routing/app_routes.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';
import 'package:music_is_life/presentation/core/utils/story_stats.dart';

/// 웰컴: "당신의 인생곡은 무엇인가요?"
///
/// 로그인 전이라 실제 사용자 데이터가 없으므로, 기록이 오래 쌓이면 어떤 모습이 되는지
/// 예시 스펙트럼으로 보여준다. (특정 사용자처럼 보이지 않게 이름은 쓰지 않는다)
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  /// 예시 카드의 기록 수와 날 수
  static const _exampleStories = 1042;
  static const _exampleDays = 1180;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Theme(
        data: AppTheme.light,
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark,
          child: Builder(
            builder: (context) {
              final c = context.colors;
              final t = context.textStyles;
              return Scaffold(
                body: SafeArea(
                  child: LayoutBuilder(
                    // 세로가 짧은 화면에서는 스크롤되고, 긴 화면에서는 버튼이 맨 아래에 붙는다.
                    builder: (context, constraints) => SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(20.w, 24.w, 20.w, 28.w),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                            minHeight: constraints.maxHeight - 52.w),
                        child: IntrinsicHeight(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text.rich(
                                TextSpan(children: [
                                  const TextSpan(text: 'music is life'),
                                  TextSpan(
                                      text: '.',
                                      style: TextStyle(color: c.accent)),
                                ]),
                                style: AppTypography.display(
                                    size: 26.w, color: c.textPrimary),
                              ),
                              SizedBox(height: 22.w),
                              const _ExampleSpectrumCard(
                                stories: _exampleStories,
                                days: _exampleDays,
                              ),
                              SizedBox(height: 26.w),
                              Text('당신의 인생곡은\n무엇인가요?',
                                  style: t.headlineMedium?.copyWith(
                                      fontSize: 28.sp, height: 1.32)),
                              SizedBox(height: 10.w),
                              Text(
                                '당신의 인생곡을 다른 사람들과 나누고, 한 곡씩 쌓아 나만의 스펙트럼을 만들어보세요',
                                style: t.bodyMedium
                                    ?.copyWith(color: c.textSecondary),
                              ),
                              const Spacer(),
                              SizedBox(height: AppSpacing.xl),
                              FilledButton(
                                onPressed: () => Get.toNamed(Routes.join),
                                style: FilledButton.styleFrom(
                                    minimumSize: Size.fromHeight(54.w)),
                                child: const Text('시작하기'),
                              ),
                              SizedBox(height: 10.w),
                              FilledButton(
                                onPressed: () => Get.toNamed(Routes.login),
                                style: FilledButton.styleFrom(
                                  minimumSize: Size.fromHeight(54.w),
                                  backgroundColor: c.surface,
                                  foregroundColor: c.textPrimary,
                                ),
                                child: const Text('이미 계정이 있어요 · 로그인'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// 검은 예시 카드: Chronicler 칭호 · "1,180일 동안 1,042곡을 기록하면" · 스펙트럼 · 1~4집
class _ExampleSpectrumCard extends StatelessWidget {
  const _ExampleSpectrumCard({required this.stories, required this.days});

  final int stories;
  final int days;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final muted = t.labelSmall
        ?.copyWith(color: c.onInverseSurfaceMuted, fontWeight: FontWeight.w400);
    final colors = _flowingExampleColors(stories);

    return Container(
      padding: EdgeInsets.fromLTRB(18.w, 20.w, 18.w, 18.w),
      decoration: BoxDecoration(
          color: c.inverseSurface, borderRadius: AppRadius.borderXxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const RecordTitleBadge(RecordTitle.chronicler),
              SizedBox(width: AppSpacing.s),
              Expanded(
                child: Text(
                  keepAll(
                      '${formatCount(days)}일 동안 ${formatCount(stories)}곡을 기록하면'),
                  style: t.bodySmall?.copyWith(color: c.onInverseSurfaceMuted),
                ),
              ),
            ],
          ),
          SizedBox(height: 14.w),
          LifeSpectrum(
            colors: colors,
            height: 100.w,
            semanticLabel: '기록 ${formatCount(stories)}개로 그린 인생 스펙트럼 예시',
          ),
          SizedBox(height: AppSpacing.s),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('DAY 1', style: muted),
              Text('DAY ${formatCount(days)}', style: muted),
            ],
          ),
          SizedBox(height: 14.w),
          ExcludeSemantics(
            child: Row(
              children: [
                for (var vol = 1; vol <= 4; vol++) ...[
                  // 스펙트럼을 네 구간으로 나눴을 때 각 구간 가운데 색
                  _VolumeBlock(
                      volume: vol,
                      color: colors[((vol - 0.5) / 4 * colors.length).floor()]),
                  if (vol < 4) SizedBox(width: AppSpacing.s),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 예시 스펙트럼 색: 무작위로 섞으면 잡음처럼 보여서, 색 계열이 천천히 바뀌며 흐르게 고른다.
///
/// 팔레트를 색상(hue) 순으로 놓고 한 곡씩 조금씩 걸어간다. 씨앗을 고정해 늘 같은 그림이 나온다.
List<Color> _flowingExampleColors(int count) {
  final sorted = [...spectrumPalette]..sort(
      (a, b) => HSVColor.fromColor(a).hue.compareTo(HSVColor.fromColor(b).hue));
  final random = Random(7);
  var position = 0.0;
  return List.generate(count, (_) {
    position += (random.nextDouble() - 0.35) * 0.9;
    final index = position.round() + random.nextInt(3) - 1;
    return sorted[index % sorted.length];
  });
}

/// 디스코그래피 예시 블록 (앨범 이미지 대신 스펙트럼 색)
class _VolumeBlock extends StatelessWidget {
  const _VolumeBlock({required this.volume, required this.color});

  final int volume;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54.w,
      height: 54.w,
      padding: EdgeInsets.all(4.w),
      alignment: Alignment.bottomLeft,
      decoration: BoxDecoration(color: color, borderRadius: AppRadius.borderS),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.w),
        decoration: BoxDecoration(
            color: const Color(0xBF111111),
            borderRadius: BorderRadius.circular(4.w)),
        child: Text('$volume집',
            style: AppTypography.display(size: 10.w, color: Colors.white)),
      ),
    );
  }
}
