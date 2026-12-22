# Architecture

Music is Life는 3계층(클린 아키텍처) 구조를 따른다. 최상위는 계층(`domain` / `data` / `presentation`)으로 나누고,
`presentation` 안에서만 큰 화면 단위로 나눈다. (Flutter 공식 아키텍처 가이드의 폴더 구조를 바탕으로 했다)
상태 관리, 의존성 주입, 화면 이동은 GetX로 통일한다.

## 폴더 구조

```
lib/
├── main.dart              # Firebase 초기화, 로그인 상태에 따라 첫 화면 결정
├── app.dart               # MusicIsLifeApp: 테마, InitialBinding, AppPages
├── common/                # 계층과 무관한 순수 Dart 공용 코드 (모든 계층이 import 가능)
│   ├── result.dart        # Result<T> = Success | Failed
│   └── failure.dart       # Failure (sealed class)
├── config/
│   └── dependencies.dart  # InitialBinding: Firebase 인스턴스, Get.find로 쓰는 저장소, SessionController
├── routing/               # Routes, AppPages, AuthMiddleware
├── domain/
│   ├── models/            # Entity (freezed)
│   └── repositories/      # Repository 인터페이스
├── data/
│   ├── models/            # Firestore 문서 ↔ Entity 매퍼
│   ├── repositories/      # Repository 구현 (Firebase, Apple Music, 미리 듣기 플레이어)
│   └── services/          # 외부 서비스를 얇게 감싼 것 (FCM)
└── presentation/
    ├── core/              # 여러 화면이 같이 쓰는 것
    │   ├── themes/        # 디자인 토큰, AppTheme
    │   ├── widgets/       # 공용 컴포넌트 (components.dart로 한 번에 import)
    │   ├── utils/         # 화면용 계산 도우미 (StoryStats)
    │   ├── controllers/   # Session · Contents · Friends · Music
    │   └── bindings/      # Contents · Friends · Music
    ├── auth/              # welcome/ · login/ · join/ (+ 로그인 화면 공용 위젯)
    ├── main/              # 하단 탭 4개를 감싸는 화면, AppTabBar
    ├── home/              # 홈 탭, 홈 카드, 메뉴(드로어)
    ├── search/            # 검색 탭
    ├── lounge/            # 라운지 탭
    ├── messenger/         # 채팅 탭(채팅방 목록), 채팅방, 채팅방 만들기
    ├── my_page/           # 마이페이지, 소개 수정, 미니 프로필
    ├── friends/           # 친구 목록·찾기 (메뉴·마이페이지에서 들어감)
    ├── content/           # 게시물 상세·작성 (홈·라운지·마이페이지에서 들어감)
    └── music/             # 플레이리스트, 곡 검색, YouTube 검색, 플레이어
        └── (화면마다) controllers/ · bindings/ · widgets/
```

- 화면 전용 Controller·Binding은 그 화면 폴더의 `controllers/`, `bindings/`에 둔다. 전용 Controller가 없는 화면은 `widgets/`만 둔다.
- 여러 화면이 같이 쓰는 Controller·Binding은 `presentation/core/`에 둔다.
- `test/`도 같은 구조(`test/common`, `test/data/repositories`, `test/presentation/<화면>`)를 따른다.

## 계층 규칙

| 계층 | 할 수 있는 것 | 하면 안 되는 것 |
|---|---|---|
| common | 순수 Dart 코드 | 다른 계층(domain·data·presentation), Flutter, Firebase, GetX import |
| domain | 순수 Dart 코드, `common` | Flutter, Firebase, GetX import, data·presentation import |
| data | domain 구현, Firebase·HTTP 호출, 예외를 `Failure`로 변환 | presentation import, `Get.find` 호출 |
| presentation | domain 사용, GetX Controller·화면 | Firebase 직접 호출, data 계층 import (Binding 제외) |

## GetX 규칙

1. **Controller·Repository 안에서는 `Get.find`를 호출하지 않는다.** 필요한 의존성은 생성자로 받고, 조립은 Binding에서 한다. 화면은 `Get.find<XxxController>()`(또는 `GetView`)로 자기 Controller만 받는다.
   `Get.find`로 꺼내 쓰는 저장소는 모두 `InitialBinding`(`config/dependencies.dart`)에서 등록하고, 화면 Binding은 Controller만 등록한다.
   ```dart
   class ProfileBinding extends Bindings {
     @override
     void dependencies() {
       final uid = Get.find<SessionController>().currentUser.value!.uid;
       Get.lazyPut(() => ProfileController(Get.find<ProfileRepository>(), uid: uid));
     }
   }
   ```
