import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:music_is_life/domain/repositories/music_repositories.dart';
import 'package:music_is_life/presentation/core/controllers/music_controller.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/app_snackbar.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';
import 'package:music_is_life/presentation/main/widgets/app_tab_bar.dart';
import 'package:url_launcher/url_launcher.dart';

/// 링크를 여는 함수. 테스트에서 바꿔 끼운다.
typedef YoutubeOpener = Future<bool> Function(Uri uri);

Future<bool> _openExternally(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on PlatformException {
    return false;
  }
}

/// "곡 제목 가수"로 YouTube Music 검색 결과를 여는 주소.
/// YouTube Music 앱이 있으면 앱으로, 없으면 브라우저의 YouTube Music으로 열린다.
///
/// 영상은 사용자가 고른다. 앱이 영상을 골라 틀지 않아야 불법 업로드 영상을
/// 대신 고르는 일이 없고, 네이버 검색 화면을 읽을 필요도 없다.
Uri youtubeSearchUri({required String title, required String artist}) =>
    Uri.https('music.youtube.com', '/search', {'q': '$title $artist'.trim()});

/// 곡의 30초 미리 듣기를 바로 튼다. 화면은 그대로 두고 아래에 미니 플레이어가 뜬다.
///
/// 예전에는 재생 시트를 열었는데, 시트가 글을 가리고 닫으면 음악도 멈춰서
/// 글을 읽으며 들을 수 없었다.
void playTrackPreview(
  BuildContext context, {
  required String title,
  required String artist,
  ImageProvider? cover,
}) {
  if (!Get.isRegistered<MusicController>()) return;
  unawaited(Get.find<MusicController>()
      .playPreview((title: title, artist: artist, cover: cover)));
}

/// [들어보기] 버튼. 그 곡을 듣는 중이면 "듣는 중"으로 바뀌고, 누르면 멈춘다.
class ListenButton extends StatelessWidget {
  const ListenButton({
    super.key,
    required this.title,
    required this.artist,
    this.cover,
    required this.background,
    required this.foreground,
  });

  final String title;
  final String artist;
  final ImageProvider? cover;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    // 로그인 전(또는 음악 기능이 없는 테스트)에는 그냥 [들어보기] 버튼
    if (!Get.isRegistered<MusicController>()) return _button(context, false);
    final music = Get.find<MusicController>();
    return Obx(() => _button(context, music.isPlayingTrack(title, artist)));
  }

  Widget _button(BuildContext context, bool listening) {
    return FilledButton.icon(
      onPressed: listening
          ? Get.find<MusicController>().togglePreview
          : () => playTrackPreview(context,
              title: title, artist: artist, cover: cover),
      style: FilledButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        minimumSize: Size(0, 44.w),
        shape: const StadiumBorder(),
      ),
      icon: Icon(
        listening ? Icons.graphic_eq_rounded : Icons.play_arrow_rounded,
        size: 20.w,
        color: listening ? context.colors.accent : null,
      ),
      label: Text(listening ? '듣는 중' : '들어보기'),
    );
  }
}

/// 미니 플레이어를 누르면 여는 재생 시트: 시간·YouTube Music 전곡·출처.
/// 닫아도 음악은 계속 나온다.
Future<void> showNowPlayingSheet(BuildContext context,
    {YoutubeOpener? openYoutube}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => Theme(
      data: AppTheme.light,
      child: NowPlayingSheet(openYoutube: openYoutube ?? _openExternally),
    ),
  );
}

class NowPlayingSheet extends StatelessWidget {
  const NowPlayingSheet({super.key, required this.openYoutube});

  final YoutubeOpener openYoutube;

  Future<void> _openYoutube(BuildContext context, NowPlayingTrack track) async {
    final music = Get.find<MusicController>();
    if (music.previewState.value?.playing ?? false) await music.togglePreview();
    final opened = await openYoutube(
        youtubeSearchUri(title: track.title, artist: track.artist));
    if (!opened && context.mounted) {
      showErrorSnackBar(context, 'YouTube Music을 열지 못했어요');
    }
  }

