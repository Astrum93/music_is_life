"""배포용 앱 아이콘을 흑백으로 바꿔 개발용(dev flavor) 아이콘을 만든다.

저장소 루트에서 실행: python3 tool/icon/make_dev_icon.py
- Android: android/app/src/main/res/mipmap-*/ic_launcher.png
        → android/app/src/dev/res/mipmap-*/ic_launcher.png
- iOS: ios/Runner/Assets.xcassets/AppIcon.appiconset
    → ios/Runner/Assets.xcassets/AppIcon-dev.appiconset
"""

import shutil
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]


def to_gray(src: Path, dst: Path) -> None:
    img = Image.open(src)
    alpha = img.getchannel("A") if img.mode in ("RGBA", "LA") else None
    gray = img.convert("L").convert("RGB")
    if alpha is not None:
        gray.putalpha(alpha)
    dst.parent.mkdir(parents=True, exist_ok=True)
    gray.save(dst, optimize=True)


def main() -> None:
    res = ROOT / "android/app/src"
    for src in sorted((res / "main/res").glob("mipmap-*/ic_launcher.png")):
        to_gray(src, res / "dev/res" / src.parent.name / src.name)

    assets = ROOT / "ios/Runner/Assets.xcassets"
    src_set, dst_set = assets / "AppIcon.appiconset", assets / "AppIcon-dev.appiconset"
    for src in sorted(src_set.glob("*.png")):
        to_gray(src, dst_set / src.name)
    shutil.copy(src_set / "Contents.json", dst_set / "Contents.json")


if __name__ == "__main__":
    main()
