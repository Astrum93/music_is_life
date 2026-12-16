// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'user_profile.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$UserProfile {
  String get uid;
  String get userName;
  String get introduction;

  /// 남긴 이야기 수. 게시물을 쓸 때 함께 1 늘린다. (칭호 계산)
  int get storyCount;

  /// 첫 이야기를 남긴 때 (D+일수 계산). 아직 없으면 null.
  DateTime? get firstStoryAt;

  /// 레코드 칭호: [recordDays]를 센 Vol 번호. 게시물을 쓸 때 함께 정한다.
  /// 지금 Vol과 다르면 이번 Vol에는 아직 기록이 없는 것이다.
  int get recordVolume;

  /// 레코드 칭호: [recordVolume] 안에서 이야기를 남긴 날 수 (하루에 여러 번이어도 하루)
  int get recordDays;

  /// 마지막으로 이야기를 남긴 때 (같은 날인지 판단)
  DateTime? get lastRecordAt;

  /// 닉네임을 마지막으로 바꾼 때. 바꾼 적이 없으면 null. (30일에 한 번만 바꿀 수 있다)
  DateTime? get nameChangedAt;

  /// 프로필 대표곡(인생곡). 설정하지 않았으면 null.
  ProfileTrack? get track;

  /// 프로필 사진으로 고른 앨범. null이면 인생곡 앨범을 따라간다.
  /// 개인 사진은 받지 않으므로 인생곡이나 내가 이야기에 붙인 곡의 앨범 중에서만 고른다.
  ProfileTrack? get avatar;

  /// 나의 취향: 장르·분위기·듣는 시간·좋아하는 아티스트
  ProfileTaste get taste;

  /// 레코드(스펙트럼·디스코그래피·타임라인)를 볼 수 있는 사람
  RecordVisibility get recordVisibility;

  /// Create a copy of UserProfile
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $UserProfileCopyWith<UserProfile> get copyWith =>
      _$UserProfileCopyWithImpl<UserProfile>(this as UserProfile, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is UserProfile &&
            (identical(other.uid, uid) || other.uid == uid) &&
            (identical(other.userName, userName) ||
                other.userName == userName) &&
            (identical(other.introduction, introduction) ||
                other.introduction == introduction) &&
            (identical(other.storyCount, storyCount) ||
                other.storyCount == storyCount) &&
            (identical(other.firstStoryAt, firstStoryAt) ||
                other.firstStoryAt == firstStoryAt) &&
            (identical(other.recordVolume, recordVolume) ||
                other.recordVolume == recordVolume) &&
            (identical(other.recordDays, recordDays) ||
                other.recordDays == recordDays) &&
            (identical(other.lastRecordAt, lastRecordAt) ||
                other.lastRecordAt == lastRecordAt) &&
            (identical(other.nameChangedAt, nameChangedAt) ||
                other.nameChangedAt == nameChangedAt) &&
            (identical(other.track, track) || other.track == track) &&
            (identical(other.avatar, avatar) || other.avatar == avatar) &&
            (identical(other.taste, taste) || other.taste == taste) &&
            (identical(other.recordVisibility, recordVisibility) ||
                other.recordVisibility == recordVisibility));
  }

  @override
  int get hashCode => Object.hash(
      runtimeType,
      uid,
      userName,
      introduction,
      storyCount,
      firstStoryAt,
      recordVolume,
      recordDays,
      lastRecordAt,
      nameChangedAt,
      track,
      avatar,
      taste,
      recordVisibility);

  @override
  String toString() {
    return 'UserProfile(uid: $uid, userName: $userName, introduction: $introduction, storyCount: $storyCount, firstStoryAt: $firstStoryAt, recordVolume: $recordVolume, recordDays: $recordDays, lastRecordAt: $lastRecordAt, nameChangedAt: $nameChangedAt, track: $track, avatar: $avatar, taste: $taste, recordVisibility: $recordVisibility)';
  }
}

/// @nodoc
abstract mixin class $UserProfileCopyWith<$Res> {
  factory $UserProfileCopyWith(
          UserProfile value, $Res Function(UserProfile) _then) =
      _$UserProfileCopyWithImpl;
  @useResult
  $Res call(
      {String uid,
      String userName,
      String introduction,
      int storyCount,
      DateTime? firstStoryAt,
      int recordVolume,
      int recordDays,
      DateTime? lastRecordAt,
      DateTime? nameChangedAt,
      ProfileTrack? track,
      ProfileTrack? avatar,
      ProfileTaste taste,
      RecordVisibility recordVisibility});

  $ProfileTrackCopyWith<$Res>? get track;
  $ProfileTrackCopyWith<$Res>? get avatar;
  $ProfileTasteCopyWith<$Res> get taste;
}

/// @nodoc
class _$UserProfileCopyWithImpl<$Res> implements $UserProfileCopyWith<$Res> {
  _$UserProfileCopyWithImpl(this._self, this._then);

  final UserProfile _self;
  final $Res Function(UserProfile) _then;

