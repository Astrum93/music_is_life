import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/data/models/content_mapper.dart';
import 'package:music_is_life/domain/models/auth_user.dart';
import 'package:music_is_life/domain/models/sign_up_params.dart';
import 'package:music_is_life/domain/repositories/auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth, this._firestore);

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  // 사용자 문서 ID는 uid다. (2026-11 migrate-to-uid로 이름 -> uid 전환)
  static const _usersCollection = 'users';
  static const _friendListsCollection = 'friendLists';
  // 메일·전화번호 같은 비공개 정보. 보안 규칙상 본인만 읽을 수 있다.
  static const _privateProfilesCollection = 'privateProfiles';
  // 닉네임 선점 문서 (usernames/{닉네임} = {uid}). 닉네임 중복을 트랜잭션으로 막는다.
  static const _usernamesCollection = 'usernames';
  static const _storiesCollection = 'stories';
  static const _playlistCollection = 'playlist';
  static const _reportsCollection = 'reports';

  // 한 번에 묶어 쓰는 개수. (Firestore 배치 한도 500보다 넉넉히 작게)
  static const _batchSize = 200;

  @override
  Stream<AuthUser?> authStateChanges() =>
      _auth.authStateChanges().map((user) => user?.toEntity());

  @override
  AuthUser? get currentUser => _auth.currentUser?.toEntity();

  @override
  Future<Result<AuthUser>> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        return const Failed(AuthFailure('로그인하지 못했어요\n잠시 뒤 다시 시도해 주세요'));
      }
      return Success(user.toEntity());
    } on FirebaseAuthException catch (e) {
      return Failed(_mapAuthException(e));
    } catch (e) {
      return Failed(UnknownFailure('로그인하지 못했어요\n잠시 뒤 다시 시도해 주세요', e));
    }
  }

  @override
  Future<Result<AuthUser>> signUp(SignUpParams params) async {
    final name = params.name.trim();

    // 계정을 만들기 전에 이름부터 확인한다. (이미 쓰는 이름이면 계정을 만들었다 지우지 않게)
    // 확인하지 못하면 그냥 넘어간다. 아래 트랜잭션이 한 번 더 막는다.
    try {
      final taken =
          await _firestore.collection(_usernamesCollection).doc(name).get();
      if (taken.exists) {
        return const Failed(
          AuthFailure('이미 사용 중인 닉네임이에요', code: 'name-already-in-use'),
        );
      }
    } catch (_) {}

    final User user;
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: params.email.trim(),
        password: params.password,
      );
      user = credential.user!;
    } on FirebaseAuthException catch (e) {
      return Failed(_mapAuthException(e));
    } catch (e) {
      return Failed(
          UnknownFailure('회원가입 중 알 수 없는 오류가 발생했어요\n잠시 뒤 다시 시도해 주세요', e));
    }

    // 계정은 만들어졌으므로, 이후 단계가 실패하면 계정을 지워서 되돌린다.
    try {
      // 이름은 화면 표시·친구 검색에 쓰이므로 중복을 막는다.
      // 예전에는 같은 이름을 쿼리로 찾은 뒤 저장해서, 두 사람이 동시에 가입하면 둘 다 통과할 수 있었다.
      // 이제 usernames/{이름} 문서를 사용자 문서와 한 트랜잭션에서 만든다.
      // (보안 규칙도 usernames 문서는 새로 만들기만 허용해서, 이미 있으면 덮어쓰지 못한다)
      final usernameRef = _firestore.collection(_usernamesCollection).doc(name);
      await _firestore.runTransaction((tx) async {
        if ((await tx.get(usernameRef)).exists) {
          throw const _NameAlreadyInUse();
        }
        tx
          ..set(usernameRef, {'uid': user.uid})
          ..set(_firestore.collection(_usersCollection).doc(user.uid), {
            'uid': user.uid,
            'userName': name,
            'userProfileInfo': '',
          })
          ..set(
              _firestore.collection(_privateProfilesCollection).doc(user.uid), {
            'email': params.email.trim(),
            'phoneNumber': params.phoneNumber.trim(),
          })
          // 마이페이지·홈 화면이 follower/following 필드를 바로 읽으므로 빈 배열로 만들어 둔다.
          ..set(_firestore.collection(_friendListsCollection).doc(user.uid), {
            'follower': <String>[],
            'following': <String>[],
          });
      });

      await user.updateDisplayName(name);
      await user.reload();

      return Success(
        AuthUser(uid: user.uid, email: user.email, displayName: name),
      );
    } on _NameAlreadyInUse {
      await _deleteQuietly(user);
      return const Failed(
        AuthFailure('이미 사용 중인 닉네임이에요', code: 'name-already-in-use'),
      );
    } on FirebaseException catch (e) {
      await _deleteQuietly(user);
      return Failed(
        ServerFailure('회원가입 중 알 수 없는 오류가 발생했어요\n잠시 뒤 다시 시도해 주세요', code: e.code),
      );
    } catch (e) {
      await _deleteQuietly(user);
      return Failed(
          UnknownFailure('회원가입 중 알 수 없는 오류가 발생했어요\n잠시 뒤 다시 시도해 주세요', e));
    }
  }

  @override
  Future<Result<void>> signOut() async {
    try {
      await _auth.signOut();
      return const Success(null);
    } catch (e) {
      return Failed(UnknownFailure('로그아웃하지 못했어요\n잠시 뒤 다시 시도해 주세요', e));
    }
  }

  @override
  Future<Result<void>> sendPasswordResetEmail({required String email}) async {
    try {
      await _useKoreanEmailTemplate();
      await _auth.sendPasswordResetEmail(email: email.trim());
      return const Success(null);
    } on FirebaseAuthException catch (e) {
      // 가입하지 않은 메일도 보낸 것처럼 답한다. (메일 존재 여부를 알려 주지 않는다)
      if (e.code == 'user-not-found') return const Success(null);
      return Failed(_mapAuthException(e));
    } catch (e) {
      return Failed(UnknownFailure('메일을 보내지 못했어요\n잠시 뒤 다시 시도해 주세요', e));
    }
  }

  @override
  Future<Result<void>> sendEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null) {
      return const Failed(AuthFailure('로그인 정보가 없어요\n다시 로그인해 주세요'));
    }
    try {
      await _useKoreanEmailTemplate();
      await user.sendEmailVerification();
      return const Success(null);
    } on FirebaseAuthException catch (e) {
      return Failed(_mapAuthException(e));
    } catch (e) {
      return Failed(UnknownFailure('인증 메일을 보내지 못했어요\n잠시 뒤 다시 시도해 주세요', e));
    }
  }

  @override
  Future<Result<AuthUser>> reloadCurrentUser() async {
    final before = _auth.currentUser;
    if (before == null) {
      return const Failed(AuthFailure('로그인 정보가 없어요\n다시 로그인해 주세요'));
    }
    try {
      await before.reload();
      // reload 전에 들고 있던 객체는 예전 값을 가질 수 있어서, 새로 꺼내 읽는다.
      final user = _auth.currentUser;
      if (user == null) {
        return const Failed(AuthFailure('로그인 정보가 없어요\n다시 로그인해 주세요'));
      }
      if (user.emailVerified) {
        // 토큰 안의 email_verified도 바뀌게 새로 받는다. 실패해도 인증 결과는 그대로 쓴다.
        try {
          await user.getIdToken(true);
        } catch (_) {}
      }
      return Success(user.toEntity());
    } on FirebaseAuthException catch (e) {
      return Failed(_mapAuthException(e));
    } catch (e) {
      return Failed(UnknownFailure('인증 여부를 확인하지 못했어요\n잠시 뒤 다시 시도해 주세요', e));
    }
  }

  /// 재설정·인증 메일을 한국어 템플릿으로 보낸다. 언어를 못 정해도 메일은 보낸다.
  Future<void> _useKoreanEmailTemplate() async {
    try {
      await _auth.setLanguageCode('ko');
    } catch (_) {}
  }

  @override
  Future<Result<void>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null) {
      return const Failed(AuthFailure('로그인 정보가 없어요\n다시 로그인해 주세요'));
    }
    try {
      // 비밀번호 변경도 최근에 로그인한 사람만 할 수 있어서, 현재 비밀번호로 다시 확인한다.
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: currentPassword),
      );
    } on FirebaseAuthException catch (e) {
      return Failed(switch (e.code) {
        'wrong-password' ||
        'invalid-credential' =>
          AuthFailure('현재 비밀번호가 맞지 않아요', code: e.code),
        _ => _mapAuthException(e),
      });
    } catch (e) {
      return Failed(
          UnknownFailure('본인 확인 중 알 수 없는 오류가 발생했어요\n잠시 뒤 다시 시도해 주세요', e));
    }
    try {
      await user.updatePassword(newPassword);
      return const Success(null);
    } on FirebaseAuthException catch (e) {
      return Failed(_mapAuthException(e));
    } catch (e) {
      return Failed(UnknownFailure('비밀번호를 바꾸지 못했어요\n잠시 뒤 다시 시도해 주세요', e));
    }
  }

  @override
  Future<Result<void>> deleteAccount({required String password}) async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null) {
      return const Failed(AuthFailure('로그인 정보가 없어요\n다시 로그인해 주세요'));
    }

    // 계정 삭제는 최근에 로그인한 사람만 할 수 있어서, 비밀번호로 한 번 더 확인한다.
    try {
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: password),
      );
    } on FirebaseAuthException catch (e) {
      return Failed(_mapAuthException(e));
    } catch (e) {
      return Failed(
          UnknownFailure('본인 확인 중 알 수 없는 오류가 발생했어요\n잠시 뒤 다시 시도해 주세요', e));
    }

    try {
      await _deleteUserData(user.uid);
    } on FirebaseException catch (e) {
      return Failed(
          ServerFailure('탈퇴 정보를 지우지 못했어요\n잠시 뒤 다시 시도해 주세요', code: e.code));
    } catch (e) {
      return Failed(
          UnknownFailure('탈퇴 중 알 수 없는 오류가 발생했어요\n잠시 뒤 다시 시도해 주세요', e));
    }

    // 데이터를 다 지운 뒤 마지막에 계정을 지운다. (계정이 먼저 사라지면 남은 데이터를 지울 권한이 없다)
    try {
      await user.delete();
      // 계정을 지우면 Firebase가 로그아웃시키지만, 로그인 상태 스트림이 바로 비도록 한 번 더 확실히 한다.
      await _auth.signOut();
      return const Success(null);
    } on FirebaseAuthException catch (e) {
      return Failed(_mapAuthException(e));
    } catch (e) {
      return Failed(UnknownFailure('계정을 삭제하지 못했어요\n잠시 뒤 다시 시도해 주세요', e));
    }
  }

  /// 탈퇴하는 [uid]의 데이터를 지운다. 이미 지운 것은 건너뛰어서 여러 번 불러도 된다.
  Future<void> _deleteUserData(String uid) async {
    final infoRef = _firestore.collection(_usersCollection).doc(uid);
    final friendsRef = _firestore.collection(_friendListsCollection).doc(uid);
    final contents = _firestore.collection(_storiesCollection);

    // 1. 다른 사람 글에 남긴 울림을 취소한다. (공감 수도 하나씩 줄인다)
    final liked =
        await contents.where(ContentFields.likedBy, arrayContains: uid).get();
    await _inBatches(
      liked.docs.where((d) => d.data()[ContentFields.authorUid] != uid),
      (batch, doc) => batch.update(doc.reference, {
        ContentFields.likedBy: FieldValue.arrayRemove([uid]),
        ContentFields.likeCount: FieldValue.increment(-1),
      }),
    );

    // 2. 내가 팔로우하던 사람들의 팔로워 목록에서 나를 뺀다.
    final friends = await friendsRef.get();
    final following = (friends.data()?['following'] as List?)
            ?.whereType<String>()
            .where((other) => other != uid)
            .toList() ??
        const <String>[];
    await _inBatches(
      following.map(_firestore.collection(_friendListsCollection).doc),
      (batch, ref) => batch.update(ref, {
        'follower': FieldValue.arrayRemove([uid]),
      }),
      // 상대가 먼저 탈퇴해 문서가 없으면 update가 실패하므로 하나씩 처리한다.
      skipMissing: true,
    );

    // 3. 내 이야기와 플레이리스트를 지운다.
    final mine =
        await contents.where(ContentFields.authorUid, isEqualTo: uid).get();
    await _inBatches(mine.docs, (batch, doc) => batch.delete(doc.reference));
    final playlist = await infoRef.collection(_playlistCollection).get();
    await _inBatches(
        playlist.docs, (batch, doc) => batch.delete(doc.reference));

    // 내가 남긴 신고를 지운다. (신고자 정보도 개인정보라서)
    final reports = await _firestore
        .collection(_reportsCollection)
        .where('reporterUid', isEqualTo: uid)
        .get();
    await _inBatches(reports.docs, (batch, doc) => batch.delete(doc.reference));

    // 4. 닉네임 선점 문서를 지운다. (내 것일 때만. 이름은 프로필에서 읽는다)
    final info = await infoRef.get();
    final name = info.data()?['userName'];
    if (name is String && name.isNotEmpty) {
      final nameRef = _firestore.collection(_usernamesCollection).doc(name);
      final nameDoc = await nameRef.get();
      if (nameDoc.exists && nameDoc.data()?['uid'] == uid) {
        await nameRef.delete();
      }
    }

    // 5. 비공개 정보, 친구 문서, 프로필을 지운다. (프로필은 닉네임을 읽어야 해서 마지막)
    await _firestore.collection(_privateProfilesCollection).doc(uid).delete();
    await friendsRef.delete();
    await infoRef.delete();
  }

  /// [items]를 [_batchSize]개씩 묶어 배치로 쓴다.
  ///
  /// [skipMissing]이면 배치 대신 하나씩 쓰고, 문서가 없어 실패한 것(not-found)은 건너뛴다.
  Future<void> _inBatches<T>(
    Iterable<T> items,
    void Function(WriteBatch batch, T item) write, {
    bool skipMissing = false,
  }) async {
    final list = items.toList();
    if (skipMissing) {
      for (final item in list) {
        final batch = _firestore.batch();
        write(batch, item);
        try {
          await batch.commit();
        } on FirebaseException catch (e) {
          if (e.code != 'not-found') rethrow;
        }
      }
      return;
    }
    for (var i = 0; i < list.length; i += _batchSize) {
      final batch = _firestore.batch();
      for (final item in list.skip(i).take(_batchSize)) {
        write(batch, item);
      }
      await batch.commit();
    }
  }

  Future<void> _deleteQuietly(User user) async {
    try {
      await user.delete();
    } catch (_) {
      // 되돌리기 실패는 원래 실패 원인을 가리지 않도록 무시한다.
    }
  }

  Failure _mapAuthException(FirebaseAuthException e) {
    return switch (e.code) {
      'network-request-failed' => const NetworkFailure(),
      'invalid-email' => AuthFailure('메일 주소를 확인해 주세요', code: e.code),
      'user-disabled' => AuthFailure('사용이 중지된 계정이에요', code: e.code),
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' =>
        AuthFailure('메일 또는 비밀번호가 맞지 않아요', code: e.code),
      'email-already-in-use' => AuthFailure('이미 가입된 메일이에요', code: e.code),
      'weak-password' || 'password-does-not-meet-requirements' => AuthFailure(
          '비밀번호가 너무 약해요\n영문 소문자·숫자를 넣어\n8자리 이상으로 입력해 주세요',
          code: e.code),
      'requires-recent-login' =>
        AuthFailure('보안을 위해 다시 로그인한 뒤 시도해 주세요', code: e.code),
      'too-many-requests' =>
        AuthFailure('요청이 너무 많아요\n잠시 뒤 다시 시도해 주세요', code: e.code),
      _ => AuthFailure('요청을 처리하지 못했어요 (${e.code})', code: e.code),
    };
  }
}

class _NameAlreadyInUse implements Exception {
  const _NameAlreadyInUse();
}

/// Firebase 사용자 → 앱의 [AuthUser]. (앱 시작 때 첫 화면을 정할 때도 쓴다)
extension FirebaseUserToEntity on User {
  AuthUser toEntity() => AuthUser(
        uid: uid,
        email: email,
        displayName: displayName,
        emailVerified: emailVerified,
        createdAt: metadata.creationTime,
      );
}
