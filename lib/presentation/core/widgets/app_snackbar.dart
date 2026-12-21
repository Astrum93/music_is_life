import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/utils/keep_all.dart';

/// 실패 메시지를 화면 위쪽의 빨간 토스트로 보여준다. (4초)
void showErrorSnackBar(BuildContext context, String message) => _showToast(
      context,
      message,
      background: Colors.red,
      duration: const Duration(seconds: 4),
    );

/// 완료 안내를 화면 위쪽의 검은 토스트로 짧게 보여준다. (2초)
void showDoneSnackBar(BuildContext context, String message) => _showToast(
      context,
      message,
      background: const Color(0xFF111111),
      duration: const Duration(seconds: 2),
    );

/// 지금 떠 있는 토스트. 새 안내가 오면 쌓지 않고 이것을 바꾼다.
OverlayEntry? _current;

/// 안내는 위쪽, 미니 플레이어는 아래쪽에 두어 서로 가리지 않게 한다.
///
/// Flutter 스낵바는 위쪽에 띄울 수 없고 바텀시트 뒤에 가려져서, 모든 화면 위의 층(Overlay)에 직접 띄운다.
/// 그래서 안내를 띄운 화면이나 시트가 닫혀도 끝까지 보인다.
void _showToast(
  BuildContext context,
  String message, {
  required Color background,
  required Duration duration,
}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  _remove(_current);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _TopToast(
      message: message,
      background: background,
      duration: duration,
      onClosed: () => _remove(entry),
    ),
  );
  _current = entry;
  overlay.insert(entry);
}

void _remove(OverlayEntry? entry) {
  if (entry == null) return;
  if (entry.mounted) entry.remove();
  if (_current == entry) _current = null;
}

class _TopToast extends StatefulWidget {
  const _TopToast({
    required this.message,
    required this.background,
    required this.duration,
    required this.onClosed,
  });

  final String message;
  final Color background;
  final Duration duration;
  final VoidCallback onClosed;

  @override
  State<_TopToast> createState() => _TopToastState();
}

class _TopToastState extends State<_TopToast>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 220));
  late final _curve =
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
  late final Timer _timer;

  /// 접는 폰을 펼친 화면처럼 넓은 곳에서 토스트가 옆으로 길게 늘어나지 않게 한다.
  static const _maxWidth = 480.0;

  @override
  void initState() {
    super.initState();
    _controller.forward();
    _timer = Timer(widget.duration, () async {
      await _controller.reverse();
      if (mounted) widget.onClosed();
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: 1,
          child: FadeTransition(
            opacity: _curve,
            child: SlideTransition(
              position: Tween(begin: const Offset(0, -1), end: Offset.zero)
                  .animate(_curve),
              child: Dismissible(
                key: const ValueKey('topToast'),
                direction: DismissDirection.up,
                resizeDuration: null,
                onDismissed: (_) => widget.onClosed(),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16.w, 8.w, 16.w, 12.w),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: _maxWidth),
                    child: Theme(
                      data: AppTheme.light,
                      child: Semantics(
                        liveRegion: true,
                        container: true,
                        child: Material(
                          color: widget.background,
                          elevation: 6,
                          shadowColor: Colors.black54,
                          borderRadius: AppRadius.borderL,
                          child: Container(
                            width: double.infinity,
                            padding: EdgeInsets.symmetric(
                                horizontal: 16.w, vertical: 14.w),
                            child: Text(
                              // 문장마다 줄을 바꾸고, 낱말 중간에서는 바뀌지 않게 한다.
                              keepAll(sentencePerLine(widget.message)),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ),
                    ),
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
