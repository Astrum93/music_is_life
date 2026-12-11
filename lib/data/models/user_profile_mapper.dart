import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:music_is_life/domain/models/taste.dart';
import 'package:music_is_life/domain/models/user_profile.dart';

/// users/{uid} 문서 필드 이름
abstract final class UserInfoFields {
  static const uid = 'uid';
  static const userName = 'userName';
  static const introduction = 'userProfileInfo';
  static const trackId = 'userProfileTrackId';
  static const trackName = 'userProfileTrackName';
  static const trackArtistsName = 'userProfileTrackArtistsName';
  static const trackImage = 'userProfileTrackImage';
  static const avatarId = 'avatarTrackId';
  static const avatarName = 'avatarTrackName';
  static const avatarArtistsName = 'avatarTrackArtistsName';
  static const avatarImage = 'avatarTrackImage';
  static const storyCount = 'storyCount';
  static const firstStoryAt = 'firstStoryAt';
  static const recordVolume = 'recordVolume';
  static const recordDays = 'recordDays';
  static const lastRecordAt = 'lastRecordAt';
  static const nameChangedAt = 'nameChangedAt';
  static const recordVisibility = 'recordVisibility';
  static const tasteGenres = 'tasteGenres';
  static const tasteMoods = 'tasteMoods';
  static const tasteListenTimes = 'tasteListenTimes';
  static const tasteArtists = 'tasteArtists';
}

/// tasteArtists 안의 각 항목 키
abstract final class ProfileArtistFields {
  static const id = 'id';
  static const name = 'name';
  static const imageUrl = 'imageUrl';
}

/// Firestore 문서를 [UserProfile]로 바꾼다.
///
/// 예전 코드는 `doc['필드']`로 바로 읽어서, 대표곡을 설정하지 않은 사용자처럼
/// 필드가 없는 문서에서 에러가 났다. 여기서는 없는 필드를 기본값으로 채운다.
UserProfile userProfileFromFirestore(String uid, Map<String, dynamic> data) {
  String? str(String key) {
    final v = data[key];
    return v is String && v.isNotEmpty ? v : null;
  }

  final trackId = str(UserInfoFields.trackId);
  final trackName = str(UserInfoFields.trackName);
  final avatarId = str(UserInfoFields.avatarId);
  final avatarImage = str(UserInfoFields.avatarImage);

  return UserProfile(
    uid: uid,
    userName: str(UserInfoFields.userName) ?? '',
    introduction: str(UserInfoFields.introduction) ?? '',
    storyCount: data[UserInfoFields.storyCount] is int
        ? data[UserInfoFields.storyCount] as int
        : 0,
    firstStoryAt: data[UserInfoFields.firstStoryAt] is Timestamp
        ? (data[UserInfoFields.firstStoryAt] as Timestamp).toDate()
        : null,
    recordVolume: data[UserInfoFields.recordVolume] is int
        ? data[UserInfoFields.recordVolume] as int
        : 0,
    recordDays: data[UserInfoFields.recordDays] is int
        ? data[UserInfoFields.recordDays] as int
        : 0,
    lastRecordAt: data[UserInfoFields.lastRecordAt] is Timestamp
        ? (data[UserInfoFields.lastRecordAt] as Timestamp).toDate()
        : null,
    nameChangedAt: data[UserInfoFields.nameChangedAt] is Timestamp
        ? (data[UserInfoFields.nameChangedAt] as Timestamp).toDate()
        : null,
    track: trackId != null && trackName != null
        ? ProfileTrack(
            id: trackId,
            name: trackName,
            artistsName: str(UserInfoFields.trackArtistsName) ?? '',
            imageUrl: str(UserInfoFields.trackImage) ?? '',
          )
        : null,
    avatar: avatarId != null && avatarImage != null
        ? ProfileTrack(
            id: avatarId,
            name: str(UserInfoFields.avatarName) ?? '',
            artistsName: str(UserInfoFields.avatarArtistsName) ?? '',
            imageUrl: avatarImage,
          )
        : null,
    taste: profileTasteFromFirestore(data),
    recordVisibility:
        RecordVisibility.fromCode(data[UserInfoFields.recordVisibility]),
  );
}

/// 나의 취향 필드를 읽는다. 모르는 코드나 잘못된 항목은 건너뛴다.
ProfileTaste profileTasteFromFirestore(Map<String, dynamic> data) {
  List<String> strings(String key) => [
        for (final v in (data[key] is List ? data[key] as List : const []))
          if (v is String && v.trim().isNotEmpty) v.trim(),
      ];

  return ProfileTaste(
    genres: [
      for (final c in strings(UserInfoFields.tasteGenres))
        if (Genre.fromCode(c) != null) c,
    ],
    moods: strings(UserInfoFields.tasteMoods),
    listenTimes: [
      for (final c in strings(UserInfoFields.tasteListenTimes))
        if (ListenTime.fromCode(c) != null) c,
    ],
    artists: [
      for (final v in (data[UserInfoFields.tasteArtists] is List
          ? data[UserInfoFields.tasteArtists] as List
          : const []))
        if (v is Map &&
            v[ProfileArtistFields.id] is String &&
            v[ProfileArtistFields.name] is String)
          ProfileArtist(
            id: v[ProfileArtistFields.id] as String,
            name: v[ProfileArtistFields.name] as String,
            imageUrl: v[ProfileArtistFields.imageUrl] is String
                ? v[ProfileArtistFields.imageUrl] as String
                : '',
          ),
    ],
  );
}

Map<String, dynamic> profileTasteToFirestore(ProfileTaste taste) => {
      UserInfoFields.tasteGenres: taste.genres,
      UserInfoFields.tasteMoods: taste.moods,
      UserInfoFields.tasteListenTimes: taste.listenTimes,
      UserInfoFields.tasteArtists: [
        for (final a in taste.artists)
          {
            ProfileArtistFields.id: a.id,
            ProfileArtistFields.name: a.name,
            ProfileArtistFields.imageUrl: a.imageUrl,
          },
      ],
    };

Map<String, dynamic> profileTrackToFirestore(ProfileTrack track) => {
      UserInfoFields.trackId: track.id,
      UserInfoFields.trackName: track.name,
      UserInfoFields.trackArtistsName: track.artistsName,
      UserInfoFields.trackImage: track.imageUrl,
    };

/// 프로필 사진 앨범. null이면 필드를 지워 인생곡 앨범을 따라가게 한다.
Map<String, dynamic> profileAvatarToFirestore(ProfileTrack? avatar) => {
      UserInfoFields.avatarId: avatar?.id ?? FieldValue.delete(),
      UserInfoFields.avatarName: avatar?.name ?? FieldValue.delete(),
      UserInfoFields.avatarArtistsName:
          avatar?.artistsName ?? FieldValue.delete(),
      UserInfoFields.avatarImage: avatar?.imageUrl ?? FieldValue.delete(),
    };
