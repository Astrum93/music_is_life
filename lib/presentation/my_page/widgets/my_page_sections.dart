import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:music_is_life/domain/models/taste.dart';
import 'package:flutter/rendering.dart';
import 'package:music_is_life/presentation/my_page/widgets/taste_widgets.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';
import 'package:music_is_life/domain/models/content.dart';
import 'package:music_is_life/presentation/core/utils/story_stats.dart';
import 'package:music_is_life/domain/models/record_progress.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/presentation/my_page/widgets/edit_profile_screen.dart';

/// 내 레코드 맨 위 검은 카드 하나: 프로필 · 소개 · 인생곡 · 이번 Vol 스펙트럼 · 칭호 진행 · 이야기 쓰기
///
/// 스펙트럼은 올해(이번 집) 기록한 날마다 한 줄씩, 빈 날 없이 꽉 채운다.
/// 칭호 진행과 [이야기 쓰기]·[프로필 수정]은 내 레코드에만 있다.
class RecordCard extends StatelessWidget {
  const RecordCard({
    super.key,
    required this.profile,
    required this.stories,
    required this.volume,
    required this.now,
    required this.dayCount,
    required this.recordedDays,
    required this.followers,
    required this.following,
    required this.onPlayTrack,
    this.onEditProfile,
    this.onChooseTrack,
    this.onWrite,
    this.isMine = true,
    this.volumes = const [],
    this.onOpenVolume,
    this.shortcuts,
    this.hiddenNotice,
  });

  /// 레코드 공개 범위 때문에 볼 수 없을 때 스펙트럼·디스코그래피 자리에 두는 안내.
  /// null이면 레코드를 그대로 보여 준다.
  final Widget? hiddenNotice;

  /// [이야기 쓰기] 위에 두는 바로가기 줄 (내 레코드에만)
  final Widget? shortcuts;

  /// 디스코그래피 (최신 해가 앞). 비어 있으면 디스코그래피 카드를 두지 않는다.
  final List<DiscographyVolume> volumes;

  /// 디스코그래피 커버를 누르면 그 집의 앨범 상세를 연다.
  final ValueChanged<DiscographyVolume>? onOpenVolume;

  final UserProfile profile;

  /// 이야기 (오래된 순)
  final List<Content> stories;

  /// 이번 Vol. 기록이 없으면 null
  final RecordVolume? volume;
  final DateTime now;

  /// DAY 1부터 오늘까지의 날 수
  final int dayCount;

  /// 가입 후 기록한 전체 날 수
  final int recordedDays;
  final int followers;
  final int following;
  final VoidCallback onPlayTrack;

  /// 내 레코드가 아니면 null (프로필 수정·인생곡 정하기·이야기 쓰기를 하지 않는다)
  final VoidCallback? onEditProfile;
  final VoidCallback? onChooseTrack;
  final VoidCallback? onWrite;

  /// 내 레코드인지. 다른 사람의 레코드면 안내 문구를 바꾸고 칭호 진행·버튼을 숨긴다.
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final w = c.onInverseSurface;
    final muted = c.onInverseSurfaceMuted;
    final small =
        t.labelSmall?.copyWith(color: muted, fontWeight: FontWeight.w400);
    final v = volume;
    final days = v?.recordedDays ?? 0;
    final colors = v == null ? const <Color>[] : recordVolumeColors(stories, v);
    final volumeNumber = v?.volume ?? 1;

