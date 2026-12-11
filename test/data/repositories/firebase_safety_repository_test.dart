import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_is_life/data/repositories/firebase_safety_repository.dart';
import 'package:music_is_life/domain/models/report.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late FirebaseSafetyRepository repository;

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    repository = FirebaseSafetyRepository(firestore);
    await firestore.doc('privateProfiles/me').set({'email': 'me@example.com'});
  });

  test('차단하면 내 비공개 문서의 차단 목록에 들어가고, 풀면 빠진다 (다른 필드는 그대로)', () async {
    await repository.block(me: 'me', target: 'bob');
    await repository.block(me: 'me', target: 'eve');
    expect((await repository.watchBlocked('me').first).keys,
        unorderedEquals(['bob', 'eve']));

    await repository.unblock(me: 'me', target: 'bob');
    expect((await repository.watchBlocked('me').first).keys, ['eve']);
    expect((await firestore.doc('privateProfiles/me').get()).data()?['email'],
        'me@example.com');
  });

  test('비공개 문서가 없어도 차단할 수 있고, 차단 목록이 없으면 빈 목록이다', () async {
    expect(await repository.watchBlocked('new').first, isEmpty);
    await repository.block(me: 'new', target: 'bob');
    expect((await repository.watchBlocked('new').first).keys, ['bob']);
  });

  test('나 자신은 차단할 수 없다', () async {
    expect((await repository.block(me: 'me', target: 'me')).isSuccess, isFalse);
  });

  test('신고는 "신고자_종류_대상" 문서에 남고, 다시 신고하면 덮어쓴다', () async {
    const report = Report(
        target: ReportTarget.story,
        targetId: 'post1',
        targetUid: 'bob',
        reason: ReportReason.spam);
    await repository.report(me: 'me', report: report);
    await repository.report(
        me: 'me',
        report: const Report(
            target: ReportTarget.story,
            targetId: 'post1',
            targetUid: 'bob',
            reason: ReportReason.other,
            detail: ' 같은 글 반복 '));

    final docs = (await firestore.collection('reports').get()).docs;
    expect(docs.map((d) => d.id), ['me_story_post1']);
    expect(docs.single.data(), containsPair('reason', 'other'));
    expect(docs.single.data(), containsPair('detail', '같은 글 반복'));
    expect(docs.single.data(), containsPair('reporterUid', 'me'));
    expect(docs.single.data(), containsPair('status', 'open'));
  });
}
