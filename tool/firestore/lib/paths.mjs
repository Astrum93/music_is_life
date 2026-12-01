// 백업 저장 위치.
//
// 백업에는 개인정보(메일·전화번호 등)가 평문으로 들어 있으므로 저장소 밖에 둔다.
// 프로젝트 폴더를 압축·공유·동기화해도 개인정보가 섞이지 않게 하기 위해서다.
// 기본: 저장소와 같은 높이의 firestore_backups/music_is_life/ (FIRESTORE_BACKUP_DIR로 바꿀 수 있다)
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));

export const backupDir =
  process.env.FIRESTORE_BACKUP_DIR ?? resolve(here, '../../../../firestore_backups/music_is_life');