    // 화면 맨 위부터 가로로 꽉 찬 검정 영역. 위쪽은 인생곡 앨범을 배경으로 깐다.
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.inverseSurface,
        borderRadius:
            BorderRadius.vertical(bottom: Radius.circular(AppRadius.xl)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Hero(
            image: networkImageOrNull(profile.track?.imageUrl),
            background: c.inverseSurface,
            // 배경은 인생곡, 이름 왼쪽은 프로필 사진(고른 앨범). 둘이 다를 수 있다.
            // 이름 아래에는 이번 집 스펙트럼을 얇게 한 줄 (자세한 건 '나의 기록' 카드에)
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    if (profile.avatarTrack case final avatar?) ...[
                      DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14.w),
                          border: Border.all(color: w.withValues(alpha: 0.2)),
                        ),
                        child: AlbumArt(
                          image: networkImageOrNull(avatar.imageUrl),
                          size: 52.w,
                          radius: 14.w,
                          semanticLabel: '프로필 사진 ${avatar.name}',
                        ),
                      ),
                      SizedBox(width: 12.w),
                    ],
                    Expanded(
                      child: NameWithRecordBadge(
                        name: profile.userName,
                        title: v?.title,
                        style: t.headlineMedium?.copyWith(color: w),
                        onDark: true,
                      ),
                    ),
                  ],
                ),
                if (hiddenNotice == null) ...[
                  SizedBox(height: 12.w),
                  LifeSpectrum(
                    colors: colors,
                    height: 18.w,
                    radius: AppRadius.xs,
                    emptyColor: w.withValues(alpha: 0.12),
                    semanticLabel: '$volumeNumber집 스펙트럼',
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 20.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Meta(
                  dayCount: dayCount,
                  recordedDays: recordedDays,
                  followers: followers,
                  following: following,
                ),
                SizedBox(height: AppSpacing.m),
                _Introduction(
                  text: profile.introduction,
                  emptyText: isMine ? '소개를 적어 보세요' : '아직 소개가 없어요',
                  onEdit: onEditProfile,
                ),
                // 인생곡과 취향은 제목으로 구역을 나눈다. (프로필 수정 화면과 같은 구성)
                if (profile.track != null || isMine) ...[
                  SizedBox(height: AppSpacing.xl),
                  _SectionHeader(
                      title: isMine ? '나의 인생곡' : '인생곡', en: 'LIFE SONG'),
                  _LifeSongCard(
                    track: profile.track,
                    onChooseTrack: onChooseTrack,
                    onPlayTrack: onPlayTrack,
                  ),
                ],
                // 취향 카드 → (옆으로 넘기면) 스펙트럼·칭호 카드
                SizedBox(height: AppSpacing.xl),
                _CardCarousel(
                  headers: [
                    if (!profile.taste.isEmpty)
                      (isMine ? '나의 취향' : '취향', 'TASTE'),
                    (isMine ? '나의 기록' : '기록', 'RECORD'),
                    if (volumes.isNotEmpty && hiddenNotice == null)
                      ('디스코그래피', 'DISCOGRAPHY'),
                  ],
                  pages: [
                    if (!profile.taste.isEmpty)
                      _TasteCard(taste: profile.taste),
                    if (hiddenNotice case final notice?)
                      notice
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  '$volumeNumber집 LIFE SPECTRUM',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.display(
                                      size: 12.w,
                                      weight: FontWeight.w700,
                                      color: muted),
                                ),
                              ),
                              SizedBox(width: 8.w),
                              Text('하루 = 한 줄', style: small),
                            ],
                          ),
                          SizedBox(height: 4.w),
                          Text(
                            v == null
                                ? '첫 이야기를 남기면 스펙트럼이 시작돼요'
                                : days == 0
                                    ? '${v.volume}집이 시작됐어요'
                                    : '올해 ${formatCount(days)}일을 기록했어요',
                            style: t.titleLarge
                                ?.copyWith(fontSize: 20.sp, color: w),
                          ),
                          SizedBox(height: AppSpacing.m),
                          LifeSpectrum(
                            colors: colors,
                            height: 84.w,
                            emptyColor: w.withValues(alpha: 0.08),
                            semanticLabel:
                                '$volumeNumber집에 기록한 $days일로 그린 스펙트럼',
                          ),
                          if (v != null) ...[
                            SizedBox(height: 6.w),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${v.start.year}년 · ${v.volume}집',
                                  style: small,
                                ),
                                Text('${formatCount(v.daysLeft(now))}일 남음',
                                    style: small),
                              ],
                            ),
                          ],
                          if (isMine) ...[
                            SizedBox(height: 18.w),
                            _TitleTrack(days: days),
                          ],
                        ],
                      ),
                    if (volumes.isNotEmpty && hiddenNotice == null)
                      DiscographyGrid(
                        volumes: volumes,
                        now: now,
                        onOpen: (v) => onOpenVolume?.call(v),
                      ),
                  ],
                ),
                if (isMine) ...[
                  SizedBox(height: 18.w),
                  if (shortcuts case final shortcuts?) ...[
                    shortcuts,
                    SizedBox(height: AppSpacing.m),
                  ],
                  Row(
                    children: [
                      // 폭 390 화면에서도 '프로필 수정'이 한 줄에 들어가도록 3:2로 나눈다.
                      Expanded(
                        flex: 3,
                        child: FilledButton(
                          onPressed: onWrite,
                          style: FilledButton.styleFrom(
                            minimumSize: Size(0, 44.w),
                            padding: EdgeInsets.symmetric(horizontal: 12.w),
                            backgroundColor: w,
                            foregroundColor: c.inverseSurface,
                          ),
                          child: const Text('이야기 쓰기'),
                        ),
                      ),
                      SizedBox(width: AppSpacing.s),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          onPressed: onEditProfile,
                          style: FilledButton.styleFrom(
                            minimumSize: Size(0, 44.w),
                            padding: EdgeInsets.symmetric(horizontal: 12.w),
                            backgroundColor: w.withValues(alpha: 0.12),
                            foregroundColor: w,
                          ),
                          child: const Text('프로필 수정',
                              maxLines: 1, softWrap: false),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 소개: 최대 3줄 (소개는 카드에서 3줄 안에 들어가게만 쓸 수 있어서 늘 전부 보인다)
///
/// 글을 누르면 소개 수정([onEdit])이 열린다. 다른 사람의 레코드면 [onEdit]이 null이다.
class _Introduction extends StatelessWidget {
  /// 소개 카드 안쪽 가로 여백
  static double get paddingX => 14.0.w;

  const _Introduction({
    required this.text,
    required this.emptyText,
    required this.onEdit,
  });

  final String text;
  final String emptyText;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final empty = text.trim().isEmpty;
    final style = EditProfileScreen.cardStyle(context)?.copyWith(
      color: empty
          ? c.onInverseSurfaceMuted
          : c.onInverseSurface.withValues(alpha: 0.9),
    );
    // 짧은 소개도 소개글로 보이도록, 늘 3줄 높이의 카드에 담는다.
    final lineHeight = (style?.fontSize ?? 14) * (style?.height ?? 1.55);
    return Material(
      color: c.onInverseSurface.withValues(alpha: 0.07),
      borderRadius: AppRadius.borderL,
      child: InkWell(
        onTap: onEdit,
        borderRadius: AppRadius.borderL,
        child: Padding(
          // 가로 여백은 EditProfileScreen.cardTextWidth와 맞춘다. (3줄 검사 폭)
          padding: EdgeInsets.symmetric(
              horizontal: _Introduction.paddingX, vertical: 12.w),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: double.infinity,
              minHeight: lineHeight * EditProfileScreen.maxLines,
            ),
            child: Text(
              empty ? emptyText : text.trim(),
              // 예전에 길게 저장된 소개도 3줄까지만 그린다.
              maxLines: EditProfileScreen.maxLines,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
        ),
      ),
    );
  }
}

/// 레코드 맨 위: 인생곡 앨범을 화면 폭 가득 깔고, 아래쪽은 검정으로 녹아들게 한다.
/// 이름([child])은 앨범 아래쪽에 겹친다. 인생곡이 없으면 앨범 없이 검정만.
///
/// 상태 표시줄 밑까지 깔리므로 위쪽은 살짝 어둡게 해서 시계·설정 버튼이 보이게 한다.
class _Hero extends StatelessWidget {
  const _Hero(
      {required this.image, required this.background, required this.child});

  final ImageProvider? image;
  final Color background;
  final Widget child;

  /// 앨범이 있을 때 높이 (화면의 3분의 1쯤)
  static double get height => 290.0.w;

  @override
  Widget build(BuildContext context) {
    final image = this.image;
    final top = MediaQuery.paddingOf(context).top;
    if (image == null) {
      return Padding(
        padding: EdgeInsets.fromLTRB(20.w, top + 56.w, 20.w, 8.w),
        child: child,
      );
    }
    return SizedBox(
      height: height + top,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image(
            image: image,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.45),
                  Colors.transparent,
                  background.withValues(alpha: 0),
                  background.withValues(alpha: 0.85),
                  background,
                ],
                stops: const [0, 0.3, 0.5, 0.88, 1],
              ),
            ),
          ),
          Positioned(left: 20.w, right: 20.w, bottom: 8.w, child: child),
        ],
      ),
    );
  }
}