  /// Create a copy of UserProfile
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? uid = null,
    Object? userName = null,
    Object? introduction = null,
    Object? storyCount = null,
    Object? firstStoryAt = freezed,
    Object? recordVolume = null,
    Object? recordDays = null,
    Object? lastRecordAt = freezed,
    Object? nameChangedAt = freezed,
    Object? track = freezed,
    Object? avatar = freezed,
    Object? taste = null,
    Object? recordVisibility = null,
  }) {
    return _then(_self.copyWith(
      uid: null == uid
          ? _self.uid
          : uid // ignore: cast_nullable_to_non_nullable
              as String,
      userName: null == userName
          ? _self.userName
          : userName // ignore: cast_nullable_to_non_nullable
              as String,
      introduction: null == introduction
          ? _self.introduction
          : introduction // ignore: cast_nullable_to_non_nullable
              as String,
      storyCount: null == storyCount
          ? _self.storyCount
          : storyCount // ignore: cast_nullable_to_non_nullable
              as int,
      firstStoryAt: freezed == firstStoryAt
          ? _self.firstStoryAt
          : firstStoryAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      recordVolume: null == recordVolume
          ? _self.recordVolume
          : recordVolume // ignore: cast_nullable_to_non_nullable
              as int,
      recordDays: null == recordDays
          ? _self.recordDays
          : recordDays // ignore: cast_nullable_to_non_nullable
              as int,
      lastRecordAt: freezed == lastRecordAt
          ? _self.lastRecordAt
          : lastRecordAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      nameChangedAt: freezed == nameChangedAt
          ? _self.nameChangedAt
          : nameChangedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      track: freezed == track
          ? _self.track
          : track // ignore: cast_nullable_to_non_nullable
              as ProfileTrack?,
      avatar: freezed == avatar
          ? _self.avatar
          : avatar // ignore: cast_nullable_to_non_nullable
              as ProfileTrack?,
      taste: null == taste
          ? _self.taste
          : taste // ignore: cast_nullable_to_non_nullable
              as ProfileTaste,
      recordVisibility: null == recordVisibility
          ? _self.recordVisibility
          : recordVisibility // ignore: cast_nullable_to_non_nullable
              as RecordVisibility,
    ));
  }

  /// Create a copy of UserProfile
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $ProfileTrackCopyWith<$Res>? get track {
    if (_self.track == null) {
      return null;
    }

    return $ProfileTrackCopyWith<$Res>(_self.track!, (value) {
      return _then(_self.copyWith(track: value));
    });
  }

  /// Create a copy of UserProfile
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $ProfileTrackCopyWith<$Res>? get avatar {
    if (_self.avatar == null) {
      return null;
    }

    return $ProfileTrackCopyWith<$Res>(_self.avatar!, (value) {
      return _then(_self.copyWith(avatar: value));
    });
  }

  /// Create a copy of UserProfile
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $ProfileTasteCopyWith<$Res> get taste {
    return $ProfileTasteCopyWith<$Res>(_self.taste, (value) {
      return _then(_self.copyWith(taste: value));
    });
  }
}

/// Adds pattern-matching-related methods to [UserProfile].
extension UserProfilePatterns on UserProfile {
  /// A variant of `map` that fallback to returning `orElse`.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case _:
  ///     return orElse();
  /// }
  /// ```

  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>(
    TResult Function(_UserProfile value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _UserProfile() when $default != null:
        return $default(_that);
      case _:
        return orElse();
    }
  }

  /// A `switch`-like method, using callbacks.
  ///
  /// Callbacks receives the raw object, upcasted.
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case final Subclass2 value:
  ///     return ...;
  /// }
  /// ```

  @optionalTypeArgs
  TResult map<TResult extends Object?>(
    TResult Function(_UserProfile value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _UserProfile():
        return $default(_that);
      case _:
        throw StateError('Unexpected subclass');
    }
  }

  /// A variant of `map` that fallback to returning `null`.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case _:
  ///     return null;
  /// }
  /// ```

  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>(
    TResult? Function(_UserProfile value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _UserProfile() when $default != null:
        return $default(_that);
      case _:
        return null;
    }
  }

  /// A variant of `when` that fallback to an `orElse` callback.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case _:
  ///     return orElse();
  /// }
  /// ```

  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>(
    TResult Function(
            String uid,
            String userName,
            String introduction,
            int storyCount,
            DateTime? firstStoryAt,
            int recordVolume,
            int recordDays,
            DateTime? lastRecordAt,
            DateTime? nameChangedAt,
            ProfileTrack? track,
            ProfileTrack? avatar,
            ProfileTaste taste,
            RecordVisibility recordVisibility)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _UserProfile() when $default != null:
        return $default(
            _that.uid,
            _that.userName,
            _that.introduction,
            _that.storyCount,
            _that.firstStoryAt,
            _that.recordVolume,
            _that.recordDays,
            _that.lastRecordAt,
            _that.nameChangedAt,
            _that.track,
            _that.avatar,
            _that.taste,
            _that.recordVisibility);
      case _:
        return orElse();
    }
  }

  /// A `switch`-like method, using callbacks.
  ///
  /// As opposed to `map`, this offers destructuring.
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case Subclass2(:final field2):
  ///     return ...;
  /// }
  /// ```

  @optionalTypeArgs
  TResult when<TResult extends Object?>(
    TResult Function(
            String uid,
            String userName,
            String introduction,
            int storyCount,
            DateTime? firstStoryAt,
            int recordVolume,
            int recordDays,
            DateTime? lastRecordAt,
            DateTime? nameChangedAt,
            ProfileTrack? track,
            ProfileTrack? avatar,
            ProfileTaste taste,
            RecordVisibility recordVisibility)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _UserProfile():
        return $default(
            _that.uid,
            _that.userName,
            _that.introduction,
            _that.storyCount,
            _that.firstStoryAt,
            _that.recordVolume,
            _that.recordDays,
            _that.lastRecordAt,
            _that.nameChangedAt,
            _that.track,
            _that.avatar,
            _that.taste,
            _that.recordVisibility);
      case _:
        throw StateError('Unexpected subclass');
    }
  }

  /// A variant of `when` that fallback to returning `null`
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case _:
  ///     return null;
  /// }
  /// ```

  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>(
    TResult? Function(
            String uid,
            String userName,
            String introduction,
            int storyCount,
            DateTime? firstStoryAt,
            int recordVolume,
            int recordDays,
            DateTime? lastRecordAt,
            DateTime? nameChangedAt,
            ProfileTrack? track,
            ProfileTrack? avatar,
            ProfileTaste taste,
            RecordVisibility recordVisibility)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _UserProfile() when $default != null:
        return $default(
            _that.uid,
            _that.userName,
            _that.introduction,
            _that.storyCount,
            _that.firstStoryAt,
            _that.recordVolume,
            _that.recordDays,
            _that.lastRecordAt,
            _that.nameChangedAt,
            _that.track,
            _that.avatar,
            _that.taste,
            _that.recordVisibility);
      case _:
        return null;
    }
  }
}

