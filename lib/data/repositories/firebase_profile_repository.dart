import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:music_is_life/common/stream_logging.dart';
import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/data/models/user_profile_mapper.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';

class FirebaseProfileRepository implements ProfileRepository {
  FirebaseProfileRepository(this._firestore);

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _firestore.collection('users').doc(uid);

  @override
  Stream<UserProfile?> watchProfile(String uid) =>
      _doc(uid).snapshots().logErrors('users 프로필').map(
            (snap) => snap.exists
                ? userProfileFromFirestore(uid, snap.data()!)
                : null,
          );

  @override
  Future<Result<List<UserProfile>>> fetchProfiles(List<String> uids) async {
    if (uids.isEmpty) return const Success([]);
    try {
      final byUid = <String, UserProfile>{};
      // whereIn은 한 번에 30개까지만 받으므로 나눠서 조회한다.
      for (var i = 0; i < uids.length; i += 30) {
        final chunk = uids.sublist(i, (i + 30).clamp(0, uids.length));
        final snap = await _firestore
            .collection('users')
            .where(FieldPath.documentId, whereIn: chunk)
            .get();
        for (final d in snap.docs) {
          byUid[d.id] = userProfileFromFirestore(d.id, d.data());
        }
      }
      return Success([
        for (final uid in uids)
          if (byUid[uid] case final profile?) profile,
      ]);
    } on FirebaseException catch (e) {
      return Failed(
          ServerFailure('프로필을 불러오지 못했어요\n잠시 뒤 다시 시도해 주세요', code: e.code));
    } catch (e) {
      return Failed(UnknownFailure('프로필을 불러오지 못했어요\n잠시 뒤 다시 시도해 주세요', e));
    }
  }

  @override
  Future<Result<List<UserProfile>>> fetchAllProfiles() async {
    try {
      final snap = await _firestore.collection('users').get();
      return Success([
        for (final d in snap.docs) userProfileFromFirestore(d.id, d.data()),
      ]);
    } on FirebaseException catch (e) {
      return Failed(
          ServerFailure('사용자 목록을 불러오지 못했어요\n잠시 뒤 다시 시도해 주세요', code: e.code));
    } catch (e) {
      return Failed(UnknownFailure('사용자 목록을 불러오지 못했어요\n잠시 뒤 다시 시도해 주세요', e));
    }
  }

  @override
  Future<Result<void>> updateIntroduction(String uid, String introduction) =>
      _guard(
          '소개를 저장하지 못했어요\n잠시 뒤 다시 시도해 주세요',
          () => _doc(uid)
              .update({UserInfoFields.introduction: introduction.trim()}));

  @override
  Future<Result<void>> updateTrack(String uid, ProfileTrack track) => _guard(
      '인생곡을 저장하지 못했어요\n잠시 뒤 다시 시도해 주세요',
      () => _doc(uid).update(profileTrackToFirestore(track)));

  @override
  Future<Result<void>> updateAvatar(String uid, ProfileTrack? avatar) => _guard(
      '프로필 사진을 저장하지 못했어요\n잠시 뒤 다시 시도해 주세요',
      () => _doc(uid).update(profileAvatarToFirestore(avatar)));

  @override
  Future<Result<void>> updateTaste(String uid, ProfileTaste taste) => _guard(
      '나의 취향을 저장하지 못했어요\n잠시 뒤 다시 시도해 주세요',
      () => _doc(uid).update(profileTasteToFirestore(taste)));

  @override
  Future<Result<void>> updateRecordVisibility(
          String uid, RecordVisibility visibility) =>
      _guard(
          '공개 범위를 저장하지 못했어요\n잠시 뒤 다시 시도해 주세요',
          () => _doc(uid)
              .update({UserInfoFields.recordVisibility: visibility.code}));

  Future<Result<void>> _guard(
      String message, Future<void> Function() body) async {
    try {
      await body();
      return const Success(null);
    } on FirebaseException catch (e) {
      return Failed(ServerFailure(message, code: e.code));
    } catch (e) {
      return Failed(UnknownFailure(message, e));
    }
  }
}
