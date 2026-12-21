// ignore_for_file: invalid_use_of_protected_member, implementation_imports
// 실제 앱 화면(렌더 트리)을 디자인 시안용 장면(JSON)으로 내보낸다. (임시 도구)
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:music_is_life/presentation/core/widgets/life_spectrum.dart';

double _n(double v) => (v * 100).roundToDouble() / 100;
List<double> _r(Rect r) => [_n(r.left), _n(r.top), _n(r.width), _n(r.height)];

String _css(Color c) {
  final r = (c.r * 255).round(), g = (c.g * 255).round(), b = (c.b * 255).round();
  if (c.a >= 0.999) {
    return '#${[r, g, b].map((v) => v.toRadixString(16).padLeft(2, '0')).join()}';
  }
  return 'rgba($r,$g,$b,${_n(c.a)})';
}

String _esc(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('{', '&#123;')
    .replaceAll('}', '&#125;');

bool _isTranslation(Matrix4 m) {
  final s = m.storage;
  bool z(int i) => s[i].abs() < 1e-9;
  bool o(int i) => (s[i] - 1).abs() < 1e-9;
  return o(0) && z(1) && z(2) && z(3) && z(4) && o(5) && z(6) && z(7) && z(8) && z(9) && o(10) && z(11) && o(15);
}

class _Frame {
  _Frame(this.m, this.cull, this.depth);
  Matrix4 m;
  Rect cull;
  final int depth;
}

typedef Node = Map<String, Object?>;

class SceneExporter extends PaintingContext {
  SceneExporter(this.size) : super(ContainerLayer(), Offset.zero & size) {
    root = {'k': 'g', 'r': _r(Offset.zero & size), 'c': <Object>[]};
    groups.add(root);
    frames.add(_Frame(Matrix4.identity(), Offset.zero & size, 1));
  }

  final Size size;
  late final Node root;
  final groups = <Node>[];
  final frames = <_Frame>[];
  final taps = <Node>[];
  final _activeTaps = <Node>[];
  final _masks = <(Node, ShaderCallback, Size)>[];
  final unsupported = <String>{};
  bool _scrollNext = false;
  int _xfDepth = 0;
  late final _ExportCanvas _canvas = _ExportCanvas(this);

  @override
  Canvas get canvas => _canvas;

  _Frame get f => frames.last;
  List<Object> get _children => groups.last['c']! as List<Object>;

  Rect map(Rect r) => r.shift(Offset(f.m.storage[12], f.m.storage[13]));
  Offset mapPoint(Offset p) => p.translate(f.m.storage[12], f.m.storage[13]);
  bool visible(Rect r) =>
      r.right >= f.cull.left - 1 &&
      r.left <= f.cull.right + 1 &&
      r.bottom >= f.cull.top - 1 &&
      r.top <= f.cull.bottom + 1;

  void add(Node n) => _children.add(n);

  void pushFrame() => frames.add(_Frame(f.m.clone(), f.cull, groups.length));

  void popFrame() {
    final fr = frames.removeLast();
    while (groups.length > fr.depth) {
      if (groups.removeLast()['k'] == 'xf') _xfDepth--;
    }
  }

  void openGroup(Node g, {Rect? cull}) {
    g['c'] = <Object>[];
    add(g);
    groups.add(g);
    if (cull != null) f.cull = cull;
  }

  void group(Node g, VoidCallback body, {Rect? cull}) {
    pushFrame();
    openGroup(g, cull: cull);
    body();
    popFrame();
  }

  void openXf(Matrix4 mm) {
    openGroup({'k': 'xf', 'm': mm.storage.map(_n4).toList()}, cull: Rect.largest);
    _xfDepth++;
    f.m = Matrix4.identity();
  }

  static double _n4(double v) => (v * 10000).roundToDouble() / 10000;

  void label(String s) {
    for (final t in _activeTaps) {
      (t['l']! as List<String>).add(s);
    }
  }

  // ---------- 그리기 기본 도형 ----------

  String radiusCss(RRect? rr) {
    if (rr == null) return '';
    final v = [rr.tlRadiusX, rr.trRadiusX, rr.brRadiusX, rr.blRadiusX].map(_n).toList();
    if (v.every((e) => e == 0)) return '';
    if (v.toSet().length == 1) return 'border-radius:${v[0]}px;';
    return 'border-radius:${v.map((e) => '${e}px').join(' ')};';
  }

  String paintExtra(Paint p) {
    if (p.shader != null) unsupported.add('shader');
    final mf = p.maskFilter?.toString();
    if (mf != null) {
      final m = RegExp(r'([\d.]+)\)').firstMatch(mf);
      if (m != null) return 'filter:blur(${m[1]}px);';
    }
    return '';
  }

  void shape(Rect r0, RRect? rr0, Paint p) {
    final t = Offset(f.m.storage[12], f.m.storage[13]);
    var rect = r0.shift(t);
    var rr = rr0?.shift(t);
    final col = _css(p.color);
    if (p.color.a == 0) return;
    if (p.style == PaintingStyle.fill) {
      if (!visible(rect)) return;
      add({'k': 'box', 'r': _r(rect), 's': 'background:$col;${radiusCss(rr)}${paintExtra(p)}'});
    } else {
      final w = p.strokeWidth == 0 ? 1.0 : p.strokeWidth;
      rect = rect.inflate(w / 2);
      rr = rr?.inflate(w / 2);
      if (!visible(rect)) return;
      add({'k': 'box', 'r': _r(rect), 's': 'border:${_n(w)}px solid $col;box-sizing:border-box;${radiusCss(rr)}${paintExtra(p)}'});
    }
  }

  void drrect(RRect o, RRect i, Paint p) {
    final t = Offset(f.m.storage[12], f.m.storage[13]);
    final rect = o.outerRect.shift(t);
    if (!visible(rect) || p.color.a == 0) return;
    final w = [i.top - o.top, o.right - i.right, o.bottom - i.bottom, i.left - o.left].map(_n);
    add({
      'k': 'box',
      'r': _r(rect),
      's': 'border-style:solid;border-color:${_css(p.color)};border-width:${w.map((e) => '${e}px').join(' ')};box-sizing:border-box;${radiusCss(o.shift(t))}'
    });
  }

  String pathD(Path path, Offset shift) {
    final b = StringBuffer();
    for (final m in path.computeMetrics()) {
      final count = math.max(2, (m.length / 0.75).ceil() + 1);
      final pts = <Offset>[];
      for (var i = 0; i < count; i++) {
        final tg = m.getTangentForOffset(m.length * i / (count - 1));
        if (tg != null) pts.add(tg.position + shift);
      }
      final simple = _rdp(pts, 0.06);
      for (var i = 0; i < simple.length; i++) {
        b.write('${i == 0 ? 'M' : 'L'}${_n(simple[i].dx)} ${_n(simple[i].dy)}');
      }
      if (m.isClosed) b.write('Z');
    }
    return b.toString();
  }

  static List<Offset> _rdp(List<Offset> p, double eps) {
    if (p.length < 3) return p;
    var idx = 0;
    var dmax = 0.0;
    final a = p.first, b = p.last;
    final ab = b - a;
    final len = ab.distance;
    for (var i = 1; i < p.length - 1; i++) {
      final ap = p[i] - a;
      final d = len == 0 ? ap.distance : (ab.dx * ap.dy - ab.dy * ap.dx).abs() / len;
      if (d > dmax) {
        dmax = d;
        idx = i;
      }
    }
    if (dmax <= eps) return [a, b];
    return [..._rdp(p.sublist(0, idx + 1), eps)..removeLast(), ..._rdp(p.sublist(idx), eps)];
  }

  void path(Path path, Paint p) {
    if (p.color.a == 0) return;
    final t = Offset(f.m.storage[12], f.m.storage[13]);
    final stroke = p.style == PaintingStyle.stroke;
    final sw = stroke ? (p.strokeWidth == 0 ? 1.0 : p.strokeWidth) : 0.0;
    final rect = path.getBounds().shift(t).inflate(sw / 2 + 1);
    if (!visible(rect)) return;
    add({
      'k': 'svg',
      'r': _r(rect),
      'd': pathD(path, t),
      'fill': stroke ? 'none' : _css(p.color),
      'stroke': stroke ? _css(p.color) : null,
      'sw': stroke ? _n(sw) : null,
      'cap': p.strokeCap.name,
    });
  }

  void clip(Rect r, RRect? rr, Path? path) {
    final rect = map(r);
    final g = <String, Object?>{'k': 'clip', 'r': _r(rect), 's': radiusCss(rr == null ? null : rr.shift(Offset(f.m.storage[12], f.m.storage[13])))};
    if (path != null) {
      g['s'] = "clip-path:path('${pathD(path, Offset(f.m.storage[12], f.m.storage[13]) - rect.topLeft)}');";
    }
    Rect cull;
    if (_scrollNext) {
      _scrollNext = false;
      g['scroll'] = 1;
      cull = Rect.fromLTRB(-1e6, rect.top, 1e6, rect.bottom).intersect(Rect.fromLTRB(-1e6, f.cull.top, 1e6, f.cull.bottom));
    } else {
      cull = f.cull.intersect(rect);
    }
    openGroup(g, cull: cull);
  }

  // ---------- 페인팅 컨텍스트 ----------

  @override
  void paintChild(RenderObject child, Offset offset) {
    if (child is RenderBox && !child.hasSize) return;
    if (child.isRepaintBoundary) {
      Layer? l;
      try {
        l = child.updateCompositedLayer(oldLayer: null);
      } catch (_) {}
      if (l is OpacityLayer) {
        final a = (l.alpha ?? 255) / 255;
        if (a == 0) return;
        if (a < 1) {
          group({'k': 'fx', 's': 'opacity:${_n(a)};'}, () => _paint(child, offset));
          return;
        }
      } else if (l is ImageFilterLayer && l.imageFilter != null) {
        group({'k': 'fx', 's': _filterCss(l.imageFilter!)}, () => _paint(child, offset));
        return;
      } else if (l is ColorFilterLayer && l.colorFilter != null) {
        group({'k': 'fx', 's': 'filter:grayscale(1);'}, () => _paint(child, offset));
        return;
      }
    }
    _paint(child, offset);
  }

  String _filterCss(ui.ImageFilter f) {
    final m = RegExp(r'blur\(([\d.]+)').firstMatch(f.toString());
    if (m != null) return 'filter:blur(${m[1]}px);';
    unsupported.add('filter ${f.runtimeType}');
    return '';
  }

  bool _isTap(RenderPointerListener l) {
    final e = (l.debugCreator as DebugCreator?)?.element;
    var tap = false;
    e?.visitAncestorElements((a) {
      final w = a.widget;
      if (w is RawGestureDetector) {
        tap = w.gestures.containsKey(TapGestureRecognizer);
        return false;
      }
      return true;
    });
    return tap;
  }

  Element? _creator(RenderObject o) => (o.debugCreator as DebugCreator?)?.element;

  void _paint(RenderObject child, Offset offset) {
    if (child is RenderPointerListener && child.onPointerDown != null && _isTap(child)) {
      final t = <String, Object?>{'r': _r(map(offset & child.size)), 'l': <String>[], 'xf': _xfDepth > 0};
      taps.add(t);
      _activeTaps.add(t);
      child.paint(this, offset);
      _activeTaps.removeLast();
      return;
    }
    if (child is RenderParagraph) return _paragraph(child, offset);
    if (child is RenderEditable) return _editable(child, offset);
    if (child is RenderImage) return _image(child, offset);
    if (child is RenderDecoratedBox && child.decoration is BoxDecoration) {
      final d = child.decoration as BoxDecoration;
      if (child.position == DecorationPosition.background) _deco(d, offset & child.size);
      if (child.child != null) paintChild(child.child!, offset);
      if (child.position == DecorationPosition.foreground) _deco(d, offset & child.size);
      return;
    }
    if (child is RenderPhysicalModel) {
      final rect = offset & child.size;
      final rr = child.shape == BoxShape.circle
          ? RRect.fromRectXY(rect, rect.width / 2, rect.height / 2)
          : (child.borderRadius ?? BorderRadius.zero).toRRect(rect);
      return _physical(child, rect, rr, null, child.color, child.elevation, child.shadowColor, child.clipBehavior, offset);
    }
    if (child is RenderPhysicalShape) {
      final rect = offset & child.size;
      RRect? rr;
      Path? p;
      final clipper = child.clipper;
      if (clipper is ShapeBorderClipper) {
        final s = clipper.shape;
        if (s is RoundedRectangleBorder) {
          rr = s.borderRadius.resolve(TextDirection.ltr).toRRect(rect);
        } else if (s is StadiumBorder) {
          rr = RRect.fromRectXY(rect, rect.shortestSide / 2, rect.shortestSide / 2);
        } else if (s is CircleBorder) {
          rr = RRect.fromRectXY(rect, rect.width / 2, rect.height / 2);
        }
      }
      if (rr == null) p = clipper?.getClip(child.size).shift(offset) ?? (Path()..addRect(rect));
      return _physical(child, rect, rr, p, child.color, child.elevation, child.shadowColor, child.clipBehavior, offset);
    }
    if (child is RenderShaderMask) {
      final rect = map(offset & child.size);
      final g = <String, Object?>{'k': 'fx', 'r': _r(rect), 's': ''};
      _masks.add((g, child.shaderCallback, child.size));
      group(g, () {
        if (child.child != null) paintChild(child.child!, offset);
      });
      return;
    }
    if (child is RenderCustomPaint && child.painter is LifeSpectrumPainter) {
      final p = child.painter! as LifeSpectrumPainter;
      final rect = map(offset & child.size);
      if (visible(rect)) {
        add({'k': 'spec', 'r': _r(rect), 'colors': p.colors.map(_css).toList(), 'empty': _css(p.emptyColor)});
      }
      if (child.child != null) paintChild(child.child!, offset);
      return;
    }
    final type = child.runtimeType.toString();
    if (type.contains('VectorGraphic')) {
      final pic = _creator(child)?.findAncestorWidgetOfExactType<SvgPicture>();
      final loader = pic?.bytesLoader;
      final rect = map(offset & (child as RenderBox).size);
      if (loader is SvgAssetLoader && visible(rect)) {
        add({'k': 'img', 'r': _r(rect), 'src': 'asset:${loader.assetName}', 'fit': 'contain'});
        return;
      }
      unsupported.add('svg ${loader.runtimeType}');
    }
    if (type == '_RenderSingleChildViewport') {
      final dir = (child as dynamic).axisDirection as AxisDirection;
      if (dir == AxisDirection.right) {
        _scrollNext = true;
        child.paint(this, offset);
        _scrollNext = false;
        return;
      }
    }
    child.paint(this, offset);
  }

  void _physical(RenderObject o, Rect rect0, RRect? rr0, Path? p0, Color color, double elevation, Color shadow, Clip clipBehavior, Offset offset) {
    final rect = map(rect0);
    final t = Offset(f.m.storage[12], f.m.storage[13]);
    final rr = rr0?.shift(t);
    var s = '';
    if (elevation > 0 && shadow.a > 0) {
      s = 'box-shadow:0 ${_n(elevation * 0.6)}px ${_n(elevation * 1.6)}px ${_css(shadow.withValues(alpha: shadow.a * 0.22))};';
    }
    if (p0 != null) {
      if (color.a > 0 && visible(rect)) add({'k': 'svg', 'r': _r(rect.inflate(1)), 'd': pathD(p0, t), 'fill': _css(color)});
    } else if ((color.a > 0 || s.isNotEmpty) && visible(rect)) {
      add({'k': 'box', 'r': _r(rect), 's': '${color.a > 0 ? 'background:${_css(color)};' : ''}${radiusCss(rr)}$s'});
    }
    final c = (o as RenderProxyBox).child;
    if (c == null) return;
    if (clipBehavior == Clip.none) {
      paintChild(c, offset);
    } else {
      pushFrame();
      clip(rect0, rr0, p0?.shift(-Offset.zero));
      paintChild(c, offset);
      popFrame();
    }
  }

  void _deco(BoxDecoration d, Rect rect0) {
    var rect = map(rect0);
    final b = StringBuffer();
    if (d.color != null && d.color!.a > 0) b.write('background-color:${_css(d.color!)};');
    final bg = <String>[];
    if (d.gradient != null) bg.add(_gradient(d.gradient!, rect.size));
    if (d.image != null) {
      final url = _providerUrl(d.image!.image);
      if (url != null) {
        bg.add("url('$url')");
        b.write('background-size:${d.image!.fit == BoxFit.contain ? 'contain' : 'cover'};background-position:center;');
        if (d.image!.opacity < 1) unsupported.add('image opacity');
      }
    }
    if (bg.isNotEmpty) b.write('background-image:${bg.join(',')};');
    final border = d.border;
    if (border is Border) {
      String side(BorderSide s) => s.style == BorderStyle.none || s.width == 0 ? '0' : '${_n(s.width)}px solid ${_css(s.color)}';
      if (border.isUniform) {
        final s = border.top;
        if (s.style != BorderStyle.none && s.width > 0) {
          final grow = s.width * (s.strokeAlign + 1) / 2;
          rect = rect.inflate(grow);
          b.write('border:${side(s)};');
        }
      } else {
        b.write('border-top:${side(border.top)};border-right:${side(border.right)};border-bottom:${side(border.bottom)};border-left:${side(border.left)};');
      }
    } else if (border != null) {
      unsupported.add('border ${border.runtimeType}');
    }
    b.write('box-sizing:border-box;');
    if (d.shape == BoxShape.circle) {
      b.write('border-radius:50%;');
    } else if (d.borderRadius != null) {
      b.write(radiusCss(d.borderRadius!.resolve(TextDirection.ltr).toRRect(rect)));
    }
    if (d.boxShadow != null && d.boxShadow!.isNotEmpty) {
      b.write('box-shadow:${d.boxShadow!.reversed.map((s) => '${_n(s.offset.dx)}px ${_n(s.offset.dy)}px ${_n(2 * s.blurSigma)}px ${_n(s.spreadRadius)}px ${_css(s.color)}').join(',')};');
    }
    if (d.backgroundBlendMode != null) unsupported.add('blend');
    final css = b.toString();
    if (css == 'box-sizing:border-box;') return;
    if (!visible(rect)) return;
    add({'k': 'box', 'r': _r(rect), 's': css});
  }

  String _stops(List<Color> colors, List<double>? stops, double Function(double) pos) {
    final st = stops ?? List.generate(colors.length, (i) => colors.length == 1 ? 0 : i / (colors.length - 1));
    return [for (var i = 0; i < colors.length; i++) '${_css(colors[i])} ${_n(pos(st[i]))}px'].join(',');
  }

  String _gradient(Gradient g, Size size) {
    if (g is LinearGradient) {
      final b0 = g.begin.resolve(TextDirection.ltr), e0 = g.end.resolve(TextDirection.ltr);
      Offset pt(Alignment a) => Offset(size.width * (a.x + 1) / 2, size.height * (a.y + 1) / 2);
      final b = pt(b0), e = pt(e0);
      final d = e - b;
      if (d.distance == 0) return 'none';
      final th = math.atan2(d.dx, -d.dy);
      final u = Offset(math.sin(th), -math.cos(th));
      final lc = (size.width * math.sin(th)).abs() + (size.height * math.cos(th)).abs();
      final start = size.center(Offset.zero) - u * (lc / 2);
      final base = (b - start).dx * u.dx + (b - start).dy * u.dy;
      final rep = g.tileMode == TileMode.repeated ? 'repeating-' : '';
      return '${rep}linear-gradient(${_n(th * 180 / math.pi)}deg,${_stops(g.colors, g.stops, (s) => base + s * d.distance)})';
    }
    if (g is RadialGradient) {
      final c = g.center.resolve(TextDirection.ltr);
      final cx = size.width * (c.x + 1) / 2, cy = size.height * (c.y + 1) / 2;
      final r = g.radius * size.shortestSide;
      final rep = g.tileMode == TileMode.repeated ? 'repeating-' : '';
      return '${rep}radial-gradient(circle ${_n(r)}px at ${_n(cx)}px ${_n(cy)}px,${_stops(g.colors, g.stops, (s) => s * r)})';
    }
    unsupported.add('gradient ${g.runtimeType}');
    return 'none';
  }

  String? _providerUrl(ImageProvider p) {
    if (p is NetworkImage) return p.url;
    if (p is ResizeImage) return _providerUrl(p.imageProvider);
    unsupported.add('provider ${p.runtimeType}');
    return null;
  }

  void _image(RenderImage im, Offset offset) {
    if (im.image == null) return;
    final rect = map(offset & im.size);
    if (!visible(rect)) return;
    String? url;
    final w = _creator(im)?.findAncestorWidgetOfExactType<Image>();
    if (w != null) url = _providerUrl(w.image);
    url ??= im.debugImageLabel;
    if (url == null) {
      unsupported.add('image without url');
      return;
    }
    final op = im.opacity?.value ?? 1;
    add({
      'k': 'img',
      'r': _r(rect),
      'src': url,
      'fit': switch (im.fit) { BoxFit.contain => 'contain', BoxFit.fill => 'fill', null => 'none', _ => 'cover' },
      if (op < 1) 'op': _n(op),
    });
  }

  // ---------- 글자 ----------

  void _paragraph(RenderParagraph p, Offset offset) {
    final c = p.constraints;
    final dims = <PlaceholderDimensions>[];
    final spans = <PlaceholderSpan>[];
    p.text.visitChildren((s) {
      if (s is PlaceholderSpan) spans.add(s);
      return true;
    });
    final kids = <(RenderBox, Offset)>[];
    var ch = p.firstChild;
    var i = 0;
    while (ch != null) {
      final pd = ch.parentData! as TextParentData;
      final span = i < spans.length ? spans[i] : null;
      var al = span?.alignment ?? PlaceholderAlignment.middle;
      if (al == PlaceholderAlignment.baseline || al == PlaceholderAlignment.aboveBaseline || al == PlaceholderAlignment.belowBaseline) {
        al = PlaceholderAlignment.middle;
      }
      dims.add(PlaceholderDimensions(size: ch.size, alignment: al));
      if (pd.offset != null) kids.add((ch, pd.offset!));
      ch = pd.nextSibling;
      i++;
    }
    final ell = p.overflow == TextOverflow.ellipsis;
    final tp = TextPainter(
      text: p.text,
      textAlign: p.textAlign,
      textDirection: p.textDirection,
      textScaler: p.textScaler,
      maxLines: p.maxLines,
      ellipsis: ell ? '\u2026' : null,
      locale: p.locale,
      strutStyle: p.strutStyle,
      textWidthBasis: p.textWidthBasis,
      textHeightBehavior: p.textHeightBehavior,
    );
    tp.setPlaceholderDimensions(dims);
    tp.layout(minWidth: c.minWidth, maxWidth: (p.softWrap || ell) ? c.maxWidth : double.infinity);
    _text(tp, p.text, offset, p.size, p.textAlign, ell, dims);
    tp.dispose();
    for (final (k, o) in kids) {
      paintChild(k, offset + o);
    }
  }

  void _editable(RenderEditable e, Offset offset) {
    final text = e.text;
    if (text == null || text.toPlainText().isEmpty) return;
    final tp = TextPainter(
      text: text,
      textAlign: e.textAlign,
      textDirection: e.textDirection,
      textScaler: e.textScaler,
      maxLines: e.maxLines,
      locale: e.locale,
      strutStyle: e.strutStyle,
      textWidthBasis: e.textWidthBasis,
      textHeightBehavior: e.textHeightBehavior,
    );
    tp.layout(maxWidth: e.maxLines == 1 ? double.infinity : math.max(0, e.size.width - e.cursorWidth - 1));
    _text(tp, text, offset, e.size, e.textAlign, false, const []);
    tp.dispose();
  }

  final _metrics = <String, (double, double)>{};

  (double, double) _ascDesc(TextStyle s) {
    final key = '${s.fontFamily}|${s.fontWeight}|${s.fontVariations}';
    return _metrics.putIfAbsent(key, () {
      final tp = TextPainter(
          text: TextSpan(text: 'Hg', style: TextStyle(fontFamily: s.fontFamily, fontFamilyFallback: s.fontFamilyFallback, fontWeight: s.fontWeight, fontVariations: s.fontVariations, fontSize: 100)),
          textDirection: TextDirection.ltr)
        ..layout();
      final m = tp.computeLineMetrics().first;
      tp.dispose();
      return (m.ascent / 100, m.descent / 100);
    });
  }

  String fontCss(TextStyle s) {
    final fam = s.fontFamily ?? 'Pretendard';
    final b = StringBuffer();
    if (fam.contains('Bricolage')) {
      final w = s.fontWeight?.value ?? 400;
      b.write("font-family:'Bricolage Grotesque','Pretendard',sans-serif;font-variation-settings:'opsz' 96,'wght' $w;");
    } else {
      b.write("font-family:'Pretendard',sans-serif;");
    }
    b.write('font-size:${_n(s.fontSize ?? 14)}px;font-weight:${s.fontWeight?.value ?? 400};');
    if (s.color != null) b.write('color:${_css(s.color!)};');
    if ((s.letterSpacing ?? 0) != 0) b.write('letter-spacing:${_n(s.letterSpacing!)}px;');
    if (s.fontStyle == FontStyle.italic) b.write('font-style:italic;');
    if (s.decoration != null && s.decoration != TextDecoration.none) {
      b.write('text-decoration:${s.decoration!.contains(TextDecoration.underline) ? 'underline' : 'line-through'};');
      if (s.decorationColor != null) b.write('text-decoration-color:${_css(s.decorationColor!)};');
    }
    if (s.shadows != null && s.shadows!.isNotEmpty) {
      b.write('text-shadow:${s.shadows!.map((h) => '${_n(h.offset.dx)}px ${_n(h.offset.dy)}px ${_n(h.blurRadius)}px ${_css(h.color)}').join(',')};');
    }
    return b.toString();
  }

  void _text(TextPainter tp, InlineSpan span, Offset at, Size size, TextAlign align, bool ell, List<PlaceholderDimensions> dims) {
    final segs = <(String, TextStyle?)>[];
    void walk(InlineSpan s, TextStyle? parent) {
      if (s is TextSpan) {
        final st = parent == null ? s.style : (s.style == null ? parent : parent.merge(s.style));
        if (s.text != null) segs.add((s.text!, st));
        for (final c in s.children ?? const <InlineSpan>[]) {
          walk(c, st);
        }
      } else if (s is PlaceholderSpan) {
        segs.add(('\uFFFC', null));
      }
    }

    walk(span, null);
    final plain = segs.map((e) => e.$1).join();
    if (plain.replaceAll('\uFFFC', '').trim().isEmpty) return;
    final styled = segs.where((e) => e.$2 != null && e.$1.trim().isNotEmpty).toList();
    if (styled.isEmpty) return;
    final first = styled.first.$2!;
    final fam = first.fontFamily ?? '';
    final rect = map(at & size);
    if (!visible(rect)) return;
    if (styled.length == 1 && plain.trim().runes.length == 1 && (fam == 'MaterialIcons' || fam.contains('MaterialSymbols'))) {
      final fs = first.fontSize ?? 24;
      final cp = plain.trim().runes.first.toRadixString(16);
      add({'k': 'icon', 'r': _r(Rect.fromLTWH(rect.left, rect.top, fs, fs)), 'cp': cp, 'fam': fam.contains('Symbols') ? 'sym' : 'mi', 'c': _css(first.color ?? Colors.black)});
      label('icon:$cp');
      return;
    }
    label(plain.replaceAll('\uFFFC', '').trim());
    final lines = tp.computeLineMetrics();
    if (lines.isEmpty) return;
    final starts = <int>[0];
    for (var i = 1; i < lines.length; i++) {
      starts.add(tp.getPositionForOffset(Offset(lines[i].left + 0.1, lines[i].baseline)).offset);
    }
    final ends = [...starts.skip(1), plain.length];
    var tail = '';
    if (ell && tp.didExceedMaxLines) {
      final last = lines.last;
      final lastStyle = styled.last.$2!;
      final ep = TextPainter(text: TextSpan(text: '\u2026', style: lastStyle), textDirection: TextDirection.ltr)..layout();
      final cut = tp.getPositionForOffset(Offset(last.left + last.width - ep.width - 0.5, last.baseline)).offset;
      ep.dispose();
      ends[ends.length - 1] = math.max(starts.last, cut);
      tail = '\u2026';
    }
    // 기준 글꼴: 가장 큰 글자
    var root = first;
    for (final s in styled) {
      if ((s.$2!.fontSize ?? 14) > (root.fontSize ?? 14)) root = s.$2!;
    }
    final rootCss = fontCss(root);
    var phIndex = 0;
    final phOffsets = <int, int>{};
    var pos = 0;
    for (final s in segs) {
      if (s.$2 == null) phOffsets[pos] = phIndex++;
      pos += s.$1.length;
    }
    String slice(int a, int b) {
      final out = StringBuffer();
      var p = 0;
      for (final s in segs) {
        final sa = p, sb = p + s.$1.length;
        p = sb;
        final x = math.max(a, sa), y = math.min(b, sb);
        if (x >= y) continue;
        if (s.$2 == null) {
          final d = dims.length > (phOffsets[sa] ?? 0) ? dims[phOffsets[sa] ?? 0] : null;
          out.write('<span style="display:inline-block;width:${_n(d?.size.width ?? 0)}px;height:1px"></span>');
          continue;
        }
        final t = _esc(s.$1.substring(x - sa, y - sa));
        final css = fontCss(s.$2!);
        if (css == rootCss) {
          out.write(t);
        } else {
          final diff = css.split(';').where((e) => e.isNotEmpty && !rootCss.split(';').contains(e)).join(';');
          final small = (s.$2!.fontSize ?? 14) != (root.fontSize ?? 14) || (s.$2!.fontFamily ?? '') != (root.fontFamily ?? '');
          out.write('<span style="$diff${small ? ';line-height:0' : ''}">$t</span>');
        }
      }
      return out.toString();
    }

    String lineHtml(int i) {
      var a = starts[i], b = ends[i];
      while (b > a && (plain[b - 1] == '\n' || plain[b - 1] == ' ')) {
        b--;
      }
      while (a < b && plain[a] == '\n') {
        a++;
      }
      return slice(a, b) + (i == lines.length - 1 ? tail : '');
    }

    final (asc, desc) = _ascDesc(root);
    final fs = root.fontSize ?? 14;
    final aa = (asc * fs).roundToDouble(), dd = (desc * fs).roundToDouble();
    double baseCss(double l) => (l - (aa + dd)) / 2 + aa;
    final al = switch (align) { TextAlign.center => 'center', TextAlign.right || TextAlign.end => 'right', _ => 'left' };
    final same = lines.every((l) => (l.height - lines.first.height).abs() < 0.01);
    final blocks = same ? [List.generate(lines.length, (i) => i)] : [for (var i = 0; i < lines.length; i++) [i]];
    for (final blk in blocks) {
      final l0 = lines[blk.first];
      final lh = l0.height;
      final top = rect.top + l0.baseline - baseCss(lh);
      final left = al == 'left' ? rect.left + l0.left : rect.left;
      add({
        'k': 'text',
        'r': [_n(left), _n(top), al == 'left' ? 0 : _n(size.width), _n(lh * blk.length)],
        's': '${rootCss}line-height:${_n(lh)}px;white-space:pre;${al == 'left' ? '' : 'text-align:$al;'}',
        'h': blk.map(lineHtml).join('<br>'),
      });
    }
  }

  // ---------- 레이어 ----------

  @override
  ClipRectLayer? pushClipRect(bool needsCompositing, Offset offset, Rect clipRect, PaintingContextCallback painter,
      {Clip clipBehavior = Clip.hardEdge, ClipRectLayer? oldLayer}) {
    super.pushClipRect(false, offset, clipRect, painter, clipBehavior: clipBehavior);
    return null;
  }

  @override
  ClipRRectLayer? pushClipRRect(bool needsCompositing, Offset offset, Rect bounds, RRect clipRRect, PaintingContextCallback painter,
      {Clip clipBehavior = Clip.antiAlias, ClipRRectLayer? oldLayer}) {
    super.pushClipRRect(false, offset, bounds, clipRRect, painter, clipBehavior: clipBehavior);
    return null;
  }

  @override
  ClipRSuperellipseLayer? pushClipRSuperellipse(bool needsCompositing, Offset offset, Rect bounds, RSuperellipse clipRSuperellipse, PaintingContextCallback painter,
      {Clip clipBehavior = Clip.antiAlias, ClipRSuperellipseLayer? oldLayer}) {
    super.pushClipRSuperellipse(false, offset, bounds, clipRSuperellipse, painter, clipBehavior: clipBehavior);
    return null;
  }

  @override
  ClipPathLayer? pushClipPath(bool needsCompositing, Offset offset, Rect bounds, Path clipPath, PaintingContextCallback painter,
      {Clip clipBehavior = Clip.antiAlias, ClipPathLayer? oldLayer}) {
    super.pushClipPath(false, offset, bounds, clipPath, painter, clipBehavior: clipBehavior);
    return null;
  }

  @override
  TransformLayer? pushTransform(bool needsCompositing, Offset offset, Matrix4 transform, PaintingContextCallback painter, {TransformLayer? oldLayer}) {
    super.pushTransform(false, offset, transform, painter);
    return null;
  }

  @override
  OpacityLayer pushOpacity(Offset offset, int alpha, PaintingContextCallback painter, {OpacityLayer? oldLayer}) {
    if (alpha == 0) return OpacityLayer(alpha: alpha);
    if (alpha == 255) {
      painter(this, offset);
    } else {
      group({'k': 'fx', 's': 'opacity:${_n(alpha / 255)};'}, () => painter(this, offset));
    }
    return OpacityLayer(alpha: alpha);
  }

  @override
  ColorFilterLayer pushColorFilter(Offset offset, ColorFilter colorFilter, PaintingContextCallback painter, {ColorFilterLayer? oldLayer}) {
    group({'k': 'fx', 's': 'filter:grayscale(1);'}, () => painter(this, offset));
    return ColorFilterLayer(colorFilter: colorFilter);
  }

  @override
  void pushLayer(ContainerLayer childLayer, PaintingContextCallback painter, Offset offset, {Rect? childPaintBounds}) {
    if (childLayer is BackdropFilterLayer && childLayer.filter != null) {
      final m = RegExp(r'blur\(([\d.]+)').firstMatch(childLayer.filter.toString());
      if (m != null) add({'k': 'bd', 's': 'backdrop-filter:blur(${m[1]}px);-webkit-backdrop-filter:blur(${m[1]}px);'});
      painter(this, offset);
    } else if (childLayer is ImageFilterLayer && childLayer.imageFilter != null) {
      group({'k': 'fx', 's': _filterCss(childLayer.imageFilter!)}, () => painter(this, offset));
    } else if (childLayer is OpacityLayer) {
      pushOpacity(offset, childLayer.alpha ?? 255, painter);
    } else if (childLayer is ColorFilterLayer) {
      group({'k': 'fx', 's': 'filter:grayscale(1);'}, () => painter(this, offset));
    } else if (childLayer is LeaderLayer) {
      painter(this, offset + childLayer.offset);
    } else {
      if (childLayer is! OffsetLayer && childLayer is! AnnotatedRegionLayer) {
        unsupported.add('layer ${childLayer.runtimeType}');
      }
      painter(this, offset);
    }
  }

  @override
  void addLayer(Layer layer) => unsupported.add('addLayer ${layer.runtimeType}');

  @override
  void setIsComplexHint() {}

  @override
  void setWillChangeHint() {}

  // ---------- 마무리 ----------

  Future<void> finishMasks() async {
    for (final (node, cb, sz) in _masks) {
      if (sz.isEmpty) continue;
      const w = 16, h = 160;
      final rec = ui.PictureRecorder();
      final c = Canvas(rec);
      c.scale(w / sz.width, h / sz.height);
      c.drawRect(Offset.zero & sz, Paint()..shader = cb(Offset.zero & sz));
      final img = await rec.endRecording().toImage(w, h);
      final bd = (await img.toByteData())!;
      img.dispose();
      double a(int x, int y) => bd.getUint8((y * w + x) * 4 + 3) / 255;
      final stops = <String>[];
      double? prev;
      for (var y = 0; y < h; y++) {
        final v = a(w ~/ 2, y);
        final next = y + 1 < h ? a(w ~/ 2, y + 1) : v;
        if (prev == null || y == h - 1 || (v - prev).abs() > 0.004 || (next - v).abs() > 0.004) {
          stops.add('rgba(0,0,0,${_n(v)}) ${_n((y + 0.5) / h * 100)}%');
        }
        prev = v;
      }
      final css = 'linear-gradient(to bottom,${stops.join(',')})';
      node['s'] = '${node['s']}-webkit-mask-image:$css;mask-image:$css;';
    }
  }

  String toJson() => jsonEncode({
        'size': [size.width, size.height],
        'root': root,
        'taps': taps,
        'unsupported': unsupported.toList(),
      });
}

class _ExportCanvas implements Canvas {
  _ExportCanvas(this.x);

  final SceneExporter x;

  @override
  void save() => x.pushFrame();

  @override
  void saveLayer(Rect? bounds, Paint paint) {
    x.pushFrame();
    if (paint.colorFilter != null || paint.imageFilter != null) x.unsupported.add('saveLayer filter');
    x.openGroup({'k': 'fx', 's': 'opacity:${_n(paint.color.a)};'});
  }

  @override
  void restore() => x.popFrame();

  @override
  void restoreToCount(int count) {
    while (x.frames.length > math.max(1, count)) {
      x.popFrame();
    }
  }

  @override
  int getSaveCount() => x.frames.length;

  @override
  void translate(double dx, double dy) => x.f.m = x.f.m.multiplied(Matrix4.translationValues(dx, dy, 0));

  @override
  void scale(double sx, [double? sy]) => transform(Matrix4.diagonal3Values(sx, sy ?? sx, 1).storage);

  @override
  void rotate(double radians) => transform(Matrix4.rotationZ(radians).storage);

  @override
  void transform(Float64List matrix4) {
    final mm = x.f.m.multiplied(Matrix4.fromFloat64List(matrix4));
    if (_isTranslation(mm)) {
      x.f.m = mm;
    } else {
      x.openXf(mm);
    }
  }

  @override
  void clipRect(Rect rect, {ui.ClipOp clipOp = ui.ClipOp.intersect, bool doAntiAlias = true}) => x.clip(rect, null, null);

  @override
  void clipRRect(RRect rrect, {bool doAntiAlias = true}) => x.clip(rrect.outerRect, rrect, null);

  @override
  void clipRSuperellipse(ui.RSuperellipse rse, {bool doAntiAlias = true}) =>
      x.clip(rse.outerRect, RRect.fromRectAndCorners(rse.outerRect, topLeft: rse.tlRadius, topRight: rse.trRadius, bottomLeft: rse.blRadius, bottomRight: rse.brRadius), null);

  @override
  void clipPath(Path path, {bool doAntiAlias = true}) => x.clip(path.getBounds(), null, path);

  @override
  void drawRect(Rect rect, Paint paint) => x.shape(rect, null, paint);

  @override
  void drawRRect(RRect rrect, Paint paint) => x.shape(rrect.outerRect, rrect, paint);

  @override
  void drawRSuperellipse(ui.RSuperellipse rse, Paint paint) => x.shape(rse.outerRect,
      RRect.fromRectAndCorners(rse.outerRect, topLeft: rse.tlRadius, topRight: rse.trRadius, bottomLeft: rse.blRadius, bottomRight: rse.brRadius), paint);

  @override
  void drawDRRect(RRect outer, RRect inner, Paint paint) => x.drrect(outer, inner, paint);

  @override
  void drawCircle(Offset c, double radius, Paint paint) {
    final r = Rect.fromCircle(center: c, radius: radius);
    x.shape(r, RRect.fromRectXY(r, radius, radius), paint);
  }

  @override
  void drawOval(Rect rect, Paint paint) => x.shape(rect, RRect.fromRectXY(rect, rect.width / 2, rect.height / 2), paint);

  @override
  void drawLine(Offset p1, Offset p2, Paint paint) => x.path(Path()
    ..moveTo(p1.dx, p1.dy)
    ..lineTo(p2.dx, p2.dy), paint..style = PaintingStyle.stroke);

  @override
  void drawPath(Path path, Paint paint) => x.path(path, paint);

  @override
  void drawArc(Rect rect, double startAngle, double sweepAngle, bool useCenter, Paint paint) {
    final p = Path();
    if (useCenter) p.moveTo(rect.center.dx, rect.center.dy);
    p.arcTo(rect, startAngle, sweepAngle, !useCenter);
    if (useCenter) p.close();
    x.path(p, paint);
  }

  @override
  void drawShadow(Path path, Color color, double elevation, bool transparentOccluder) {
    if (elevation <= 0) return;
    final rect = x.map(path.getBounds());
    x.add({'k': 'box', 'r': _r(rect), 's': 'box-shadow:0 ${_n(elevation * 0.6)}px ${_n(elevation * 1.6)}px ${_css(color.withValues(alpha: color.a * 0.22))};'});
  }

  @override
  void drawPaint(Paint paint) => x.shape(x.f.cull.shift(-Offset(x.f.m.storage[12], x.f.m.storage[13])), null, paint);

  @override
  void drawColor(Color color, BlendMode blendMode) => drawPaint(Paint()..color = color);

  @override
  dynamic noSuchMethod(Invocation invocation) {
    x.unsupported.add(invocation.memberName.toString());
  }
}