/// "D+412 · 기록한 날 287일 · 팔로워 5 · 팔로잉 5"
class _Meta extends StatelessWidget {
  const _Meta({
    required this.dayCount,
    required this.recordedDays,
    required this.followers,
    required this.following,
  });

  final int dayCount;
  final int recordedDays;
  final int followers;
  final int following;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Text.rich(
      TextSpan(children: [
        TextSpan(
          text: dayCount == 0 ? 'DAY 1' : formatDayCount(dayCount),
          style: AppTypography.display(
            size: 13.w,
            weight: FontWeight.w800,
            color: c.onInverseSurface,
          ),
        ),
        TextSpan(
            text: ' · 기록한 날 ${formatCount(recordedDays)}일'
                ' · 팔로워 ${formatCount(followers)}'
                ' · 팔로잉 ${formatCount(following)}'),
      ]),
      style: context.textStyles.bodySmall
          ?.copyWith(color: c.onInverseSurfaceMuted),
    );
  }
}

/// 구역 제목: "나의 인생곡  LIFE SONG"
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.en});

  final String title;
  final String en;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.only(bottom: 10.w),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(title,
              style: context.textStyles.titleSmall?.copyWith(
                  color: c.onInverseSurface, fontWeight: FontWeight.w800)),
          SizedBox(width: 6.w),
          Text(en, style: _enLabel(c.onInverseSurfaceMuted)),
        ],
      ),
    );
  }
}

