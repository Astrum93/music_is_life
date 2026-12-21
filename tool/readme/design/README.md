# 디자인 시안 자동 생성

실제 앱 화면을 테스트로 그려서 디자인 아티팩트 시안(.dc.html)을 만든다. 시안은 언제나 앱과 같아야 한다.

1. `TZ=America/New_York fvm flutter test tool/readme/design/design_render.dart`
   → `build/cmp/<화면>.png`(실제 화면)와 `<화면>.json`(장면) 생성
2. `python3 tool/readme/design/build.py [화면...]` → `build/design_mock/<화면>.dc.html` (경로는 저장소 기준으로 자동)
   - 화면 이름·상태·링크·토글은 `config.py`
   - 아이콘 모양: `mi.json`(MaterialIcons), `sym.json`(Symbols). 새 아이콘은 `glyph.swift`로 추가
3. 비교: `shots.py [화면...]`로 시안을 찍고 `pair.py 결과.png 화면...`으로 실제/시안 나란히 이미지
4. 아티팩트에 publish_files(patch)로 올린다. canvas.json은 보드 크기가 바뀔 때만.