  @override
  Widget build(BuildContext context) {
    final music = Get.find<MusicController>();
    final c = context.colors;
    final t = context.textStyles;
    return Obx(() {
      final track = music.nowPlaying.value;
      if (track == null) return const SizedBox.shrink();
      final status = music.previewStatus.value;
      final state = music.previewState.value;
      return Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.l,
          AppSpacing.m,
          AppSpacing.l,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
            SizedBox(height: AppSpacing.l),
            Row(
              children: [
                _PlayableArt(
                  cover: track.cover,
                  status: status,
                  playing: state?.playing ?? false,
                  onToggle: music.togglePreview,
                ),
                SizedBox(width: AppSpacing.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(track.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style:
                                    t.titleMedium?.copyWith(fontSize: 16.sp)),
                          ),
                          if (status != PreviewStatus.missing) ...[
                            SizedBox(width: AppSpacing.s),
                            const _PreviewChip(),
                          ],
                        ],
                      ),
                      Text(track.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.bodySmall),
                      SizedBox(height: AppSpacing.s),
                      switch (status) {
                        PreviewStatus.missing => Text('미리 듣기가 없는 곡이에요',
                            style:
                                t.labelSmall?.copyWith(color: c.textTertiary)),
                        _ => _PreviewProgress(state: state),
                      },
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: AppSpacing.l),
            OutlinedButton.icon(
              onPressed: () => _openYoutube(context, track),
              icon: const Icon(Icons.play_circle_fill_rounded,
                  color: Color(0xFFFF0033)),
              label: const Text('YouTube Music에서 전곡 듣기'),
              style: OutlinedButton.styleFrom(
                minimumSize: Size.fromHeight(48.w),
                foregroundColor: c.textPrimary,
                side: BorderSide(color: c.border),
                shape: const StadiumBorder(),
              ),
            ),
            if (status == PreviewStatus.ready) ...[
              SizedBox(height: AppSpacing.s),
              Text('미리 듣기 제공: Apple Music',
                  textAlign: TextAlign.center,
                  style: t.labelSmall?.copyWith(color: c.textTertiary)),
            ],
          ],
        ),
      );
    });
  }
}