/// @nodoc

class _UserProfile implements UserProfile {
  const _UserProfile(
      {required this.uid,
      required this.userName,
      this.introduction = '',
      this.storyCount = 0,
      this.firstStoryAt,
      this.recordVolume = 0,
      this.recordDays = 0,
      this.lastRecordAt,
      this.nameChangedAt,
      this.track,
      this.avatar,
      this.taste = const ProfileTaste(),
      this.recordVisibility = RecordVisibility.everyone});

  @override
  final String uid;
  @override
  final String userName;
  @override
  @JsonKey()
  final String introduction;

  /// 남긴 이야기 수. 게시물을 쓸 때 함께 1 늘린다. (칭호 계산)
  @override
  @JsonKey()
  final int storyCount;

  /// 첫 이야기를 남긴 때 (D+일수 계산). 아직 없으면 null.
  @override
  final DateTime? firstStoryAt;

  /// 레코드 칭호: [recordDays]를 센 Vol 번호. 게시물을 쓸 때 함께 정한다.
  /// 지금 Vol과 다르면 이번 Vol에는 아직 기록이 없는 것이다.
  @override
  @JsonKey()
  final int recordVolume;

  /// 레코드 칭호: [recordVolume] 안에서 이야기를 남긴 날 수 (하루에 여러 번이어도 하루)
  @override
  @JsonKey()
  final int recordDays;

  /// 마지막으로 이야기를 남긴 때 (같은 날인지 판단)
  @override
  final DateTime? lastRecordAt;

  /// 닉네임을 마지막으로 바꾼 때. 바꾼 적이 없으면 null. (30일에 한 번만 바꿀 수 있다)
  @override
  final DateTime? nameChangedAt;

  /// 프로필 대표곡(인생곡). 설정하지 않았으면 null.
  @override
  final ProfileTrack? track;

  /// 프로필 사진으로 고른 앨범. null이면 인생곡 앨범을 따라간다.
  /// 개인 사진은 받지 않으므로 인생곡이나 내가 이야기에 붙인 곡의 앨범 중에서만 고른다.
  @override
  final ProfileTrack? avatar;

  /// 나의 취향: 장르·분위기·듣는 시간·좋아하는 아티스트
  @override
  @JsonKey()
  final ProfileTaste taste;

  /// 레코드(스펙트럼·디스코그래피·타임라인)를 볼 수 있는 사람
  @override
  @JsonKey()
  final RecordVisibility recordVisibility;

  /// Create a copy of UserProfile
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$UserProfileCopyWith<_UserProfile> get copyWith =>
      __$UserProfileCopyWithImpl<_UserProfile>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _UserProfile &&
            (identical(other.uid, uid) || other.uid == uid) &&
            (identical(other.userName, userName) ||
                other.userName == userName) &&
            (identical(other.introduction, introduction) ||
                other.introduction == introduction) &&
            (identical(other.storyCount, storyCount) ||
                other.storyCount == storyCount) &&
            (identical(other.firstStoryAt, firstStoryAt) ||
                other.firstStoryAt == firstStoryAt) &&
            (identical(other.recordVolume, recordVolume) ||
                other.recordVolume == recordVolume) &&
            (identical(other.recordDays, recordDays) ||
                other.recordDays == recordDays) &&
            (identical(other.lastRecordAt, lastRecordAt) ||
                other.lastRecordAt == lastRecordAt) &&
            (identical(other.nameChangedAt, nameChangedAt) ||
                other.nameChangedAt == nameChangedAt) &&
            (identical(other.track, track) || other.track == track) &&
            (identical(other.avatar, avatar) || other.avatar == avatar) &&
            (identical(other.taste, taste) || other.taste == taste) &&
            (identical(other.recordVisibility, recordVisibility) ||
                other.recordVisibility == recordVisibility));
  }

  @override
  int get hashCode => Object.hash(
      runtimeType,
      uid,
      userName,
      introduction,
      storyCount,
      firstStoryAt,
      recordVolume,
      recordDays,
      lastRecordAt,
      nameChangedAt,
      track,
      avatar,
      taste,
      recordVisibility);

  @override
  String toString() {
    return 'UserProfile(uid: $uid, userName: $userName, introduction: $introduction, storyCount: $storyCount, firstStoryAt: $firstStoryAt, recordVolume: $recordVolume, recordDays: $recordDays, lastRecordAt: $lastRecordAt, nameChangedAt: $nameChangedAt, track: $track, avatar: $avatar, taste: $taste, recordVisibility: $recordVisibility)';
  }
}