TextStyle _enLabel(Color color) =>
    AppTypography.display(size: 11.w, weight: FontWeight.w700, color: color);

/// 인생곡 카드: 앨범 · LIFE SONG · 곡 이름 · 가수 · 흰 재생 버튼.
/// 인생곡이 없으면 (내 레코드에서만) "나의 인생곡 정하기" 카드.
class _LifeSongCard extends StatelessWidget {
  const _LifeSongCard({
    required this.track,
    required this.onChooseTrack,
    required this.onPlayTrack,
  });

  final ProfileTrack? track;
  final VoidCallback? onChooseTrack;
  final VoidCallback onPlayTrack;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final w = c.onInverseSurface;
    final muted = c.onInverseSurfaceMuted;
    final track = this.track;
    final card = BoxDecoration(
      color: w.withValues(alpha: 0.08),
      borderRadius: AppRadius.borderL,
      border: Border.all(color: w.withValues(alpha: 0.12)),
    );
    if (track == null) {
      return Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onChooseTrack,
          borderRadius: AppRadius.borderL,
          child: Ink(
            padding: EdgeInsets.all(10.w),
            decoration: card,
            child: Row(
              children: [
                Container(
                  width: 56.w,
                  height: 56.w,
                  decoration: BoxDecoration(
                    color: w.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12.w),
                  ),
                  child: Icon(Icons.add_rounded, color: w),
                ),
                SizedBox(width: 12.w),
                Text('나의 인생곡 정하기', style: t.titleSmall?.copyWith(color: w)),
              ],
            ),
          ),
        ),
      );
    }
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onPlayTrack,
        borderRadius: AppRadius.borderL,
        child: Ink(
          padding: EdgeInsets.all(10.w),
          decoration: card,
          child: Row(
            children: [
              AlbumArt(
                image: networkImageOrNull(track.imageUrl),
                size: 56.w,
                radius: 12.w,
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('LIFE SONG', style: _enLabel(muted)),
                    SizedBox(height: 2.w),
                    Text(
                      track.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleMedium
                          ?.copyWith(color: w, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      track.artistsName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodySmall?.copyWith(color: muted),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              Semantics(
                button: true,
                label: '인생곡 듣기',
                child: Container(
                  width: 44.w,
                  height: 44.w,
                  decoration: BoxDecoration(color: w, shape: BoxShape.circle),
                  child: Icon(Icons.play_arrow_rounded,
                      size: 26.w, color: c.inverseSurface),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 듣는 시간 한 칸: 네모 아이콘 · "새벽" · "0–6시" (프로필 수정 화면과 같은 구성, 검정 위 색)
class _ListenTimeTile extends StatelessWidget {
  const _ListenTimeTile({required this.time});

  final ListenTime time;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final w = c.onInverseSurface;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 36.w,
          height: 36.w,
          decoration: BoxDecoration(
            color: w.withValues(alpha: 0.12),
            borderRadius: AppRadius.borderM,
          ),
          child: Icon(listenTimeIcon(time), size: 18.w, color: w),
        ),
        SizedBox(width: 10.w),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(time.label, style: t.labelLarge?.copyWith(color: w)),
            Text(time.hint,
                style: t.labelSmall?.copyWith(
                    color: c.onInverseSurfaceMuted,
                    fontWeight: FontWeight.w400)),
          ],
        ),
      ],
    );
  }
}

/// 옆으로 넘기는 카드 묶음. 제목은 지금 보이는 카드를 따르고, 오른쪽 점으로 몇 번째인지 보여 준다.
/// 카드 높이는 가장 긴 카드에 맞춘다. (넘길 때 아래 내용이 들썩이지 않게)
class _CardCarousel extends StatefulWidget {
  const _CardCarousel({required this.headers, required this.pages});

  final List<(String, String)> headers;
  final List<Widget> pages;

  @override
  State<_CardCarousel> createState() => _CardCarouselState();
}

class _CardCarouselState extends State<_CardCarousel> {
  final _controller = PageController(viewportFraction: 0.94);
  var _page = 0;
  final _heights = <int, double>{};

  /// 아직 재지 못했을 때 높이
  static double get _initialHeight => 160.0.w;
  static double get _padding => 14.0.w;
  static double get _gap => 10.0.w;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onSize(int index, double height) {
    if (!mounted || _heights[index] == height) return;
    setState(() => _heights[index] = height);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final w = c.onInverseSurface;
    final pages = widget.pages;
    final page = _page.clamp(0, pages.length - 1);
    final (title, en) = widget.headers[page];
    final height = _heights.values.isEmpty
        ? _initialHeight
        : _heights.values.reduce((a, b) => a > b ? a : b);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: _SectionHeader(title: title, en: en)),
            if (pages.length > 1)
              Padding(
                padding: EdgeInsets.only(bottom: 10.w),
                child: Row(
                  children: [
                    for (var i = 0; i < pages.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: EdgeInsets.only(left: 4.w),
                        width: i == page ? 14.w : 6.w,
                        height: 6.w,
                        decoration: BoxDecoration(
                          color: w.withValues(alpha: i == page ? 0.9 : 0.25),
                          borderRadius: AppRadius.borderFull,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
        if (pages.length == 1)
          _card(context, pages.first, onSize: (_) {})
        else
          SizedBox(
            height: height,
            child: PageView.builder(
              controller: _controller,
              padEnds: false,
              allowImplicitScrolling: true,
              itemCount: pages.length,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (context, i) => Padding(
                padding: EdgeInsets.only(right: _gap),
                child: _card(
                  context,
                  pages[i],
                  onSize: (h) => _onSize(i, h),
                  fill: true,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _card(BuildContext context, Widget child,
      {required ValueChanged<double> onSize, bool fill = false}) {
    final w = context.colors.onInverseSurface;
    final content = Padding(
      padding: EdgeInsets.all(_padding),
      child: child,
    );
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: w.withValues(alpha: 0.06),
        borderRadius: AppRadius.borderL,
      ),
      // 넘기는 카드는 높이가 정해져 있으니, 내용은 제 높이대로 재서 알려 준다.
      child: fill
          ? ClipRect(
              child: OverflowBox(
                alignment: Alignment.topLeft,
                minHeight: 0,
                maxHeight: double.infinity,
                child: _SizeReporter(onHeight: onSize, child: content),
              ),
            )
          : content,
    );
  }
}

/// 자식의 높이가 바뀌면 [onHeight]로 알려 준다.
class _SizeReporter extends SingleChildRenderObjectWidget {
  const _SizeReporter({required this.onHeight, required super.child});

  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSizeReporter(onHeight);

  @override
  void updateRenderObject(
          BuildContext context, _RenderSizeReporter renderObject) =>
      renderObject.onHeight = onHeight;
}

class _RenderSizeReporter extends RenderProxyBox {
  _RenderSizeReporter(this.onHeight);

  ValueChanged<double> onHeight;
  double? _last;

  @override
  void performLayout() {
    super.performLayout();
    final h = size.height;
    if (h != _last) {
      _last = h;
      WidgetsBinding.instance.addPostFrameCallback((_) => onHeight(h));
    }
  }
}

/// 취향 카드 내용: 장르 · 분위기 · 듣는 시간 · 좋아하는 아티스트를 얇은 선으로 나눠 한 카드에.
/// 고르지 않은 칸은 건너뛴다.
class _TasteCard extends StatelessWidget {
  const _TasteCard({required this.taste});

  final ProfileTaste taste;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final w = c.onInverseSurface;
    final muted = c.onInverseSurfaceMuted;
    Widget chips(List<Widget> children) =>
        Wrap(spacing: 6.w, runSpacing: 6.w, children: children);
    final parts = <(String, Widget)>[
      if (taste.genreLabels.isNotEmpty)
        (
          'GENRE',
          chips([
            for (final g in taste.genreLabels)
              TasteChip(label: g, small: true, onImage: true),
          ])
        ),
      if (taste.moods.isNotEmpty)
        (
          'MOOD',
          chips([
            for (final m in taste.moods)
              TasteChip(label: '#$m', small: true, onImage: true),
          ])
        ),
      if (taste.listenTimeValues.isNotEmpty)
        (
          'WHEN I LISTEN',
          // 프로필 수정의 "음악 듣는 시간"과 같은 모양: 네모 아이콘 + 이름 + 시간
          Wrap(
            spacing: 20.w,
            runSpacing: 10.w,
            children: [
              for (final time in taste.listenTimeValues)
                _ListenTimeTile(time: time),
            ],
          ),
        ),
      if (taste.artists.isNotEmpty)
        (
          'ARTISTS',
          ArtistCarousel(artists: taste.artists, size: 50.w, onImage: true),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, (label, body)) in parts.indexed) ...[
          if (i > 0)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 12.w),
              child: Divider(height: 1.w, color: w.withValues(alpha: 0.1)),
            ),
          Text(label, style: _enLabel(muted)),
          SizedBox(height: 8.w),
          body,
        ],
      ],
    );
  }
}

/// "다음 칭호 [Keeper] 까지": 받게 될 칭호를 금빛 테두리 칩으로 강조한다.
class _NextTitleChip extends StatelessWidget {
  const _NextTitleChip(this.title);

  final RecordTitle title;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 3.w),
      decoration: BoxDecoration(
        color: c.gold.withValues(alpha: 0.14),
        borderRadius: AppRadius.borderFull,
        border: Border.all(color: c.gold.withValues(alpha: 0.55)),
      ),
      child: Text(
        title.label,
        style: AppTypography.display(
            size: 14.w, weight: FontWeight.w800, color: c.gold),
      ),
    );
  }
}

/// 칭호 진행: "다음 칭호 Keeper까지 1일" + 레코드판 4개를 잇는 선(달성한 만큼 금색)
class _TitleTrack extends StatelessWidget {
  const _TitleTrack({required this.days});

  /// 이번 Vol에 기록한 날
  final int days;

  static double get _node => 62.0.w;
  static double get _badge => 34.0.w;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final w = c.onInverseSurface;
    final muted = c.onInverseSurfaceMuted;
    final headline =
        context.textStyles.titleMedium?.copyWith(fontSize: 14.sp, color: w);
    final next = RecordTitle.nextAfter(days);
    const titles = RecordTitle.values;

    Widget node(RecordTitle title, double width) {
      final reached = days >= title.days;
      return SizedBox(
        width: width,
        child: Column(
          children: [
            RecordBadge(title, size: _badge, locked: !reached),
            SizedBox(height: 6.w),
            Text(
              title.label,
              style: AppTypography.display(
                size: 11.w,
                weight: FontWeight.w700,
                color: reached ? w : muted,
              ),
            ),
            Text(
              title.meaning,
              maxLines: 1,
              overflow: TextOverflow.visible,
              softWrap: false,
              style: context.textStyles.labelSmall?.copyWith(
                  fontSize: 10.sp,
                  color: reached ? w.withValues(alpha: 0.8) : muted,
                  fontWeight: FontWeight.w500),
            ),
            Text(
              '${formatCount(title.days)}일',
              style: context.textStyles.labelSmall?.copyWith(
                  fontSize: 10.sp, color: muted, fontWeight: FontWeight.w400),
            ),
          ],
        ),
      );
    }

    // 칭호 i와 i+1 사이 선: 그 구간을 얼마나 지났는지
    Widget segment(int i) {
      final from = titles[i].days, to = titles[i + 1].days;
      final fill = ((days - from) / (to - from)).clamp(0.0, 1.0);
      return Expanded(
        child: Padding(
          padding: EdgeInsets.only(top: _badge / 2 - 1.5),
          child: Container(
            height: 3.w,
            decoration: BoxDecoration(
              color: w.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(2.w),
            ),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: fill,
              child: Container(
                decoration: BoxDecoration(
                  color: c.gold,
                  borderRadius: BorderRadius.circular(2.w),
                ),
              ),
            ),
          ),
        ),
      );
    }

    // 누르면 칭호 설명 시트 (칭호를 받는 방법 · 4단계 뜻)
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => showRecordTitleSheet(context, days: days),
      child: Semantics(
        button: true,
        onTapHint: '칭호 설명 보기',
        label: next == null
            ? '칭호 진행: Chronicler 달성'
            : '칭호 진행: 올해 $days일 기록, ${next.label}까지 ${next.days - days}일',
        child: ExcludeSemantics(
          child: Column(
            children: [
              Row(
                children: [
                  if (next == null)
                    Expanded(
                      child: Text('올해의 Chronicler를 달성했어요', style: headline),
                    )
                  else ...[
                    // 좁은 폰에서는 한 줄을 지키도록 "다음 칭호 [칩] 까지"를 조금 줄인다.
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('다음 칭호', style: headline),
                            SizedBox(width: 6.w),
                            _NextTitleChip(next),
                            SizedBox(width: 4.w),
                            Text('까지', style: headline),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(width: 4.w),
                    Text(
                      '${formatCount(next.days - days)}일',
                      style: headline?.copyWith(
                          fontWeight: FontWeight.w800, color: c.gold),
                    ),
                  ],
                  SizedBox(width: 6.w),
                  Icon(Icons.help_outline_rounded, size: 16.w, color: muted),
                ],
              ),
              SizedBox(height: 12.w),
              // 좁은 폰(320)에서는 칭호 4개가 한 줄에 다 들어가게 칸을 줄인다.
              LayoutBuilder(builder: (context, constraints) {
                final width = min(_node, constraints.maxWidth / titles.length);
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < titles.length; i++) ...[
                      node(titles[i], width),
                      if (i < titles.length - 1) segment(i),
                    ],
                  ],
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}

/// 디스코그래피: 해마다 한 장. 레코드 캐러셀 카드 안에서 한 줄에 3장씩 보여 준다.
/// (캐러셀이 옆으로 넘어가서, 카드 안은 옆으로 넘기지 않는 격자로 둔다)
/// 1집부터 순서대로. 올해 기록이 아직 없으면 맨 끝에 올해 빈자리.
class DiscographyGrid extends StatelessWidget {
  const DiscographyGrid({
    super.key,
    required this.volumes,
    required this.now,
    required this.onOpen,
  });

  /// 최신 해가 앞에 온다.
  final List<DiscographyVolume> volumes;
  final DateTime now;

  /// 커버를 누르면 그 집의 앨범 상세를 연다. (빈자리 칸은 누르지 않는다)
  final ValueChanged<DiscographyVolume> onOpen;

  static const _columns = 3;
  static double get _gap => 10.0.w;

  @override
  Widget build(BuildContext context) {
    final w = context.colors.onInverseSurface;
    // 빈자리: 올해 집에 아직 기록이 없을 때만 올해 칸을 비워 둔다. (다음 해는 미리 보여 주지 않는다)
    final first = volumes.last.stories.first.createdAt;
    final current = recordVolumeNumber(first, now);
    final waiting = volumes.first.volume != current;
    return LayoutBuilder(builder: (context, constraints) {
      final size = (constraints.maxWidth - _gap * (_columns - 1)) / _columns;
      return Wrap(
        spacing: _gap,
        runSpacing: 14.w,
        children: [
          for (final v in volumes.reversed)
            _VolumeTile(
              size: size,
              onTap: () => onOpen(v),
              cover: DiscographyCover(
                volume: v.volume,
                covers: v.stories.reversed
                    .take(4)
                    .map((s) => networkImageOrNull(s.track?.imageUrl))
                    .toList(),
                recording: v.isRecording(now),
                size: size,
              ),
              title: '${v.year}',
              subtitle: v.isRecording(now)
                  ? '${formatCount(v.stories.length)}곡 · 기록 중'
                  : '${formatCount(v.stories.length)}곡',
            ),
          if (waiting)
            _VolumeTile(
              size: size,
              cover: Container(
                width: size,
                height: size,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.m),
                  border:
                      Border.all(color: w.withValues(alpha: 0.18), width: 2),
                ),
                child: Text(
                  '$current집',
                  style: AppTypography.display(
                      size: 15.w, color: w.withValues(alpha: 0.5)),
                ),
              ),
              title: '${recordVolumeStart(first, current).year}',
              subtitle: '첫 기록을 기다려요',
            ),
        ],
      );
    });
  }
}

class _VolumeTile extends StatelessWidget {
  const _VolumeTile({
    required this.size,
    required this.cover,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final double size;
  final Widget cover;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: size,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            cover,
            SizedBox(height: 6.w),
            Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textStyles.titleMedium
                    ?.copyWith(fontSize: 13.sp, color: c.onInverseSurface)),
            Text(subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textStyles.labelSmall?.copyWith(
                    fontWeight: FontWeight.w400,
                    color: c.onInverseSurfaceMuted)),
          ],
        ),
      ),
    );
  }
}

