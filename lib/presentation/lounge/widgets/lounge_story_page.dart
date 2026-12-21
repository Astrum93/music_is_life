import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:music_is_life/presentation/my_page/widgets/mini_profile_sheet.dart';
import 'package:music_is_life/presentation/content/widgets/content_detail_screen.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';
import 'package:music_is_life/presentation/core/widgets/app_snackbar.dart';
import 'package:music_is_life/domain/models/content.dart';
import 'package:music_is_life/presentation/core/controllers/contents_controller.dart';
import 'package:music_is_life/presentation/core/utils/story_stats.dart';
import 'package:music_is_life/presentation/friends/widgets/follow_button.dart';
import 'package:music_is_life/presentation/lounge/widgets/album_backdrop.dart';
import 'package:music_is_life/presentation/lounge/widgets/lounge_player.dart';
import 'package:music_is_life/domain/models/user_profile.dart';

/// 라운지 이야기 한 장: 앨범 사진이 화면 전체를 채우고, 어두운 막 위에 글을 얹는다.
///
/// 작성자 · 제목 · 본문 · 울림 · 플레이어를 아래쪽에 모은다.
class LoungeStoryPage extends StatelessWidget {
  const LoungeStoryPage({
    super.key,
    required this.content,
    required this.now,
    required this.playing,
    required this.onPlay,
    required this.onOpenPlayer,
    required this.topInset,
    required this.bottomInset,
    required this.scroll,
    required this.scrolled,
  });

  final Content content;
  final DateTime now;

  /// 이 이야기의 곡을 듣는 중인지
  final bool playing;
  final VoidCallback onPlay;
  final VoidCallback onOpenPlayer;

  /// 앱바 아래 끝. 글은 여기에 닿기 전에 서서히 사라진다.
  final double topInset;

  /// 탭 바가 가리는 높이
  final double bottomInset;

  /// 넘기는 중인지 알려 주는 것 (이 장의 위치가 바뀔 때마다 [scrolled]를 다시 읽는다)
  final Listenable scroll;

  /// 이 장이 제자리에서 위로 올라간 거리. 아래에 있으면 음수.
  final double Function() scrolled;

  /// 플레이어 아래 끝에서 탭 바까지
  static double get playerGap => 12.0.w;
  static double get left => 16.0.w;

  /// 오른쪽은 위치 눈금 자리만큼 더 띄운다.
  static double get right => 24.0.w;

  ContentsController get _contents => Get.find<ContentsController>();

  Future<void> _toggleResonance(BuildContext context) async {
    final result = await _contents.toggleLike(content);
    if (result case Failed(:final failure) when context.mounted) {
      showErrorSnackBar(context, failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
              child: AlbumBackdrop(imageUrl: content.track!.imageUrl)),
          AnimatedBuilder(
            animation: scroll,
            builder: (context, child) {
              final dy = scrolled();
              return ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (rect) {
                  // 제자리이거나 아래에 있으면 다 보인다.
                  if (dy <= 0) {
                    return const LinearGradient(
                            colors: [Colors.black, Colors.black])
                        .createShader(rect);
                  }
                  double at(double y) => ((y + dy) / rect.height).clamp(0, 1);
                  return LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: const [Colors.transparent, Colors.black],
                    stops: [at(topInset - 8.w), at(topInset + 40.w)],
                  ).createShader(rect);
                },
                child: child,
              );
            },
            child: Padding(
              padding: EdgeInsets.only(
                left: left,
                right: right,
                bottom: bottomInset + playerGap,
              ),
              child: LayoutBuilder(builder: _body),
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, BoxConstraints constraints) {
    final t = context.textStyles;
    final track = content.track!;
    final isMine = content.authorUid == _contents.uid;
    final width = constraints.maxWidth;
    final titleStyle = t.headlineSmall?.copyWith(color: Colors.white);
    final bodyStyle =
        t.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.92));
    final lines = _bodyLines(context, constraints, titleStyle, bodyStyle);
    final hasMore = textExceedsLines(
      context,
      text: content.body,
      style: bodyStyle,
      maxLines: lines,
      maxWidth: width,
    );

