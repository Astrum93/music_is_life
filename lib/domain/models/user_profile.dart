import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_profile.freezed.dart';

/// 공개 프로필 (users/{uid})
///
/// 메일·전화번호 같은 비공개 정보는 담지 않는다. (privateProfiles/{uid})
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

    /// 닉네임을 마지막으로 바꾼 때. 바꾼 적이 없으면 null. (30일에 한 번만 바꿀 수 있다)
    DateTime? nameChangedAt,

    /// 프로필 대표곡(인생곡). 설정하지 않았으면 null.
    ProfileTrack? track,

    /// 프로필 사진으로 고른 앨범. null이면 인생곡 앨범을 따라간다.
    /// 개인 사진은 받지 않으므로 인생곡이나 내가 이야기에 붙인 곡의 앨범 중에서만 고른다.
    ProfileTrack? avatar,

    /// 나의 취향: 장르·분위기·듣는 시간·좋아하는 아티스트
    @Default(ProfileTaste()) ProfileTaste taste,
  }) = _UserProfile;
}

extension UserProfileAvatar on UserProfile {
  /// 프로필 사진 자리에 보일 앨범: 고른 앨범, 없으면 인생곡 앨범
  ProfileTrack? get avatarTrack => avatar ?? track;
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

/// 나의 취향 (모두 선택 사항, 개수 제한은 taste.dart)
@freezed
abstract class ProfileTaste with _$ProfileTaste {
  const factory ProfileTaste({
    /// [Genre.code] 목록, 고른 순서
    @Default([]) List<String> genres,

    /// 분위기 (이야기 태그와 같은 말, # 없이)
    @Default([]) List<String> moods,

    /// [ListenTime.code] 목록
    @Default([]) List<String> listenTimes,

    /// 좋아하는 아티스트, 고른 순서 (앞쪽이 대표)
    @Default([]) List<ProfileArtist> artists,
  }) = _ProfileTaste;
}

/// 좋아하는 아티스트 (Spotify)
@freezed
abstract class ProfileArtist with _$ProfileArtist {
  const factory ProfileArtist({
    /// Spotify 아티스트 ID
    required String id,
    required String name,

    /// Spotify 아티스트 사진. 없으면 빈 문자열.
    @Default('') String imageUrl,
  }) = _ProfileArtist;
}
