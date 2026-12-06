import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_profile.freezed.dart';

/// 공개 프로필 (UserInfo/{uid})
///
/// 메일·전화번호 같은 비공개 정보는 담지 않는다. (UserPrivate/{uid})
@freezed
abstract class UserProfile with _$UserProfile {
  const factory UserProfile({
    required String uid,
    required String userName,
    @Default('') String introduction,

    /// 남긴 이야기 수. 게시물을 쓸 때 함께 1 늘린다. (칭호 계산)
    @Default(0) int storyCount,

    /// 첫 이야기를 남긴 때 (D+일수 계산). 아직 없으면 null.
    DateTime? firstStoryAt,

    /// 레코드 칭호: [recordDays]를 센 Vol 번호. 게시물을 쓸 때 함께 정한다.
    /// 지금 Vol과 다르면 이번 Vol에는 아직 기록이 없는 것이다.
    @Default(0) int recordVolume,

    /// 레코드 칭호: [recordVolume] 안에서 이야기를 남긴 날 수 (하루에 여러 번이어도 하루)
    @Default(0) int recordDays,

    /// 마지막으로 이야기를 남긴 때 (같은 날인지 판단)
    DateTime? lastRecordAt,

    /// 프로필 대표곡. 설정하지 않았으면 null.
    ProfileTrack? track,
  }) = _UserProfile;
}

/// 프로필 대표곡
@freezed
abstract class ProfileTrack with _$ProfileTrack {
  const factory ProfileTrack({
    required String id,
    required String name,
    required String artistsName,
    required String imageUrl,
  }) = _ProfileTrack;
}
