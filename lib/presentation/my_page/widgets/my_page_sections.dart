import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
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
  });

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

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        color: c.inverseSurface,
        borderRadius: AppRadius.borderXl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Identity(
            profile: profile,
            title: v?.title,
            dayCount: dayCount,
            recordedDays: recordedDays,
            followers: followers,
            following: following,
          ),
          const SizedBox(height: AppSpacing.m),
          _Introduction(
            text: profile.introduction,
            emptyText: isMine ? '소개를 적어보세요.' : '아직 소개가 없어요.',
            onEdit: onEditProfile,
          ),
          const SizedBox(height: AppSpacing.s),
          _TrackChip(
            track: profile.track,
            isMine: isMine,
            onChooseTrack: onChooseTrack,
            onPlayTrack: onPlayTrack,
          ),
          if (!profile.taste.isEmpty) ...[
            const SizedBox(height: AppSpacing.l),
            TasteSummary(taste: profile.taste, onImage: true),
          ],
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.l),
            child: Divider(height: 1, color: w.withValues(alpha: 0.1)),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$volumeNumber집 LIFE SPECTRUM',
                style: AppTypography.display(
                    size: 12, weight: FontWeight.w700, color: muted),
              ),
              Text('하루 = 한 줄', style: small),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            v == null
                ? '첫 이야기를 남기면 스펙트럼이 시작돼요'
                : days == 0
                    ? '${v.volume}집이 시작됐어요'
                    : '올해 ${formatCount(days)}일을 기록했어요',
            style: t.titleLarge?.copyWith(fontSize: 20, color: w),
          ),
          const SizedBox(height: AppSpacing.m),
          LifeSpectrum(
            colors: colors,
            height: 84,
            emptyColor: w.withValues(alpha: 0.08),
            semanticLabel: '$volumeNumber집에 기록한 $days일로 그린 스펙트럼',
          ),
          if (v != null) ...[
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${v.start.year}년 · ${v.volume}집',
                  style: small,
                ),
                Text('${formatCount(v.daysLeft(now))}일 남음', style: small),
              ],
            ),
          ],
          if (isMine) ...[
            const SizedBox(height: 18),
            _TitleTrack(days: days),
            const SizedBox(height: 18),
            Row(
              children: [
                // 폭 390 화면에서도 '프로필 수정'이 한 줄에 들어가도록 3:2로 나눈다.
                Expanded(
                  flex: 3,
                  child: FilledButton(
                    onPressed: onWrite,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      backgroundColor: w,
                      foregroundColor: c.inverseSurface,
                    ),
                    child: const Text('이야기 쓰기'),
                  ),
                ),
                const SizedBox(width: AppSpacing.s),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: onEditProfile,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      backgroundColor: w.withValues(alpha: 0.12),
                      foregroundColor: w,
                    ),
                    child: const Text('프로필 수정', maxLines: 1, softWrap: false),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// 소개: 최대 3줄 (소개는 카드에서 3줄 안에 들어가게만 쓸 수 있어서 늘 전부 보인다)
///
/// 글을 누르면 소개 수정([onEdit])이 열린다. 다른 사람의 레코드면 [onEdit]이 null이다.
class _Introduction extends StatelessWidget {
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
    return InkWell(
      onTap: onEdit,
      borderRadius: AppRadius.borderS,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Text(
          empty ? emptyText : text.trim(),
          // 예전에 길게 저장된 소개도 3줄까지만 그린다.
          maxLines: EditProfileScreen.maxLines,
          overflow: TextOverflow.ellipsis,
          style: EditProfileScreen.cardStyle(context)?.copyWith(
            color: empty
                ? c.onInverseSurfaceMuted
                : c.onInverseSurface.withValues(alpha: 0.9),
          ),
        ),
      ),
    );
  }
}

/// 나의 인생곡 앨범 · 이름(칭호 배지) · D+ · 기록한 날 · 팔로워
class _Identity extends StatelessWidget {
  const _Identity({
    required this.profile,
    required this.title,
    required this.dayCount,
    required this.recordedDays,
    required this.followers,
    required this.following,
  });

