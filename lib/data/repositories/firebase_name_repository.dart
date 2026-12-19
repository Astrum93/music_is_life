import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/data/models/content_mapper.dart';
import 'package:music_is_life/data/models/user_profile_mapper.dart';
import 'package:music_is_life/domain/repositories/name_repository.dart';

class FirebaseNameRepository implements NameRepository {
  FirebaseNameRepository(this._auth, this._firestore,
      {DateTime Function()? now})
      : _now = now ?? DateTime.now;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final DateTime Function() _now;

  static const _batchSize = 200;

  CollectionReference<Map<String, dynamic>> get _usernames =>
      _firestore.collection('usernames');

  @override
  Future<Result<bool>> isAvailable(String name) async {
    try {
      // 보안 규칙: 이름 문서 하나는 로그인 전에도 읽을 수 있다. (가입 화면에서 확인)
      final doc = await _usernames.doc(name.trim()).get();
      return Success(!doc.exists);
    } on FirebaseException catch (e) {
      return Failed(
          ServerFailure('닉네임을 확인하지 못했어요\n잠시 뒤 다시 시도해 주세요', code: e.code));
    } catch (e) {
      return Failed(UnknownFailure('닉네임을 확인하지 못했어요\n잠시 뒤 다시 시도해 주세요', e));
    }
  }

  @override
  Future<Result<void>> changeName({
    required String uid,
    required String newName,
  }) async {
    final name = newName.trim();
    final infoRef = _firestore.collection('users').doc(uid);
    final newRef = _usernames.doc(name);

    try {
      // 1. 이름 선점 문서와 프로필을 한 트랜잭션에서 바꾼다.
      //    (두 사람이 같은 이름으로 동시에 바꿔도 한 사람만 성공한다)
      await _firestore.runTransaction((tx) async {
        final info = await tx.get(infoRef);
        final data = info.data() ?? const <String, dynamic>{};
        final oldName = data[UserInfoFields.userName];
        if (oldName == name) throw const _NameError('same-name');

        final changedAt = data[UserInfoFields.nameChangedAt];
        if (changedAt is Timestamp &&
            _now().isBefore(
                changedAt.toDate().add(NameRepository.changeInterval))) {
          throw const _NameError('name-change-too-soon');
        }

        if ((await tx.get(newRef)).exists) {
          throw const _NameError('name-already-in-use');
        }

        // 예전 이름은 내 것일 때만 비운다. (규칙이 생기기 전 이름은 선점 문서가 없을 수 있다)
        DocumentReference<Map<String, dynamic>>? oldRef;
        if (oldName is String && oldName.isNotEmpty) {
          final ref = _usernames.doc(oldName);
          final old = await tx.get(ref);
          if (old.exists && old.data()?['uid'] == uid) oldRef = ref;
        }

        tx
          ..set(newRef, {'uid': uid})
          ..update(infoRef, {
            UserInfoFields.userName: name,
            UserInfoFields.nameChangedAt: FieldValue.serverTimestamp(),
          });
        if (oldRef != null) tx.delete(oldRef);
      });
    } on _NameError catch (e) {
      return Failed(AuthFailure(e.message, code: e.code));
    } on FirebaseException catch (e) {
      return Failed(
          ServerFailure('닉네임을 바꾸지 못했어요\n잠시 뒤 다시 시도해 주세요', code: e.code));
    } catch (e) {
      return Failed(UnknownFailure('닉네임을 바꾸지 못했어요\n잠시 뒤 다시 시도해 주세요', e));
    }

    // 2. 이름은 이미 바뀌었다. 아래는 다른 곳에 복사해 둔 이름을 맞추는 일이라,
    //    실패해도 이름 변경은 성공으로 본다. (화면은 프로필 이름을 먼저 보여 준다)
    try {
      final user = _auth.currentUser;
      if (user != null && user.uid == uid) {
        await user.updateDisplayName(name);
        await user.reload();
      }
    } catch (_) {}

    try {
      // 내 이야기에 적힌 작성자 이름
      final mine = await _firestore
          .collection('stories')
          .where(ContentFields.authorUid, isEqualTo: uid)
          .get();
      await _inBatches(
          mine.docs,
          (batch, doc) =>
              batch.update(doc.reference, {ContentFields.authorName: name}));

      // 내가 있는 채팅방의 멤버 이름 (메시지 보낸 사람 이름도 이걸 먼저 쓴다)
      final rooms = await _firestore
          .collection('chatRooms')
          .where('member', arrayContains: uid)
          .get();
      await _inBatches(
          rooms.docs,
          (batch, doc) =>
              batch.update(doc.reference, {'memberNames.$uid': name}));
    } catch (_) {}

    return const Success(null);
  }

  Future<void> _inBatches(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
    void Function(
            WriteBatch batch, QueryDocumentSnapshot<Map<String, dynamic>> doc)
        write,
  ) async {
    for (var i = 0; i < docs.length; i += _batchSize) {
      final batch = _firestore.batch();
      for (final doc in docs.skip(i).take(_batchSize)) {
        write(batch, doc);
      }
      await batch.commit();
    }
  }
}

class _NameError implements Exception {
  const _NameError(this.code);

  final String code;

  String get message => switch (code) {
        'same-name' => '지금 쓰는 닉네임이에요',
        'name-change-too-soon' => '닉네임은 30일에 한 번 바꿀 수 있어요',
        _ => '이미 사용 중인 닉네임이에요',
      };
}
