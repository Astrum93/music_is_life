import 'dart:async';

import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/friend_relations.dart';
import 'package:music_is_life/domain/repositories/friends_repository.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';

/// 내 팔로우 관계(서로 팔로우하면 친구)와 친구 찾기 상태
class FriendsController extends GetxController {
  FriendsController(this._friendsRepository, this._profileRepository,
      {required this.uid});

  final FriendsRepository _friendsRepository;
  final ProfileRepository _profileRepository;

  /// 로그인한 나
  final String uid;

  final relations = FriendRelations.empty.obs;

  /// 화면에 보여줄 프로필 목록 (relations가 바뀌면 다시 불러온다)
  /// 서로 팔로우하는 친구 (채팅방 초대 대상)
  final friendProfiles = <UserProfile>[].obs;
  final followerProfiles = <UserProfile>[].obs;
  final followingProfiles = <UserProfile>[].obs;

  /// 친구 찾기: 추천 목록과 검색 결과
  final recommendations = <UserProfile>[].obs;
  final searchResults = <UserProfile>[].obs;

  final _allProfiles = <UserProfile>[];
  StreamSubscription<FriendRelations>? _subscription;

  @override
  void onInit() {
    super.onInit();
    _subscription = _friendsRepository.watchRelations(uid).listen((r) {
      relations.value = r;
      _load(friendProfiles, r.friends);
      _load(followerProfiles, r.followers);
      _load(followingProfiles, r.following);
    });
  }

  Future<void> _load(RxList<UserProfile> target, List<String> uids) async {
    final result = await _profileRepository.fetchProfiles(uids);
    if (result case Success(:final value)) target.assignAll(value);
  }

  /// 다른 사용자의 관계 (미니 프로필의 팔로워·팔로잉 수)
  Stream<FriendRelations> watchRelationsOf(String otherUid) =>
      _friendsRepository.watchRelations(otherUid);

  /// 여러 사용자의 프로필 (다른 사용자의 팔로잉·팔로워 목록). 실패하면 빈 목록.
  Future<List<UserProfile>> profilesOf(List<String> uids) async {
    final result = await _profileRepository.fetchProfiles(uids);
    return result is Success<List<UserProfile>> ? result.value : const [];
  }

  bool isFollowing(String target) => relations.value.isFollowing(target);

  /// [target]과 나의 관계를 팔로우 버튼에 쓸 말로: 친구 · 팔로잉 · 맞팔로우 · 팔로우
  String followLabelOf(String target) {
    final r = relations.value;
    return switch ((r.isFollowing(target), r.isFollowedBy(target))) {
      (true, true) => '친구',
      (true, false) => '팔로잉',
      (false, true) => '맞팔로우',
      (false, false) => '팔로우',
    };
  }

  Future<Result<void>> toggleFollow(String target) => isFollowing(target)
      ? _friendsRepository.unfollow(me: uid, target: target)
      : _friendsRepository.follow(me: uid, target: target);

  /// 친구 추천: 내가 이미 팔로우하는 사용자를 뺀 모든 사용자 (나를 팔로우하는 사람이 앞에)
  Future<void> loadRecommendations() async {
    final result = await _profileRepository.fetchAllProfiles();
    if (result case Success(:final value)) {
      _allProfiles
        ..clear()
        ..addAll(value);
      final r = relations.value;
      final candidates =
          value.where((p) => p.uid != uid && !r.isFollowing(p.uid)).toList();
      recommendations.assignAll([
        ...candidates.where((p) => r.isFollowedBy(p.uid)),
        ...candidates.where((p) => !r.isFollowedBy(p.uid)),
      ]);
    }
  }

  /// 이름으로 사용자 검색 (나 제외). 빈 검색어면 결과를 비운다.
  Future<void> search(String keyword) async {
    final k = keyword.trim().toLowerCase();
    if (k.isEmpty) {
      searchResults.clear();
      return;
    }
    if (_allProfiles.isEmpty) await loadRecommendations();
    searchResults.assignAll(
      _allProfiles
          .where((p) => p.uid != uid && p.userName.toLowerCase().contains(k)),
    );
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