/// @nodoc
abstract mixin class _$UserProfileCopyWith<$Res>
    implements $UserProfileCopyWith<$Res> {
  factory _$UserProfileCopyWith(
          _UserProfile value, $Res Function(_UserProfile) _then) =
      __$UserProfileCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String uid,
      String userName,
      String introduction,
      int storyCount,
      DateTime? firstStoryAt,
      int recordVolume,
      int recordDays,
      DateTime? lastRecordAt,
      DateTime? nameChangedAt,
      ProfileTrack? track,
      ProfileTrack? avatar,
      ProfileTaste taste,
      RecordVisibility recordVisibility});

  @override
  $ProfileTrackCopyWith<$Res>? get track;
  @override
  $ProfileTrackCopyWith<$Res>? get avatar;
  @override
  $ProfileTasteCopyWith<$Res> get taste;
}

/// @nodoc
class __$UserProfileCopyWithImpl<$Res> implements _$UserProfileCopyWith<$Res> {
  __$UserProfileCopyWithImpl(this._self, this._then);

  final _UserProfile _self;
  final $Res Function(_UserProfile) _then;

  /// Create a copy of UserProfile
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? uid = null,
    Object? userName = null,
    Object? introduction = null,
    Object? storyCount = null,
    Object? firstStoryAt = freezed,
    Object? recordVolume = null,
    Object? recordDays = null,
    Object? lastRecordAt = freezed,
    Object? nameChangedAt = freezed,
    Object? track = freezed,
    Object? avatar = freezed,
    Object? taste = null,
    Object? recordVisibility = null,
  }) {
    return _then(_UserProfile(
      uid: null == uid
          ? _self.uid
          : uid // ignore: cast_nullable_to_non_nullable
              as String,
      userName: null == userName
          ? _self.userName
          : userName // ignore: cast_nullable_to_non_nullable
              as String,
      introduction: null == introduction
          ? _self.introduction
          : introduction // ignore: cast_nullable_to_non_nullable
              as String,
      storyCount: null == storyCount
          ? _self.storyCount
          : storyCount // ignore: cast_nullable_to_non_nullable
              as int,
      firstStoryAt: freezed == firstStoryAt
          ? _self.firstStoryAt
          : firstStoryAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      recordVolume: null == recordVolume
          ? _self.recordVolume
          : recordVolume // ignore: cast_nullable_to_non_nullable
              as int,
      recordDays: null == recordDays
          ? _self.recordDays
          : recordDays // ignore: cast_nullable_to_non_nullable
              as int,
      lastRecordAt: freezed == lastRecordAt
          ? _self.lastRecordAt
          : lastRecordAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      nameChangedAt: freezed == nameChangedAt
          ? _self.nameChangedAt
          : nameChangedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      track: freezed == track
          ? _self.track
          : track // ignore: cast_nullable_to_non_nullable
              as ProfileTrack?,
      avatar: freezed == avatar
          ? _self.avatar
          : avatar // ignore: cast_nullable_to_non_nullable
              as ProfileTrack?,
      taste: null == taste
          ? _self.taste
          : taste // ignore: cast_nullable_to_non_nullable
              as ProfileTaste,
      recordVisibility: null == recordVisibility
          ? _self.recordVisibility
          : recordVisibility // ignore: cast_nullable_to_non_nullable
              as RecordVisibility,
    ));
  }

  /// Create a copy of UserProfile
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $ProfileTrackCopyWith<$Res>? get track {
    if (_self.track == null) {
      return null;
    }

    return $ProfileTrackCopyWith<$Res>(_self.track!, (value) {
      return _then(_self.copyWith(track: value));
    });
  }

  /// Create a copy of UserProfile
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $ProfileTrackCopyWith<$Res>? get avatar {
    if (_self.avatar == null) {
      return null;
    }

    return $ProfileTrackCopyWith<$Res>(_self.avatar!, (value) {
      return _then(_self.copyWith(avatar: value));
    });
  }

  /// Create a copy of UserProfile
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $ProfileTasteCopyWith<$Res> get taste {
    return $ProfileTasteCopyWith<$Res>(_self.taste, (value) {
      return _then(_self.copyWith(taste: value));
    });
  }
}

/// @nodoc
mixin _$ProfileTrack {
  String get id;
  String get name;
  String get artistsName;
  String get imageUrl;

  /// Create a copy of ProfileTrack
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ProfileTrackCopyWith<ProfileTrack> get copyWith =>
      _$ProfileTrackCopyWithImpl<ProfileTrack>(
          this as ProfileTrack, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ProfileTrack &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.artistsName, artistsName) ||
                other.artistsName == artistsName) &&
            (identical(other.imageUrl, imageUrl) ||
                other.imageUrl == imageUrl));
  }

  @override
  int get hashCode => Object.hash(runtimeType, id, name, artistsName, imageUrl);

  @override
  String toString() {
    return 'ProfileTrack(id: $id, name: $name, artistsName: $artistsName, imageUrl: $imageUrl)';
  }
}

