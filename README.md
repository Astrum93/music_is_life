# readme-assets

Music is Life README에 쓰는 이미지만 두는 브랜치예요.
코드 브랜치(dev, main)와 기록을 나누지 않고, 바꿀 때마다 커밋 하나로 덮어써서 최신 한 벌만 남겨요.

- `images/`: README가 가리키는 이미지 (실제 앱 위젯을 예시 데이터로 3배 크기로 그린 것)

다시 만들기: dev의 `tool/readme/generate.sh`를 실행하면 `build/readme/`에 생겨요.
버전을 낼 때는 그때 커밋에 `readme-vX.Y.Z` 태그를 붙이고, main README는 그 태그의 이미지를 가리켜요.