    // 글자를 아주 크게 해도 넘치지 않게, 모자라면 위쪽이 앱바 뒤로 들어간다. (손으로 밀리지는 않는다)
    return Align(
      alignment: Alignment.bottomCenter,
      child: SingleChildScrollView(
        reverse: true,
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StreamBuilder<UserProfile?>(
              stream: _contents.watchAuthor(content.authorUid),
              builder: (context, snapshot) => AuthorHeader(
                name: content.authorName,
                avatar:
                    networkImageOrNull(snapshot.data?.avatarTrack?.imageUrl),
                storyIndex: storyIndexOf(content),
                dayCount: snapshot.data.dayCount(now),
                // 칭호는 이름 옆 배지로 보여 준다.
                title: snapshot.data.recordTitle(now),
                onImage: true,
                trailing: isMine
                    ? null
                    : FollowButton(uid: content.authorUid, onImage: true),
                // 프로필 사진·이름을 누르면 미니 프로필 시트를 연다.
                onTap: snapshot.data == null
                    ? null
                    : () => showMiniProfile(context, snapshot.data!),
              ),
            ),
            SizedBox(height: AppSpacing.m),
            Text(
              content.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: titleStyle,
            ),
            if (content.body.trim().isNotEmpty) ...[
              SizedBox(height: 6.w),
              Text(
                content.body,
                maxLines: lines,
                overflow: TextOverflow.ellipsis,
                style: bodyStyle,
              ),
            ],
            // 본문이 잘릴 때만 원문 전체가 있는 게시물 상세로 가는 "더보기"를 띄운다.
            if (hasMore)
              ReadMoreButton(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ContentDetailScreen(content: content),
                  ),
                ),
              ),
            SizedBox(height: 14.w),
            // 울림(왼쪽) · 해시태그(오른쪽)를 플레이어 위에 둔다.
            ReactionBar(
              hashTags: content.hashTags,
              resonanceCount: content.likeCount,
              resonated: _contents.isLikedByMe(content),
              onResonance: () => _toggleResonance(context),
              onImage: true,
              resonanceFirst: true,
            ),
            SizedBox(height: AppSpacing.m),
            AnimatedBuilder(
              animation: scroll,
              builder: (context, child) {
                // 튼 채로 올라가기 시작하면 같은 자리에서 앱바까지 가는 플레이어가 대신 그린다.
                final handedOver = playing && scrolled() > 0;
                return IgnorePointer(
                  ignoring: handedOver,
                  child: Opacity(opacity: handedOver ? 0 : 1, child: child),
                );
              },
              child: LoungePlayer(
                title: track.name,
                artist: track.artistsName,
                active: playing,
                onPlay: onPlay,
                onOpen: onOpenPlayer,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 본문 줄 수: 앱바에 플레이어가 합쳐져도 가리지 않을 만큼, 최대 [_maxLines]줄
  int _bodyLines(BuildContext context, BoxConstraints constraints,
      TextStyle? titleStyle, TextStyle? bodyStyle) {
    final width = constraints.maxWidth;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final others = 42.w * max(1, scale) + // 작성자
        AppSpacing.m +
        _textHeight(context, content.title, titleStyle, width, 2) +
        6.w +
        24.w * max(1, scale) + // 더보기
        14.w +
        ResonanceButton.diameter +
        AppSpacing.m +
        LoungePlayer.height;
    final free = constraints.maxHeight -
        topInset -
        LoungePlayer.mergedHeight -
        AppSpacing.m -
        others;
    final line = _textHeight(context, '가', bodyStyle, width, 1);
    return (free / line).floor().clamp(1, _maxLines);
  }

  static const _maxLines = 5;
}

double _textHeight(BuildContext context, String text, TextStyle? style,
    double maxWidth, int maxLines) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    maxLines: maxLines,
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
  )..layout(maxWidth: maxWidth);
  final height = painter.height;
  painter.dispose();
  return height;
}

/// 앨범 재킷 뒤로 LP판이 반쯤 빠져나온 모양
///
/// 작성자의 레코드 칭호가 있으면 그 칭호의 레코드판(배지 그림)이 빠져나온다.
class AlbumWithRecord extends StatelessWidget {
  const AlbumWithRecord({
    super.key,
    required this.cover,
    required this.size,
    this.title,
    this.semanticLabel,
  });

  final ImageProvider? cover;
  final double size;

  /// 작성자의 이번 Vol 레코드 칭호. 없으면 기본 검은 판.
  final RecordTitle? title;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final record = size * 0.93;
    return SizedBox(
      width: size * 0.47 + record,
      height: size,
      child: Stack(
        children: [
          Positioned(
            left: size * 0.47,
            top: (size - record) / 2,
            child: RecordDisc(size: record, cover: cover, title: title),
          ),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16.w),
              boxShadow: [
                BoxShadow(
                    color: const Color(0x73000000),
                    blurRadius: 40.w,
                    offset: Offset(0, 18.w)),
              ],
            ),
            child: AlbumArt(
              image: cover,
              size: size,
              radius: 16.w,
              semanticLabel: semanticLabel,
            ),
          ),
        ],
      ),
    );
  }
}

/// 칭호 레코드판. 배지 그림은 원판이 크기의 86%라(둘레는 그림자 자리) 원판 지름이 [size]가 되게 키운다.
class _TitleRecord extends StatelessWidget {
  const _TitleRecord({
    required this.title,
    required this.size,
    required this.cover,
  });

  final RecordTitle title;
  final double size;

  /// 가운데 라벨 자리에 넣는 앨범 표지 (기본 판처럼 앨범 옆으로 살짝 보인다)
  final ImageProvider? cover;

  @override
  Widget build(BuildContext context) {
    final full = size / 0.86;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          OverflowBox(
            maxWidth: full,
            maxHeight: full,
            child: ExcludeSemantics(
              child: RecordBadge(title, size: full),
            ),
          ),
          // 배지 그림의 라벨 지름(원판의 35.5%)에 앨범 표지를 덮는다.
          ClipOval(
            child: AlbumArt(image: cover, size: size * 0.355, radius: 0),
          ),
        ],
      ),
    );
  }
}

/// 레코드판 하나. [title]이 있으면 그 칭호의 판(배지 그림), 없으면 기본 검은 판.
class RecordDisc extends StatelessWidget {
  const RecordDisc(
      {super.key, required this.size, required this.cover, this.title});

  final double size;
  final ImageProvider? cover;
  final RecordTitle? title;

  @override
  Widget build(BuildContext context) {
    return title != null
        ? _TitleRecord(title: title!, size: size, cover: cover)
        : Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              // 반복되는 원형 그라디언트로 LP 홈을 그린다.
              gradient: const RadialGradient(
                colors: [
                  Color(0xFF1C1C1C),
                  Color(0xFF1C1C1C),
                  Color(0xFF101010),
                  Color(0xFF101010),
                ],
                stops: [0, 0.5, 0.5, 1],
                radius: 0.02,
                tileMode: TileMode.repeated,
              ),
              boxShadow: [
                BoxShadow(
                    color: const Color(0x59000000),
                    blurRadius: 30.w,
                    offset: Offset(0, 10.w)),
              ],
            ),
            child: ClipOval(
              child: AlbumArt(image: cover, size: size * 0.35, radius: 0),
            ),
          );
  }
}