/// @nodoc
abstract mixin class $ProfileTrackCopyWith<$Res> {
  factory $ProfileTrackCopyWith(
          ProfileTrack value, $Res Function(ProfileTrack) _then) =
      _$ProfileTrackCopyWithImpl;
  @useResult
  $Res call({String id, String name, String artistsName, String imageUrl});
}

/// @nodoc
class _$ProfileTrackCopyWithImpl<$Res> implements $ProfileTrackCopyWith<$Res> {
  _$ProfileTrackCopyWithImpl(this._self, this._then);

  final ProfileTrack _self;
  final $Res Function(ProfileTrack) _then;

  /// Create a copy of ProfileTrack
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? artistsName = null,
    Object? imageUrl = null,
  }) {
    return _then(_self.copyWith(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      name: null == name
          ? _self.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
      artistsName: null == artistsName
          ? _self.artistsName
          : artistsName // ignore: cast_nullable_to_non_nullable
              as String,
      imageUrl: null == imageUrl
          ? _self.imageUrl
          : imageUrl // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// Adds pattern-matching-related methods to [ProfileTrack].
extension ProfileTrackPatterns on ProfileTrack {
  /// A variant of `map` that fallback to returning `orElse`.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case _:
  ///     return orElse();
  /// }
  /// ```

  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>(
    TResult Function(_ProfileTrack value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _ProfileTrack() when $default != null:
        return $default(_that);
      case _:
        return orElse();
    }
  }

  /// A `switch`-like method, using callbacks.
  ///
  /// Callbacks receives the raw object, upcasted.
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case final Subclass2 value:
  ///     return ...;
  /// }
  /// ```

  @optionalTypeArgs
  TResult map<TResult extends Object?>(
    TResult Function(_ProfileTrack value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ProfileTrack():
        return $default(_that);
      case _:
        throw StateError('Unexpected subclass');
    }
  }

  /// A variant of `map` that fallback to returning `null`.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case _:
  ///     return null;
  /// }
  /// ```

  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>(
    TResult? Function(_ProfileTrack value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ProfileTrack() when $default != null:
        return $default(_that);
      case _:
        return null;
    }
  }

  /// A variant of `when` that fallback to an `orElse` callback.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case _:
  ///     return orElse();
  /// }
  /// ```

  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>(
    TResult Function(
            String id, String name, String artistsName, String imageUrl)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _ProfileTrack() when $default != null:
        return $default(
            _that.id, _that.name, _that.artistsName, _that.imageUrl);
      case _:
        return orElse();
    }
  }

  /// A `switch`-like method, using callbacks.
  ///
  /// As opposed to `map`, this offers destructuring.
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case Subclass2(:final field2):
  ///     return ...;
  /// }
  /// ```

  @optionalTypeArgs
  TResult when<TResult extends Object?>(
    TResult Function(
            String id, String name, String artistsName, String imageUrl)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ProfileTrack():
        return $default(
            _that.id, _that.name, _that.artistsName, _that.imageUrl);
      case _:
        throw StateError('Unexpected subclass');
    }
  }

  /// A variant of `when` that fallback to returning `null`
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case _:
  ///     return null;
  /// }
  /// ```

  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>(
    TResult? Function(
            String id, String name, String artistsName, String imageUrl)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ProfileTrack() when $default != null:
        return $default(
            _that.id, _that.name, _that.artistsName, _that.imageUrl);
      case _:
        return null;
    }
  }
}

/// @nodoc

class _ProfileTrack implements ProfileTrack {
  const _ProfileTrack(
      {required this.id,
      required this.name,
      required this.artistsName,
      required this.imageUrl});

  @override
  final String id;
  @override
  final String name;
  @override
  final String artistsName;
  @override
  final String imageUrl;

  /// Create a copy of ProfileTrack
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$ProfileTrackCopyWith<_ProfileTrack> get copyWith =>
      __$ProfileTrackCopyWithImpl<_ProfileTrack>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _ProfileTrack &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.artistsName, artistsName) ||
                other.artistsName == artistsName) &&
            (identical(other.imageUrl, imageUrl) ||
                other.imageUrl == imageUrl));
  }

  @override
  int get hashCode => Object.hash(runtimeType, id, name, artistsName, imageUrl);

  @override
  String toString() {
    return 'ProfileTrack(id: $id, name: $name, artistsName: $artistsName, imageUrl: $imageUrl)';
  }
}

/// @nodoc
abstract mixin class _$ProfileTrackCopyWith<$Res>
    implements $ProfileTrackCopyWith<$Res> {
  factory _$ProfileTrackCopyWith(
          _ProfileTrack value, $Res Function(_ProfileTrack) _then) =
      __$ProfileTrackCopyWithImpl;
  @override
  @useResult
  $Res call({String id, String name, String artistsName, String imageUrl});
}

