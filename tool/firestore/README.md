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

스크립트는 운영 앱과 같은 서울 데이터베이스(`main`)를 본다. 예전 미국 데이터베이스를 볼 때만 `FIRESTORE_DATABASE='(default)'`를 붙인다.

## 명령

| 명령 | 내용 | 데이터 변경 |
|---|---|---|
| `npm run backup` | Firestore 전체(하위 컬렉션 포함)와 Auth 사용자 목록을 저장소 밖 백업 폴더에 JSON으로 저장 | 없음 |
| `npm run inspect` | 컬렉션별 문서 수, Auth↔users 연결, 이름 중복, 이름으로 저장된 참조 필드 확인 | 없음 |
| `node restore.mjs <백업파일> [--apply]` | 백업 파일로 Firestore 컬렉션을 되돌림 (기본 dry-run) | `--apply` 시 |
| `node reset-except-user.mjs <이메일> [--apply] [--skip-storage]` | 한 계정(Auth·users·privateProfiles, 비운 friendLists)만 남기고 Firestore·Auth·Storage 초기화. 남기는 users의 옛 사진 필드도 지우고, Storage는 전부 지우기 전 `<백업 폴더>/storage-<시각>/`에 내려받음 (기본 dry-run) | `--apply` 시 |
| `node seed-dummy-users.mjs [--remove] [--apply]` | 더미 사용자 5명(비밀번호 123123)과 게시물 50개를 만들거나, `--remove`면 지움. 내용은 `seed/`에 있고 문서에 `isDummy: true`가 붙음 (기본 dry-run, 재실행 안전) | `--apply` 시 |
| `node seed-dummy-chats.mjs --email <메일> [--apply]` / `--remove [--apply]` | 대상 계정과 더미 사용자의 채팅방 10개를 상황별(안 읽음 3개·99+·다 읽음·즐겨찾기·지운 방·메시지 없음 등)로 만들거나 지움. 문서에 `isDummy: true`, 재실행하면 지우고 다시 만듦 (기본 dry-run) | `--apply` 시 |
| `node seed-dummy-stories.mjs --email <메일> [--count 300] [--apply]` / `--remove [--apply]` | 한 계정에 약 13개월에 걸친 더미 이야기를 만들어 레코드(스펙트럼·디스코그래피)가 쌓인 모습을 확인. `isDummy`·`dummySet: 'stories'`가 붙고 storyCount·firstStoryAt도 맞춤, `--remove`면 진짜 이야기 기준으로 되돌림 (기본 dry-run). `seed-dummy-users.mjs`를 다시 돌리면 함께 지워지니 그때는 `--remove`로 storyCount를 되돌릴 것 | `--apply` 시 |
| `node backfill-record-titles.mjs [--apply]` | 레코드 칭호 기록(recordVolume·recordDays·lastRecordAt)을 게시물로 계산해 채움. 달력 연도가 한 집(첫 이야기를 남긴 해가 1집), 올해 기록한 서로 다른 날 수 (앱의 `record_progress.dart`와 같은 규칙, 실행한 컴퓨터 시간대 기준, 더미 포함). 더미 이야기를 만들거나 지운 뒤에도 다시 돌릴 것 (기본 dry-run, 재실행 안전) | `--apply` 시 |
| `node reports.mjs` / `show <신고 ID>` | 처리 안 된 신고 목록 / 신고와 대상 내용(이야기·프로필·신고된 방의 최근 메시지), 지난 조치 | 없음 |
| `node reports.mjs act <신고 ID> --action <조치> [--uid <멤버>] [--note "메모"] [--apply]` | 신고 조치. 대상 내용을 백업 폴더에 `moderation-<시각>.json`으로 저장한 뒤 실행하고, `moderationLog`에 기록하고, 같은 대상의 신고를 모두 닫음 (기본 dry-run) | `--apply` 시 |
| `node reports.mjs unsuspend <uid> [--apply]` | 이용 정지 풀기 (기본 dry-run) | `--apply` 시 |
| `npm test` | 신고 조치 테스트 (에뮬레이터) | 없음 |

- 백업은 개인정보가 평문으로 들어 있어서 **저장소 밖**에 저장한다. 기본 위치는 저장소와 같은 높이의 `firestore_backups/music_is_life/`이고, `FIRESTORE_BACKUP_DIR` 환경 변수로 바꿀 수 있다. (`lib/paths.mjs`)
  프로젝트 폴더를 압축·공유·동기화해도 개인정보가 섞이지 않게 하기 위해서다. 다 쓴 백업은 지운다.
- 예전 위치였던 `backups/`는 혹시 모를 실수에 대비해 `.gitignore`에 남겨 둔다.
- 데이터를 바꾸는 이전 스크립트는 기본이 dry-run이어야 하고, 실행 전에 반드시 `npm run backup`을 먼저 돌린다.
- 한 번 돌리고 끝난 데이터 이전 스크립트(uid 이전, 개인정보 분리, 컬렉션 이름 변경, 사진 필드 삭제, 닉네임·이야기 기록 채우기, 친구→팔로우 옮기기 등)는 저장소에 올리지 않고 로컬에만 둔다. (`.gitignore`)

## 신고 처리

새 신고가 들어오면 Functions `reportAlert`가 Slack으로 종류·사유만 알린다. 내용은 `reports.mjs show`로 본다.

| 사유 | 확인 목표 | 위반이면 |
|---|---|---|
| 성적인 내용, 개인정보 노출 | 24시간 | 바로 삭제, 심하면 바로 정지 |
| 욕설 · 비하 · 혐오 표현 | 24시간 | 삭제 + 경고 |
| 스팸 · 광고 | 3일 | 삭제, 반복하면 정지 |
| 저작권 침해 | 3일 | 권리 확인 후 삭제 |
| 기타 | 3일 | 내용을 보고 판단 |

| 조치 | 내용 |
|---|---|
| `dismiss` | 문제 없음. 신고만 닫음 |
| `delete-story` | 이야기 삭제. 이야기 수·칭호는 그대로 |
| `warn` | 경고를 기록. 메일은 직접 보냄 |
| `suspend` | 로그인 막음. 켜 둔 앱은 최대 1시간쯤 더 쓸 수 있고 글은 남음 |
| `delete-account` | 계정과 데이터 삭제 (앱의 회원 탈퇴와 같은 범위) |

- 사람에 대한 조치는 경고 → 이용 정지 → 계정 삭제 순이다. (약관 제11조, 큰 피해를 주는 경우는 예외)
- 대화 신고는 `--uid`로 조치할 멤버를 지정한다. 신고된 방만 열어 본다.
- 저장한 `moderation-*.json`에는 개인정보가 들어 있으니 처리가 끝나면 지운다.
