import 'dart:math';
import 'dart:ui' as ui;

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
import 'package:music_is_life/presentation/music/widgets/track_player_sheet.dart';
import 'package:music_is_life/domain/models/user_profile.dart';

/// 라운지 몰입형 카드 한 장: 흐린 앨범 배경 · 작성자 · 앨범과 LP · 이야기 · B면 듣기 · 반응
class LoungeStoryPage extends StatelessWidget {
  const LoungeStoryPage({
    super.key,
    required this.content,
    required this.now,
    this.coveredBottom = 0,
  });

  final Content content;
  final DateTime now;

  /// 카드 아래쪽이 미니 플레이어에 가려지는 높이. 울림·들어보기 줄을 그 위로 올린다.
  final double coveredBottom;

  ContentsController get _contents => Get.find<ContentsController>();

  Future<void> _toggleResonance(BuildContext context) async {
    final result = await _contents.toggleLike(content);
    if (result case Failed(:final failure) when context.mounted) {
      showErrorSnackBar(context, failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.textStyles;
    // 라운지 피드는 곡이 붙은 이야기만 넘겨준다.
    final track = content.track!;
    final cover = networkImageOrNull(track.imageUrl);
    final isMine = content.authorUid == _contents.uid;

    return ClipRRect(
      borderRadius: AppRadius.borderXxl,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Color(0xFF222222)),
          if (cover != null)
            Transform.scale(
              scale: 1.4,
              child: ImageFiltered(
                imageFilter: ui.ImageFilter.blur(sigmaX: 34, sigmaY: 34),
                child: Image(
                  image: cover,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
          const ColoredBox(color: Color(0x4D000000)),
          const Align(
            alignment: Alignment.bottomCenter,
            child: FractionallySizedBox(
              heightFactor: 0.5,
              widthFactor: 1,
              child: ColoredBox(color: Color(0x4D000000)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, _paddingBottom),
            child: TweenAnimationBuilder<double>(
              tween: Tween(
                  end: coveredBottom == 0
                      ? 0
                      : max(0, coveredBottom - _paddingBottom + AppSpacing.s)),
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              builder: (context, lift, _) => LayoutBuilder(
                builder: (context, constraints) {
                  // 작성자 줄·제목·본문·B면 듣기·반응 줄이 쓰는 높이를 빼고 남는 만큼
                  // 앨범을 키운다. 세로가 짧은 화면에서도 카드가 넘치지 않게 하기 위해서다.
                  // 본문은 실제 줄 수(최대 [_bodyMaxLines])만큼만 자리를 잡아서, 짧은 글은 앨범이 줄지 않는다.
                  // 본문이 잘릴 때 "더보기" 한 줄(20)도 들어갈 수 있게 남겨 둔다.
                  final bodyStyle = t.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.88),
                  );
                  final bodyHeight = _bodyHeight(
                      context, content.body, bodyStyle, constraints.maxWidth);
                  final reserved = _reservedWithoutBody + bodyHeight;
                  final fullSize = (constraints.maxHeight - reserved)
                      .clamp(96.0, 236.0)
                      .floorToDouble();
                  final hasMore = textExceedsLines(
                    context,
                    text: content.body,
                    style: bodyStyle,
                    maxLines: _bodyMaxLines,
                    maxWidth: constraints.maxWidth,
                  );
                  // 버튼 줄을 올릴 때는 제목 둘째 줄·"더보기"처럼 비어 있는 자리부터 쓴다.
                  // 그래도 모자랄 때(글이 길거나 세로가 짧은 폰)만 앨범을 줄인다.
                  final titleStyle =
                      t.headlineSmall?.copyWith(color: Colors.white);
                  final spare = (hasMore ? 0.0 : _readMoreHeight) +
                      _textHeight(context, '가\n가', titleStyle,
                          constraints.maxWidth, 2) -
                      _textHeight(context, content.title, titleStyle,
                          constraints.maxWidth, 2);
                  final albumSize = lift == 0
                      ? fullSize
                      : min(
                          fullSize,
                          max(64.0,
                              constraints.maxHeight - reserved + spare - lift));
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StreamBuilder<UserProfile?>(
                        stream: _contents.watchAuthor(content.authorUid),
                        builder: (context, snapshot) => AuthorHeader(
                          name: content.authorName,
                          avatar: networkImageOrNull(
                              snapshot.data?.avatarTrack?.imageUrl),
                          storyIndex: storyIndexOf(content),
                          dayCount: snapshot.data.dayCount(now),
                          // 칭호는 이름 옆 배지 대신 앨범 옆 레코드판으로 보여 준다.
                          onImage: true,
                          trailing: isMine
                              ? null
                              : FollowButton(
                                  uid: content.authorUid, onImage: true),
                          // 프로필 사진·이름을 누르면 미니 프로필 시트를 연다.
                          onTap: snapshot.data == null
                              ? null
                              : () => showMiniProfile(context, snapshot.data!),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.l),
                      StreamBuilder<UserProfile?>(
                        stream: _contents.watchAuthor(content.authorUid),
                        builder: (context, snapshot) => AlbumWithRecord(
                          cover: cover,
                          size: albumSize,
                          title: snapshot.data.recordTitle(now),
                          semanticLabel: '${track.name} 앨범 커버',
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        content.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: titleStyle,
                      ),
                      const SizedBox(height: AppSpacing.s),
                      Text(
                        content.body,
                        maxLines: _bodyMaxLines,
                        overflow: TextOverflow.ellipsis,
                        style: bodyStyle,
                      ),
                      // 본문이 잘릴 때만 원문 전체가 있는 게시물 상세로 가는 "더보기"를 띄운다.
                      if (hasMore)
                        ReadMoreButton(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  ContentDetailScreen(content: content),
                            ),
                          ),
                        ),
                      const Spacer(),
                      // 울림(왼쪽) · 해시태그(오른쪽)를 듣기 줄 위에 둔다.
                      ReactionBar(
                        hashTags: content.hashTags,
                        resonanceCount: content.likeCount,
                        resonated: _contents.isLikedByMe(content),
                        onResonance: () => _toggleResonance(context),
                        onImage: true,
                        resonanceFirst: true,
                      ),
                      const SizedBox(height: AppSpacing.s),
                      _ListenBar(
                        trackName: track.name,
                        artistName: track.artistsName,
                        onTap: () => playTrackPreview(
                          context,
                          title: track.name,
                          artist: track.artistsName,
                          cover: cover,
                        ),
                      ),
                      SizedBox(height: lift),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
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
            child: title != null
                ? _TitleRecord(title: title!, size: record, cover: cover)
                : Container(
                    width: record,
                    height: record,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      // 반복되는 원형 그라디언트로 LP 홈을 그린다.
                      gradient: RadialGradient(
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
                            color: Color(0x59000000),
                            blurRadius: 30,
                            offset: Offset(0, 10)),
                      ],
                    ),
                    child: ClipOval(
                      child: AlbumArt(
                          image: cover, size: record * 0.35, radius: 0),
                    ),
                  ),
          ),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x73000000),
                    blurRadius: 40,
                    offset: Offset(0, 18)),
              ],
            ),
            child: AlbumArt(
              image: cover,
              size: size,
              radius: 16,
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

/// "B면 듣기 · 곡 — 가수": 누르면 재생 시트가 열린다.
class _ListenBar extends StatelessWidget {
  const _ListenBar({
    required this.trackName,
    required this.artistName,
    required this.onTap,
  });

  final String trackName;
  final String artistName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: AppRadius.borderFull,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Material(
          color: const Color(0x29FFFFFF),
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: 46,
              child: Row(
                children: [
                  const SizedBox(width: 6),
                  Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                        color: Colors.white, shape: BoxShape.circle),
                    child: const Icon(Icons.play_arrow_rounded,
                        size: 20, color: Color(0xFF111111)),
                  ),
                  const SizedBox(width: AppSpacing.s + 2),
                  Expanded(
                    child: Text(
                      '$trackName — $artistName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textStyles.labelLarge?.copyWith(
                        fontSize: 13,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.m),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 라운지 카드에 보이는 본문 줄 수. 넘치면 "더보기"로 상세 화면에서 원문을 본다.
const _bodyMaxLines = 5;

/// 앨범 크기를 정할 때 빼는 높이 중 본문을 뺀 나머지
/// (작성자 줄·간격·제목 두 줄·B면 듣기·반응 줄·"더보기" 한 줄)
const _reservedWithoutBody = 272.0;

/// [_reservedWithoutBody]에 든 "더보기" 한 줄
const _readMoreHeight = 20.0;

/// 카드 안쪽 아래 여백
const _paddingBottom = 12.0;

/// 본문이 카드에서 실제로 차지하는 높이 (최대 [_bodyMaxLines]줄)
double _bodyHeight(
    BuildContext context, String body, TextStyle? style, double maxWidth) {
  if (body.trim().isEmpty) return 0;
  return _textHeight(context, body, style, maxWidth, _bodyMaxLines);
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