/// @nodoc
class __$ProfileTrackCopyWithImpl<$Res>
    implements _$ProfileTrackCopyWith<$Res> {
  __$ProfileTrackCopyWithImpl(this._self, this._then);

  final _ProfileTrack _self;
  final $Res Function(_ProfileTrack) _then;

  /// Create a copy of ProfileTrack
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? artistsName = null,
    Object? imageUrl = null,
  }) {
    return _then(_ProfileTrack(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      name: null == name
          ? _self.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
      artistsName: null == artistsName
          ? _self.artistsName
          : artistsName // ignore: cast_nullable_to_non_nullable
              as String,
      imageUrl: null == imageUrl
          ? _self.imageUrl
          : imageUrl // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// @nodoc
mixin _$ProfileTaste {
  /// [Genre.code] 목록, 고른 순서
  List<String> get genres;

  /// 분위기 (이야기 태그와 같은 말, # 없이)
  List<String> get moods;

  /// [ListenTime.code] 목록
  List<String> get listenTimes;

  /// 좋아하는 아티스트, 고른 순서 (앞쪽이 대표)
  List<ProfileArtist> get artists;

  /// Create a copy of ProfileTaste
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ProfileTasteCopyWith<ProfileTaste> get copyWith =>
      _$ProfileTasteCopyWithImpl<ProfileTaste>(
          this as ProfileTaste, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ProfileTaste &&
            const DeepCollectionEquality().equals(other.genres, genres) &&
            const DeepCollectionEquality().equals(other.moods, moods) &&
            const DeepCollectionEquality()
                .equals(other.listenTimes, listenTimes) &&
            const DeepCollectionEquality().equals(other.artists, artists));
  }

  @override
  int get hashCode => Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(genres),
      const DeepCollectionEquality().hash(moods),
      const DeepCollectionEquality().hash(listenTimes),
      const DeepCollectionEquality().hash(artists));

  @override
  String toString() {
    return 'ProfileTaste(genres: $genres, moods: $moods, listenTimes: $listenTimes, artists: $artists)';
  }
}

/// @nodoc
abstract mixin class $ProfileTasteCopyWith<$Res> {
  factory $ProfileTasteCopyWith(
          ProfileTaste value, $Res Function(ProfileTaste) _then) =
      _$ProfileTasteCopyWithImpl;
  @useResult
  $Res call(
      {List<String> genres,
      List<String> moods,
      List<String> listenTimes,
      List<ProfileArtist> artists});
}

/// @nodoc
class _$ProfileTasteCopyWithImpl<$Res> implements $ProfileTasteCopyWith<$Res> {
  _$ProfileTasteCopyWithImpl(this._self, this._then);

  final ProfileTaste _self;
  final $Res Function(ProfileTaste) _then;

  /// Create a copy of ProfileTaste
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? genres = null,
    Object? moods = null,
    Object? listenTimes = null,
    Object? artists = null,
  }) {
    return _then(_self.copyWith(
      genres: null == genres
          ? _self.genres
          : genres // ignore: cast_nullable_to_non_nullable
              as List<String>,
      moods: null == moods
          ? _self.moods
          : moods // ignore: cast_nullable_to_non_nullable
              as List<String>,
      listenTimes: null == listenTimes
          ? _self.listenTimes
          : listenTimes // ignore: cast_nullable_to_non_nullable
              as List<String>,
      artists: null == artists
          ? _self.artists
          : artists // ignore: cast_nullable_to_non_nullable
              as List<ProfileArtist>,
    ));
  }
}

/// Adds pattern-matching-related methods to [ProfileTaste].
extension ProfileTastePatterns on ProfileTaste {
  /// A variant of `map` that fallback to returning `orElse`.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case _:
  ///     return orElse();
  /// }
  /// ```

  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>(
    TResult Function(_ProfileTaste value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _ProfileTaste() when $default != null:
        return $default(_that);
      case _:
        return orElse();
    }
  }

  /// A `switch`-like method, using callbacks.
  ///
  /// Callbacks receives the raw object, upcasted.
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case final Subclass2 value:
  ///     return ...;
  /// }
  /// ```

  @optionalTypeArgs
  TResult map<TResult extends Object?>(
    TResult Function(_ProfileTaste value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ProfileTaste():
        return $default(_that);
      case _:
        throw StateError('Unexpected subclass');
    }
  }

  /// A variant of `map` that fallback to returning `null`.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case _:
  ///     return null;
  /// }
  /// ```

  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>(
    TResult? Function(_ProfileTaste value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ProfileTaste() when $default != null:
        return $default(_that);
      case _:
        return null;
    }
  }

  /// A variant of `when` that fallback to an `orElse` callback.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case _:
  ///     return orElse();
  /// }
  /// ```

  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>(
    TResult Function(List<String> genres, List<String> moods,
            List<String> listenTimes, List<ProfileArtist> artists)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _ProfileTaste() when $default != null:
        return $default(
            _that.genres, _that.moods, _that.listenTimes, _that.artists);
      case _:
        return orElse();
    }
  }

  /// A `switch`-like method, using callbacks.
  ///
  /// As opposed to `map`, this offers destructuring.
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case Subclass2(:final field2):
  ///     return ...;
  /// }
  /// ```

  @optionalTypeArgs
  TResult when<TResult extends Object?>(
    TResult Function(List<String> genres, List<String> moods,
            List<String> listenTimes, List<ProfileArtist> artists)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ProfileTaste():
        return $default(
            _that.genres, _that.moods, _that.listenTimes, _that.artists);
      case _:
        throw StateError('Unexpected subclass');
    }
  }

  /// A variant of `when` that fallback to returning `null`
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case _:
  ///     return null;
  /// }
  /// ```

  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>(
    TResult? Function(List<String> genres, List<String> moods,
            List<String> listenTimes, List<ProfileArtist> artists)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ProfileTaste() when $default != null:
        return $default(
            _that.genres, _that.moods, _that.listenTimes, _that.artists);
      case _:
        return null;
    }
  }
}