  final UserProfile profile;
  final RecordTitle? title;
  final int dayCount;
  final int recordedDays;
  final int followers;
  final int following;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final avatar = profile.avatarTrack;
    final meta = t.bodySmall?.copyWith(color: c.onInverseSurfaceMuted);
    return Row(
      children: [
        AlbumArt(
          image: networkImageOrNull(avatar?.imageUrl),
          size: 60,
          radius: 16,
          semanticLabel: avatar == null ? null : '나의 프로필 앨범 ${avatar.name}',
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NameWithRecordBadge(
                name: profile.userName,
                title: title,
                style: t.headlineSmall?.copyWith(color: c.onInverseSurface),
                onDark: true,
              ),
              const SizedBox(height: 3),
              Text.rich(
                TextSpan(children: [
                  TextSpan(
                    text: dayCount == 0 ? 'DAY 1' : formatDayCount(dayCount),
                    style: AppTypography.display(
                      size: 13,
                      weight: FontWeight.w800,
                      color: c.onInverseSurface,
                    ),
                  ),
                  TextSpan(text: ' · 기록한 날 ${formatCount(recordedDays)}일'),
                ]),
                style: meta,
              ),
              Text(
                '팔로워 ${formatCount(followers)} · 팔로잉 ${formatCount(following)}',
                style: meta,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// "나의 인생곡 · 곡 — 가수 ▶" (없으면 내 레코드에서만 "나의 인생곡 정하기")
class _TrackChip extends StatelessWidget {
  const _TrackChip({
    required this.track,
    required this.isMine,
    required this.onChooseTrack,
    required this.onPlayTrack,
  });

  final ProfileTrack? track;
  final bool isMine;
  final VoidCallback? onChooseTrack;
  final VoidCallback onPlayTrack;

  @override
  Widget build(BuildContext context) {
    final w = context.colors.onInverseSurface;
    final track = this.track;
    if (track == null && !isMine) return const SizedBox.shrink();
    final (
      Widget leading,
      String label,
      Widget? trailing,
      VoidCallback? onTap
    ) = track == null
        ? (
            Icon(Icons.add_rounded, size: 18, color: w),
            '나의 인생곡 정하기',
            null,
            onChooseTrack,
          )
        : (
            AlbumArt(
              image: networkImageOrNull(track.imageUrl),
              size: 20,
              radius: AppRadius.xs,
            ),
            '${isMine ? '나의 인생곡' : '인생곡'} · ${track.name} — ${track.artistsName}',
            Icon(Icons.play_arrow_rounded, size: 18, color: w),
            onPlayTrack,
          );
    return Material(
      color: w.withValues(alpha: 0.1),
      borderRadius: AppRadius.borderFull,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.borderFull,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 10, 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              leading,
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textStyles.labelMedium?.copyWith(color: w),
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 4), trailing],
            ],
          ),
        ),
      ),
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: c.gold.withValues(alpha: 0.14),
        borderRadius: AppRadius.borderFull,
        border: Border.all(color: c.gold.withValues(alpha: 0.55)),
      ),
      child: Text(
        title.label,
        style: AppTypography.display(
            size: 14, weight: FontWeight.w800, color: c.gold),
      ),
    );
  }
}

/// 칭호 진행: "다음 칭호 Keeper까지 1일" + 레코드판 4개를 잇는 선(달성한 만큼 금색)
class _TitleTrack extends StatelessWidget {
  const _TitleTrack({required this.days});

  /// 이번 Vol에 기록한 날
  final int days;

  static const _node = 62.0;
  static const _badge = 34.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final w = c.onInverseSurface;
    final muted = c.onInverseSurfaceMuted;
    final headline =
        context.textStyles.titleMedium?.copyWith(fontSize: 14, color: w);
    final next = RecordTitle.nextAfter(days);
    const titles = RecordTitle.values;

