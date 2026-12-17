import 'dart:typed_data';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_is_life/presentation/lounge/widgets/album_backdrop.dart';

const _whole = Rect.fromLTWH(0, 0, 1, 1);

/// 100x100 사진. [dark]인 점만 어둡고 나머지는 밝은 회색.
Uint8List _photo(bool Function(int x, int y) dark) {
  final bytes = Uint8List(100 * 100 * 4);
  for (var y = 0; y < 100; y++) {
    for (var x = 0; x < 100; x++) {
      final o = (y * 100 + x) * 4;
      bytes.fillRange(o, o + 3, dark(x, y) ? 30 : 225 + (x + y) % 10);
      bytes[o + 3] = 255;
    }
  }
  return bytes;
}

void main() {
  group('앨범 사진의 테두리', () {
    test('흰 액자가 있으면 안쪽 그림만 쓴다', () {
      final rect = artworkContentRect(
          _photo((x, y) => x >= 10 && x < 90 && y >= 28 && y < 72), 100);
      expect(rect.top, closeTo(0.29, 0.001));
      expect(rect.bottom, closeTo(0.71, 0.001));
      expect(rect.left, closeTo(0.11, 0.001));
      expect(rect.right, closeTo(0.89, 0.001));
    });

    test('아래 테두리에 글자가 있어도 위쪽 테두리는 잘라 낸다', () {
      final rect = artworkContentRect(
          _photo((x, y) =>
              (y >= 10 && y < 80) || (y >= 88 && y < 93 && x >= 30 && x < 60)),
          100);
      expect(rect.top, closeTo(0.11, 0.001));
      expect(rect.bottom, 1);
    });

    test('단색 배경에 떠 있는 그림·글자는 테두리로 보지 않는다', () {
      expect(
          artworkContentRect(
              _photo((x, y) =>
                  (x - 50) * (x - 50) + (y - 50) * (y - 50) < 30 * 30),
              100),
          _whole);
      expect(
          artworkContentRect(
              _photo((x, y) =>
                  y >= 30 && y < 70 && x >= 10 && x < 90 && x % 4 < 2),
              100),
          _whole);
    });

    test('단색이거나, 안쪽이 너무 작거나, 테두리가 없으면 사진 전체를 쓴다', () {
      expect(artworkContentRect(_photo((_, __) => false), 100), _whole);
      expect(
          artworkContentRect(
              _photo((x, y) => x >= 40 && x < 60 && y >= 40 && y < 60), 100),
          _whole);
      expect(
          artworkContentRect(_photo((x, y) => (x ~/ 7 + y ~/ 7).isEven), 100),
          _whole);
    });
  });

  test('안쪽 그림이 어떤 화면에서도 빈틈없이 덮는다', () {
    const content = Rect.fromLTRB(0.11, 0.29, 0.89, 0.71);
    for (final page in const [Size(386, 827), Size(669, 951), Size(827, 386)]) {
      for (final aspect in [1.0, 1.5]) {
        final r = fillRect(page, content, aspect);
        expect(r.width / r.height, closeTo(aspect, 0.001));
        expect(r.left + content.left * r.width, lessThanOrEqualTo(0.001));
        expect(r.top + content.top * r.height, lessThanOrEqualTo(0.001));
        expect(r.left + content.right * r.width,
            greaterThanOrEqualTo(page.width - 0.001));
        expect(r.top + content.bottom * r.height,
            greaterThanOrEqualTo(page.height - 0.001));
      }
    }
  });
}
