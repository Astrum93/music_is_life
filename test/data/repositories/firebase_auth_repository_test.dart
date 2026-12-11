import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:mock_exceptions/mock_exceptions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/data/repositories/firebase_auth_repository.dart';
import 'package:music_is_life/domain/models/sign_up_params.dart';

void main() {
  late MockFirebaseAuth auth;
  late FakeFirebaseFirestore firestore;
  late FirebaseAuthRepository repository;

  const params = SignUpParams(
    name: '뮤직러버',
    email: 'lover@example.com',
    password: 'secret123',
    phoneNumber: '010-1234-5678',
  );

  setUp(() {
    auth = MockFirebaseAuth();
    firestore = FakeFirebaseFirestore();
    repository = FirebaseAuthRepository(auth, firestore);
  });

  group('signIn', () {
    test('성공하면 AuthUser를 돌려준다', () async {
      auth = MockFirebaseAuth(
        mockUser: MockUser(uid: 'u1', email: 'a@b.com', displayName: '홍길동'),
      );
      repository = FirebaseAuthRepository(auth, firestore);

      final result =
          await repository.signIn(email: 'a@b.com', password: 'pw1234');

      expect(result.valueOrNull?.uid, 'u1');
      expect(result.valueOrNull?.displayName, '홍길동');
    });

    test('잘못된 비밀번호는 AuthFailure로 바뀐다', () async {
      whenCalling(Invocation.method(#signInWithEmailAndPassword, null))
          .on(auth)
          .thenThrow(FirebaseAuthException(code: 'invalid-credential'));

      final result =
          await repository.signIn(email: 'a@b.com', password: 'wrong1');

      expect(result, isA<Failed>());
      final failure = (result as Failed).failure;
      expect(failure, isA<AuthFailure>());
      expect(failure.message, '메일 또는 비밀번호가 올바르지 않습니다.');
    });

    test('네트워크 오류는 NetworkFailure로 바뀐다', () async {
      whenCalling(Invocation.method(#signInWithEmailAndPassword, null))
          .on(auth)
          .thenThrow(FirebaseAuthException(code: 'network-request-failed'));

      final result =
          await repository.signIn(email: 'a@b.com', password: 'pw1234');

      expect((result as Failed).failure, isA<NetworkFailure>());
    });
  });

  group('signUp', () {
    test('UserInfo/{uid}에 저장한다 (user_info 아님, 이름이 아닌 uid가 문서 ID)', () async {
      final result = await repository.signUp(params);

      expect(result.isSuccess, isTrue);
      final uid = result.valueOrNull!.uid;
      final userInfo = await firestore.collection('UserInfo').doc(uid).get();
      expect(userInfo.exists, isTrue);
      expect(userInfo.data()!['uid'], uid);
      expect(userInfo.data()!['userName'], '뮤직러버');
      expect((await firestore.collection('UserInfo').doc('뮤직러버').get()).exists,
          isFalse);
      // 메일·전화번호는 공개 프로필이 아니라 UserPrivate에 저장한다.
      expect(userInfo.data()!.containsKey('userMail'), isFalse);
      expect(userInfo.data()!.containsKey('userPhoneNumber'), isFalse);
      final private = await firestore.collection('UserPrivate').doc(uid).get();
      expect(private.data(),
          {'email': 'lover@example.com', 'phoneNumber': '010-1234-5678'});

      final legacy = await firestore.collection('user_info').get();
      expect(legacy.docs, isEmpty);
    });

    test('UserFriends에 friends/follower/following 빈 배열을 만든다', () async {
      final result = await repository.signUp(params);

      final friends = await firestore
          .collection('UserFriends')
          .doc(result.valueOrNull!.uid)
          .get();
      expect(friends.data(), {
        'friends': <String>[],
        'follower': <String>[],
        'following': <String>[],
      });
    });

    test('displayName을 가입한 이름으로 설정한다', () async {
      final result = await repository.signUp(params);

      expect(result.valueOrNull?.displayName, '뮤직러버');
      expect(auth.currentUser?.displayName, '뮤직러버');
    });

    test('usernames/{이름}에 내 uid로 닉네임을 선점한다', () async {
      final result = await repository.signUp(params);

      final username =
          await firestore.collection('usernames').doc('뮤직러버').get();
      expect(username.data(), {'uid': result.valueOrNull!.uid});
    });

    test('이미 사용 중인 이름이면 실패하고 기존 사용자 데이터를 덮어쓰지 않는다', () async {
      await firestore.collection('UserInfo').doc('existing-uid').set({
        'uid': 'existing-uid',
        'userName': '뮤직러버',
        'userMail': 'original@example.com',
      });
      await firestore
          .collection('usernames')
          .doc('뮤직러버')
          .set({'uid': 'existing-uid'});

      final result = await repository.signUp(params);

      expect(result, isA<Failed>());
      final failure = (result as Failed).failure as AuthFailure;
      expect(failure.code, 'name-already-in-use');

      final userInfo = await firestore.collection('UserInfo').get();
      expect(userInfo.docs.map((d) => d.id), ['existing-uid']);
      expect(userInfo.docs.single.data()['userMail'], 'original@example.com');
      final friends = await firestore.collection('UserFriends').get();
      expect(friends.docs, isEmpty);
      final username =
          await firestore.collection('usernames').doc('뮤직러버').get();
      expect(username.data(), {'uid': 'existing-uid'});
    });

    test('이미 쓰는 이름이면 계정을 만들기 전에 멈춘다', () async {
      await firestore
          .collection('usernames')
          .doc('뮤직러버')
          .set({'uid': 'existing-uid'});
      whenCalling(Invocation.method(#createUserWithEmailAndPassword, null))
          .on(auth)
          .thenThrow(FirebaseAuthException(code: 'should-not-be-called'));

      final result = await repository.signUp(params);

      expect(((result as Failed).failure as AuthFailure).code,
          'name-already-in-use');
    });

    test('이미 가입된 메일이면 AuthFailure를 돌려주고 문서를 만들지 않는다', () async {
      whenCalling(Invocation.method(#createUserWithEmailAndPassword, null))
          .on(auth)
          .thenThrow(FirebaseAuthException(code: 'email-already-in-use'));

      final result = await repository.signUp(params);

      expect((result as Failed).failure.message, '이미 가입된 메일입니다.');
      expect(((result as Failed).failure as AuthFailure).code,
          'email-already-in-use');
      final userInfo = await firestore.collection('UserInfo').get();
      expect(userInfo.docs, isEmpty);
    });

    test('이름과 메일 앞뒤 공백을 제거해서 저장한다', () async {
      final result = await repository.signUp(
        params.copyWith(name: '  뮤직러버 ', email: ' lover@example.com '),
      );

      final uid = result.valueOrNull!.uid;
      final userInfo = await firestore.collection('UserInfo').doc(uid).get();
      expect(userInfo.data()!['userName'], '뮤직러버');
      final private = await firestore.collection('UserPrivate').doc(uid).get();
      expect(private.data()!['email'], 'lover@example.com');
    });
  });

  test('signOut 후 currentUser가 null이다', () async {
    auth = MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'u1'));
    repository = FirebaseAuthRepository(auth, firestore);

    final result = await repository.signOut();

    expect(result.isSuccess, isTrue);
    expect(repository.currentUser, isNull);
  });

  group('비밀번호', () {
    setUp(() {
      auth = MockFirebaseAuth(
          mockUser: MockUser(uid: 'me', email: 'me@example.com'),
          signedIn: true);
      repository = FirebaseAuthRepository(auth, firestore);
    });

    test('재설정 메일을 보낸다', () async {
      final result =
          await repository.sendPasswordResetEmail(email: ' me@example.com ');
      expect(result.isSuccess, isTrue);
    });

    test('가입하지 않은 메일이어도 보낸 것처럼 성공을 돌려준다', () async {
      whenCalling(Invocation.method(#sendPasswordResetEmail, null))
          .on(auth)
          .thenThrow(FirebaseAuthException(code: 'user-not-found'));

      final result =
          await repository.sendPasswordResetEmail(email: 'nobody@example.com');
      expect(result.isSuccess, isTrue);
    });

    test('메일 형식이 틀리면 AuthFailure를 돌려준다', () async {
      whenCalling(Invocation.method(#sendPasswordResetEmail, null))
          .on(auth)
          .thenThrow(FirebaseAuthException(code: 'invalid-email'));

      final result = await repository.sendPasswordResetEmail(email: 'x');
      expect((result as Failed).failure, isA<AuthFailure>());
    });

    test('현재 비밀번호가 맞으면 새 비밀번호로 바꾼다', () async {
      final result = await repository.changePassword(
          currentPassword: 'old123', newPassword: 'new123');
      expect(result.isSuccess, isTrue);
    });

    test('현재 비밀번호가 틀리면 바꾸지 않고 알려 준다', () async {
      whenCalling(Invocation.method(#reauthenticateWithCredential, null))
          .on(auth.currentUser!)
          .thenThrow(FirebaseAuthException(code: 'invalid-credential'));
      whenCalling(Invocation.method(#updatePassword, null))
          .on(auth.currentUser!)
          .thenThrow(FirebaseAuthException(code: 'should-not-be-called'));

      final result = await repository.changePassword(
          currentPassword: 'wrong1', newPassword: 'new123');
      expect((result as Failed).failure.message, '현재 비밀번호가 올바르지 않습니다.');
    });
  });

  group('deleteAccount', () {
    late MockUser me;

    setUp(() async {
      me = MockUser(uid: 'me', email: 'me@example.com', displayName: '나');
      auth = MockFirebaseAuth(mockUser: me, signedIn: true);
      repository = FirebaseAuthRepository(auth, firestore);

      await firestore.doc('UserInfo/me').set({'uid': 'me', 'userName': '나'});
      await firestore.doc('UserInfo/me/UserPlayList/t1').set({'name': '곡'});
      await firestore.doc('UserPrivate/me').set({'email': 'me@example.com'});
      await firestore.doc('usernames/나').set({'uid': 'me'});
      await firestore.doc('UserFriends/me').set({
        'friends': ['bob'],
        'follower': ['bob'],
        'following': ['bob', 'gone'],
      });
      await firestore
          .doc('UserInfo/bob')
          .set({'uid': 'bob', 'userName': 'bob'});
      await firestore.doc('UserFriends/bob').set({
        'friends': <String>[],
        'follower': ['me', 'eve'],
        'following': ['me'],
      });
      await firestore.doc('UserContents/mine').set({
        'authorUid': 'me',
        'likedMember': ['me'],
        'likeCount': 1,
      });
      await firestore.doc('UserContents/bobs').set({
        'authorUid': 'bob',
        'likedMember': ['me', 'eve'],
        'likeCount': 2,
      });
    });

    test('내 데이터를 지우고, 남의 글 울림과 팔로워 목록에서 나를 뺀 뒤 계정을 삭제한다', () async {
      final result = await repository.deleteAccount(password: 'secret123');

      expect(result.isSuccess, isTrue);
      for (final path in [
        'UserInfo/me',
        'UserInfo/me/UserPlayList/t1',
        'UserPrivate/me',
        'UserFriends/me',
        'usernames/나',
        'UserContents/mine',
      ]) {
        expect((await firestore.doc(path).get()).exists, isFalse, reason: path);
      }
      final bobs = (await firestore.doc('UserContents/bobs').get()).data()!;
      expect(bobs['likedMember'], ['eve']);
      expect(bobs['likeCount'], 1);
      final bobFriends = (await firestore.doc('UserFriends/bob').get()).data()!;
      expect(bobFriends['follower'], ['eve']);
      // 남의 프로필은 건드리지 않는다.
      expect((await firestore.doc('UserInfo/bob').get()).exists, isTrue);
      expect(auth.currentUser, isNull);
    });

    test('남이 같은 닉네임 문서를 갖고 있으면 지우지 않는다', () async {
      await firestore.doc('usernames/나').set({'uid': 'someone'});

      await repository.deleteAccount(password: 'secret123');

      expect((await firestore.doc('usernames/나').get()).exists, isTrue);
    });

    test('비밀번호가 틀리면 아무것도 지우지 않고 AuthFailure를 돌려준다', () async {
      whenCalling(Invocation.method(#reauthenticateWithCredential, null))
          .on(me)
          .thenThrow(FirebaseAuthException(code: 'invalid-credential'));

      final result = await repository.deleteAccount(password: 'wrong1');

      expect((result as Failed).failure, isA<AuthFailure>());
      expect(result.failure.message, '메일 또는 비밀번호가 올바르지 않습니다.');
      expect((await firestore.doc('UserInfo/me').get()).exists, isTrue);
      expect(auth.currentUser, isNotNull);
    });
  });
}
