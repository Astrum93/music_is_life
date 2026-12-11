# Firestore 관리 스크립트

운영 Firestore 데이터를 백업하고, 클린 아키텍처 전환에 필요한 데이터 이전 전후 상태를 확인하는 로컬 전용 스크립트다.

## 준비

1. Firebase Console → 프로젝트 설정 → 서비스 계정 → **새 비공개 키 생성**
2. 키 파일은 **저장소 밖**에 두고 권한을 `chmod 600`으로 제한한다. (관리자 권한 키)
3. 의존성 설치

   ```bash
   cd tool/firestore
   npm install
   export GOOGLE_APPLICATION_CREDENTIALS=/path/outside/repo/key.json
   ```

## 명령

| 명령 | 내용 | 데이터 변경 |
|---|---|---|
| `npm run backup` | Firestore 전체(하위 컬렉션 포함)와 Auth 사용자 목록을 저장소 밖 백업 폴더에 JSON으로 저장 | 없음 |
| `npm run inspect` | 컬렉션별 문서 수, Auth↔users 연결, 이름 중복, 이름으로 저장된 참조 필드 확인 | 없음 |
| `node migrate-to-uid.mjs [--apply]` | 사용자 식별자를 이름에서 uid로 이전 (기본 dry-run, 여러 번 실행해도 안전) | `--apply` 시 |
| `node restore.mjs <백업파일> [--apply]` | 백업 파일로 Firestore 컬렉션을 되돌림 (기본 dry-run) | `--apply` 시 |
| `node move-private-fields.mjs [--apply]` | UserInfo의 메일·전화번호를 UserPrivate/{uid}로 이전 (기본 dry-run, 재실행 안전) | `--apply` 시 |
| `node reset-except-user.mjs <이메일> [--apply] [--skip-storage]` | 한 계정(Auth·users·privateProfiles, 비운 friendLists)만 남기고 Firestore·Auth·Storage 초기화. 남기는 users의 옛 사진 필드도 지우고, Storage는 전부 지우기 전 `<백업 폴더>/storage-<시각>/`에 내려받음 (기본 dry-run) | `--apply` 시 |
| `node remove-photo-data.mjs [--apply]` | 모든 users의 옛 사진 필드(userProfileImage, userProfileBgImage)를 지우고 Storage를 비움. Storage는 지우기 전 `<백업 폴더>/storage-<시각>/`에 내려받음 (기본 dry-run, 재실행 안전) | `--apply` 시 |
| `node seed-dummy-users.mjs [--remove] [--apply]` | 더미 사용자 5명(비밀번호 123123)과 게시물 50개를 만들거나, `--remove`면 지움. 내용은 `seed/`에 있고 문서에 `isDummy: true`가 붙음 (기본 dry-run, 재실행 안전) | `--apply` 시 |
| `node seed-dummy-chats.mjs --email <메일> [--apply]` / `--remove [--apply]` | 대상 계정과 더미 사용자의 채팅방 10개를 상황별(안 읽음 3개·99+·다 읽음·즐겨찾기·지운 방·메시지 없음 등)로 만들거나 지움. 문서에 `isDummy: true`, 재실행하면 지우고 다시 만듦 (기본 dry-run) | `--apply` 시 |
| `node seed-dummy-stories.mjs --email <메일> [--count 300] [--apply]` / `--remove [--apply]` | 한 계정에 약 13개월에 걸친 더미 이야기를 만들어 레코드(스펙트럼·디스코그래피)가 쌓인 모습을 확인. `isDummy`·`dummySet: 'stories'`가 붙고 storyCount·firstStoryAt도 맞춤, `--remove`면 진짜 이야기 기준으로 되돌림 (기본 dry-run). `seed-dummy-users.mjs`를 다시 돌리면 함께 지워지니 그때는 `--remove`로 storyCount를 되돌릴 것 | `--apply` 시 |
| `node rename-collections.mjs [--apply]` / `--delete-old [--apply]` | 컬렉션 이름을 일반 관례로 옮김 (UserInfo→users, UserPlayList→playlist, UserPrivate→privateProfiles, UserFriends→friendLists, UserContents→stories, UserChats→chatRooms). 먼저 복사하고, 새 앱을 확인한 뒤 `--delete-old`로 예전 컬렉션을 지움 (기본 dry-run, 재실행 안전) | `--apply` 시 |
| `node backfill-usernames.mjs [--apply]` | 이미 가입한 사용자의 닉네임 선점 문서 `usernames/{이름}`을 채움. 빈 이름·`/`·중복 이름은 건너뛰고 알려 줌 (기본 dry-run, 재실행 안전) | `--apply` 시 |
| `node backfill-story-records.mjs [--apply]` | 게시물의 순번(storyNumber)·공감 수(likeCount)와 사용자의 이야기 수(storyCount)·첫 이야기 날짜(firstStoryAt)를 채움 (기본 dry-run, 재실행 안전) | `--apply` 시 |
| `node backfill-record-titles.mjs [--apply]` | 레코드 칭호 기록(recordVolume·recordDays·lastRecordAt)을 게시물로 계산해 채움. 달력 연도가 한 집(첫 이야기를 남긴 해가 1집), 올해 기록한 서로 다른 날 수 (앱의 `record_progress.dart`와 같은 규칙, 실행한 컴퓨터 시간대 기준, 더미 포함). 더미 이야기를 만들거나 지운 뒤에도 다시 돌릴 것 (기본 dry-run, 재실행 안전) | `--apply` 시 |

- 백업은 개인정보가 평문으로 들어 있어서 **저장소 밖**에 저장한다. 기본 위치는 저장소와 같은 높이의 `firestore_backups/music_is_life/`이고, `FIRESTORE_BACKUP_DIR` 환경 변수로 바꿀 수 있다. (`lib/paths.mjs`)
  프로젝트 폴더를 압축·공유·동기화해도 개인정보가 섞이지 않게 하기 위해서다. 다 쓴 백업은 지운다.
- 예전 위치였던 `backups/`는 혹시 모를 실수에 대비해 `.gitignore`에 남겨 둔다.
- 데이터를 바꾸는 이전 스크립트는 기본이 dry-run이어야 하고, 실행 전에 반드시 `npm run backup`을 먼저 돌린다.
- `migrate-to-uid.mjs`, `move-private-fields.mjs`, `remove-dislike-fields.mjs`는 이미 끝난 일회성 이전이라 예전 컬렉션 이름(UserInfo 등)을 그대로 쓴다. 다시 돌리지 않는다.