    Widget node(RecordTitle title) {
      final reached = days >= title.days;
      return SizedBox(
        width: _node,
        child: Column(
          children: [
            RecordBadge(title, size: _badge, locked: !reached),
            const SizedBox(height: 6),
            Text(
              title.label,
              style: AppTypography.display(
                size: 11,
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
                  fontSize: 10,
                  color: reached ? w.withValues(alpha: 0.8) : muted,
                  fontWeight: FontWeight.w500),
            ),
            Text(
              '${formatCount(title.days)}일',
              style: context.textStyles.labelSmall?.copyWith(
                  fontSize: 10, color: muted, fontWeight: FontWeight.w400),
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
          padding: const EdgeInsets.only(top: _badge / 2 - 1.5),
          child: Container(
            height: 3,
            decoration: BoxDecoration(
              color: w.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(2),
            ),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: fill,
              child: Container(
                decoration: BoxDecoration(
                  color: c.gold,
                  borderRadius: BorderRadius.circular(2),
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
                    Text('다음 칭호', style: headline),
                    const SizedBox(width: 6),
                    _NextTitleChip(next),
                    const SizedBox(width: 4),
                    Expanded(child: Text('까지', style: headline)),
                    Text(
                      '${formatCount(next.days - days)}일',
                      style: headline?.copyWith(
                          fontWeight: FontWeight.w800, color: c.gold),
                    ),
                  ],
                  const SizedBox(width: 6),
                  Icon(Icons.help_outline_rounded, size: 16, color: muted),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < titles.length; i++) ...[
                    node(titles[i]),
                    if (i < titles.length - 1) segment(i),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 디스코그래피: 해마다 묶은 N집 커버를 가로로, 끝에는 다음 집(내년 또는 아직 기록 없는 올해) 빈자리
class DiscographyShelf extends StatelessWidget {
  const DiscographyShelf({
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

  static const _cover = 150.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final latest = volumes.first;
    // 빈자리: 지금 집에 기록이 있으면 다음 집, 아직 없으면 지금 집
    final first = volumes.last.stories.first.createdAt;
    final current = recordVolumeNumber(first, now);
    final upcoming = latest.volume == current ? current + 1 : current;
    return SizedBox(
      height: _cover + 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _VolumeTile(
            cover: Container(
              width: _cover,
              height: _cover,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.m),
                border: Border.all(color: c.surfaceMuted, width: 2),
              ),
              child: Text(
                '$upcoming집',
                style: AppTypography.display(size: 15, color: c.textTertiary),
              ),
            ),
            title: '${recordVolumeStart(first, upcoming).year}',
            subtitle: upcoming == current ? '첫 기록을 기다려요' : '1월 1일에 시작돼요',
          ),
          for (final v in volumes)
            _VolumeTile(
              onTap: () => onOpen(v),
              cover: DiscographyCover(
                volume: v.volume,
                covers: v.stories.reversed
                    .take(4)
                    .map((s) => networkImageOrNull(s.track?.imageUrl))
                    .toList(),
                recording: v.isRecording(now),
                size: _cover,
              ),
              title: '${v.year}',
              subtitle: v.isRecording(now)
                  ? '${formatCount(v.stories.length)}곡 · 기록 중'
                  : '${formatCount(v.stories.length)}곡',
            ),
        ].reversed.toList(),
      ),
    );
  }
}

class _VolumeTile extends StatelessWidget {
  const _VolumeTile({
    required this.cover,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final Widget cover;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.m),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: DiscographyShelf._cover,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              cover,
              const SizedBox(height: AppSpacing.s),
              Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      context.textStyles.titleMedium?.copyWith(fontSize: 14)),
              Text(subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textStyles.labelMedium
                      ?.copyWith(fontWeight: FontWeight.w400)),
            ],
          ),
        ),
      ),
    );
  }
}

/// 타임라인 맨 끝: "DAY 1 · 첫 트랙"
class FirstPageCard extends StatelessWidget {
  const FirstPageCard({super.key, required this.first});

  final Content first;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final track = first.track;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: c.inverseSurface, borderRadius: AppRadius.borderL),
      child: Row(
        children: [
          AlbumArt(
              image: networkImageOrNull(track?.imageUrl), size: 52, radius: 12),
          const SizedBox(width: AppSpacing.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DAY 1 · 첫 트랙',
                  style: AppTypography.display(
                      size: 12, weight: FontWeight.w700, color: c.gold),
                ),
                Text(
                  DateFormat('yyyy년 M월 d일').format(first.createdAt),
                  style: t.titleMedium?.copyWith(color: c.onInverseSurface),
                ),
                Text(
                  track == null
                      ? first.title
                      : '♪ ${track.name} — ${track.artistsName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.bodySmall?.copyWith(color: c.onInverseSurfaceMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
