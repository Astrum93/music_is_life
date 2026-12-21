import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';

/// 화면을 꽉 채운 앨범 사진 + 어두운 막
///
/// - 글이 있는 아래로 갈수록 사진을 흐리고 막을 진하게 해서, 글자가 많거나 흰 앨범에서도 글이 읽힌다.
/// - 앨범 사진 자체에 액자 같은 테두리가 있으면, 빈 곳처럼 보이지 않게 안쪽 그림만 키워서 채운다.
class AlbumBackdrop extends StatefulWidget {
  const AlbumBackdrop({super.key, required this.imageUrl});

  final String imageUrl;

  @override
  State<AlbumBackdrop> createState() => _AlbumBackdropState();
}

/// 사진에서 화면에 채울 부분(0~1 비율)과 사진의 가로세로 비율
typedef _Fit = ({Rect content, double aspect});

class _AlbumBackdropState extends State<AlbumBackdrop> {
  static const _Fit _whole = (content: Rect.fromLTWH(0, 0, 1, 1), aspect: 1.0);

  /// 한 번 살펴본 사진은 다시 살펴보지 않는다.
  static final _known = <String, _Fit>{};

  _Fit? _fit;
  ImageStream? _stream;
  late final _listener = ImageStreamListener(
    (info, _) => _measure(info),
    onError: (_, __) => _finish(_whole),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_fit == null && _stream == null) _start();
  }

  @override
  void didUpdateWidget(AlbumBackdrop old) {
    super.didUpdateWidget(old);
    if (old.imageUrl == widget.imageUrl) return;
    _stop();
    _fit = null;
    _start();
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  void _start() {
    _fit = _known[widget.imageUrl];
    final image = networkImageOrNull(widget.imageUrl);
    if (_fit != null || image == null) return;
    _stream = image.resolve(createLocalImageConfiguration(context))
      ..addListener(_listener);
  }

  void _stop() {
    _stream?.removeListener(_listener);
    _stream = null;
  }

  Future<void> _measure(ImageInfo info) async {
    final url = widget.imageUrl;
    _Fit fit = _whole;
    try {
      fit = (
        content: await _contentOf(info.image),
        aspect: info.image.width / info.image.height,
      );
    } catch (_) {
      // 살펴보지 못하면 사진 전체를 그대로 채운다.
    } finally {
      info.dispose();
    }
    _known[url] = fit;
    if (url == widget.imageUrl) _finish(fit);
  }

  void _finish(_Fit fit) {
    if (mounted) setState(() => _fit = fit);
  }

  static Future<Rect> _contentOf(ui.Image image) async {
    const size = 100;
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      const Rect.fromLTWH(0, 0, size + 0.0, size + 0.0),
      Paint()..filterQuality = FilterQuality.medium,
    );
    final picture = recorder.endRecording();
    final small = await picture.toImage(size, size);
    picture.dispose();
    final bytes = await small.toByteData();
    small.dispose();
    return artworkContentRect(bytes!.buffer.asUint8List(), size);
  }

  @override
  Widget build(BuildContext context) {
    final small = networkImageOrNull(widget.imageUrl);
    final large = networkImageOrNull(largeArtworkUrl(widget.imageUrl));
    final fit = _fit;
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Color(0xFF222226)),
        // 크기를 정하기 전에 보여 주면 사진이 갑자기 커지는 것이 보이므로, 정한 뒤에 나타낸다.
        if (small != null && large != null)
          AnimatedOpacity(
            opacity: fit == null ? 0 : 1,
            duration: const Duration(milliseconds: 150),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _filled(
                  fit ?? _whole,
                  Image(
                    image: large,
                    fit: BoxFit.fill,
                    excludeFromSemantics: true,
                    // 큰 사진을 받는 동안(또는 없으면) 다른 화면에서 이미 받은 작은 사진을 보여 준다.
                    frameBuilder: (_, child, frame, sync) =>
                        frame != null || sync ? child : _image(small),
                    errorBuilder: (_, __, ___) => _image(small),
                  ),
                ),
                ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (rect) => const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black],
                    stops: [0.38, 0.64],
                  ).createShader(rect),
                  child: ImageFiltered(
                    imageFilter: ui.ImageFilter.blur(
                        sigmaX: 16.w, sigmaY: 16.w, tileMode: TileMode.clamp),
                    child: _filled(fit ?? _whole, _image(small)),
                  ),
                ),
              ],
            ),
          ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xA6000000),
                Color(0x52000000),
                Color(0x52000000),
                Color(0xAD000000),
                Color(0xC7000000),
                Color(0xE0000000),
              ],
              stops: [0, 0.2, 0.36, 0.55, 0.75, 1],
            ),
          ),
        ),
      ],
    );
  }

  /// [fit]의 안쪽 그림이 화면을 빈틈없이 덮도록 사진을 키워서 가운데에 놓는다.
  Widget _filled(_Fit fit, Widget image) => LayoutBuilder(
        builder: (context, constraints) {
          final page = constraints.biggest;
          final rect = fillRect(page, fit.content, fit.aspect);
          return ClipRect(
            child: Stack(
              children: [Positioned.fromRect(rect: rect, child: image)],
            ),
          );
        },
      );

  Widget _image(ImageProvider image) => Image(
        image: image,
        fit: BoxFit.fill,
        width: double.infinity,
        height: double.infinity,
        excludeFromSemantics: true,
        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
      );
}

