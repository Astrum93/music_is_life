import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:music_is_life/presentation/core/controllers/music_controller.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';
import 'package:music_is_life/presentation/lounge/widgets/lounge_story_page.dart';

/// 라운지 이야기 안의 플레이어. 튼 채로 다른 이야기로 넘기면 그대로 앱바에 합쳐진다.
///
/// [merge]가 0이면 이야기 안의 모양(높이 [height], 진행 막대), 1이면 앱바에 합쳐진 한 줄
/// (높이 [mergedHeight], 작은 레코드판, 버튼을 감싸는 진행 고리). 그 사이는 스크롤에 맞춰 이어진다.
class LoungePlayer extends StatelessWidget {
  const LoungePlayer({
    super.key,
    required this.title,
    required this.artist,
    required this.active,
    required this.onPlay,
    required this.onOpen,
    this.merge = 0,
    this.record,
  });

  final String title;
  final String artist;

  /// 지금 듣는 곡인지. 아니면 [▶]만 있는 반투명 줄이다.
  final bool active;

  /// 안 튼 곡의 줄을 눌렀을 때
  final VoidCallback onPlay;

  /// 듣는 곡의 줄을 눌렀을 때 (재생 시트)
  final VoidCallback onOpen;
  final double merge;

  /// 합쳐졌을 때 왼쪽에 도는 작은 레코드판
  final Widget? record;

  static double get height => 66.0.w;
  static double get mergedHeight => 42.0.w;

  @override
  Widget build(BuildContext context) {
    if (!active || !Get.isRegistered<MusicController>()) {
      return _row(context, PreviewStatus.ready, false, 0);
    }
    final music = Get.find<MusicController>();
    return Obx(() {
      final state = music.previewState.value;
      final duration = state?.duration ?? const Duration(seconds: 30);
      final progress = duration.inMilliseconds == 0
          ? 0.0
          : ((state?.position ?? Duration.zero).inMilliseconds /
                  duration.inMilliseconds)
              .clamp(0.0, 1.0);
      return _row(context, music.previewStatus.value, state?.playing ?? false,
          progress);
    });
  }