/// 화면 아래에 떠 있는 어두운 미니 플레이어: 앨범 · 제목 + 미리 듣기 칩 · 가수 · ⏸
/// 아무 쪽으로나 밀면 닫힌다(멈춤).
/// 누르면 [showNowPlayingSheet]. 아래쪽 얇은 선이 30초 진행 막대다.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key, required this.onOpen});

  final VoidCallback onOpen;

  /// 진행 막대를 카드 양쪽 가장자리에서 띄우는 거리 (안쪽 여백 12 + 앨범 40 + 간격)
  static double get _barInset => 12.w + 40.w + AppSpacing.m;

  /// 어두운 바탕 위 칩 글자색 (강조색을 밝게)
  static const _chipText = Color(0xFFC9BAFF);

  @override
  Widget build(BuildContext context) {
    final music = Get.find<MusicController>();
    final c = context.colors;
    final t = context.textStyles;
    return Obx(() {
      final track = music.nowPlaying.value;
      if (track == null) return const SizedBox.shrink();
      final status = music.previewStatus.value;
      final state = music.previewState.value;
      final playing = state?.playing ?? false;
      final duration = state?.duration ?? const Duration(seconds: 30);
      final progress = duration.inMilliseconds == 0
          ? 0.0
          : ((state?.position ?? Duration.zero).inMilliseconds /
                  duration.inMilliseconds)
              .clamp(0.0, 1.0);
      final muted = t.bodySmall?.copyWith(color: c.onInverseSurfaceMuted);
      final card = Material(
        color: c.inverseSurface,
        elevation: 6,
        shadowColor: Colors.black54,
        borderRadius: AppRadius.borderL,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpen,
          child: SizedBox(
            height: 66.w,
            child: Stack(
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12.w),
                  child: Row(
                    children: [
                      AlbumArt(image: track.cover, size: 40.w, radius: 8.w),
                      SizedBox(width: AppSpacing.m),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(track.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: t.titleSmall?.copyWith(
                                          color: c.onInverseSurface,
                                          fontWeight: FontWeight.w700)),
                                ),
                                if (status != PreviewStatus.missing) ...[
                                  SizedBox(width: 6.w),
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                        horizontal: 6.w, vertical: 1.w),
                                    decoration: BoxDecoration(
                                      color: c.accent.withValues(alpha: 0.25),
                                      borderRadius: AppRadius.borderFull,
                                    ),
                                    child: Text('미리 듣기',
                                        style: t.labelSmall?.copyWith(
                                            color: _chipText,
                                            fontSize: 10.sp,
                                            fontWeight: FontWeight.w600)),
                                  ),
                                ],
                              ],
                            ),
                            Text(
                                status == PreviewStatus.missing
                                    ? '미리 듣기가 없어요 · 눌러서 전곡 듣기'
                                    : track.artist,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: muted),
                          ],
                        ),
                      ),
                      SizedBox(width: AppSpacing.m),
                      switch (status) {
                        PreviewStatus.loading => SizedBox(
                            width: 40.w,
                            child: Center(
                              child: SizedBox.square(
                                dimension: 18.w,
                                child: const CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              ),
                            ),
                          ),
                        PreviewStatus.ready => IconButton(
                            tooltip: playing ? '미리 듣기 멈추기' : '미리 듣기 재생',
                            onPressed: music.togglePreview,
                            style: IconButton.styleFrom(
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.14),
                              // 앨범(40)과 같은 크기로, 양쪽 가장자리에서 같은 거리(12)에 둔다.
                              // 기본 터치 영역(48)을 쓰면 버튼이 안쪽으로 밀려 보인다.
                              fixedSize: Size(40.w, 40.w),
                              minimumSize: Size(40.w, 40.w),
                              padding: EdgeInsets.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: Icon(
                                playing
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                color: c.onInverseSurface,
                                size: 24.w),
                          ),
                        PreviewStatus.missing => const SizedBox.shrink(),
                      },
                    ],
                  ),
                ),
                // 카드 끝에 붙이면 둥근 모서리에 잘려 잘 안 보여서, 안쪽으로 띄우고 둥글게 그린다.
                // 왼쪽은 제목 글자 시작(앨범 오른쪽)에서 시작하고,
                // 오른쪽도 카드 가장자리에서 왼쪽과 같은 만큼 띄워 가운데에 둔다.
                Positioned(
                  left: _barInset,
                  right: _barInset,
                  bottom: 6.w,
                  height: 3.w,
                  child: ClipRRect(
                    borderRadius: AppRadius.borderFull,
                    child: LinearProgressIndicator(
                      value: progress,
                      color: c.onInverseSurface,
                      backgroundColor: Colors.white24,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      // ×버튼 대신 위·아래·왼쪽·오른쪽 어느 쪽으로 밀어도 닫힌다.
      // (바깥은 세로, 안쪽은 가로로 밀기를 받는다)
      final key = '${track.title}|${track.artist}';
      return Semantics(
        onDismiss: music.closePreview,
        child: Dismissible(
          key: ValueKey('v:$key'),
          direction: DismissDirection.vertical,
          // 다 밀린 뒤 빈자리를 0.3초 동안 남기는 기본 동작을 끄고 바로 닫는다.
          resizeDuration: null,
          onDismissed: (_) => music.closePreview(),
          child: Dismissible(
            key: ValueKey('h:$key'),
            direction: DismissDirection.horizontal,
            resizeDuration: null,
            onDismissed: (_) => music.closePreview(),
            child: card,
          ),
        ),
      );
    });
  }
}

/// 앱 전체 화면 위에 미니 플레이어를 띄운다. (GetMaterialApp.builder에서 Navigator를 감싼다)
///
/// - 맨 위 화면에 하단 탭 바가 있으면 탭 바 바로 위, 없으면 화면 맨 아래에 뜬다.
/// - 플레이어를 스스로 그리는 화면(라운지)에서는 띄우지 않는다.
/// - 바텀시트·대화상자가 열려 있으면 가리지 않도록 숨긴다.
/// - 맨 아래에 뜰 때는 화면 아래 여백(MediaQuery)을 늘려 마지막 내용이 가려지지 않게 한다.
class NowPlayingOverlay extends StatelessWidget {
  const NowPlayingOverlay({
    super.key,
    required this.child,
  });

