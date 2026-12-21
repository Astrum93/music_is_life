import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';

/// 주소가 비어 있으면 이미지로 만들지 않는다. ([AlbumArt]는 null이면 [AlbumArtPlaceholder]를 보여준다)
ImageProvider? networkImageOrNull(String? url) =>
    (url == null || url.isEmpty) ? null : NetworkImage(url);

/// 앨범 아트: 앱에서 보여주는 모든 이미지(게시물, 프로필, 채팅방)는 이 위젯을 쓴다.
///
/// 개인 사진은 올리지 않고 곡의 앨범 아트만 쓴다.
/// 이미지가 없거나 불러오지 못하면 [AlbumArtPlaceholder]를 보여준다.
class AlbumArt extends StatelessWidget {
  AlbumArt({
    super.key,
    required this.image,
    double? size,
    double? radius,
    this.semanticLabel,
  })  : size = size ?? 48.w,
        radius = radius ?? AppRadius.s;

  final ImageProvider? image;
  final double size;
  final double radius;

  /// 화면 읽기 프로그램용 설명. 없으면 장식 이미지로 취급한다.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox.square(
        dimension: size,
        child: image == null
            ? const AlbumArtPlaceholder()
            : Image(
                image: image!,
                fit: BoxFit.cover,
                semanticLabel: semanticLabel,
                excludeFromSemantics: semanticLabel == null,
                errorBuilder: (_, __, ___) => const AlbumArtPlaceholder(),
              ),
      ),
    );
  }
}

/// 앨범 아트가 없을 때(아직 곡·사진을 안 정했거나 불러오지 못했을 때) 쓰는 앱 공통 대체 이미지.
///
/// 회색 면 가운데에 바탕보다 조금 진한 음표를 그린다. 주어진 영역을 채우고,
/// 음표 크기는 영역의 짧은 변에 맞춘다.
class AlbumArtPlaceholder extends StatelessWidget {
  const AlbumArtPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // 바탕색에서 흐린 글자색 쪽으로 조금만 옮긴 색: 라이트·다크 모두 바탕보다 한 단계 진하다.
    final iconColor = Color.lerp(c.surfaceMuted, c.textTertiary, 0.35)!;
    return ColoredBox(
      color: c.surfaceMuted,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final side = constraints.biggest.shortestSide;
          final iconSize =
              side.isFinite ? (side * 0.45).clamp(12.0.w, 96.0.w) : 24.0.w;
          return Center(
            child: Icon(Icons.music_note_rounded,
                size: iconSize, color: iconColor),
          );
        },
      ),
    );
  }
}