/// 사진의 [content] 부분이 [page]를 빈틈없이 덮을 때, 사진 전체를 놓을 자리
@visibleForTesting
Rect fillRect(Size page, Rect content, double aspect) {
  final height =
      max(page.height / content.height, page.width / (content.width * aspect));
  final width = height * aspect;
  return Rect.fromLTWH(
    page.width / 2 - content.center.dx * width,
    page.height / 2 - content.center.dy * height,
    width,
    height,
  );
}

/// 사진([size]x[size], RGBA)에서 액자 같은 테두리를 뺀 안쪽 (0~1 비율)
///
/// 가장자리부터 한 가지 색이 이어지고, 그 안쪽 그림이 곧은 선으로 시작할 때만 테두리로 본다.
/// 단색 배경에 글자나 그림이 떠 있는 앨범은 테두리가 아니므로 사진 전체를 쓴다.
@visibleForTesting
Rect artworkContentRect(Uint8List rgba, int size) {
  const whole = Rect.fromLTWH(0, 0, 1, 1);
  const near = 40; // 같은 색으로 볼 차이
  final last = size - 1;

  // side: 0 위, 1 아래, 2 왼쪽, 3 오른쪽. depth는 그 변에서 안쪽으로 들어간 줄.
  int offset(int side, int depth, int i) {
    final (x, y) = switch (side) {
      0 => (i, depth),
      1 => (i, last - depth),
      2 => (depth, i),
      _ => (last - depth, i),
    };
    return (y * size + x) * 4;
  }

  List<int> edgeColor(int side) => [
        for (var c = 0; c < 3; c++)
          [for (var i = 0; i < size; i++) rgba[offset(side, 0, i) + c]]
                  .reduce((a, b) => a + b) ~/
              size
      ];

  /// 그 줄의 [from]~[to]에서 테두리 색인 점의 비율
  double same(int side, int depth, List<int> color, int from, int to) {
    var count = 0;
    for (var i = from; i < to; i++) {
      final o = offset(side, depth, i);
      if ([for (var c = 0; c < 3; c++) (rgba[o + c] - color[c]).abs()]
              .reduce(max) <=
          near) {
        count++;
      }
    }
    return count / max(1, to - from);
  }

  final colors = [for (var s = 0; s < 4; s++) edgeColor(s)];
  final depths = [
    for (var s = 0; s < 4; s++)
      () {
        var d = 0;
        while (d < size ~/ 2 && same(s, d, colors[s], 0, size) >= 0.95) {
          d++;
        }
        return d;
      }()
  ];
  // 안쪽이 너무 작으면 확대했을 때 무슨 그림인지 알아볼 수 없다.
  if (size - depths[0] - depths[1] < size * 0.35 ||
      size - depths[2] - depths[3] < size * 0.35) {
    return whole;
  }
  // 테두리 바로 안쪽 줄이 대부분 그림이어야 곧은 액자다. 변마다 따로 본다.
  // (아래 테두리에만 글자가 적힌 앨범도 위쪽 테두리는 잘라 낸다)
  bool straight(int s) {
    if (depths[s] == 0) return false;
    final from = s < 2 ? depths[2] : depths[0];
    final to = size - (s < 2 ? depths[3] : depths[1]);
    return same(s, depths[s] + 2, colors[s], from, to) <= 0.3;
  }

  final framed = [for (var s = 0; s < 4; s++) straight(s)];
  // 위아래가 둘 다 액자가 아닌데 여백이 있으면, 단색 배경에 떠 있는 그림·글자다.
  if (!framed[0] && !framed[1] && depths[0] + depths[1] > 0) return whole;
  // 경계의 번진 줄까지 한 칸 더 잘라 낸다.
  double inset(int s) => framed[s] ? (depths[s] + 1) / size : 0;
  return Rect.fromLTRB(inset(2), inset(0), 1 - inset(3), 1 - inset(1));
}

/// 화면을 꽉 채울 때 쓰는 큰 앨범 사진 주소. Apple Music 주소만 크기를 바꿀 수 있고, 나머지는 그대로 쓴다.
String largeArtworkUrl(String url) {
  if (!(Uri.tryParse(url)?.host.endsWith('.mzstatic.com') ?? false)) return url;
  return url.replaceFirst(
      RegExp(r'/\d+x\d+(?=[a-z]*(-\d+)?\.\w+$)'), '/1200x1200');
}