  final Widget child;

  /// 플레이어를 스스로 그리는 화면. 라운지가 떠 있는 동안 자기 화면을 알린다.
  static final inlineRoute = ValueNotifier<Route<Object?>?>(null);

  static double get _height => 66.0.w;
  static double get _gap => 8.0.w;

  /// 하단 탭 화면에서 미니 플레이어가 덮는 높이 (탭 바 위 간격 포함)
  static double get tabReservedHeight => _height + _gap;

  @override
  Widget build(BuildContext context) {
    final top = NowPlayingRouteObserver.instance.top;
    return ListenableBuilder(
      listenable: Listenable.merge([top, AppTabBar.route, inlineRoute]),
      builder: (context, _) {
        final route = top.value;
        final music = Get.isRegistered<MusicController>()
            ? Get.find<MusicController>()
            : null;
        if (music == null) return _layout(context, null, route);
        return Obx(() => _layout(context, music.nowPlaying.value, route));
      },
    );
  }

  Widget _layout(
      BuildContext context, NowPlayingTrack? track, Route<Object?>? route) {
    final media = MediaQuery.of(context);
    final hasTabBar = route != null && route == AppTabBar.route.value;
    final inline = route != null && route == inlineRoute.value;
    final visible = track != null && route is! PopupRoute && !inline;
    final extra = visible && !hasTabBar ? _height + _gap * 2 : 0.0;
    return Stack(
      children: [
        MediaQuery(
          data: media.copyWith(
            padding:
                media.padding.copyWith(bottom: media.padding.bottom + extra),
            viewPadding: media.viewPadding
                .copyWith(bottom: media.viewPadding.bottom + extra),
          ),
          child: child,
        ),
        if (visible)
          Positioned(
            left: AppSpacing.m,
            right: AppSpacing.m,
            bottom: media.padding.bottom +
                _gap +
                (hasTabBar ? AppTabBar.height : 0),
            height: _height,
            // Navigator 바깥이라 툴팁·잉크가 쓸 Overlay를 따로 둔다.
            child: Overlay(
              initialEntries: [
                OverlayEntry(
                  builder: (_) => Theme(
                    data: AppTheme.light,
                    child: MiniPlayer(
                      onOpen: () {
                        final context = Get.overlayContext;
                        if (context != null) showNowPlayingSheet(context);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// 하단 탭 화면에서 미니 플레이어에 가려지는 아래쪽 높이. 안 떠 있으면 0.
///
/// 탭 화면을 이만큼 자르지 않고, 목록이 맨 끝에 이만큼 여백을 더한다.
/// 그래야 미니 플레이어 뒤로 내용이 이어져 보이고, 밀어서 닫을 때 빈 바탕이 드러나지 않는다.
/// 새 화면으로 열렸을 때(탭 밖)는 [NowPlayingOverlay]가 늘린 MediaQuery 여백을 쓰므로 0이다.
class MiniPlayerInset extends InheritedWidget {
  const MiniPlayerInset({
    super.key,
    required this.height,
    required super.child,
  });

  final double height;

  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MiniPlayerInset>()?.height ??
      0;

  @override
  bool updateShouldNotify(MiniPlayerInset oldWidget) =>
      height != oldWidget.height;
}

/// 맨 위 화면(라우트)을 알려 준다. 미니 플레이어 자리를 정하는 데 쓴다.
class NowPlayingRouteObserver extends NavigatorObserver {
  NowPlayingRouteObserver._();

  static final instance = NowPlayingRouteObserver._();

  final top = ValueNotifier<Route<Object?>?>(null);

  /// 지금 맨 위 화면. [top]은 다음 프레임에야 바뀌므로 비교는 이 값으로 한다.
  ///
  /// 로그인하면 홈을 올린 직후 같은 프레임에 로그인 화면을 치우는데, 아직 안 바뀐 [top]과
  /// 비교하면 맨 위가 치워진 줄 알고 홈 대신 그 아래 화면을 맨 위로 잘못 기억한다.
  Route<Object?>? _current;

  @override
  void didPush(Route<Object?> route, Route<Object?>? previousRoute) =>
      _set(route);

  @override
  void didPop(Route<Object?> route, Route<Object?>? previousRoute) =>
      _set(previousRoute);

  @override
  void didRemove(Route<Object?> route, Route<Object?>? previousRoute) {
    if (_current == route) _set(previousRoute);
  }

  @override
  void didReplace({Route<Object?>? newRoute, Route<Object?>? oldRoute}) {
    if (_current == oldRoute) _set(newRoute);
  }

  // 화면 전환 도중(build 중)에 불릴 수 있어 다음 프레임에 바꾼다.
  void _set(Route<Object?>? route) {
    _current = route;
    WidgetsBinding.instance.addPostFrameCallback((_) => top.value = _current);
  }
}

class _PlayableArt extends StatelessWidget {
  const _PlayableArt({
    required this.cover,
    required this.status,
    required this.playing,
    required this.onToggle,
  });

  final ImageProvider? cover;
  final PreviewStatus status;
  final bool playing;
  final VoidCallback onToggle;

  static double get _size => 72.0.w;

  @override
  Widget build(BuildContext context) {
    final art = AlbumArt(image: cover, size: _size, radius: AppRadius.s);
    if (status == PreviewStatus.missing) return art;
    final loading = status == PreviewStatus.loading;
    return Semantics(
      button: true,
      label: playing ? '미리 듣기 멈추기' : '미리 듣기 재생',
      child: GestureDetector(
        onTap: loading ? null : onToggle,
        child: Stack(
          alignment: Alignment.center,
          children: [
            art,
            ClipOval(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 6.w, sigmaY: 6.w),
                child: Container(
                  width: 32.w,
                  height: 32.w,
                  color: Colors.black.withValues(alpha: 0.35),
                  alignment: Alignment.center,
                  child: loading
                      ? SizedBox.square(
                          dimension: 14.w,
                          child: const CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : Icon(
                          playing
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 20.w,
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 제목 옆 "미리 듣기" 칩: 전곡이 아니라 30초 미리 듣기라는 걸 알린다.
class _PreviewChip extends StatelessWidget {
  const _PreviewChip();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 2.w),
      decoration: BoxDecoration(
        color: c.accentMuted,
        borderRadius: AppRadius.borderFull,
      ),
      child: Text('미리 듣기',
          style: context.textStyles.labelSmall?.copyWith(
              color: c.accentText,
              fontSize: 11.sp,
              fontWeight: FontWeight.w600)),
    );
  }
}

/// 가수 이름 아래의 얇은 재생 막대와 시간
class _PreviewProgress extends StatelessWidget {
  const _PreviewProgress({required this.state});

  final PreviewState? state;

  static String _time(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final position = state?.position ?? Duration.zero;
    final duration = state?.duration ?? const Duration(seconds: 30);
    final progress = duration.inMilliseconds == 0
        ? 0.0
        : (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
    final small = t.labelSmall?.copyWith(
      color: c.textTertiary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 10.w,
          child: LayoutBuilder(
            builder: (context, box) {
              final x = box.maxWidth * progress;
              return Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.centerLeft,
                children: [
                  Container(
                    height: 3.w,
                    decoration: BoxDecoration(
                      color: c.surfaceMuted,
                      borderRadius: AppRadius.borderFull,
                    ),
                  ),
                  Container(
                    width: x,
                    height: 3.w,
                    decoration: BoxDecoration(
                      color: c.textPrimary,
                      borderRadius: AppRadius.borderFull,
                    ),
                  ),
                  Positioned(
                    left: x - 5.w,
                    child: Container(
                      width: 10.w,
                      height: 10.w,
                      decoration: BoxDecoration(
                        color: c.textPrimary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            Text(_time(position), style: small),
            const Spacer(),
            Text(_time(duration), style: small),
          ],
        ),
      ],
    );
  }
}
