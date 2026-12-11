import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/user_profile.dart';

/// 프로필 Repository
abstract interface class ProfileRepository {
  /// 프로필이 바뀔 때마다 내보낸다. 문서가 없으면 null.
  Stream<UserProfile?> watchProfile(String uid);

  /// 여러 사용자의 프로필을 한 번에 불러온다. 순서는 [uids]를 따르고, 없는 사용자는 빠진다.
  Future<Result<List<UserProfile>>> fetchProfiles(List<String> uids);

  /// 모든 사용자의 프로필 (친구 추천·검색용)
  Future<Result<List<UserProfile>>> fetchAllProfiles();

  /// 프로필 소개를 바꾼다.
  Future<Result<void>> updateIntroduction(String uid, String introduction);

  /// 프로필 대표곡을 바꾼다.
  Future<Result<void>> updateTrack(String uid, ProfileTrack track);

  /// 프로필 사진 앨범을 바꾼다. null이면 인생곡 앨범을 따라간다.
  Future<Result<void>> updateAvatar(String uid, ProfileTrack? avatar);

  /// 나의 취향(장르·분위기·듣는 시간·아티스트)을 통째로 바꾼다.
  Future<Result<void>> updateTaste(String uid, ProfileTaste taste);

  /// 레코드 공개 범위를 바꾼다.
  Future<Result<void>> updateRecordVisibility(
      String uid, RecordVisibility visibility);
}
