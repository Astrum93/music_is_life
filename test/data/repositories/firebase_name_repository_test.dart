import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/data/repositories/firebase_name_repository.dart';

void main() {
  const me = 'me-uid';
  late MockFirebaseAuth auth;
  late FakeFirebaseFirestore firestore;
  late FirebaseNameRepository repository;
  var now = DateTime(2026, 12, 11);

  Future<void> seed({DateTime? changedAt, bool ownsOldName = true}) async {
    await firestore.collection('UserInfo').doc(me).set({
      'uid': me,
      'userName': '하루한곡',
      'storyCount': 2,
      if (changedAt != null) 'nameChangedAt': Timestamp.fromDate(changedAt),
    });
    if (ownsOldName) {
      await firestore.collection('usernames').doc('하루한곡').set({'uid': me});
    }
    await firestore.collection('usernames').doc('남의이름').set({'uid': 'other'});
    for (final id in ['s1', 's2']) {
      await firestore
          .collection('UserContents')
          .doc(id)
          .set({'authorUid': me, 'name': '하루한곡', 'title': id});
    }
    await firestore
        .collection('UserContents')
        .doc('other-story')
        .set({'authorUid': 'other', 'name': '남의이름'});
    await firestore.collection('UserChats').doc('room').set({
      'member': [me, 'other'],
      'memberNames': {me: '하루한곡', 'other': '남의이름'},
    });
  }

  String? failureCode(Result<void> r) =>
      ((r as Failed).failure as AuthFailure).code;

  setUp(() {
    now = DateTime(2026, 12, 11);
    auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: me, displayName: '하루한곡'),
    );
    firestore = FakeFirebaseFirestore();
    repository = FirebaseNameRepository(auth, firestore, now: () => now);
  });

  group('isAvailable', () {
    test('아무도 쓰지 않으면 true, 누가 쓰면 false', () async {
      await seed();

      expect((await repository.isAvailable('밤산책')).valueOrNull, isTrue);
      expect((await repository.isAvailable('남의이름')).valueOrNull, isFalse);
      expect((await repository.isAvailable(' 남의이름 ')).valueOrNull, isFalse);
    });
  });

  group('changeName', () {
    test('새 이름을 선점하고 예전 이름을 비우며, 프로필·이야기·채팅방 이름을 바꾼다', () async {
      await seed();

      final result = await repository.changeName(uid: me, newName: ' 밤산책 ');

      expect(result, isA<Success>());
      final info =
          (await firestore.collection('UserInfo').doc(me).get()).data()!;
      expect(info['userName'], '밤산책');
      expect(info['nameChangedAt'], isA<Timestamp>());
      expect(info['storyCount'], 2);

      final usernames = firestore.collection('usernames');
      expect((await usernames.doc('밤산책').get()).data(), {'uid': me});
      expect((await usernames.doc('하루한곡').get()).exists, isFalse);

      final stories = await firestore.collection('UserContents').get();
      final names = {for (final d in stories.docs) d.id: d.data()['name']};
      expect(names, {'s1': '밤산책', 's2': '밤산책', 'other-story': '남의이름'});

      final room =
          (await firestore.collection('UserChats').doc('room').get()).data()!;
      expect(room['memberNames'], {me: '밤산책', 'other': '남의이름'});

      expect(auth.currentUser!.displayName, '밤산책');
    });

    test('누가 쓰는 이름이면 아무것도 바꾸지 않는다', () async {
      await seed();

      final result = await repository.changeName(uid: me, newName: '남의이름');

      expect(failureCode(result), 'name-already-in-use');
      final info =
          (await firestore.collection('UserInfo').doc(me).get()).data()!;
      expect(info['userName'], '하루한곡');
      expect((await firestore.collection('usernames').doc('하루한곡').get()).exists,
          isTrue);
    });

    test('지금 이름과 같으면 바꾸지 않는다', () async {
      await seed();

      expect(failureCode(await repository.changeName(uid: me, newName: '하루한곡')),
          'same-name');
    });

    test('바꾼 지 30일이 안 지났으면 바꾸지 않고, 지나면 바꾼다', () async {
      await seed(changedAt: DateTime(2026, 11, 20));

      expect(failureCode(await repository.changeName(uid: me, newName: '밤산책')),
          'name-change-too-soon');

      now = DateTime(2026, 12, 21);
      expect(
          await repository.changeName(uid: me, newName: '밤산책'), isA<Success>());
    });

    test('예전 이름 선점 문서가 없어도(규칙 이전 가입) 바꿀 수 있다', () async {
      await seed(ownsOldName: false);

      expect(
          await repository.changeName(uid: me, newName: '밤산책'), isA<Success>());
      expect((await firestore.collection('usernames').doc('밤산책').get()).exists,
          isTrue);
    });
  });
}