  Widget _row(BuildContext context, PreviewStatus status, bool playing,
      double progress) {
    // 펼친 크기 a에서 합친 크기 b로 (숫자는 폰 폭 비율을 적용한다)
    double mix(double a, double b) => ui.lerpDouble(a.w, b.w, merge)!;
    final t = context.textStyles;
    final missing = active && status == PreviewStatus.missing;
    final button = mix(40, 32);
    // 이야기 안의 진행 막대는 합쳐지면서 먼저 사라지고, 그다음 버튼 둘레의 고리가 나타난다.
    final bar = (1 - merge * 3).clamp(0.0, 1.0);
    final ring = (merge * 1.6 - 0.4).clamp(0.0, 1.0);
    final chip = (1 - merge * 2.5).clamp(0.0, 1.0);
    final background = active
        ? const Color(0xFF111111)
            .withValues(alpha: (1 - merge * 1.5).clamp(0.0, 1.0))
        : const Color(0x2EFFFFFF);

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: Material(
        color: background,
        borderRadius: AppRadius.borderL,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: active ? onOpen : onPlay,
          child: SizedBox(
            height: ui.lerpDouble(height, mergedHeight, merge)!,
            child: Stack(
              children: [
                Positioned.fill(
                  left: mix(16, 58),
                  right: mix(12, 16) + (missing ? 0 : button + 12.w),
                  bottom: mix(12, 0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.titleSmall?.copyWith(
                                  color: Colors.white,
                                  fontSize: 14.sp,
                                  height: 1.25,
                                  fontWeight: FontWeight.w700),
                            ),
                          ),
                          if (!missing && chip > 0)
                            Opacity(opacity: chip, child: _PreviewChip(active)),
                        ],
                      ),
                      SizedBox(height: 1.w),
                      Text(
                        missing ? '미리 듣기가 없어요 · 눌러서 전곡 듣기' : artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.82),
                            fontSize: 12.sp,
                            height: 1.25),
                      ),
                    ],
                  ),
                ),
                if (merge > 0.5 && record != null)
                  Positioned(
                    left: 16.w,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: Opacity(
                        opacity: (merge * 2 - 1).clamp(0.0, 1.0),
                        child: _Spin(spinning: playing, child: record!),
                      ),
                    ),
                  ),
                if (bar > 0 && !missing)
                  Positioned(
                    left: 16.w,
                    right: 12.w + button + 12.w,
                    bottom: 8.w,
                    height: 3.w,
                    child: Opacity(
                      opacity: bar,
                      child: ClipRRect(
                        borderRadius: AppRadius.borderFull,
                        child: LinearProgressIndicator(
                          value: progress,
                          color: Colors.white,
                          backgroundColor: Colors.white24,
                        ),
                      ),
                    ),
                  ),
                if (!missing)
                  Positioned(
                    right: mix(12, 16),
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: _PlayButton(
                        size: button,
                        ring: ring,
                        progress: progress,
                        playing: active && playing,
                        loading: active && status == PreviewStatus.loading,
                        onTap: active
                            ? Get.find<MusicController>().togglePreview
                            : onPlay,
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

class _PreviewChip extends StatelessWidget {
  const _PreviewChip(this.active);

  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(left: 6.w),
      padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 1.w),
      decoration: BoxDecoration(
        color: active
            ? context.colors.accent.withValues(alpha: 0.35)
            : const Color(0x33FFFFFF),
        borderRadius: AppRadius.borderFull,
      ),
      child: Text(
        '미리 듣기',
        maxLines: 1,
        style: context.textStyles.labelSmall?.copyWith(
          color: active ? const Color(0xFFD9CEFF) : Colors.white,
          fontSize: 10.sp,
          height: 1.4,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// 흰 원 버튼. 앱바에 합쳐지면([ring]이 1) 흰 원이 사라지고 진행 고리가 둘러싼다.
class _PlayButton extends StatelessWidget {
  const _PlayButton({
    required this.size,
    required this.ring,
    required this.progress,
    required this.playing,
    required this.loading,
    required this.onTap,
  });

  final double size;
  final double ring;
  final double progress;
  final bool playing;
  final bool loading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = Color.lerp(const Color(0xFF111111), Colors.white, ring)!;
    return Tooltip(
      message: playing ? '미리 듣기 멈추기' : '미리 듣기 재생',
      child: Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: loading ? null : onTap,
          child: SizedBox.square(
            dimension: size,
            child: CustomPaint(
              painter: _ButtonPainter(ring: ring, progress: progress),
              child: Center(
                child: loading
                    ? SizedBox.square(
                        dimension: 16.w,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: color),
                      )
                    : Icon(
                        playing
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        size: ui.lerpDouble(24, 18, ring),
                        color: color,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ButtonPainter extends CustomPainter {
  const _ButtonPainter({required this.ring, required this.progress});

  final double ring;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    if (ring < 1) {
      canvas.drawCircle(center, size.width / 2,
          Paint()..color = Colors.white.withValues(alpha: 1 - ring));
    }
    if (ring == 0) return;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    final radius = size.width / 2 - 1.3;
    canvas.drawCircle(center, radius,
        stroke..color = Colors.white.withValues(alpha: 0.28 * ring));
    if (progress > 0) {
      canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius),
          -pi / 2,
          progress * 2 * pi,
          false,
          stroke..color = Colors.white.withValues(alpha: ring));
    }
  }

  @override
  bool shouldRepaint(_ButtonPainter old) =>
      old.ring != ring || old.progress != progress;
}

/// 듣는 동안 천천히 돈다. 멈추면 그 자리에 선다. (폰에서 "동작 줄이기"를 켰으면 돌지 않는다)
class _Spin extends StatefulWidget {
  const _Spin({required this.spinning, required this.child});

  final bool spinning;
  final Widget child;

  @override
  State<_Spin> createState() => _SpinState();
}

class _SpinState extends State<_Spin> with SingleTickerProviderStateMixin {
  late final _controller =
      AnimationController(vsync: this, duration: const Duration(seconds: 5));

  void _sync() {
    final spin = widget.spinning && !MediaQuery.disableAnimationsOf(context);
    if (spin == _controller.isAnimating) return;
    spin ? _controller.repeat() : _controller.stop();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_Spin oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      RotationTransition(turns: _controller, child: widget.child);
}

/// 듣는 곡의 앨범 색. 앱바 자리는 진하게 채우고, 그 아래로 경계선 없이 옅어진다.
class LoungeTint extends StatelessWidget {
  const LoungeTint({super.key, required this.cover, required this.solidHeight});

  final ImageProvider? cover;

  /// 이 높이까지는 진하게 (앱바 + 합쳐진 플레이어 줄)
  final double solidHeight;

  static double get _fade => 110.0.w;

  @override
  Widget build(BuildContext context) {
    final height = solidHeight + _fade;
    final solid = (solidHeight - 12.w) / height;
    double at(double t) => solid + (1 - solid) * t;
    return IgnorePointer(
      child: Align(
        alignment: Alignment.topCenter,
        child: RepaintBoundary(
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (rect) => LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: const [
                Color(0xFF000000),
                Color(0xD9000000),
                Color(0x80000000),
                Color(0x2E000000),
                Color(0x00000000),
              ],
              stops: [solid, at(0.2), at(0.5), at(0.78), 1],
            ).createShader(rect),
            child: SizedBox(
              height: height,
              width: double.infinity,
              child: ClipRect(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // 앨범이 없거나 못 불러오면 이 짙은 회색으로 물든다.
                    const ColoredBox(color: Color(0xFF2B2B30)),
                    if (cover != null)
                      Transform.scale(
                        scale: 1.4,
                        child: ImageFiltered(
                          imageFilter: ui.ImageFilter.blur(
                              sigmaX: 36.w,
                              sigmaY: 36.w,
                              tileMode: TileMode.clamp),
                          child: Image(
                            image: cover!,
                            fit: BoxFit.cover,
                            excludeFromSemantics: true,
                            errorBuilder: (_, __, ___) =>
                                const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    // 흰 앨범이어도 흰 글씨가 읽히게 어둡게 누른다.
                    const ColoredBox(color: Color(0x8C000000)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 합쳐진 줄의 작은 레코드판. [title]이 있으면 그 칭호의 판.
class LoungeRecord extends StatelessWidget {
  const LoungeRecord({super.key, required this.cover, this.title});

  final ImageProvider? cover;
  final RecordTitle? title;

  @override
  Widget build(BuildContext context) =>
      RecordDisc(size: 32.w, cover: cover, title: title);
}