/// @nodoc

class _ProfileTaste implements ProfileTaste {
  const _ProfileTaste(
      {final List<String> genres = const [],
      final List<String> moods = const [],
      final List<String> listenTimes = const [],
      final List<ProfileArtist> artists = const []})
      : _genres = genres,
        _moods = moods,
        _listenTimes = listenTimes,
        _artists = artists;

  /// [Genre.code] 목록, 고른 순서
  final List<String> _genres;

  /// [Genre.code] 목록, 고른 순서
  @override
  @JsonKey()
  List<String> get genres {
    if (_genres is EqualUnmodifiableListView) return _genres;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_genres);
  }

  /// 분위기 (이야기 태그와 같은 말, # 없이)
  final List<String> _moods;

  /// 분위기 (이야기 태그와 같은 말, # 없이)
  @override
  @JsonKey()
  List<String> get moods {
    if (_moods is EqualUnmodifiableListView) return _moods;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_moods);
  }

  /// [ListenTime.code] 목록
  final List<String> _listenTimes;

  /// [ListenTime.code] 목록
  @override
  @JsonKey()
  List<String> get listenTimes {
    if (_listenTimes is EqualUnmodifiableListView) return _listenTimes;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_listenTimes);
  }

  /// 좋아하는 아티스트, 고른 순서 (앞쪽이 대표)
  final List<ProfileArtist> _artists;

  /// 좋아하는 아티스트, 고른 순서 (앞쪽이 대표)
  @override
  @JsonKey()
  List<ProfileArtist> get artists {
    if (_artists is EqualUnmodifiableListView) return _artists;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_artists);
  }

  /// Create a copy of ProfileTaste
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$ProfileTasteCopyWith<_ProfileTaste> get copyWith =>
      __$ProfileTasteCopyWithImpl<_ProfileTaste>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _ProfileTaste &&
            const DeepCollectionEquality().equals(other._genres, _genres) &&
            const DeepCollectionEquality().equals(other._moods, _moods) &&
            const DeepCollectionEquality()
                .equals(other._listenTimes, _listenTimes) &&
            const DeepCollectionEquality().equals(other._artists, _artists));
  }

  @override
  int get hashCode => Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_genres),
      const DeepCollectionEquality().hash(_moods),
      const DeepCollectionEquality().hash(_listenTimes),
      const DeepCollectionEquality().hash(_artists));

  @override
  String toString() {
    return 'ProfileTaste(genres: $genres, moods: $moods, listenTimes: $listenTimes, artists: $artists)';
  }
}

/// @nodoc
abstract mixin class _$ProfileTasteCopyWith<$Res>
    implements $ProfileTasteCopyWith<$Res> {
  factory _$ProfileTasteCopyWith(
          _ProfileTaste value, $Res Function(_ProfileTaste) _then) =
      __$ProfileTasteCopyWithImpl;
  @override
  @useResult
  $Res call(
      {List<String> genres,
      List<String> moods,
      List<String> listenTimes,
      List<ProfileArtist> artists});
}

/// @nodoc
class __$ProfileTasteCopyWithImpl<$Res>
    implements _$ProfileTasteCopyWith<$Res> {
  __$ProfileTasteCopyWithImpl(this._self, this._then);

  final _ProfileTaste _self;
  final $Res Function(_ProfileTaste) _then;

  /// Create a copy of ProfileTaste
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? genres = null,
    Object? moods = null,
    Object? listenTimes = null,
    Object? artists = null,
  }) {
    return _then(_ProfileTaste(
      genres: null == genres
          ? _self._genres
          : genres // ignore: cast_nullable_to_non_nullable
              as List<String>,
      moods: null == moods
          ? _self._moods
          : moods // ignore: cast_nullable_to_non_nullable
              as List<String>,
      listenTimes: null == listenTimes
          ? _self._listenTimes
          : listenTimes // ignore: cast_nullable_to_non_nullable
              as List<String>,
      artists: null == artists
          ? _self._artists
          : artists // ignore: cast_nullable_to_non_nullable
              as List<ProfileArtist>,
    ));
  }
}

/// @nodoc
mixin _$ProfileArtist {
  /// 아티스트 ID. Apple Music은 `apple:{id}`, 예전에 고른 아티스트는 Spotify·Deezer ID다.
  String get id;
  String get name;

  /// 아티스트 사진. 없으면 빈 문자열.
  String get imageUrl;

  /// Create a copy of ProfileArtist
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ProfileArtistCopyWith<ProfileArtist> get copyWith =>
      _$ProfileArtistCopyWithImpl<ProfileArtist>(
          this as ProfileArtist, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ProfileArtist &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.imageUrl, imageUrl) ||
                other.imageUrl == imageUrl));
  }

  @override
  int get hashCode => Object.hash(runtimeType, id, name, imageUrl);

  @override
  String toString() {
    return 'ProfileArtist(id: $id, name: $name, imageUrl: $imageUrl)';
  }
}

