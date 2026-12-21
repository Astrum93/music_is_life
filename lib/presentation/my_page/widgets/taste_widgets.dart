import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';
import 'package:music_is_life/domain/models/taste.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';

// 나의 취향을 보여 주는 조각 (프로필 수정 · 내 레코드 · 미니 프로필이 같이 쓴다)

/// 시간대 아이콘
IconData listenTimeIcon(ListenTime time) => switch (time) {
      ListenTime.dawn => Icons.dark_mode_outlined,
      ListenTime.morning => Icons.wb_twilight_rounded,
      ListenTime.commute => Icons.directions_subway_outlined,
      ListenTime.day => Icons.wb_sunny_outlined,
      ListenTime.evening => Icons.nights_stay_outlined,
      ListenTime.night => Icons.bedtime_outlined,
    };

extension ProfileTasteLabels on ProfileTaste {
  /// 저장된 코드를 장르 이름으로 (모르는 코드는 뺀다)
  List<String> get genreLabels => [
        for (final code in genres)
          if (Genre.fromCode(code) case final g?) g.label,
      ];

  List<ListenTime> get listenTimeValues => [
        for (final code in listenTimes)
          if (ListenTime.fromCode(code) case final t?) t,
      ];

  bool get isEmpty =>
      genres.isEmpty && moods.isEmpty && listenTimes.isEmpty && artists.isEmpty;

  /// "주로 잠들기 전에 들어요" / "주로 새벽 · 잠들기 전에 들어요"
  String? get listenSentence {
    final times = listenTimeValues;
    if (times.isEmpty) return null;
    return '주로 ${times.map((t) => t.label).join(' · ')}에 들어요';
  }
}

/// 취향 칩: 고르면 검정 바탕 흰 글자, 아니면 흰 바탕 회색 테두리
///
/// [onTap]이 없으면 보여 주기만 한다. [small]은 레코드·미니 프로필처럼 좁은 곳에 쓴다.
class TasteChip extends StatelessWidget {
  const TasteChip({
    super.key,
    required this.label,
    this.selected = false,
    this.icon,
    this.small = false,
    this.onTap,
    this.onImage = false,
  });

  final String label;
  final bool selected;
  final IconData? icon;
  final bool small;
  final VoidCallback? onTap;

  /// 검정 카드 위 (내 레코드 카드)
  final bool onImage;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final Color bg;
    final Color fg;
    final Color line;
    if (onImage) {
      bg = Colors.white.withValues(alpha: 0.10);
      fg = c.onInverseSurface;
      line = Colors.white.withValues(alpha: 0.16);
    } else if (selected) {
      bg = c.inverseSurface;
      fg = c.onInverseSurface;
      line = c.inverseSurface;
    } else {
      bg = c.surface;
      fg = c.textPrimary;
      line = c.border;
    }
    final chip = AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      padding: EdgeInsets.symmetric(
          horizontal: small ? 10.w : 14.w, vertical: small ? 5.w : 9.w),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: line),
        borderRadius: AppRadius.borderFull,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: small ? 13.w : 16.w, color: fg),
            SizedBox(width: AppSpacing.xs),
          ],
          Text(
            label,
            style: (small ? t.labelSmall : t.labelLarge)?.copyWith(
              color: fg,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return chip;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ExcludeSemantics(
          child: Semantics(label: label, child: chip),
        ),
      ),
    );
  }
}

/// 아티스트 사진 (동그라미). 사진이 없으면 이름 첫 글자.
///
/// 앨범은 둥근 사각형, 아티스트는 동그라미로 모양을 나눠 한눈에 구분되게 한다.
class ArtistAvatar extends StatelessWidget {
  ArtistAvatar(
      {super.key, required this.name, this.imageUrl = '', double? size})
      : size = size ?? 52.w;