/// 레코드 공개 범위 때문에 볼 수 없는 레코드 자리에 두는 안내 (검정 레코드 영역 안)
class RecordHiddenNotice extends StatelessWidget {
  const RecordHiddenNotice({
    super.key,
    required this.visibility,
    required this.userName,
    this.follow,
  });

  final RecordVisibility visibility;
  final String userName;

  /// 팔로워·친구만 볼 수 있을 때 두는 팔로우 버튼
  final Widget? follow;

  static String titleOf(RecordVisibility v) => switch (v) {
        RecordVisibility.friends => '친구에게만 보이는 레코드예요',
        RecordVisibility.onlyMe => '비공개 레코드예요',
        _ => '팔로워에게만 보이는 레코드예요',
      };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final shared = visibility != RecordVisibility.onlyMe;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 12.w),
      child: Column(
        children: [
          Icon(
            shared ? Icons.group_outlined : Icons.lock_outline_rounded,
            size: 28.w,
            color: c.onInverseSurfaceMuted,
          ),
          SizedBox(height: 12.w),
          Text(titleOf(visibility),
              style: t.titleMedium?.copyWith(
                  color: c.onInverseSurface, fontWeight: FontWeight.w700)),
          SizedBox(height: 6.w),
          Text(
            switch (visibility) {
              RecordVisibility.friends =>
                '$userName님과 서로 팔로우하면\n스펙트럼과 디스코그래피를 볼 수 있어요',
              RecordVisibility.onlyMe =>
                '$userName님만 보는 레코드예요\n홈과 라운지에 보이는 이야기는 볼 수 있어요',
              _ => '$userName님을 팔로우하면\n스펙트럼과 디스코그래피를 볼 수 있어요',
            },
            textAlign: TextAlign.center,
            style: t.bodyMedium
                ?.copyWith(color: c.onInverseSurfaceMuted, height: 1.5),
          ),
          if (follow case final follow?) ...[
            SizedBox(height: 14.w),
            follow,
          ],
        ],
      ),
    );
  }
}