/// @nodoc
abstract mixin class $ProfileArtistCopyWith<$Res> {
  factory $ProfileArtistCopyWith(
          ProfileArtist value, $Res Function(ProfileArtist) _then) =
      _$ProfileArtistCopyWithImpl;
  @useResult
  $Res call({String id, String name, String imageUrl});
}

/// @nodoc
class _$ProfileArtistCopyWithImpl<$Res>
    implements $ProfileArtistCopyWith<$Res> {
  _$ProfileArtistCopyWithImpl(this._self, this._then);

  final ProfileArtist _self;
  final $Res Function(ProfileArtist) _then;

  /// Create a copy of ProfileArtist
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? imageUrl = null,
  }) {
    return _then(_self.copyWith(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      name: null == name
          ? _self.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
      imageUrl: null == imageUrl
          ? _self.imageUrl
          : imageUrl // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// Adds pattern-matching-related methods to [ProfileArtist].
extension ProfileArtistPatterns on ProfileArtist {
  /// A variant of `map` that fallback to returning `orElse`.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case _:
  ///     return orElse();
  /// }
  /// ```

  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>(
    TResult Function(_ProfileArtist value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _ProfileArtist() when $default != null:
        return $default(_that);
      case _:
        return orElse();
    }
  }

  /// A `switch`-like method, using callbacks.
  ///
  /// Callbacks receives the raw object, upcasted.
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case final Subclass2 value:
  ///     return ...;
  /// }
  /// ```

  @optionalTypeArgs
  TResult map<TResult extends Object?>(
    TResult Function(_ProfileArtist value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ProfileArtist():
        return $default(_that);
      case _:
        throw StateError('Unexpected subclass');
    }
  }

  /// A variant of `map` that fallback to returning `null`.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case _:
  ///     return null;
  /// }
  /// ```

  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>(
    TResult? Function(_ProfileArtist value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ProfileArtist() when $default != null:
        return $default(_that);
      case _:
        return null;
    }
  }

  /// A variant of `when` that fallback to an `orElse` callback.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case _:
  ///     return orElse();
  /// }
  /// ```

  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>(
    TResult Function(String id, String name, String imageUrl)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _ProfileArtist() when $default != null:
        return $default(_that.id, _that.name, _that.imageUrl);
      case _:
        return orElse();
    }
  }

  /// A `switch`-like method, using callbacks.
  ///
  /// As opposed to `map`, this offers destructuring.
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case Subclass2(:final field2):
  ///     return ...;
  /// }
  /// ```

  @optionalTypeArgs
  TResult when<TResult extends Object?>(
    TResult Function(String id, String name, String imageUrl) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ProfileArtist():
        return $default(_that.id, _that.name, _that.imageUrl);
      case _:
        throw StateError('Unexpected subclass');
    }
  }

  /// A variant of `when` that fallback to returning `null`
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case _:
  ///     return null;
  /// }
  /// ```

  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>(
    TResult? Function(String id, String name, String imageUrl)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ProfileArtist() when $default != null:
        return $default(_that.id, _that.name, _that.imageUrl);
      case _:
        return null;
    }
  }
}

/// @nodoc

class _ProfileArtist implements ProfileArtist {
  const _ProfileArtist(
      {required this.id, required this.name, this.imageUrl = ''});

  /// 아티스트 ID. Apple Music은 `apple:{id}`, 예전에 고른 아티스트는 Spotify·Deezer ID다.
  @override
  final String id;
  @override
  final String name;

  /// 아티스트 사진. 없으면 빈 문자열.
  @override
  @JsonKey()
  final String imageUrl;

  /// Create a copy of ProfileArtist
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$ProfileArtistCopyWith<_ProfileArtist> get copyWith =>
      __$ProfileArtistCopyWithImpl<_ProfileArtist>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _ProfileArtist &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.imageUrl, imageUrl) ||
                other.imageUrl == imageUrl));
  }

  @override
  int get hashCode => Object.hash(runtimeType, id, name, imageUrl);

  @override
  String toString() {
    return 'ProfileArtist(id: $id, name: $name, imageUrl: $imageUrl)';
  }
}

/// @nodoc
abstract mixin class _$ProfileArtistCopyWith<$Res>
    implements $ProfileArtistCopyWith<$Res> {
  factory _$ProfileArtistCopyWith(
          _ProfileArtist value, $Res Function(_ProfileArtist) _then) =
      __$ProfileArtistCopyWithImpl;
  @override
  @useResult
  $Res call({String id, String name, String imageUrl});
}

/// @nodoc
class __$ProfileArtistCopyWithImpl<$Res>
    implements _$ProfileArtistCopyWith<$Res> {
  __$ProfileArtistCopyWithImpl(this._self, this._then);

  final _ProfileArtist _self;
  final $Res Function(_ProfileArtist) _then;

  /// Create a copy of ProfileArtist
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? imageUrl = null,
  }) {
    return _then(_ProfileArtist(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      name: null == name
          ? _self.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
      imageUrl: null == imageUrl
          ? _self.imageUrl
          : imageUrl // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

// dart format on
