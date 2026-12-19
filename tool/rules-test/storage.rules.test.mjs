// Storage 보안 규칙 테스트. 실행: cd tool/rules-test && npm test
//
// 앱은 Storage를 쓰지 않으므로 누구도 읽거나 쓸 수 없어야 한다.
import { before, after, beforeEach, describe, test } from 'node:test';
import { readFileSync } from 'node:fs';
import { initializeTestEnvironment, assertFails } from '@firebase/rules-unit-testing';
import { ref, uploadBytes, getBytes, deleteObject } from 'firebase/storage';

let env;
const ALICE = 'alice-uid';
const png = new Uint8Array([0x89, 0x50, 0x4e, 0x47]);
const image = { contentType: 'image/png' };
const existing = `userProfileImage/${ALICE}_profile.png`;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-music-is-life',
    storage: { rules: readFileSync(new URL('../../firebase/storage.rules', import.meta.url), 'utf8') },
  });
});
after(() => env.cleanup());
beforeEach(async () => {
  await env.clearStorage();
  await env.withSecurityRulesDisabled((ctx) => uploadBytes(ref(ctx.storage(), existing), png, image));
});

const as = (uid) => env.authenticatedContext(uid).storage();

describe('Storage', () => {
  test('로그인 여부와 관계없이 읽을 수 없다', async () => {
    await assertFails(getBytes(ref(env.unauthenticatedContext().storage(), existing)));
    await assertFails(getBytes(ref(as(ALICE), existing)));
  });

  test('내 파일 이름이라도 올릴 수 없다', async () => {
    await assertFails(uploadBytes(ref(as(ALICE), `userProfileImage/${ALICE}_profile_1.png`), png, image));
    await assertFails(uploadBytes(ref(as(ALICE), `userContents/${ALICE}/post.png`), png, image));
    await assertFails(uploadBytes(ref(as(ALICE), 'userChatImage/1_chatImage.png'), png, image));
  });

  test('파일을 덮어쓰거나 삭제할 수 없다', async () => {
    await assertFails(uploadBytes(ref(as(ALICE), existing), png, image));
    await assertFails(deleteObject(ref(as(ALICE), existing)));
  });
});