  final String name;
  final String imageUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final image = networkImageOrNull(imageUrl);
    final initial = Container(
      color: c.surfaceMuted,
      alignment: Alignment.center,
      child: Text(
        name.isEmpty ? '?' : name.characters.first.toUpperCase(),
        style: context.textStyles.titleMedium
            ?.copyWith(color: c.textSecondary, fontSize: size * 0.36),
      ),
    );
    return ClipOval(
      child: SizedBox.square(
        dimension: size,
        child: image == null
            ? initial
            : Image(
                image: image,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => initial,
              ),
      ),
    );
  }
}

/// 좋아하는 아티스트 가로 캐러셀: 사진 + 이름. 몇 명이든 옆으로 넘겨 본다.
///
/// 오른쪽 끝 사람이 잘려 보이도록 [size]와 간격을 잡아 더 있다는 걸 알린다.
class ArtistCarousel extends StatelessWidget {
  ArtistCarousel({
    super.key,
    required this.artists,
    double? size,
    this.padding = EdgeInsets.zero,
    this.onImage = false,
  }) : size = size ?? 52.w;

  final List<ProfileArtist> artists;
  final double size;
  final EdgeInsets padding;

  /// 검정 카드 위 (이름을 흰 글씨로)
  final bool onImage;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final nameStyle = t.labelSmall
        ?.copyWith(color: onImage ? c.onInverseSurface : c.textPrimary);
    return SizedBox(
      // 사진 + 간격 + 이름 한 줄
      height: size + 6 + (nameStyle?.fontSize ?? 11) * 1.6,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: padding,
        itemCount: artists.length,
        separatorBuilder: (_, __) => SizedBox(width: AppSpacing.m),
        itemBuilder: (context, i) {
          final artist = artists[i];
          return SizedBox(
            width: size + 4.w,
            child: Column(
              children: [
                ArtistAvatar(
                    name: artist.name, imageUrl: artist.imageUrl, size: size),
                SizedBox(height: 6.w),
                Text(
                  artist.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: nameStyle,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// 레코드·미니 프로필의 나의 취향 묶음: 장르 · #분위기 · 듣는 시간 칩, 그 아래 좋아하는 아티스트 캐러셀
///
/// 고른 것이 하나도 없으면 아무것도 그리지 않는다. (다른 사람에게 빈칸을 보이지 않는다)
class TasteSummary extends StatelessWidget {
  const TasteSummary({super.key, required this.taste, this.onImage = false});

  final ProfileTaste taste;

  /// 검정 카드 위 (내 레코드 카드)
  final bool onImage;

  @override
  Widget build(BuildContext context) {
    if (taste.isEmpty) return const SizedBox.shrink();
    final c = context.colors;
    final t = context.textStyles;
    final chips = [
      for (final g in taste.genreLabels)
        TasteChip(label: g, small: true, onImage: onImage),
      for (final m in taste.moods)
        TasteChip(label: '#$m', small: true, onImage: onImage),
      for (final time in taste.listenTimeValues)
        TasteChip(
            label: time.label,
            icon: listenTimeIcon(time),
            small: true,
            onImage: onImage),
    ];
    final artists = taste.artists;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (chips.isNotEmpty)
          Wrap(spacing: 6.w, runSpacing: 6.w, children: chips),
        if (chips.isNotEmpty && artists.isNotEmpty)
          SizedBox(height: AppSpacing.l),
        if (artists.isNotEmpty) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('좋아하는 아티스트',
                  style: t.titleSmall
                      ?.copyWith(color: onImage ? c.onInverseSurface : null)),
              SizedBox(width: 6.w),
              Text('ARTISTS',
                  style: AppTypography.display(
                      size: 11.w,
                      weight: FontWeight.w700,
                      color:
                          onImage ? c.onInverseSurfaceMuted : c.textTertiary)),
              const Spacer(),
              Text('${artists.length}',
                  style: t.labelMedium?.copyWith(
                      color:
                          onImage ? c.onInverseSurfaceMuted : c.textTertiary)),
            ],
          ),
          SizedBox(height: AppSpacing.m),
          ArtistCarousel(artists: artists, size: 46.w, onImage: onImage),
        ],
      ],
    );
  }
}