2. **Controller는 UI를 직접 띄우지 않는다.** `Get.snackbar`, `Get.dialog`는 화면에서 호출하고, Controller는 상태(Rx 변수)만 바꾼다.
3. **화면 이동은 GetX로 통일한다.** 새 화면은 `Routes`에 이름을 추가하고 `AppPages`에 `GetPage` + Binding으로 등록한다. 로그인이 필요한 화면에는 `AuthMiddleware`를 붙인다.
4. **화면 상태는 Controller로 옮긴다.** `setState`는 입력 중인 값처럼 그 위젯 안에서만 쓰는 상태에만 남긴다.

## 에러 처리

- Repository는 예외를 던지지 않고 `Result<T>`를 돌려준다.
- data 계층에서 `FirebaseException` 등을 잡아 `AuthFailure`, `ServerFailure` 같은 `Failure`로 바꾼다.
- Controller는 `switch (result)` 또는 `result.fold(...)`로 성공과 실패를 처리한다.

## 모델

- Entity(domain)는 freezed로 만든다.
- Firestore 문서와의 변환은 data 계층의 mapper 함수(`*_mapper.dart`, `*FromFirestore`)가 한다. 기존 문서의 필드 이름(`userName`, `likedMember` 등)을 그대로 유지하고, 없는 필드는 기본값으로 채운다.
- 코드 생성: `dart run build_runner build --delete-conflicting-outputs`

## 마이그레이션 단계

기존 코드(`lib/main`, `lib/data`, `lib/spotify`)를 단계별로 `lib/features`로 옮겼고, 이후 계층 기준 구조로 다시 정리했다. 단계마다 `dev`에서 브랜치를 따고, 앱이 동작하는 상태로 `dev`에 머지했다. (2026-11 완료)

| 단계 | 브랜치 | 내용 | 상태 |
|---|---|---|---|
| 1 | `feature/ca-core` | GetX 4.7, freezed, `core/` 뼈대, GetMaterialApp 전환 | ✅ |
| 2 | `feature/ca-auth` | 로그인·회원가입 이전, 가입 컬렉션 이름 버그와 로그아웃 크래시 수정 | ✅ |
| 3a | `feature/ca-uid-migration` | Firestore 사용자 식별자를 이름에서 uid로 전환 (데이터 이전 포함) | ✅ |
| 3b | `feature/ca-profile` | 프로필 이전, 메일·전화번호를 privateProfiles로 분리 | ✅ |
| 3c | `feature/ca-contents` | 게시물(작성·피드·좋아요·내 게시물·라운지) 이전 | ✅ |
| 4 | `feature/ca-friends`, `feature/ca-messenger` | 친구·팔로우, 메신저 이전 | ✅ |
| 5 | `feature/ca-music` | Spotify(PKCE 전환, CLIENT_SECRET 제거)·YouTube·마이 뮤직 이전 | ✅ |
| 6 | `feature/ca-cleanup` | 홈·검색 이전, `lib/main`·`lib/data` 삭제, 안 쓰는 패키지 9개 제거 | ✅ |
| 7 | `refactor/layer-first-structure` | `lib/core`·`lib/features`를 계층 기준(`common`·`config`·`routing`·`domain`·`data`·`presentation`)으로 재구성 (2026-12) | ✅ |

## Firebase 운영

- 보안 규칙: `firebase/firestore.rules`, `firebase/storage.rules`
  - 수정 후 `cd tool/rules-test && npm test` (에뮬레이터 테스트) → 배포
  - 데이터베이스 이름이 dev는 `seoul`, prod는 `main`이다. 배포할 때 설정 파일에 적힌 데이터베이스가 없으면 새로 만들어지므로 파일을 나눠 쓴다.
    - dev: `firebase deploy --only firestore -c firebase.dev.json --project dev`
    - prod: `firebase deploy --only firestore,storage --project prod`
- 운영 데이터 백업·이전 스크립트: `tool/firestore/` (README 참고). 데이터를 바꾸는 스크립트는 기본이 dry-run이고, 실행 전에 반드시 백업한다.
